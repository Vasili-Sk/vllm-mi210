# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Bounded copies from shared file-cache pages to pitched HIP storage."""

from __future__ import annotations

import ctypes
import ctypes.util
import logging
import mmap
import os
import time
from collections.abc import Iterator
from contextlib import ExitStack, contextmanager
from dataclasses import dataclass

import numpy as np
import torch

logger = logging.getLogger(__name__)
MAX_REGISTERED_BYTES = 2 * 1024**3


class HIPError(RuntimeError):
    pass


class _RegistrationFailure(HIPError):
    pass


class HIPRuntime:
    def __init__(self) -> None:
        if not torch.version.hip:
            raise RuntimeError("File registration requires ROCm PyTorch")
        self.lib = ctypes.CDLL(ctypes.util.find_library("amdhip64") or "libamdhip64.so")
        pointer, size = ctypes.c_void_p, ctypes.c_size_t
        signatures = {
            "hipHostRegister": [pointer, size, ctypes.c_uint],
            "hipHostUnregister": [pointer],
            "hipMemcpy2DAsync": [
                pointer,
                size,
                pointer,
                size,
                size,
                size,
                ctypes.c_int,
                pointer,
            ],
        }
        for name, arguments in signatures.items():
            function = getattr(self.lib, name)
            function.argtypes = arguments
            function.restype = ctypes.c_int
        self.lib.hipGetErrorString.argtypes = [ctypes.c_int]
        self.lib.hipGetErrorString.restype = ctypes.c_char_p

    def check(self, code: int, operation: str) -> None:
        if code:
            message = self.lib.hipGetErrorString(code).decode()
            raise HIPError(f"{operation}: {message} ({code})")

    def register(self, pointer: int, size: int) -> None:
        # hipHostRegisterReadOnly. The GPU must not write to the file mapping.
        self.check(self.lib.hipHostRegister(pointer, size, 0x08), "hipHostRegister")

    def unregister(self, pointer: int) -> None:
        self.check(self.lib.hipHostUnregister(pointer), "hipHostUnregister")

    def copy_2d(
        self, dst: int, pitch: int, src: int, width: int, rows: int, stream: int
    ) -> None:
        self.check(
            self.lib.hipMemcpy2DAsync(dst, pitch, src, width, width, rows, 1, stream),
            "hipMemcpy2DAsync",
        )


def _memory_guard() -> int:
    with open("/proc/meminfo") as file:
        for line in file:
            if line.startswith("MemAvailable:"):
                available = int(line.split()[1]) * 1024
                if available < 4 * 1024**3:
                    raise RuntimeError("MemAvailable below 4 GiB")
                return available
    raise RuntimeError("MemAvailable is unavailable")


@contextmanager
def file_window(fd: int, offset: int, size: int) -> Iterator[np.ndarray]:
    """Map a checked read-only shared range. Do not copy its payload."""
    file_size = os.fstat(fd).st_size
    if offset < 0 or size <= 0 or offset > file_size or size > file_size - offset:
        raise ValueError("GGUF copy range exceeds the file")
    aligned = offset - offset % mmap.PAGESIZE
    delta = offset - aligned
    mapping = mmap.mmap(
        fd, delta + size, flags=mmap.MAP_SHARED, prot=mmap.PROT_READ, offset=aligned
    )
    array = np.ndarray((delta + size,), dtype=np.uint8, buffer=mapping)
    try:
        yield array
    finally:
        del array
        mapping.close()


@dataclass
class CopyStats:
    registered_bytes: int = 0
    staged_bytes: int = 0
    copies: int = 0
    tensors: int = 0
    registration_seconds: float = 0.0
    unregistration_seconds: float = 0.0
    staging_seconds: float = 0.0
    submit_seconds: float = 0.0
    wait_seconds: float = 0.0
    peak_registered_bytes: int = 0
    min_available_bytes: int = 2**63 - 1


class MmapGPUCopier:
    """Copy into caller-owned storage and drain DMA before releasing sources."""

    def __init__(self, window_bytes: int = 16 * 1024**2, mode: str = "auto") -> None:
        if type(window_bytes) is not int or window_bytes <= 0:
            raise ValueError("window_bytes must be a positive integer")
        if mode not in {"auto", "registered", "staging"}:
            raise ValueError("mode must be auto, registered, or staging")
        self.window_bytes = window_bytes
        self.mode = mode
        self.runtime = HIPRuntime()
        self.stats = CopyStats()
        self._register_failed = mode == "staging"
        self._buffers: list[torch.Tensor] = []

    def _wait(self, target) -> None:
        start = time.perf_counter()
        target.synchronize()
        self.stats.wait_seconds += time.perf_counter() - start

    def _unregister(self, pointer: int) -> None:
        start = time.perf_counter()
        try:
            self.runtime.unregister(pointer)
        finally:
            self.stats.unregistration_seconds += time.perf_counter() - start

    def close(self) -> None:
        self._buffers.clear()

    def copy(self, path: str, offset: int, dst: torch.Tensor) -> None:
        if dst.device.type != "cuda" or dst.dtype != torch.uint8 or dst.ndim != 3:
            raise ValueError("Destination must be a CUDA uint8 expert slab")
        if dst.device.index != torch.cuda.current_device():
            raise ValueError("Select the destination HIP device before copying")
        rows, height, width = dst.shape
        row_bytes = height * width
        if (
            rows <= 0
            or row_bytes <= 0
            or dst.stride(2) != 1
            or dst.stride(1) != width
            or dst.stride(0) < row_bytes
        ):
            raise ValueError("Unsupported destination strides or row size")
        self.stats.min_available_bytes = min(
            self.stats.min_available_bytes, _memory_guard()
        )
        fd = os.open(path, os.O_RDONLY)
        stream = torch.cuda.current_stream(dst.device)
        total = rows * row_bytes
        try:
            if offset < 0 or total > os.fstat(fd).st_size - offset:
                raise ValueError("GGUF tensor exceeds the file")
            if not self._register_failed:
                try:
                    self._copy_registered(fd, offset, dst, total, row_bytes, stream)
                    self.stats.tensors += 1
                    return
                except _RegistrationFailure:
                    if self.mode == "registered":
                        raise
                    self._register_failed = True
                    logger.warning(
                        "HIP registration failed; retry through pinned staging"
                    )
            self._copy_staged(fd, offset, dst, total, row_bytes, stream)
            self.stats.tensors += 1
        finally:
            try:
                self._wait(stream)
            finally:
                os.close(fd)

    def _copy_registered(self, fd, offset, dst, total, row_bytes, stream) -> None:
        window = max(mmap.PAGESIZE, self.window_bytes // mmap.PAGESIZE * mmap.PAGESIZE)
        first = 0
        while first < total:
            count = min(
                total - first, MAX_REGISTERED_BYTES - (offset + first) % mmap.PAGESIZE
            )
            with file_window(fd, offset + first, count) as array:
                delta = (offset + first) % mmap.PAGESIZE
                base = int(array.ctypes.data)
                live_bytes = 0
                with ExitStack() as registrations:
                    try:
                        for begin in range(0, array.nbytes, window):
                            size = min(window, array.nbytes - begin)
                            pointer = base + begin
                            start = time.perf_counter()
                            try:
                                self.runtime.register(pointer, size)
                            except HIPError as error:
                                raise _RegistrationFailure(str(error)) from error
                            finally:
                                self.stats.registration_seconds += (
                                    time.perf_counter() - start
                                )
                            registrations.callback(self._unregister, pointer)
                            live_bytes += size
                            self.stats.peak_registered_bytes = max(
                                self.stats.peak_registered_bytes, live_bytes
                            )
                            lo = max(begin, delta)
                            hi = min(begin + size, delta + count)
                            self._copy_span(
                                dst,
                                base + lo,
                                first + lo - delta,
                                first + hi - delta,
                                row_bytes,
                                stream,
                            )
                    finally:
                        self._wait(stream)
            first += count

    def _copy_span(self, dst, source, first, end, row_bytes, stream) -> None:
        while first < end:
            expert, column = divmod(first, row_bytes)
            width = min(row_bytes - column, end - first)
            rows = 1
            if column == 0 and width == row_bytes:
                rows = (end - first) // row_bytes
            start = time.perf_counter()
            self.runtime.copy_2d(
                dst.data_ptr() + expert * dst.stride(0) + column,
                dst.stride(0),
                source,
                width,
                rows,
                stream.cuda_stream,
            )
            self.stats.submit_seconds += time.perf_counter() - start
            copied = width * rows
            if self._register_failed:
                self.stats.staged_bytes += copied
            else:
                self.stats.registered_bytes += copied
            self.stats.copies += 1
            source += copied
            first += copied

    def _staging_pool(self, capacity: int, stream) -> None:
        if self._buffers and capacity <= self._buffers[0].numel():
            return
        self._wait(stream)
        available = _memory_guard()
        self.stats.min_available_bytes = min(self.stats.min_available_bytes, available)
        if available - 2 * capacity < 4 * 1024**3:
            raise RuntimeError("Pinned staging would leave less than 4 GiB")
        self._buffers.clear()
        self._buffers = [
            torch.empty(capacity, dtype=torch.uint8, pin_memory=True) for _ in range(2)
        ]

    def _copy_staged(self, fd, offset, dst, total, row_bytes, stream) -> None:
        self._staging_pool(min(total, self.window_bytes), stream)
        pending = [None, None]
        for index, first in enumerate(range(0, total, self.window_bytes)):
            slot = index % 2
            if pending[slot] is not None:
                self._wait(pending[slot])
            count = min(self.window_bytes, total - first)
            buffer = self._buffers[slot]
            with file_window(fd, offset + first, count) as array:
                delta = (offset + first) % mmap.PAGESIZE
                start = time.perf_counter()
                np.copyto(buffer.numpy()[:count], array[delta : delta + count])
                self.stats.staging_seconds += time.perf_counter() - start
            self._copy_span(
                dst, buffer.data_ptr(), first, first + count, row_bytes, stream
            )
            event = torch.cuda.Event()
            event.record(stream)
            pending[slot] = event
