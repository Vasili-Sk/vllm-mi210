# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Read each immutable GGUF index once. Load tokenizer arrays only on demand."""

from __future__ import annotations

import os
import struct
import threading
from functools import lru_cache

import gguf
import numpy as np
from gguf.gguf_reader import GGUF_MAX_ARRAY_ELEMENTS, GGUF_MAX_STRING_LENGTH


@lru_cache(maxsize=64)
def _dtype(dtype, order: str) -> np.dtype:
    return np.dtype(dtype).newbyteorder(order)


class _LazyTokenizerField:
    def __init__(
        self,
        reader: IndexedGGUFReader,
        offset: int,
        name: str,
        prefix: list[np.ndarray],
        value_offset: int,
        subtype: gguf.GGUFValueType,
        count: int,
    ) -> None:
        self.offset = offset
        self.name = name
        self.types = [gguf.GGUFValueType.ARRAY]
        if count:
            self.types.append(subtype)
        start = 6 if subtype == gguf.GGUFValueType.STRING else 5
        stride = 2 if subtype == gguf.GGUFValueType.STRING else 1
        self.data = range(start, start + count * stride, stride)
        self._reader = reader
        self._prefix = prefix
        self._value_offset = value_offset
        self._field: gguf.ReaderField | None = None
        self._lock = threading.Lock()

    def _materialize(self) -> gguf.ReaderField:
        with self._lock:
            if self._field is None:
                _, parts, indices, types = self._reader._get_field_parts(
                    self._value_offset, gguf.GGUFValueType.ARRAY
                )
                self._field = gguf.ReaderField(
                    self.offset,
                    self.name,
                    self._prefix + parts,
                    [index + len(self._prefix) for index in indices],
                    types,
                )
            return self._field

    @property
    def parts(self) -> list[np.ndarray]:
        return self._materialize().parts

    def contents(self, index_or_slice=slice(None)):
        return self._materialize().contents(index_or_slice)


class IndexedGGUFReader(gguf.GGUFReader):
    def _get(self, offset, dtype, count=1, override_order=None):
        order = self.byte_order if override_order is None else override_order
        dtype = _dtype(dtype, order)
        count = int(count)
        offset = int(offset)
        if (
            offset < 0
            or count < 0
            or count > (self.data.nbytes - offset) // dtype.itemsize
        ):
            raise ValueError(f"GGUF read out of bounds at {offset}: {count} x {dtype}")
        return np.frombuffer(self.data, dtype=dtype, count=count, offset=offset)

    def _array_span(self, offset: int) -> tuple[int, gguf.GGUFValueType, int] | None:
        subtype = gguf.GGUFValueType(int(self._get(offset, np.uint32)[0]))
        count = int(self._get(offset + 4, np.uint64)[0])
        if count > GGUF_MAX_ARRAY_ELEMENTS:
            raise ValueError("GGUF array count exceeds limit")
        cursor = offset + 12
        if subtype == gguf.GGUFValueType.STRING:
            if count > (self.data.nbytes - cursor) // 8:
                raise ValueError("GGUF string array exceeds remaining file")
            order = "<Q" if self.endianess == gguf.GGUFEndian.LITTLE else ">Q"
            length_at = struct.Struct(order).unpack_from
            for _ in range(count):
                if cursor > self.data.nbytes - 8:
                    raise ValueError("Truncated GGUF string length")
                size = length_at(self.data, cursor)[0]
                cursor += 8
                if size > GGUF_MAX_STRING_LENGTH or size > self.data.nbytes - cursor:
                    raise ValueError("GGUF string exceeds remaining file")
                cursor += size
        elif subtype in self.gguf_scalar_to_np:
            itemsize = np.dtype(self.gguf_scalar_to_np[subtype]).itemsize
            if count > (self.data.nbytes - cursor) // itemsize:
                raise ValueError("GGUF scalar array exceeds remaining file")
            cursor += count * itemsize
        else:
            return None
        return cursor, subtype, count

    def _build_fields(self, offset: int, count: int) -> int:
        for _ in range(count):
            start = offset
            key_length, key_data = self._get_str(offset)
            offset += int(key_length.nbytes + key_data.nbytes)
            raw_type = self._get(offset, np.uint32)
            offset += int(raw_type.nbytes)
            name = key_data.tobytes().decode("utf-8")
            prefix = [key_length, key_data, raw_type]
            if (
                name.startswith("tokenizer.")
                and raw_type[0] == gguf.GGUFValueType.ARRAY
            ):
                span = self._array_span(offset)
                if span is not None:
                    end, subtype, elements = span
                    self._push_field(
                        _LazyTokenizerField(
                            self, start, name, prefix, offset, subtype, elements
                        ),
                        skip_sum=True,
                    )
                    offset = end
                    continue
            size, parts, indices, types = self._get_field_parts(offset, raw_type[0])
            self._push_field(
                gguf.ReaderField(
                    start,
                    name,
                    prefix + parts,
                    [index + len(prefix) for index in indices],
                    types,
                ),
                skip_sum=True,
            )
            offset += size
        return offset


_lock = threading.RLock()


@lru_cache(maxsize=4)
def _read_index(path: str, identity: tuple[int, ...]) -> IndexedGGUFReader:
    reader = IndexedGGUFReader(path, "r")
    if _identity(os.stat(path)) != identity:
        raise RuntimeError(f"GGUF file changed while reading: {path}")
    return reader


def _identity(stat: os.stat_result) -> tuple[int, ...]:
    return (stat.st_dev, stat.st_ino, stat.st_size, stat.st_mtime_ns, stat.st_ctime_ns)


def get_gguf_reader(path: str | os.PathLike[str], mode: str = "r") -> gguf.GGUFReader:
    """Return a cached read-only index. Do not cache writable mappings."""
    if mode != "r":
        return gguf.GGUFReader(path, mode)
    path = os.path.realpath(os.fspath(path))
    with _lock:
        return _read_index(path, _identity(os.stat(path)))


def clear_gguf_reader_cache() -> None:
    with _lock:
        _read_index.cache_clear()
