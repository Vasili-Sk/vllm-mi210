# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ...gemm.iq_quant.iq_tables import get_iq_table_tensors
from ...gemm.utils import (
    GGML_TYPE_IQ3_S,
    load_f16_from_u8,
)
from ..utils import (
    get_triton_moe_block_m,
    iq3_s_prefill_mfma_enabled,
    load_moe_token_info,
    load_moe_x_chunk,
    run_triton_fused_moe_kernel,
)


@triton.jit
def iq3_s_moe_kernel(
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
    offs_4 = tl.arange(0, 4)
    sign_mask_lo = (1 << offs_4).to(tl.uint8)
    sign_mask_hi = (1 << (offs_4 + 4)).to(tl.uint8)
    n_mask = offs_n < n

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n * stride_wn

    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 110

        for ib in range(8):
            qh = tl.load(block_ptrs + 66 + ib, mask=n_mask, other=0).to(tl.int32)
            scale_byte = tl.load(block_ptrs + 106 + (ib // 2), mask=n_mask, other=0)
            for il in range(4):
                signs = tl.load(block_ptrs + 74 + 4 * ib + il, mask=n_mask, other=0)
                qs_base = block_ptrs + 2 + 8 * ib
                idx1 = tl.load(qs_base + 2 * il + 0, mask=n_mask, other=0).to(
                    tl.int32
                ) | ((qh << (8 - 2 * il)) & 0x100)
                idx2 = tl.load(qs_base + 2 * il + 1, mask=n_mask, other=0).to(
                    tl.int32
                ) | ((qh << (7 - 2 * il)) & 0x100)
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
                dscale = (
                    d * (1 + 2 * ((scale_byte >> (4 * (ib % 2))) & 0x0F).to(x_dtype))
                ).to(x_dtype)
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
def iq3_s_prefill_mfma_kernel(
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
    """Decode one canonical IQ3_S group into a BF16 MFMA tile."""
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
    offs_il = tl.arange(0, 4)
    offs_8 = tl.arange(0, 8)
    sign_mask = (1 << offs_8).to(tl.uint8)
    n_mask = offs_n < n
    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n * stride_wn
    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 110
        d_f16 = load_f16_from_u8(block_ptrs, n_mask)
        for ib in range(8):
            qh = tl.load(block_ptrs + 66 + ib, mask=n_mask, other=0).to(tl.int32)
            scale_byte = tl.load(
                block_ptrs + 106 + ib // 2, mask=n_mask, other=0
            )
            scale = (scale_byte >> (4 * (ib % 2))) & 15
            dscale = (
                d_f16.to(tl.float32) * (1 + 2 * scale.to(tl.float32))
            ).to(tl.bfloat16)
            low = tl.load(
                block_ptrs[:, None] + 2 + 8 * ib + 2 * offs_il[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            high = tl.load(
                block_ptrs[:, None] + 3 + 8 * ib + 2 * offs_il[None, :],
                mask=n_mask[:, None],
                other=0,
            ).to(tl.int32)
            idx1 = low | (((qh[:, None] >> (2 * offs_il[None, :])) & 1) << 8)
            idx2 = high | (
                ((qh[:, None] >> (2 * offs_il[None, :] + 1)) & 1) << 8
            )
            signs = tl.load(
                block_ptrs[:, None] + 74 + 4 * ib + offs_il[None, :],
                mask=n_mask[:, None],
                other=0,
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
            idx8 = tl.where(
                offs_8[None, None, :] < 4,
                idx1[:, :, None],
                idx2[:, :, None],
            )
            grid = tl.load(
                grid_ptr + idx8 * 4 + (offs_8[None, None, :] & 3),
                mask=n_mask[:, None, None],
                other=0,
            ).to(x_dtype)
            sign = tl.where(
                (signs[:, :, None] & sign_mask[None, None, :]) != 0,
                -1,
                1,
            ).to(x_dtype)
            q = (grid * sign * dscale[:, None, None].to(x_dtype)).to(x_dtype)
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
        GGML_TYPE_IQ3_S,
        extra_args=(tables["iq3s_grid"],),
        block_m=block_m,
        block_n=block_n,
        block_k_blocks=1,
        num_warps=num_warps,
        num_stages=num_stages,
        strict_metadata=strict_metadata,
    )


def ggml_moe_iq3_s_triton(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    if iq3_s_prefill_mfma_enabled(X, W, row, top_k, tokens):
        block_m = get_triton_moe_block_m(
            GGML_TYPE_IQ3_S, tokens, X=X, W=W, row=row, top_k=top_k
        )
        if block_m != 16:
            raise RuntimeError(
                f"IQ3_S MFMA prefill requires BLOCK_M=16, got {block_m}"
            )
        return _run_kernel(
            iq3_s_prefill_mfma_kernel,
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
            num_warps=1,
            num_stages=2,
            strict_metadata=True,
        )
    return _run_kernel(
        iq3_s_moe_kernel,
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
