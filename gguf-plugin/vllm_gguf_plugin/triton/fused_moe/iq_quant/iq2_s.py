# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ...gemm.iq_quant.iq_tables import get_iq_table_tensors
from ...gemm.utils import (
    GGML_TYPE_IQ2_S,
    load_f16_from_u8,
)
from ..utils import (
    get_triton_moe_block_m,
    iq2_s_prefill_mfma_enabled,
    load_moe_token_info,
    load_moe_x_chunk,
    run_triton_fused_moe_kernel,
)


@triton.jit
def iq2_s_moe_kernel(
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
    offs_8 = tl.arange(0, 8)
    sign_mask = (1 << offs_8).to(tl.uint8)
    n_mask = offs_n < n

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n * stride_wn

    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 82

        for ib in range(8):
            qh = tl.load(block_ptrs + 66 + ib, mask=n_mask, other=0).to(tl.int32)
            scale_byte = tl.load(block_ptrs + 74 + ib, mask=n_mask, other=0)
            for il in range(4):
                grid_idx = tl.load(
                    block_ptrs + 2 + 4 * ib + il, mask=n_mask, other=0
                ).to(tl.int32)
                grid_idx = grid_idx | ((qh << (8 - 2 * il)) & 0x300)
                signs = tl.load(block_ptrs + 34 + 4 * ib + il, mask=n_mask, other=0)
                x_tile = load_moe_x_chunk(
                    x_ptr,
                    stride_xm,
                    stride_xk,
                    offs_token,
                    token_mask,
                    kb * 256 + 32 * ib + 8 * il,
                    CHUNK=8,
                )
                x_dtype = x_tile.dtype
                d = load_f16_from_u8(block_ptrs + 0, n_mask).to(x_dtype)
                scale = (
                    ((scale_byte >> (4 * (il // 2))) & 0x0F).to(x_dtype) + 0.5
                ) * 0.25
                grid = tl.load(
                    grid_ptr + grid_idx[:, None] * 8 + offs_8[None, :],
                    mask=n_mask[:, None],
                    other=0,
                ).to(x_dtype)
                sign = tl.where((signs[:, None] & sign_mask[None, :]) != 0, -1, 1).to(
                    x_dtype
                )
                q_tile = (grid * sign * (d * scale).to(x_dtype)[:, None]).to(x_dtype)
                acc += tl.sum(x_tile[:, None, :] * q_tile[None, :, :], axis=2)

    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    y_mask = token_mask[:, None] & n_mask[None, :]
    tl.store(y_ptrs, acc, mask=y_mask)


@triton.jit
def iq2_s_prefill_mfma_grouped_kernel(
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
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    """Decode canonical IQ2_S bytes in grouped K64 BF16 dot windows."""
    tl.static_assert(BLOCK_M == 16)
    tl.static_assert(BLOCK_N >= 16)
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
        block_ptrs = w_row_ptrs + kb * 82
        d_f16 = load_f16_from_u8(block_ptrs, n_mask)
        offs_group = tl.arange(0, BLOCK_K_BLOCKS)
        for ib0 in range(0, 8, BLOCK_K_BLOCKS):
            ib = ib0 + offs_group
            qh = tl.load(
                block_ptrs[:, None] + 66 + ib[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            scale_byte = tl.load(
                block_ptrs[:, None] + 74 + ib[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            grid_lo = tl.load(
                block_ptrs[:, None, None]
                + 2
                + 4 * ib[None, :, None]
                + offs_il[None, None, :],
                mask=n_mask[:, None, None],
                other=0,
            ).to(tl.int32)
            qh_shift = 8 - 2 * offs_il
            grid_idx = grid_lo | (
                (qh[:, :, None] << qh_shift[None, None, :]) & 0x300
            )
            signs = tl.load(
                block_ptrs[:, None, None]
                + 34
                + 4 * ib[None, :, None]
                + offs_il[None, None, :],
                mask=n_mask[:, None, None],
                other=0,
            )
            x_tile = load_moe_x_chunk(
                x_ptr,
                stride_xm,
                stride_xk,
                offs_token,
                token_mask,
                kb * 256 + 32 * ib0,
                CHUNK=32 * BLOCK_K_BLOCKS,
            )
            x_dtype = x_tile.dtype
            scale_shift = 4 * (offs_il // 2)
            scale = (
                (
                    (scale_byte[:, :, None] >> scale_shift[None, None, :])
                    & 0x0F
                ).to(x_dtype)
                + 0.5
            ) * 0.25
            grid = tl.load(
                grid_ptr
                + grid_idx[:, :, :, None] * 8
                + offs_8[None, None, None, :],
                mask=n_mask[:, None, None, None],
                other=0,
            ).to(x_dtype)
            sign = tl.where(
                (signs[:, :, :, None] & sign_mask[None, None, None, :]) != 0,
                -1,
                1,
            ).to(x_dtype)
            q = (
                grid
                * sign
                * (d_f16.to(x_dtype)[:, None, None] * scale).to(x_dtype)[
                    :, :, :, None
                ]
            ).to(x_dtype)
            q_tile = tl.reshape(q, (BLOCK_N, 32 * BLOCK_K_BLOCKS))
            acc = tl.dot(x_tile, tl.trans(q_tile), acc=acc)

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
    block_k_blocks: int = 1,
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
        GGML_TYPE_IQ2_S,
        extra_args=(tables["iq2s_grid"],),
        block_m=block_m,
        block_n=block_n,
        block_k_blocks=block_k_blocks,
        num_warps=num_warps,
        num_stages=num_stages,
        strict_metadata=strict_metadata,
    )


def ggml_moe_iq2_s_triton(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    use_prefill = iq2_s_prefill_mfma_enabled(X, W, row, top_k, tokens)
    block_m = get_triton_moe_block_m(
        GGML_TYPE_IQ2_S, tokens, X=X, W=W, row=row, top_k=top_k
    )
    if use_prefill:
        if block_m != 16:
            raise RuntimeError(
                f"IQ2_S MFMA prefill requires BLOCK_M=16, got {block_m}"
            )
        return _run_kernel(
            iq2_s_prefill_mfma_grouped_kernel,
            X,
            W,
            sorted_token_ids,
            expert_ids,
            num_tokens_post_padded,
            row,
            top_k,
            tokens,
            block_m=16,
            block_n=64,
            num_warps=4,
            num_stages=1,
            block_k_blocks=2,
            strict_metadata=True,
        )
    return _run_kernel(
        iq2_s_moe_kernel,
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
