# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Bounded file-backed Q5_1 and IQ4_NL row access for Qwen4Exp PLE.

This module maps only the GGUF tensor byte range. It does not dequantize,
pin, lock, or prefetch the complete table. Each call has fixed row and
workspace limits. The descriptor selects the decoder from the GGUF tensor
type. A directory or file name never selects the decoder.
"""

from __future__ import annotations

import mmap
import os
import sys
from collections import OrderedDict
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import TYPE_CHECKING, Any

import numpy as np

from ...settings import integer_setting

if TYPE_CHECKING:
    import torch

_BLOCK_VALUES = 32
_PLE_QUANT_TYPES = {
    "Q5_1": (7, 24),
    "IQ4_NL": (20, 18),
}
_IQ4_NL_VALUES = np.array(
    (-127, -104, -83, -65, -49, -35, -22, -10,
     1, 13, 25, 38, 53, 69, 89, 113),
    dtype=np.int8,
)


@dataclass(frozen=True)
class PLETableDescriptor:
    """The exact file range and logical layout of one supported PLE tensor."""

    path: str
    tensor_name: str
    data_offset: int
    data_bytes: int
    rows: int
    columns: int
    row_bytes: int
    tensor_type: int
    tensor_type_name: str
    layer_ids: tuple[int, ...]
    ngram_size: int
    heads_per_ngram: int
    eos_token_id: int
    layer_multipliers: tuple[int, ...]
    head_offsets: tuple[int, ...]
    head_vocab_sizes: tuple[int, ...]
    max_rows_per_lookup: int = 524_288
    decode_chunk_rows: int = 4_096
    page_cache_budget_bytes: int = 268_435_456

    def to_dict(self) -> dict[str, Any]:
        value = asdict(self)
        for key in (
            "layer_ids",
            "layer_multipliers",
            "head_offsets",
            "head_vocab_sizes",
        ):
            value[key] = list(value[key])
        return value

    @classmethod
    def from_dict(cls, value: dict[str, Any]) -> "PLETableDescriptor":
        converted = dict(value)
        for key in (
            "layer_ids",
            "layer_multipliers",
            "head_offsets",
            "head_vocab_sizes",
        ):
            converted[key] = tuple(int(item) for item in converted[key])
        return cls(**converted)

    def validate(self) -> None:
        if sys.byteorder != "little":
            raise RuntimeError("File-backed PLE requires a little-endian host")
        if self.tensor_name != "per_layer_token_embd.weight":
            raise ValueError(f"Unexpected PLE tensor name: {self.tensor_name}")
        quant = _PLE_QUANT_TYPES.get(self.tensor_type_name)
        if quant is None or quant[0] != self.tensor_type:
            supported = ", ".join(
                f"{name} ({values[0]})" for name, values in _PLE_QUANT_TYPES.items()
            )
            raise ValueError(
                f"Unsupported PLE tensor type {self.tensor_type_name} "
                f"({self.tensor_type}); supported: {supported}"
            )
        if self.columns <= 0 or self.columns % _BLOCK_VALUES:
            raise ValueError(
                f"PLE columns must be a positive multiple of 32, got {self.columns}"
            )
        expected_row_bytes = self.columns // _BLOCK_VALUES * quant[1]
        if self.row_bytes != expected_row_bytes:
            raise ValueError(
                f"PLE row_bytes mismatch: expected {expected_row_bytes}, "
                f"got {self.row_bytes}"
            )
        if self.data_bytes != self.rows * self.row_bytes:
            raise ValueError(
                f"PLE byte range mismatch: expected {self.rows * self.row_bytes}, "
                f"got {self.data_bytes}"
            )
        active_rows = sum(self.head_vocab_sizes)
        if active_rows > self.rows:
            raise ValueError(
                f"PLE head vocabularies exceed the table: {active_rows} > "
                f"{self.rows}"
            )
        expected_offsets: list[int] = []
        offset = 0
        for size in self.head_vocab_sizes:
            expected_offsets.append(offset)
            offset += size
        if tuple(expected_offsets) != self.head_offsets:
            raise ValueError("PLE head offsets are not contiguous")
        if len(self.layer_multipliers) != self.ngram_size:
            raise ValueError("PLE multiplier count does not match ngram_size")
        expected_heads = (self.ngram_size - 1) * self.heads_per_ngram
        if len(self.head_offsets) != expected_heads:
            raise ValueError("PLE head offset count does not match ngram heads")
        if len(self.head_vocab_sizes) != expected_heads:
            raise ValueError("PLE head vocabulary count does not match ngram heads")
        if self.max_rows_per_lookup <= 0 or self.decode_chunk_rows <= 0:
            raise ValueError("PLE row and chunk limits must be positive")
        if self.page_cache_budget_bytes < 0:
            raise ValueError("PLE page-cache budget cannot be negative")
        file_size = Path(self.path).stat().st_size
        if self.data_offset < 0 or self.data_offset + self.data_bytes > file_size:
            raise ValueError(
                f"PLE byte range [{self.data_offset}, "
                f"{self.data_offset + self.data_bytes}) exceeds {file_size}"
            )


def _checked_blocks(
    packed_rows: np.ndarray,
    columns: int,
    block_bytes: int,
    quant_name: str,
) -> tuple[np.ndarray, np.ndarray]:
    packed = np.asarray(packed_rows, dtype=np.uint8)
    if packed.ndim != 2:
        raise ValueError(f"packed_rows must have rank 2, got {packed.ndim}")
    expected = columns // _BLOCK_VALUES * block_bytes
    if columns <= 0 or columns % _BLOCK_VALUES or packed.shape[1] != expected:
        raise ValueError(
            f"Invalid {quant_name} row shape {packed.shape} for {columns} columns"
        )
    blocks = np.ascontiguousarray(packed).reshape(-1, block_bytes)
    return packed, blocks


def decode_q5_1_rows(packed_rows: np.ndarray, columns: int) -> np.ndarray:
    """Decode complete Q5_1 rows with the reference GGUF block layout."""
    packed, blocks = _checked_blocks(packed_rows, columns, 24, "Q5_1")
    scale = np.ascontiguousarray(blocks[:, 0:2]).view("<f2").astype(np.float32)
    minimum = np.ascontiguousarray(blocks[:, 2:4]).view("<f2").astype(np.float32)
    high = np.ascontiguousarray(blocks[:, 4:8]).view("<u4").reshape(-1, 1)
    high = high >> np.arange(32, dtype=np.uint32).reshape(1, 32)
    low_bytes = blocks[:, 8:24].reshape(-1, 1, 16)
    low = low_bytes >> np.array([0, 4], dtype=np.uint8).reshape(1, 2, 1)
    low = (low & np.uint8(0x0F)).reshape(-1, 32)
    quant = (low | ((high & np.uint32(1)).astype(np.uint8) << 4)).astype(
        np.float32
    )
    return (scale * quant + minimum).reshape(packed.shape[0], columns)


def decode_iq4_nl_rows(packed_rows: np.ndarray, columns: int) -> np.ndarray:
    """Decode complete IQ4_NL rows with the local GGUF fork layout."""
    packed, blocks = _checked_blocks(packed_rows, columns, 18, "IQ4_NL")
    scale = np.ascontiguousarray(blocks[:, 0:2]).view("<f2").astype(np.float32)
    packed_nibbles = blocks[:, 2:18].reshape(-1, 1, 16)
    indices = packed_nibbles >> np.array([0, 4], dtype=np.uint8).reshape(1, 2, 1)
    indices = (indices & np.uint8(0x0F)).reshape(-1, 32, 1)
    values = np.take_along_axis(
        _IQ4_NL_VALUES.reshape(1, 1, 16), indices, axis=-1
    ).astype(np.float32).reshape(-1, 32)
    return (scale * values).reshape(packed.shape[0], columns)


def decode_ple_rows(
    packed_rows: np.ndarray,
    columns: int,
    tensor_type_name: str,
) -> np.ndarray:
    """Decode rows with the decoder selected by the GGUF header type."""
    if tensor_type_name == "Q5_1":
        return decode_q5_1_rows(packed_rows, columns)
    if tensor_type_name == "IQ4_NL":
        return decode_iq4_nl_rows(packed_rows, columns)
    raise ValueError(f"Unsupported PLE tensor type {tensor_type_name}")


def _mapping_residency(path: str) -> dict[str, int]:
    """Read residency counters for mappings of one exact file."""
    counters = {
        "size_bytes": 0,
        "rss_bytes": 0,
        "pss_bytes": 0,
        "shared_clean_bytes": 0,
        "private_clean_bytes": 0,
        "referenced_bytes": 0,
        "anonymous_bytes": 0,
        "locked_bytes": 0,
    }
    key_map = {
        "Size": "size_bytes",
        "Rss": "rss_bytes",
        "Pss": "pss_bytes",
        "Shared_Clean": "shared_clean_bytes",
        "Private_Clean": "private_clean_bytes",
        "Referenced": "referenced_bytes",
        "Anonymous": "anonymous_bytes",
        "Locked": "locked_bytes",
    }
    active = False
    try:
        with open("/proc/self/smaps", encoding="utf-8") as handle:
            for line in handle:
                fields = line.split()
                is_header = bool(
                    fields
                    and "-" in fields[0]
                    and len(fields[0].split("-", 1)) == 2
                    and all(
                        part and all(char in "0123456789abcdef" for char in part)
                        for part in fields[0].split("-", 1)
                    )
                )
                if is_header:
                    active = len(fields) >= 6 and fields[-1] == path
                    continue
                if not active or len(fields) < 2:
                    continue
                key = fields[0].rstrip(":")
                if key in key_map and fields[1].isdigit():
                    counters[key_map[key]] += int(fields[1]) * 1024
    except FileNotFoundError:
        pass
    return counters


def memory_snapshot() -> dict[str, int]:
    """Return process and system memory counters in bytes."""

    def parse_kib(path: str) -> dict[str, int]:
        values: dict[str, int] = {}
        try:
            with open(path, encoding="utf-8") as handle:
                for line in handle:
                    fields = line.split()
                    if len(fields) >= 2 and fields[1].isdigit():
                        values[fields[0].rstrip(":")] = int(fields[1]) * 1024
        except FileNotFoundError:
            pass
        return values

    status = parse_kib("/proc/self/status")
    meminfo = parse_kib("/proc/meminfo")
    smaps = parse_kib("/proc/self/smaps_rollup")
    minor_faults = 0
    major_faults = 0
    try:
        stat_fields = Path("/proc/self/stat").read_text().split()
        minor_faults = int(stat_fields[9])
        major_faults = int(stat_fields[11])
    except (FileNotFoundError, IndexError, ValueError):
        pass
    cached = meminfo.get("Cached", 0)
    reclaimable = meminfo.get("SReclaimable", 0)
    shmem = meminfo.get("Shmem", 0)
    return {
        "process_rss_bytes": status.get("VmRSS", 0),
        "process_peak_rss_bytes": status.get("VmHWM", 0),
        "process_minor_faults": minor_faults,
        "process_major_faults": major_faults,
        "process_locked_bytes": status.get("VmLck", 0),
        "process_rss_file_bytes": status.get("RssFile", 0),
        "process_pss_bytes": smaps.get("Pss", 0),
        "process_shared_clean_bytes": smaps.get("Shared_Clean", 0),
        "process_private_clean_bytes": smaps.get("Private_Clean", 0),
        "system_mem_available_bytes": meminfo.get("MemAvailable", 0),
        "system_cached_bytes": cached,
        "system_sreclaimable_bytes": reclaimable,
        "system_shmem_bytes": shmem,
        "system_page_cache_estimate_bytes": max(
            0, cached + reclaimable - shmem
        ),
    }


class FileBackedPLETable:
    """Read-only quantized table with bounded lookup and page-cache tracking."""

    def __init__(self, descriptor: PLETableDescriptor):
        descriptor.validate()
        self.descriptor = descriptor
        self._page_size = mmap.PAGESIZE
        self._fd = os.open(descriptor.path, os.O_RDONLY)
        aligned = descriptor.data_offset - descriptor.data_offset % self._page_size
        self._map_delta = descriptor.data_offset - aligned
        self._mmap = mmap.mmap(
            self._fd,
            self._map_delta + descriptor.data_bytes,
            flags=mmap.MAP_SHARED,
            prot=mmap.PROT_READ,
            offset=aligned,
        )
        if hasattr(self._mmap, "madvise") and hasattr(mmap, "MADV_RANDOM"):
            self._mmap.madvise(mmap.MADV_RANDOM)
        if hasattr(os, "posix_fadvise"):
            os.posix_fadvise(
                self._fd,
                descriptor.data_offset,
                descriptor.data_bytes,
                os.POSIX_FADV_RANDOM,
            )
        self._packed = np.ndarray(
            (descriptor.rows, descriptor.row_bytes),
            dtype=np.uint8,
            buffer=self._mmap,
            offset=self._map_delta,
        )
        self._packed.flags.writeable = False
        max_pages = descriptor.page_cache_budget_bytes // self._page_size
        self._max_tracked_pages = max(0, max_pages)
        self._tracked_pages: OrderedDict[int, None] = OrderedDict()
        self._lookups = 0
        self._requested_rows = 0
        self._decoded_rows = 0
        self._dropped_pages = 0
        self._peak_decode_bytes = 0
        self._peak_tracked_page_bytes = 0
        baseline = memory_snapshot()
        self._baseline_minor_faults = baseline["process_minor_faults"]
        self._baseline_major_faults = baseline["process_major_faults"]
        self._sampled_peak_process_rss_bytes = baseline["process_rss_bytes"]
        self._sampled_peak_mapping_rss_bytes = 0
        self._sampled_peak_page_cache_estimate_bytes = baseline[
            "system_page_cache_estimate_bytes"
        ]
        self._sampled_min_mem_available_bytes = baseline[
            "system_mem_available_bytes"
        ]
        self._sample_every_lookups = integer_setting(
            "VLLM_GGUF_PLE_SAMPLE_LOOKUPS", 1024, minimum=0
        )
        self._peak_samples = 0
        self._closed = False

    def __enter__(self) -> "FileBackedPLETable":
        return self

    def __exit__(self, *args: object) -> None:
        self.close()

    def close(self) -> None:
        if self._closed:
            return
        self.advise_dontneed()
        self._closed = True
        del self._packed
        self._mmap.close()
        os.close(self._fd)

    @property
    def closed(self) -> bool:
        return self._closed

    def _check_ids(self, row_ids: np.ndarray) -> np.ndarray:
        ids = np.asarray(row_ids, dtype=np.int64).reshape(-1)
        if ids.size > self.descriptor.max_rows_per_lookup:
            raise ValueError(
                f"PLE lookup requested {ids.size} rows; limit is "
                f"{self.descriptor.max_rows_per_lookup}"
            )
        if ids.size and (int(ids.min()) < 0 or int(ids.max()) >= self.descriptor.rows):
            raise IndexError(
                f"PLE row id outside [0, {self.descriptor.rows}): "
                f"min={int(ids.min())}, max={int(ids.max())}"
            )
        return ids

    def _record_pages(self, ids: np.ndarray) -> None:
        pages: set[int] = set()
        for row in np.unique(ids):
            start = self._map_delta + int(row) * self.descriptor.row_bytes
            end = start + self.descriptor.row_bytes - 1
            pages.update(range(start // self._page_size, end // self._page_size + 1))
        for page in pages:
            self._tracked_pages.pop(page, None)
            self._tracked_pages[page] = None
        self._peak_tracked_page_bytes = max(
            self._peak_tracked_page_bytes,
            len(self._tracked_pages) * self._page_size,
        )
        if len(self._tracked_pages) > self._max_tracked_pages:
            # Drop the complete mapping at the cap. This also drops pages that
            # kernel readahead loaded outside the exact row ranges.
            self.advise_dontneed()

    def _sample_peaks_at_lookup_boundary(self) -> None:
        """Sample peaks at configured lookup boundaries only.

        Detailed /proc/self/smaps scanning is too expensive for the decoded
        per-token path. Peak counters are therefore sampled: once every
        ``VLLM_GGUF_PLE_SAMPLE_LOOKUPS`` completed lookups (0 disables
        in-path sampling), at every page-eviction boundary, and on every
        telemetry() call. Counter names keep the ``sampled_`` prefix.
        """
        if self._sample_every_lookups and (
            self._lookups % self._sample_every_lookups == 0
        ):
            self._sample_memory_peaks()

    def _sample_memory_peaks(self) -> None:
        self._peak_samples += 1
        snapshot = memory_snapshot()
        mapping = _mapping_residency(self.descriptor.path)
        self._sampled_peak_process_rss_bytes = max(
            self._sampled_peak_process_rss_bytes,
            snapshot["process_rss_bytes"],
        )
        self._sampled_peak_mapping_rss_bytes = max(
            self._sampled_peak_mapping_rss_bytes,
            mapping["rss_bytes"],
        )
        self._sampled_peak_page_cache_estimate_bytes = max(
            self._sampled_peak_page_cache_estimate_bytes,
            snapshot["system_page_cache_estimate_bytes"],
        )
        self._sampled_min_mem_available_bytes = min(
            self._sampled_min_mem_available_bytes,
            snapshot["system_mem_available_bytes"],
        )

    def advise_dontneed(self) -> None:
        """Release tracked table pages from the mapping and file cache."""
        tracked = len(self._tracked_pages)
        self._tracked_pages.clear()
        if hasattr(self._mmap, "madvise") and hasattr(mmap, "MADV_DONTNEED"):
            self._mmap.madvise(mmap.MADV_DONTNEED)
        if hasattr(os, "posix_fadvise"):
            os.posix_fadvise(
                self._fd,
                self.descriptor.data_offset,
                self.descriptor.data_bytes,
                os.POSIX_FADV_DONTNEED,
            )
        self._dropped_pages += tracked
        # Eviction is the page-cache peak moment. Sample residency here so
        # the sampled peak counters stay honest at the cap boundary.
        self._sample_memory_peaks()

    def gather_numpy(self, row_ids: np.ndarray) -> np.ndarray:
        """Return selected rows as float32. This is a bounded test/API path."""
        ids = self._check_ids(row_ids)
        output = np.empty((ids.size, self.descriptor.columns), dtype=np.float32)
        chunk_rows = self.descriptor.decode_chunk_rows
        for start in range(0, ids.size, chunk_rows):
            part = ids[start : start + chunk_rows]
            unique, inverse = np.unique(part, return_inverse=True)
            packed = np.ascontiguousarray(self._packed[unique])
            decoded = decode_ple_rows(
                packed,
                self.descriptor.columns,
                self.descriptor.tensor_type_name,
            )
            output[start : start + part.size] = decoded[inverse]
            self._decoded_rows += unique.size
            self._peak_decode_bytes = max(
                self._peak_decode_bytes, packed.nbytes + decoded.nbytes
            )
            self._record_pages(unique)
        self._lookups += 1
        self._requested_rows += ids.size
        self._sample_peaks_at_lookup_boundary()
        return output

    def gather_into_torch(
        self,
        row_ids: np.ndarray | "torch.Tensor",
        output: "torch.Tensor",
    ) -> None:
        """Decode selected rows into a preallocated CPU tensor."""
        import torch

        if not output.is_cpu:
            raise ValueError("PLE output staging tensor must be on the CPU")
        if isinstance(row_ids, torch.Tensor):
            if not row_ids.is_cpu:
                raise ValueError("PLE row IDs must be on the CPU before file lookup")
            ids_np = row_ids.detach().numpy()
        else:
            ids_np = row_ids
        ids = self._check_ids(ids_np)
        expected = (ids.size, self.descriptor.columns)
        if tuple(output.shape) != expected:
            raise ValueError(
                f"PLE output shape must be {expected}, got {tuple(output.shape)}"
            )
        chunk_rows = self.descriptor.decode_chunk_rows
        flat_output = output.reshape(expected)
        for start in range(0, ids.size, chunk_rows):
            part = ids[start : start + chunk_rows]
            unique, inverse = np.unique(part, return_inverse=True)
            packed = np.ascontiguousarray(self._packed[unique])
            decoded = decode_ple_rows(
                packed,
                self.descriptor.columns,
                self.descriptor.tensor_type_name,
            )[inverse]
            flat_output[start : start + part.size].copy_(
                torch.from_numpy(decoded), non_blocking=False
            )
            self._decoded_rows += unique.size
            self._peak_decode_bytes = max(
                self._peak_decode_bytes, packed.nbytes + decoded.nbytes
            )
            self._record_pages(unique)
        self._lookups += 1
        self._requested_rows += ids.size
        self._sample_peaks_at_lookup_boundary()

    def telemetry(self) -> dict[str, int | str]:
        """Return bounded staging, page tracking, and memory counters.

        This is the diagnostic/request-boundary entry point: it refreshes the
        sampled peak counters with one detailed residency scan before
        reporting. Peak counters are sampled, not exhaustive.
        """
        self._sample_memory_peaks()
        values: dict[str, int | str] = memory_snapshot()
        residency = _mapping_residency(self.descriptor.path)
        values.update(
            {
                "path": self.descriptor.path,
                "mapped_table_bytes": self.descriptor.data_bytes,
                "mapped_table_rows": self.descriptor.rows,
                "row_bytes": self.descriptor.row_bytes,
                "tensor_type": self.descriptor.tensor_type,
                "tensor_type_name": self.descriptor.tensor_type_name,
                "tracked_page_bytes": len(self._tracked_pages) * self._page_size,
                "page_cache_budget_bytes": self.descriptor.page_cache_budget_bytes,
                "peak_decode_workspace_bytes": self._peak_decode_bytes,
                "peak_tracked_page_bytes": self._peak_tracked_page_bytes,
                "sampled_peak_process_rss_bytes": self._sampled_peak_process_rss_bytes,
                "sampled_peak_mapping_rss_bytes": self._sampled_peak_mapping_rss_bytes,
                "sampled_peak_system_page_cache_estimate_bytes": (
                    self._sampled_peak_page_cache_estimate_bytes
                ),
                "sampled_min_system_mem_available_bytes": (
                    self._sampled_min_mem_available_bytes
                ),
                "minor_faults_since_open": (
                    values["process_minor_faults"] - self._baseline_minor_faults
                ),
                "major_faults_since_open": (
                    values["process_major_faults"] - self._baseline_major_faults
                ),
                "lookups": self._lookups,
                "requested_rows": self._requested_rows,
                "decoded_unique_rows": self._decoded_rows,
                "dropped_pages": self._dropped_pages,
                "table_pinned_bytes": 0,
                "table_mlocked_bytes": residency["locked_bytes"],
                "full_table_materializations": 0,
                "peak_samples": self._peak_samples,
                "sample_every_lookups": self._sample_every_lookups,
                **{
                    f"mapping_{key}": value
                    for key, value in residency.items()
                },
            }
        )
        return values

# Keep the public names used by the first Q5_1 runtime patch.
Q51TableDescriptor = PLETableDescriptor
FileBackedQ51Table = FileBackedPLETable
