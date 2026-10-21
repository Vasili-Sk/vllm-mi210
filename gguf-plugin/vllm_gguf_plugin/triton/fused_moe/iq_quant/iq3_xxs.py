# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ...gemm.iq_quant.iq_tables import get_iq_table_tensors
from ...gemm.utils import (
    GGML_TYPE_IQ3_XXS,
    load_f16_from_u8,
    load_u32_from_u8,
)
from ..utils import (
    iq3_xxs_prefill_mfma_enabled,
    load_moe_token_info,
    load_moe_x_chunk,
    run_triton_fused_moe_kernel,
)


@triton.jit
def iq3_xxs_moe_kernel(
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
    grid_ptr,
    sign_ptr,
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
    offs_4 = tl.arange(0, 4)
    sign_mask_lo = (1 << offs_4).to(tl.uint8)
    sign_mask_hi = (1 << (offs_4 + 4)).to(tl.uint8)
    n_mask = offs_n < n

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n * stride_wn

    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 98

        for ib in range(8):
            aux32 = load_u32_from_u8(block_ptrs + 66 + 4 * ib, n_mask)
            for il in range(4):
                signs = tl.load(
                    sign_ptr + ((aux32 >> (7 * il)) & 127), mask=n_mask, other=0
                )
                idx1 = tl.load(
                    block_ptrs + 2 + 8 * ib + 2 * il + 0, mask=n_mask, other=0
                ).to(tl.int32)
                idx2 = tl.load(
                    block_ptrs + 2 + 8 * ib + 2 * il + 1, mask=n_mask, other=0
                ).to(tl.int32)
                x1 = load_moe_x_chunk(
                    x_ptr,
                    stride_xm,
                    stride_xk,
                    offs_token,
                    token_mask,
                    kb * 256 + 32 * ib + 8 * il,
                    CHUNK=4,
                )
                x2 = load_moe_x_chunk(
                    x_ptr,
                    stride_xm,
                    stride_xk,
                    offs_token,
                    token_mask,
                    kb * 256 + 32 * ib + 8 * il + 4,
                    CHUNK=4,
                )
                x_dtype = x1.dtype
                d = load_f16_from_u8(block_ptrs + 0, n_mask).to(x_dtype)
                dscale = (d * ((aux32 >> 28).to(x_dtype) + 0.5) * 0.5).to(x_dtype)
                grid1 = tl.load(
                    grid_ptr + idx1[:, None] * 4 + offs_4[None, :],
                    mask=n_mask[:, None],
                    other=0,
                ).to(x_dtype)
                grid2 = tl.load(
                    grid_ptr + idx2[:, None] * 4 + offs_4[None, :],
                    mask=n_mask[:, None],
                    other=0,
                ).to(x_dtype)
                q1 = (
                    grid1
                    * tl.where((signs[:, None] & sign_mask_lo[None, :]) != 0, -1, 1).to(
                        x_dtype
                    )
                    * dscale[:, None]
                ).to(x_dtype)
                q2 = (
                    grid2
                    * tl.where((signs[:, None] & sign_mask_hi[None, :]) != 0, -1, 1).to(
                        x_dtype
                    )
                    * dscale[:, None]
                ).to(x_dtype)
                acc += tl.sum(x1[:, None, :] * q1[None, :, :], axis=2)
                acc += tl.sum(x2[:, None, :] * q2[None, :, :], axis=2)

    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    y_mask = token_mask[:, None] & n_mask[None, :]
    tl.store(y_ptrs, acc, mask=y_mask)


@triton.jit
def iq3_xxs_prefill_mfma_kernel(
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
    grid_ptr,
    sign_ptr,
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    """Use BM64 ownership over canonical IQ3_XXS bytes."""
    tl.static_assert(BLOCK_M == 64)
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
    offs_il = tl.arange(0, 4)
    offs_8 = tl.arange(0, 8)
    sign_mask = (1 << offs_8).to(tl.uint8)
    n_mask = offs_n < n
    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n * stride_wn
    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 98
        d_f16 = load_f16_from_u8(block_ptrs, n_mask)
        for ib in range(8):
            aux32 = load_u32_from_u8(block_ptrs + 66 + 4 * ib, n_mask)
            idx = tl.load(
                block_ptrs[:, None] + 2 + 8 * ib + 2 * offs_il[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            idx_next = tl.load(
                block_ptrs[:, None] + 3 + 8 * ib + 2 * offs_il[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            signs = tl.load(
                sign_ptr + ((aux32[:, None] >> (7 * offs_il[None, :])) & 127)
            )
            x_tile = load_moe_x_chunk(
                x_ptr,
                stride_xm,
                stride_xk,
                offs_token,
                token_mask,
                kb * 256 + 32 * ib,
                CHUNK=32,
            )
            x_dtype = x_tile.dtype
            ds = (
                d_f16.to(x_dtype)
                * ((aux32 >> 28).to(x_dtype) + 0.5)
                * 0.5
            ).to(x_dtype)
            idx8 = tl.where(
                offs_8[None, None, :] < 4,
                idx[:, :, None],
                idx_next[:, :, None],
            )
            grid_i32 = tl.load(
                grid_ptr + idx8 * 4 + (offs_8[None, None, :] & 3),
                mask=n_mask[:, None, None],
                other=0,
            ).to(tl.int32)
            negative = (signs[:, :, None] & sign_mask[None, None, :]) != 0
            q = (tl.where(negative, -grid_i32, grid_i32).to(x_dtype)
                 * ds[:, None, None]).to(x_dtype)
            acc = tl.dot(
                x_tile, tl.trans(tl.reshape(q, (BLOCK_N, 32))), acc=acc
            )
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
        GGML_TYPE_IQ3_XXS,
        extra_args=(tables["iq3xxs_grid"], tables["ksigns_iq2xs"]),
        block_m=block_m,
        block_n=block_n,
        block_k_blocks=1,
        num_warps=num_warps,
        num_stages=num_stages,
        strict_metadata=strict_metadata,
    )


def ggml_moe_iq3_xxs_triton(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    if iq3_xxs_prefill_mfma_enabled(X, W, row, top_k, tokens):
        return _run_kernel(
            iq3_xxs_prefill_mfma_kernel,
            X,
            W,
            sorted_token_ids,
            expert_ids,
            num_tokens_post_padded,
            row,
            top_k,
            tokens,
            block_m=64,
            block_n=32,
            num_warps=4,
            num_stages=2,
            strict_metadata=True,
        )
    return _run_kernel(
        iq3_xxs_moe_kernel,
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
