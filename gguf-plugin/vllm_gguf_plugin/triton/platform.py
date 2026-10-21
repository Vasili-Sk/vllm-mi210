# SPDX-License-Identifier: Apache-2.0
"""Device eligibility helpers for architecture-specific Triton routes."""

from __future__ import annotations

from functools import cache

import torch


@cache
def _device_arch(device_index: int) -> str:
    if torch.version.hip is None or not torch.cuda.is_available():
        return ""
    properties = torch.cuda.get_device_properties(device_index)
    return str(getattr(properties, "gcnArchName", "")).split(":", 1)[0]


def is_gfx90a_tensor(tensor: torch.Tensor) -> bool:
    """Return whether a tensor resides on an AMD gfx90a device."""
    if not tensor.is_cuda:
        return False
    index = tensor.device.index
    if index is None:
        index = torch.cuda.current_device()
    return _device_arch(int(index)) == "gfx90a"
