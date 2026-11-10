# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Guarded Q8_0 shared-expert down projection with the shared gate fused in.

The promoted, verified code object replaces the served two-launch composition
for the shared expert of a MoE layer at the exact M=1 decode shape:

    Q8_0 shared down projection (K=640, N=2560)  +  shared_scale_native

The gate scalar is the FP32 shared-gate score that the native router/shared
gate producer already writes to element 512 of its (1,513) score buffer.  The
promoted body indexes that buffer at ``GATEIDX = 512`` from the buffer base.
This module hands the ``(1, 1)`` view of element 512 to the host shim, and the
shim reconstructs the buffer base from that view's own ``data_ptr()``
(``csrc/q80gf_host.cpp``, ``base = gate.data_ptr() - gate_offset * 4``).  The
address the fused body reads is therefore the same address the unfused
``shared_scale_native`` kernel reads as ``gate[0]``.  The index is not shifted.

Every guard fails closed: any input that is not the exact verified contract
returns ``None`` and the caller keeps the current two-launch path.  Each
rejection is counted per reason (``rejections()``); the first occurrence of
every reason is logged at ``warning`` and every ``_REJECTION_LOG_EVERY``-th
occurrence at ``debug``, so a contract mismatch is visible in the served log
and a silent fallback is not possible.
"""

from __future__ import annotations

import logging

import torch

from .settings import q80_gate_fusion
from .triton.platform import is_gfx90a_tensor

logger = logging.getLogger(__name__)

Q8_0 = 8
GATE_INDEX = 512
SCORE_COLUMNS = 513

# Log the first rejection of every reason, then one line per this many.
_REJECTION_LOG_EVERY = 10_000

_REJECTIONS: dict[str, int] = {}
_ARMED_LOGGED = False

_AVAILABLE = False
try:
    from . import _C_q80gf  # noqa: F401
except ImportError:
    logger.warning(
        "Q8_0 gate-fused shared-expert implementation unavailable; "
        "using the unfused shared-expert path"
    )
else:
    _AVAILABLE = True

    @torch.library.register_fake("_C_gguf_q80gf::down_proj_gate")
    def _down_proj_gate_fake(
        x: torch.Tensor,
        w: torch.Tensor,
        gate: torch.Tensor,
        gate_offset: int,
    ):
        return torch.empty((1, 2560), dtype=torch.bfloat16, device=x.device)


def _cuda_enabled() -> bool:
    """Honour the plugin-wide native-kernel kill switch (``ops.py``)."""
    from . import ops

    return bool(ops._CUDA_ENABLED)


def enabled() -> bool:
    """One-time read of the kill switch; a missing implementation stays off."""
    return _AVAILABLE and _cuda_enabled() and q80_gate_fusion()


def note_rejection(reason: str) -> None:
    """Count one guard rejection and make it visible in the log."""
    count = _REJECTIONS.get(reason, 0) + 1
    _REJECTIONS[reason] = count
    if count == 1:
        logger.warning(
            "Q8_0 shared-expert gate fusion not used (%s); "
            "using the unfused shared-expert path",
            reason,
        )
    elif count % _REJECTION_LOG_EVERY == 0:
        logger.debug(
            "Q8_0 shared-expert gate fusion rejections (%s): %d", reason, count
        )


def rejections() -> dict[str, int]:
    """Return the per-reason guard rejection counts."""
    return dict(_REJECTIONS)


def prepare(w: torch.Tensor, quant_type: int) -> None:
    """Resolve the packaged module at weight finalization, never in capture."""
    if (
        _AVAILABLE
        and _cuda_enabled()
        and quant_type == Q8_0
        and tuple(w.shape) == (2560, 680)
        and is_gfx90a_tensor(w)
    ):
        torch.ops._C_gguf_q80gf.prepare(w.device.index)


def _contract(
    weight: torch.Tensor, activation: torch.Tensor, gate: torch.Tensor
) -> tuple[int | None, str | None]:
    """Return ``(GATE_INDEX, None)`` for the verified contract.

    Return ``(None, reason)`` naming the first unverified condition otherwise.
    """
    if not _AVAILABLE:
        return None, "implementation unavailable"
    if not _cuda_enabled():
        return None, "native kernels disabled by VLLM_GGUF_USE_CUDA"
    if not is_gfx90a_tensor(activation):
        return None, "activation is not on a gfx90a device"
    if weight.device != activation.device or gate.device != activation.device:
        return None, "weight, activation and gate span devices"
    for tensor, dtype, shape, strides, alignment, label in (
        (weight, torch.uint8, (2560, 680), (680, 1), 16, "weight"),
        (activation, torch.bfloat16, (1, 640), (640, 1), 16, "activation"),
        (gate, torch.float32, (1, 1), (SCORE_COLUMNS, 1), 4, "gate"),
    ):
        if (
            tensor.dtype != dtype
            or tuple(tensor.shape) != shape
            or tuple(tensor.stride()) != strides
            or tensor.data_ptr() % alignment
        ):
            return (
                None,
                f"{label} contract "
                f"{tuple(tensor.shape)}/{tensor.dtype}/"
                f"{tuple(tensor.stride())}/align{tensor.data_ptr() % 16}",
            )
    # The gate must be the (1,1) view of element 512 of the (1,513) score row.
    if gate.storage_offset() != GATE_INDEX:
        return None, f"gate storage_offset {gate.storage_offset()} != {GATE_INDEX}"
    if gate.untyped_storage().nbytes() < (GATE_INDEX + 1) * 4:
        return None, "gate storage does not cover element 512"
    weight_range = (weight.data_ptr(), weight.data_ptr() + weight.numel())
    activation_range = (
        activation.data_ptr(),
        activation.data_ptr() + activation.numel() * activation.element_size(),
    )
    if not (
        weight_range[1] <= activation_range[0] or activation_range[1] <= weight_range[0]
    ):
        return None, "weight and activation ranges overlap"
    return GATE_INDEX, None


def gate_contract(weight: torch.Tensor, activation: torch.Tensor, gate: torch.Tensor):
    """Return the launch contract, or None when any part of it is unverified."""
    contract, _ = _contract(weight, activation, gate)
    return contract


def _launch(
    activation: torch.Tensor,
    weight: torch.Tensor,
    gate: torch.Tensor,
    contract: int,
) -> torch.Tensor:
    """Single call site of the packaged fused op."""
    return torch.ops._C_gguf_q80gf.down_proj_gate(activation, weight, gate, contract)


def down_proj_gate(
    weight: torch.Tensor, activation: torch.Tensor, gate: torch.Tensor
) -> torch.Tensor | None:
    """Fused shared-expert down projection, or None to keep the current path."""
    contract, reason = _contract(weight, activation, gate)
    if contract is None:
        note_rejection(reason)
        return None
    global _ARMED_LOGGED
    if not _ARMED_LOGGED:
        _ARMED_LOGGED = True
        logger.warning(
            "Q8_0 shared-expert gate fusion armed: K=%d N=%d row_bytes=%d "
            "gate_shape=%s gate_stride=%s gate_dtype=%s act_dtype=%s "
            "act_contig=%s",
            activation.shape[-1],
            weight.shape[0],
            weight.shape[1],
            tuple(gate.shape),
            tuple(gate.stride()),
            gate.dtype,
            activation.dtype,
            activation.is_contiguous(),
        )
    return _launch(activation, weight, gate, contract)


__all__ = [
    "GATE_INDEX",
    "Q8_0",
    "SCORE_COLUMNS",
    "down_proj_gate",
    "enabled",
    "gate_contract",
    "note_rejection",
    "prepare",
    "rejections",
]
