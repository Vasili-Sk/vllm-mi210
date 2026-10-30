# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Validated options for GGUF loading. Keep policy separate from transfer code."""

from __future__ import annotations

from collections.abc import Mapping
from dataclasses import dataclass
from typing import Any, Literal


@dataclass(frozen=True)
class GGUFLoadOptions:
    mm_proj: str | None = None
    mmap_gpu: bool | Literal["auto"] = "auto"
    window_mb: int = 16
    transfer_mode: Literal["auto", "registered", "staging"] = "auto"

    @property
    def window_bytes(self) -> int:
        return self.window_mb * 1024**2

    @classmethod
    def parse(cls, options: Mapping[str, Any] | None) -> GGUFLoadOptions:
        options = options or {}
        allowed = {"mm_proj", "mmap_gpu", "mmap_gpu_window_mb", "mmap_gpu_mode"}
        if unknown := set(options) - allowed:
            raise ValueError(
                f"Unsupported GGUF model loader extra config options: {sorted(unknown)}"
            )
        enabled = options.get("mmap_gpu", "auto")
        if type(enabled) is not bool and enabled != "auto":
            raise ValueError("mmap_gpu must be a Boolean or 'auto'")
        window = options.get("mmap_gpu_window_mb", 16)
        if type(window) is not int or not 1 <= window <= 2048:
            raise ValueError("mmap_gpu_window_mb must be an integer from 1 to 2048")
        mode = options.get("mmap_gpu_mode", "auto")
        if mode not in ("auto", "registered", "staging"):
            raise ValueError("mmap_gpu_mode must be auto, registered, or staging")
        return cls(options.get("mm_proj"), enabled, window, mode)
