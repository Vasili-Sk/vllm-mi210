# SPDX-License-Identifier: Apache-2.0
"""Guarded native Q6_K BF16-MFMA dense prefill consumer for gfx90a."""

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ..utils import GGML_TYPE_Q6_K, _validate_args, load_f16_from_u8, load_x_chunk

SHAPE_GEOMETRY = {
    (2560, 6144): (256, 64, 8, 1),
    (512, 2560): (128, 64, 8, 1),
    (640, 2560): (128, 64, 8, 1),
    (6144, 2560): (256, 128, 8, 1),
    (10240, 2560): (256, 128, 8, 1),
    (12288, 2560): (256, 128, 8, 1),
}


@triton.jit
def q6_k_prefill_mfma_kernel(
    x_ptr,
    w_u8_ptr,
    y_ptr,
    m,
    n,
    num_k_blocks,
    stride_xm,
    stride_xk,
    stride_wn,
    stride_ym,
    stride_yn,
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    """Decode canonical 210-byte Q6_K blocks and feed BF16 tl.dot."""
    tl.static_assert(BLOCK_M >= 16)
    tl.static_assert(BLOCK_N >= 16)
    pid_m = tl.program_id(0)
    pid_n = tl.program_id(1)
    offs_m = pid_m * BLOCK_M + tl.arange(0, BLOCK_M)
    offs_n = pid_n * BLOCK_N + tl.arange(0, BLOCK_N)
    offs_l = tl.arange(0, 16)
    m_mask = offs_m < m
    n_mask = offs_n < n
    acc = tl.zeros((BLOCK_M, BLOCK_N), tl.float32)
    w_rows = w_u8_ptr + offs_n * stride_wn

    for kb in range(0, num_k_blocks):
        block = w_rows + kb * 210
        d = load_f16_from_u8(block + 208, n_mask).to(tl.bfloat16)
        for chunk in range(16):
            half_block: tl.constexpr = chunk // 8
            rem: tl.constexpr = chunk % 8
            group: tl.constexpr = rem // 2
            half: tl.constexpr = rem % 2
            il = 16 * half + offs_l
            scale_u8 = tl.load(
                block + 192 + 8 * half_block + 2 * group + half,
                mask=n_mask,
                other=0,
            )
            scale_i8 = tl.cast(scale_u8, tl.int8, bitcast=True)
            scale = (scale_i8.to(tl.bfloat16) * d).to(tl.bfloat16)
            qh = tl.load(
                block[:, None] + 128 + 32 * half_block + il[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            ql_index = 64 * half_block + (32 if group % 2 else 0) + il
            ql = tl.load(
                block[:, None] + ql_index[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            low = (ql & 15) if group < 2 else (ql >> 4)
            code = low | (((qh >> (2 * group)) & 3) << 4)
            q_tile = (
                (code.to(tl.bfloat16) - 32.0) * scale[:, None]
            ).to(tl.bfloat16)
            x_tile = load_x_chunk(
                x_ptr,
                stride_xm,
                stride_xk,
                offs_m,
                m,
                kb * 256 + 128 * half_block + 32 * group + 16 * half,
                CHUNK=16,
            ).to(tl.bfloat16)
            acc = tl.dot(x_tile, tl.trans(q_tile), acc=acc)

    out = y_ptr + offs_m[:, None] * stride_ym + offs_n[None, :] * stride_yn
    tl.store(out, acc, mask=m_mask[:, None] & n_mask[None, :])


def run_q6_k_prefill(
    W: torch.Tensor,
    X: torch.Tensor,
    row: int,
    *,
    block_m: int | None = None,
    block_n: int | None = None,
    num_warps: int | None = None,
    num_stages: int | None = None,
) -> torch.Tensor:
    """Run one strict native Q6_K prefill specialization."""
    W, X2, x_shape, num_k_blocks = _validate_args(W, X, row, GGML_TYPE_Q6_K)
    if X2.dtype is not torch.bfloat16:
        raise TypeError(f"Q6_K prefill requires BF16 activation, got {X2.dtype}")
    shape = (row, X2.shape[1])
    if shape not in SHAPE_GEOMETRY:
        raise ValueError(f"unsupported Q6_K prefill shape N={row} K={X2.shape[1]}")
    if X2.shape[0] <= 64:
        raise ValueError(f"Q6_K prefill requires M>64, got {X2.shape[0]}")
    selected = SHAPE_GEOMETRY[shape]
    block_m = selected[0] if block_m is None else block_m
    block_n = selected[1] if block_n is None else block_n
    num_warps = selected[2] if num_warps is None else num_warps
    num_stages = selected[3] if num_stages is None else num_stages
    if block_m not in (64, 128, 256) or block_n not in (32, 64, 128):
        raise ValueError("unsupported Q6_K tile")
    if num_warps not in (4, 8) or num_stages not in (1, 2):
        raise ValueError("unsupported Q6_K launch geometry")
    y = torch.empty((X2.shape[0], row), device=X2.device, dtype=torch.bfloat16)
    grid = (triton.cdiv(X2.shape[0], block_m), triton.cdiv(row, block_n))
    q6_k_prefill_mfma_kernel[grid](
        X2,
        W,
        y,
        X2.shape[0],
        row,
        num_k_blocks,
        X2.stride(0),
        X2.stride(1),
        W.stride(0),
        y.stride(0),
        y.stride(1),
        BLOCK_M=block_m,
        BLOCK_N=block_n,
        BLOCK_K_BLOCKS=1,
        num_warps=num_warps,
        num_stages=num_stages,
    )
    if len(x_shape) == 2:
        return y
    return y.view(*x_shape[:-1], row)
