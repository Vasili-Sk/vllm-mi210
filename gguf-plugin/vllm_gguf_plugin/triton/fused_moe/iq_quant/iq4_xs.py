# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ...gemm.iq_quant.iq_tables import get_iq_table_tensors
from ...gemm.utils import (
    GGML_TYPE_IQ4_XS,
    load_f16_from_u8,
    load_u16_from_u8,
)
from ..utils import (
    get_triton_moe_block_m,
    iq4_xs_prefill_mfma_enabled,
    load_moe_token_info,
    load_moe_x_chunk,
    run_triton_fused_moe_kernel,
)


@triton.jit
def iq4_xs_moe_kernel(
    x_ptr,
    w_u8_ptr,
    y_ptr,
    sorted_token_ids_ptr,
    expert_ids_ptr,
    num_tokens_post_padded_ptr,
    num_valid_tokens,
    top_k,
    n,
    num_k_blocks,
    stride_xm,
    stride_xk,
    stride_we,
    stride_wn,
    stride_wk,
    stride_ym,
    stride_yn,
    num_sorted,
    values_ptr,
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    pid_m = tl.program_id(axis=0)
    pid_n = tl.program_id(axis=1)
    if pid_m * BLOCK_M >= tl.load(num_tokens_post_padded_ptr):
        return
    offs_output, offs_token, token_mask = load_moe_token_info(
        sorted_token_ids_ptr, pid_m, top_k, num_valid_tokens, num_sorted,
        BLOCK_M=BLOCK_M
    )
    expert = tl.load(expert_ids_ptr + pid_m)
    if expert < 0:
        return

    offs_n = pid_n * BLOCK_N + tl.arange(0, BLOCK_N)
    offs_nibble = tl.arange(0, 16)
    n_mask = offs_n < n

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n * stride_wn

    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 136
        scales_h = load_u16_from_u8(block_ptrs + 2, n_mask)

        for ib in range(8):
            packed = tl.load(
                block_ptrs[:, None] + 8 + 16 * ib + offs_nibble[None, :],
                mask=n_mask[:, None],
                other=0,
            )
            x1 = load_moe_x_chunk(
                x_ptr,
                stride_xm,
                stride_xk,
                offs_token,
                token_mask,
                kb * 256 + 32 * ib,
                CHUNK=16,
            )
            x2 = load_moe_x_chunk(
                x_ptr,
                stride_xm,
                stride_xk,
                offs_token,
                token_mask,
                kb * 256 + 32 * ib + 16,
                CHUNK=16,
            )
            x_dtype = x1.dtype
            d = load_f16_from_u8(block_ptrs + 0, n_mask).to(x_dtype)
            scales_l = tl.load(block_ptrs + 4 + (ib // 2), mask=n_mask, other=0).to(
                tl.int32
            )
            scale = (
                (
                    ((scales_l >> (4 * (ib % 2))) & 0x0F)
                    | (((scales_h.to(tl.int32) >> (2 * ib)) & 0x03) << 4)
                ).to(tl.int16)
                - 32
            ).to(x_dtype)
            low = tl.load(values_ptr + (packed & 0x0F).to(tl.int32)).to(x_dtype)
            high = tl.load(values_ptr + ((packed >> 4) & 0x0F).to(tl.int32)).to(x_dtype)
            dscale = (d * scale).to(x_dtype)
            q1 = (low * dscale[:, None]).to(x_dtype)
            q2 = (high * dscale[:, None]).to(x_dtype)
            acc = tl.dot(x1, tl.trans(q1), acc=acc)
            acc = tl.dot(x2, tl.trans(q2), acc=acc)

    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    y_mask = token_mask[:, None] & n_mask[None, :]
    tl.store(y_ptrs, acc, mask=y_mask)


@triton.jit
def iq4_xs_prefill_mfma_kernel(
    x_ptr,
    w_u8_ptr,
    y_ptr,
    sorted_token_ids_ptr,
    expert_ids_ptr,
    num_tokens_post_padded_ptr,
    num_valid_tokens,
    top_k,
    n,
    num_k_blocks,
    stride_xm,
    stride_xk,
    stride_we,
    stride_wn,
    stride_wk,
    stride_ym,
    stride_yn,
    num_sorted,
    values_ptr,
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    """Decode canonical IQ4_XS groups to BF16 MFMA tiles."""
    tl.static_assert(BLOCK_M == 16)
    tl.static_assert(BLOCK_N == 32)
    pid_m = tl.program_id(axis=0)
    pid_n = tl.program_id(axis=1)
    if pid_m * BLOCK_M >= tl.load(num_tokens_post_padded_ptr):
        return
    offs_output, offs_token, token_mask = load_moe_token_info(
        sorted_token_ids_ptr,
        pid_m,
        top_k,
        num_valid_tokens,
        num_sorted,
        BLOCK_M=BLOCK_M,
    )
    expert = tl.load(expert_ids_ptr + pid_m)
    if expert < 0:
        return
    offs_n = pid_n * BLOCK_N + tl.arange(0, BLOCK_N)
    offs_16 = tl.arange(0, 16)
    n_mask = offs_n < n
    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n * stride_wn
    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 136
        d_f16 = load_f16_from_u8(block_ptrs, n_mask)
        scales_h = load_u16_from_u8(block_ptrs + 2, n_mask).to(tl.int32)
        for ib in range(8):
            packed = tl.load(
                block_ptrs[:, None] + 8 + 16 * ib + offs_16[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            scales_l = tl.load(
                block_ptrs + 4 + ib // 2, mask=n_mask, other=0
            ).to(tl.int32)
            raw_scale = ((scales_l >> (4 * (ib % 2))) & 15) | (
                ((scales_h >> (2 * ib)) & 3) << 4
            )
            dscale = (
                d_f16.to(tl.float32)
                * (raw_scale.to(tl.int16) - 32).to(tl.float32)
            ).to(tl.bfloat16)
            low = tl.load(values_ptr + (packed & 15)).to(tl.bfloat16)
            high = tl.load(values_ptr + ((packed >> 4) & 15)).to(tl.bfloat16)
            q_low = (low * dscale[:, None]).to(tl.bfloat16)
            q_high = (high * dscale[:, None]).to(tl.bfloat16)
            x_low = load_moe_x_chunk(
                x_ptr,
                stride_xm,
                stride_xk,
                offs_token,
                token_mask,
                kb * 256 + 32 * ib,
                CHUNK=16,
            ).to(tl.bfloat16)
            x_high = load_moe_x_chunk(
                x_ptr,
                stride_xm,
                stride_xk,
                offs_token,
                token_mask,
                kb * 256 + 32 * ib + 16,
                CHUNK=16,
            ).to(tl.bfloat16)
            acc = tl.dot(x_low, tl.trans(q_low), acc=acc)
            acc = tl.dot(x_high, tl.trans(q_high), acc=acc)
    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    tl.store(y_ptrs, acc, mask=token_mask[:, None] & n_mask[None, :])


def _run_kernel(
    kernel,
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
    *,
    block_m: int,
    block_n: int,
    num_warps: int,
    num_stages: int,
    strict_metadata: bool = False,
) -> torch.Tensor:
    tables = get_iq_table_tensors(W.device)
    return run_triton_fused_moe_kernel(
        kernel,
        W,
        X,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        row,
        top_k,
        tokens,
        GGML_TYPE_IQ4_XS,
        extra_args=(tables["kvalues_iq4nl"],),
        block_m=block_m,
        block_n=block_n,
        block_k_blocks=1,
        num_warps=num_warps,
        num_stages=num_stages,
        strict_metadata=strict_metadata,
    )


def ggml_moe_iq4_xs_triton(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    if iq4_xs_prefill_mfma_enabled(X, W, row, top_k, tokens):
        block_m = get_triton_moe_block_m(
            GGML_TYPE_IQ4_XS, tokens, X=X, W=W, row=row, top_k=top_k
        )
        if block_m != 16:
            raise RuntimeError(
                f"IQ4_XS MFMA prefill requires BLOCK_M=16, got {block_m}"
            )
        return _run_kernel(
            iq4_xs_prefill_mfma_kernel,
            X,
            W,
            sorted_token_ids,
            expert_ids,
            num_tokens_post_padded,
            row,
            top_k,
            tokens,
            block_m=16,
            block_n=32,
            num_warps=4,
            num_stages=2,
            strict_metadata=True,
        )
    return _run_kernel(
        iq4_xs_moe_kernel,
        X,
        W,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        row,
        top_k,
        tokens,
        block_m=4,
        block_n=128,
        num_warps=2,
        num_stages=2,
    )
