# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Native gfx90a IQ4_NL consumers for exact logical-M=1 operations."""

import torch

from .settings import boolean_setting
from .triton.platform import is_gfx90a_tensor

_AVAILABLE = False
try:
    from . import _C_iq4nl  # noqa: F401
except ImportError:
    import logging

    logging.getLogger(__name__).warning(
        "IQ4_NL M1 BF16 implementation unavailable; using reference dispatch"
    )
else:
    _AVAILABLE = True

    @torch.library.register_fake("_C_gguf_iq4nl::w2")
    def _w2_fake(x: torch.Tensor, w: torch.Tensor, ids: torch.Tensor):
        return torch.empty((10, 2560), dtype=torch.bfloat16, device=x.device)

    @torch.library.register_fake("_C_gguf_iq4nl::dense")
    def _dense_fake(x: torch.Tensor, w: torch.Tensor):
        return torch.empty((1, 2560), dtype=torch.bfloat16, device=x.device)


def prepare(w: torch.Tensor, quant_type: int) -> None:
    """Resolve the packaged module during weight finalization, never in capture."""
    from . import ops

    if (
        _AVAILABLE
        and ops._CUDA_ENABLED
        and quant_type == 20
        and tuple(w.shape) in {(512, 2560, 360), (2560, 360)}
        and is_gfx90a_tensor(w)
    ):
        torch.ops._C_gguf_iq4nl.prepare(w.device.index)


def eligible(x, w, ids, quant_type, logical_tokens, logical_top_k) -> bool:
    if not (
        _AVAILABLE and quant_type == 20 and logical_tokens == 1 and logical_top_k == 10
    ):
        return False
    if not is_gfx90a_tensor(x) or w.device != x.device or ids.device != x.device:
        return False
    for tensor, dtype, shape, strides, alignment in (
        (w, torch.uint8, (512, 2560, 360), (921600, 360, 1), 16),
        (x, torch.bfloat16, (10, 640), (640, 1), 16),
        (ids, torch.int32, (1, 10), (10, 1), 4),
    ):
        if (
            tensor.dtype != dtype
            or tuple(tensor.shape) != shape
            or tuple(tensor.stride()) != strides
            or tensor.data_ptr() % alignment
        ):
            return False
    ranges = [
        (t.data_ptr(), t.data_ptr() + t.numel() * t.element_size()) for t in (x, w, ids)
    ]
    return all(
        a1 <= b0 or b1 <= a0
        for i, (a0, a1) in enumerate(ranges)
        for b0, b1 in ranges[i + 1 :]
    )


def dense_eligible(w, x, quant_type, row) -> bool:
    if not (_AVAILABLE and quant_type == 20 and row == 2560):
        return False
    if not is_gfx90a_tensor(x) or w.device != x.device:
        return False
    for tensor, dtype, shape, strides, alignment in (
        (w, torch.uint8, (2560, 360), (360, 1), 16),
        (x, torch.bfloat16, (1, 640), (640, 1), 16),
    ):
        if (
            tensor.dtype != dtype
            or tuple(tensor.shape) != shape
            or tuple(tensor.stride()) != strides
            or tensor.data_ptr() % alignment
        ):
            return False
    w_range = (w.data_ptr(), w.data_ptr() + w.numel() * w.element_size())
    x_range = (x.data_ptr(), x.data_ptr() + x.numel() * x.element_size())
    return w_range[1] <= x_range[0] or x_range[1] <= w_range[0]


def dense(w, x):
    return torch.ops._C_gguf_iq4nl.dense(x, w)


def routed_w2(x, w, ids, quant_type, logical_tokens, logical_top_k):
    """Called only at the canonical GGUF routed-W2 boundary (not generic GEMV)."""
    from . import ops

    if ops._CUDA_ENABLED and eligible(
        x, w, ids, quant_type, logical_tokens, logical_top_k
    ):
        if boolean_setting(
            "VLLM_GGUF_MOE_CLAMP_IDS", False, legacy_name="VLLM_GSQ_MOE_CLAMP_IDS"
        ):
            ids = ids.clamp_min(0)
        return torch.ops._C_gguf_iq4nl.w2(x, w, ids)
    return ops.ggml_moe_a8_vec(
        x, w, ids, 1, quant_type, w.shape[1], logical_tokens * logical_top_k
    )
