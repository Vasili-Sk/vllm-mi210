# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ...settings import (
    boolean_setting,
    iq2_s_prefill_mfma,
    iq3_s_prefill_mfma,
    iq3_xxs_prefill_mfma,
    iq4_nl_w2_prefill_f1,
    iq4_nl_w2_prefill_mfma,
    iq4_xs_prefill_mfma,
    prefill_w2_block_m,
    q2_0_w2_packed,
)
from ..gemm.utils import (
    BLOCK_BYTES_BY_TYPE,
    BLOCK_QK_BY_TYPE,
    GGML_TYPE_IQ1_M,
    GGML_TYPE_IQ1_S,
    GGML_TYPE_IQ2_S,
    GGML_TYPE_IQ2_XS,
    GGML_TYPE_IQ2_XXS,
    GGML_TYPE_IQ3_S,
    GGML_TYPE_IQ3_XXS,
    GGML_TYPE_IQ4_NL,
    GGML_TYPE_IQ4_XS,
    GGML_TYPE_Q2_0,
    GGML_TYPE_Q2_K,
    GGML_TYPE_Q3_K,
    GGML_TYPE_Q4_0,
    GGML_TYPE_Q4_1,
    GGML_TYPE_Q4_K,
    GGML_TYPE_Q5_0,
    GGML_TYPE_Q5_1,
    GGML_TYPE_Q5_K,
    GGML_TYPE_Q6_K,
    GGML_TYPE_Q8_0,
    GGML_TYPE_Q8_1,
    TRITON_NUM_STAGES,
    TRITON_NUM_WARPS,
    TRITON_SUPPORTED_ACTIVATION_DTYPES,
)
from ..platform import is_gfx90a_tensor

TRITON_FUSED_MOE_SUPPORTED_TYPES = frozenset(
    {
        GGML_TYPE_Q2_0,
        GGML_TYPE_Q4_0,
        GGML_TYPE_Q4_1,
        GGML_TYPE_Q5_0,
        GGML_TYPE_Q5_1,
        GGML_TYPE_Q8_0,
        GGML_TYPE_Q8_1,
        GGML_TYPE_Q2_K,
        GGML_TYPE_Q3_K,
        GGML_TYPE_Q4_K,
        GGML_TYPE_Q5_K,
        GGML_TYPE_Q6_K,
        GGML_TYPE_IQ1_M,
        GGML_TYPE_IQ1_S,
        GGML_TYPE_IQ2_S,
        GGML_TYPE_IQ2_XXS,
        GGML_TYPE_IQ2_XS,
        GGML_TYPE_IQ3_S,
        GGML_TYPE_IQ3_XXS,
        GGML_TYPE_IQ4_NL,
        GGML_TYPE_IQ4_XS,
    }
)

TRITON_FUSED_MOE_BLOCK_M = 4
TRITON_FUSED_MOE_BLOCK_N = 128
TRITON_FUSED_MOE_BLOCK_K_BLOCKS = 4

# Per-type BLOCK_M overrides for Triton MoE kernels.
TRITON_MOE_BLOCK_M_BY_TYPE: dict[int, int] = {
    GGML_TYPE_Q4_0: 8,
}


# Q2_0 MoE slabs exist in two mutually exclusive byte layouts:
#   "interleaved" - the GGUF on-disk form, 18 bytes per 64 values
#                   ([scales:2][qs:16]), read by the shipped kernels and by the
#                   native MoE vector kernel.
#   "planes"      - the aligned packed form written by the eligible Q2_0 repack:
#                   a 16-byte quant plane plus a scale plane, in the same byte
#                   count, with the tensor re-pointed at it.
# A kernel must never read a slab in a layout it does not own. The repack keeps
# shape and strides, so a shape check cannot tell the two apart; the layout is
# recorded on the tensor object and every consumer asserts it.
Q2_LAYOUT_ATTR = "_gguf_q2_byte_layout"
Q2_LAYOUT_INTERLEAVED = "interleaved"
Q2_LAYOUT_PLANES = "planes"


def moe_output_buffer(
    shape: tuple[int, ...], dtype: torch.dtype, device: torch.device
) -> torch.Tensor:
    """Allocate a fused-MoE output buffer.

    The MoE kernels store every valid (route, row) element, so the buffer needs
    no zero fill. A zero fill is one extra kernel launch per call. Keep the old
    behavior behind VLLM_GSQ_NO_REDUNDANT_ZEROS=0 for a matched A/B.
    """
    if not boolean_setting(
        "VLLM_GGUF_NO_REDUNDANT_ZEROS",
        True,
        legacy_name="VLLM_GSQ_NO_REDUNDANT_ZEROS",
    ):
        return torch.zeros(shape, dtype=dtype, device=device)
    return torch.empty(shape, dtype=dtype, device=device)


def q2_0_weight_layout(weight: torch.Tensor) -> str:
    """Byte layout a Q2_0 MoE slab is currently stored in."""
    return getattr(weight, Q2_LAYOUT_ATTR, Q2_LAYOUT_INTERLEAVED)


def require_q2_0_layout(weight: torch.Tensor, layout: str, consumer: str) -> None:
    """Fail loudly when a Q2_0 slab is not in the layout a consumer reads."""
    found = q2_0_weight_layout(weight)
    if found != layout:
        raise RuntimeError(
            f"{consumer} reads Q2_0 MoE weights in the '{layout}' byte layout, "
            f"but this slab is stored in the '{found}' layout. Enable every "
            "Q2_0 consumer of one layout together, or disable the repack "
            "(VLLM_GGUF_MOE_Q2_PACK) for this run."
        )


def _canonical_prefill_mfma_enabled(
    enabled: bool,
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
    *,
    input_width: int,
    output_rows: int,
    packed_width: int,
    required_top_k: int,
) -> bool:
    if not enabled or None in (row, top_k, tokens) or X is None or W is None:
        return False
    if int(tokens) <= 64 or int(top_k) != required_top_k:
        return False
    if not is_gfx90a_tensor(X) or W.device != X.device:
        return False
    if X.dtype is not torch.bfloat16 or X.dim() != 2:
        return False
    if W.dtype is not torch.uint8 or W.dim() != 3:
        return False
    if not X.is_contiguous() or not W.is_contiguous():
        return False
    if X.data_ptr() % 16 != 0 or W.data_ptr() % 16 != 0:
        return False
    return (
        tuple(X.shape) == (int(tokens), input_width)
        and int(row) == output_rows
        and tuple(W.shape) == (512, output_rows, packed_width)
    )


def iq2_s_prefill_mfma_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    return _canonical_prefill_mfma_enabled(
        iq2_s_prefill_mfma(),
        X,
        W,
        row,
        top_k,
        tokens,
        input_width=2560,
        output_rows=1280,
        packed_width=820,
        required_top_k=10,
    )


def iq3_xxs_prefill_mfma_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    return _canonical_prefill_mfma_enabled(
        iq3_xxs_prefill_mfma(),
        X,
        W,
        row,
        top_k,
        tokens,
        input_width=2560,
        output_rows=1280,
        packed_width=980,
        required_top_k=10,
    )


def iq3_s_prefill_mfma_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    return _canonical_prefill_mfma_enabled(
        iq3_s_prefill_mfma(),
        X,
        W,
        row,
        top_k,
        tokens,
        input_width=2560,
        output_rows=1280,
        packed_width=1100,
        required_top_k=10,
    )


def iq4_xs_prefill_mfma_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    return _canonical_prefill_mfma_enabled(
        iq4_xs_prefill_mfma(),
        X,
        W,
        row,
        top_k,
        tokens,
        input_width=2560,
        output_rows=1280,
        packed_width=1360,
        required_top_k=10,
    )


def iq4_nl_w2_prefill_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    return _canonical_prefill_mfma_enabled(
        iq4_nl_w2_prefill_mfma(),
        X,
        W,
        row,
        top_k,
        tokens,
        input_width=640,
        output_rows=2560,
        packed_width=360,
        required_top_k=1,
    )


def q2_0_w2_packed_contract(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    """Check the exact gfx90a Q2_0 W2 model and storage contract."""
    if None in (row, top_k, tokens) or X is None or W is None:
        return False
    if int(top_k) != 1:
        return False
    if not is_gfx90a_tensor(X) or W.device != X.device:
        return False
    if X.dtype is not torch.bfloat16 or X.dim() != 2:
        return False
    if W.dtype is not torch.uint8 or W.dim() != 3:
        return False
    if not X.is_contiguous() or not W.is_contiguous():
        return False
    if X.data_ptr() % 16 != 0 or W.data_ptr() % 16 != 0:
        return False
    return (
        tuple(X.shape) == (int(tokens), 640)
        and int(row) == 2560
        and tuple(W.shape) == (512, 2560, 180)
    )


def q2_0_w2_packed_prefill_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    """Select plane repack only for the intended prefill operation."""
    return (
        q2_0_w2_packed()
        and tokens is not None
        and int(tokens) > 64
        and q2_0_w2_packed_contract(X, W, row, top_k, tokens)
    )


# x16 plane consumer: the tuned prefill tile carried over from the Q495 plane
# measurement (3,369.7 us against 7,079.4 us for the native interleaved grouped
# kernel on the real 20,480-routed-row geometry, 2.10x, bit-exact). I500
# re-measures this tile for the x16 addressing before any default claim.
IQ4NL_PLANES_PREFILL_BLOCK_M = 64


def iq4nl_planes_w2_prefill_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    """True when W is a routed IQ4_NL slab stored in the x16 planes and the
    call is a prefill-shaped W2 grouped MoE."""
    if None in (X, W, row, top_k, tokens) or int(top_k) != 1:
        return False
    if int(row) != 2560 or int(tokens) <= 64:
        return False
    if W.dim() != 3 or int(W.shape[0]) != 512:
        return False
    from ...iq4nl import IQ4NL_LAYOUT_PLANES, iq4nl_layout

    return iq4nl_layout(W) == IQ4NL_LAYOUT_PLANES


# I501 arm tile: the Q520 round-2 winner F1 (BLOCK_M=64, BLOCK_N=256,
# BLOCK_K_BLOCKS=1, 4 warps, 1 stage), verified by VQ524. The aligner and the
# consumer must agree on BLOCK_M, so this is read through
# get_triton_moe_block_m, never hardcoded at a call site.
IQ4NL_PLANES_PREFILL_F1_BLOCK_M = 64


def iq4nl_planes_w2_prefill_f1_enabled(
    X: torch.Tensor | None,
    W: torch.Tensor | None,
    row: int | None,
    top_k: int | None,
    tokens: int | None,
) -> bool:
    """True when the served W2 prefill contract holds and the F1 arm is enabled.

    The gate is the x16 plane prefill gate plus the exact served W2 geometry: one
    route per token, 2,560 output rows, 640 input columns, and the routed
    512-expert plane slab at its native packed width. Anything else keeps the
    integrated P0b plane reader.
    """
    if not iq4_nl_w2_prefill_f1():
        return False
    if not iq4nl_planes_w2_prefill_enabled(X, W, row, top_k, tokens):
        return False
    if X.dtype != torch.bfloat16 or W.dtype != torch.uint8:
        # VQ548 finding N2: the F1 arm was verified only on bf16 activations and
        # u8 plane bytes. The scale path casts to the activation dtype, so any
        # other dtype is unverified arithmetic; keep it on the P0b reader.
        return False
    if int(X.shape[1]) != 640:
        return False
    if int(X.shape[0]) != int(tokens):
        return False
    if tuple(W.shape) != (512, 2560, 360):
        return False
    if not X.is_contiguous() or not W.is_contiguous():
        return False
    if X.data_ptr() % 16 != 0 or W.data_ptr() % 16 != 0:
        return False
    return is_gfx90a_tensor(X)


def get_triton_moe_block_m(
    quant_type: int,
    tokens: int | None = None,
    *,
    X: torch.Tensor | None = None,
    W: torch.Tensor | None = None,
    row: int | None = None,
    top_k: int | None = None,
) -> int:
    quant_type = int(quant_type)
    if quant_type == GGML_TYPE_IQ4_NL and iq4nl_planes_w2_prefill_enabled(
        X, W, row, top_k, tokens
    ):
        # The x16 plane consumer's tuned prefill tile. The aligner and the
        # consumer must agree, so this is the single source of truth for both.
        # I501: the F1 arm tile is the same BLOCK_M, so one value serves both
        # plane readers; a F1 geometry change must be made here, not at a call
        # site.
        return IQ4NL_PLANES_PREFILL_BLOCK_M
    if quant_type == GGML_TYPE_Q2_0 and q2_0_w2_packed_prefill_enabled(
        X, W, row, top_k, tokens
    ):
        return prefill_w2_block_m()
    eligibility = {
        GGML_TYPE_IQ2_S: (iq2_s_prefill_mfma_enabled, 16),
        GGML_TYPE_IQ3_XXS: (iq3_xxs_prefill_mfma_enabled, 64),
        GGML_TYPE_IQ3_S: (iq3_s_prefill_mfma_enabled, 16),
        GGML_TYPE_IQ4_XS: (iq4_xs_prefill_mfma_enabled, 16),
        GGML_TYPE_IQ4_NL: (iq4_nl_w2_prefill_enabled, 16),
    }.get(quant_type)
    if eligibility is not None and eligibility[0](X, W, row, top_k, tokens):
        return eligibility[1]
    return TRITON_MOE_BLOCK_M_BY_TYPE.get(quant_type, TRITON_FUSED_MOE_BLOCK_M)


@triton.jit
def load_moe_token_info(
    sorted_token_ids_ptr,
    pid_m,
    top_k,
    num_valid_tokens,
    num_sorted,
    BLOCK_M: tl.constexpr,
):
    offs_block = pid_m * BLOCK_M + tl.arange(0, BLOCK_M)
    offs_output = tl.load(
        sorted_token_ids_ptr + offs_block,
        mask=offs_block < num_sorted,
        other=-1,
    ).to(tl.int64)
    token_mask = (offs_output >= 0) & (offs_output < num_valid_tokens)
    offs_token = tl.where(token_mask, offs_output // top_k, 0)
    return offs_output, offs_token, token_mask


@triton.jit
def load_moe_x_tile(
    x_ptr,
    num_k_blocks,
    stride_xm,
    stride_xk,
    offs_token,
    token_mask,
    kb_start,
    offs_kb,
    offs_nibble,
    BLOCK_M: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    cur_kb = kb_start + offs_kb
    kb_mask = cur_kb < num_k_blocks
    x_row_ptrs = x_ptr + offs_token[:, None, None] * stride_xm
    x_k_low = cur_kb[None, :, None] * 32 + offs_nibble[None, None, :]
    x_k_high = x_k_low + 16
    x_even = tl.load(
        x_row_ptrs + x_k_low * stride_xk,
        mask=token_mask[:, None, None] & kb_mask[None, :, None],
        other=0.0,
    )
    x_odd = tl.load(
        x_row_ptrs + x_k_high * stride_xk,
        mask=token_mask[:, None, None] & kb_mask[None, :, None],
        other=0.0,
    )
    return (
        tl.reshape(tl.join(x_even, x_odd), (BLOCK_M, BLOCK_K_BLOCKS * 32)),
        cur_kb,
        kb_mask,
    )


@triton.jit
def load_moe_x_chunk(
    x_ptr,
    stride_xm,
    stride_xk,
    offs_token,
    token_mask,
    k_start,
    CHUNK: tl.constexpr,
):
    offs_k = k_start + tl.arange(0, CHUNK)
    return tl.load(
        x_ptr + offs_token[:, None] * stride_xm + offs_k[None, :] * stride_xk,
        mask=token_mask[:, None],
        other=0.0,
    )


def _validate_args(
    W: torch.Tensor,
    X: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
    quant_type: int,
    block_m: int = TRITON_FUSED_MOE_BLOCK_M,
    strict_metadata: bool = False,
) -> tuple[
    torch.Tensor,
    torch.Tensor,
    torch.Tensor,
    torch.Tensor,
    torch.Tensor,
    int,
    int,
    int,
]:
    if quant_type not in TRITON_FUSED_MOE_SUPPORTED_TYPES:
        raise ValueError(f"Unsupported Triton fused MoE quant type: {quant_type}")
    if not all(
        t.is_cuda for t in (W, X, sorted_token_ids, expert_ids, num_tokens_post_padded)
    ):
        raise ValueError("Triton fused MoE kernels require CUDA tensors")
    if W.dtype is not torch.uint8:
        raise TypeError(f"Quantized expert weights must be torch.uint8, got {W.dtype}")
    if X.dtype not in TRITON_SUPPORTED_ACTIVATION_DTYPES:
        raise TypeError(
            "Triton fused MoE kernels support torch.float16, torch.bfloat16, and "
            f"torch.float32 activations, got {X.dtype}"
        )
    if X.dim() != 2:
        raise ValueError(f"X must be 2D, got {X.dim()}D")
    if W.dim() != 3:
        raise ValueError(f"W must be 3D [experts, rows, packed_cols], got {W.dim()}D")
    if row != W.shape[1]:
        raise ValueError(
            f"row must match W.shape[1], got row={row}, W.shape[1]={W.shape[1]}"
        )
    if top_k <= 0:
        raise ValueError(f"top_k must be positive, got {top_k}")
    if X.shape[0] != tokens:
        raise ValueError(f"X.shape[0] must equal tokens, got {X.shape[0]} vs {tokens}")
    if num_tokens_post_padded.numel() != 1:
        raise ValueError(
            "num_tokens_post_padded must be a scalar tensor, "
            f"got shape {tuple(num_tokens_post_padded.shape)}"
        )

    block_bytes = BLOCK_BYTES_BY_TYPE[quant_type]
    if W.shape[2] % block_bytes != 0:
        raise ValueError(
            f"Invalid expert row width {W.shape[2]} for quant type {quant_type}: "
            f"must be divisible by {block_bytes}"
        )
    num_k_blocks = W.shape[2] // block_bytes
    hidden_size = num_k_blocks * BLOCK_QK_BY_TYPE[quant_type]
    if X.shape[1] != hidden_size:
        raise ValueError(
            f"X hidden size {X.shape[1]} does not match "
            f"quantized expert width {hidden_size}"
        )

    # Use tensor shapes (CPU-known) instead of .item() to avoid GPU→CPU sync.
    # This is required for CUDA graph capture compatibility.
    max_num_blocks = expert_ids.numel()
    expected_token_ids_len = max_num_blocks * block_m
    actual_token_ids_len = sorted_token_ids.numel()
    if strict_metadata:
        expected_blocks = triton.cdiv(actual_token_ids_len, block_m)
        if max_num_blocks != expected_blocks:
            raise ValueError(
                "route metadata BLOCK_M mismatch before launch: "
                f"BLOCK_M={block_m}, sorted_token_ids.numel()="
                f"{actual_token_ids_len}, expert_ids.numel()={max_num_blocks}, "
                f"expected expert_ids.numel()={expected_blocks}"
            )
        if expected_token_ids_len - actual_token_ids_len >= block_m:
            raise ValueError("route metadata capacity exceeds one BLOCK_M tail")
    elif actual_token_ids_len > expected_token_ids_len:
        raise ValueError(
            "sorted_token_ids has more elements than expert_ids * block_m: "
            f"sorted_token_ids.numel()={actual_token_ids_len}, "
            f"expert_ids.numel()*block_m={expected_token_ids_len}"
        )
    return (
        W.contiguous(),
        X.contiguous(),
        sorted_token_ids.reshape(-1).contiguous(),
        expert_ids.reshape(-1).contiguous(),
        num_tokens_post_padded.contiguous(),
        num_k_blocks,
        tokens * top_k,
        actual_token_ids_len,
    )


def run_triton_fused_moe_kernel(
    kernel,
    W: torch.Tensor,
    X: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
    quant_type: int,
    extra_args: tuple = (),
    block_m: int | None = None,
    block_n: int = TRITON_FUSED_MOE_BLOCK_N,
    block_k_blocks: int = TRITON_FUSED_MOE_BLOCK_K_BLOCKS,
    num_warps: int = TRITON_NUM_WARPS,
    num_stages: int = TRITON_NUM_STAGES,
    strict_metadata: bool = False,
) -> torch.Tensor:
    if block_m is None:
        block_m = get_triton_moe_block_m(quant_type, tokens)
    (
        W,
        X,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        num_k_blocks,
        num_valid_tokens,
        num_sorted,
    ) = _validate_args(
        W,
        X,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        row,
        top_k,
        tokens,
        quant_type,
        block_m,
        strict_metadata,
    )

    out = moe_output_buffer((num_valid_tokens, row), X.dtype, X.device)

    # Device-side guard: every kernel skips blocks at or beyond
    # num_tokens_post_padded before loading sorted/expert metadata, so
    # uninitialized tails from a graph-private pool are never read.
    # The sorted-id load is additionally bounded by num_sorted.
    # Use expert_ids.shape[0] (CPU-known) for grid sizing instead of
    # num_tokens_post_padded.item() to avoid GPU→CPU sync during CUDA graph
    # capture. The kernel safely handles extra blocks via expert < 0 checks
    # and token_mask.
    grid = (
        expert_ids.shape[0],
        triton.cdiv(row, block_n),
    )
    kernel[grid](
        X,
        W,
        out,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        num_valid_tokens,
        top_k,
        row,
        num_k_blocks,
        X.stride(0),
        X.stride(1),
        W.stride(0),
        W.stride(1),
        W.stride(2),
        out.stride(0),
        out.stride(1),
        num_sorted,
        *extra_args,
        BLOCK_M=block_m,
        BLOCK_N=block_n,
        BLOCK_K_BLOCKS=block_k_blocks,
        num_warps=num_warps,
        num_stages=num_stages,
    )
    return out
