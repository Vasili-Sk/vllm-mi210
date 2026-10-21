# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ...gemm.iq_quant.iq_tables import get_iq_table_tensors
from ...gemm.utils import (
    GGML_TYPE_IQ4_NL,
    load_f16_from_u8,
)
from ..utils import (
    get_triton_moe_block_m,
    iq4_nl_w2_prefill_enabled,
    load_moe_token_info,
    load_moe_x_tile,
    run_triton_fused_moe_kernel,
)


@triton.jit
def iq4_nl_moe_kernel(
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
    offs_kb = tl.arange(0, BLOCK_K_BLOCKS)
    offs_nibble = tl.arange(0, 16)
    n_mask = offs_n < n

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n[:, None] * stride_wn

    for kb_start in range(0, num_k_blocks, BLOCK_K_BLOCKS):
        x_tile, cur_kb, kb_mask = load_moe_x_tile(
            x_ptr,
            num_k_blocks,
            stride_xm,
            stride_xk,
            offs_token,
            token_mask,
            kb_start,
            offs_kb,
            offs_nibble,
            BLOCK_M=BLOCK_M,
            BLOCK_K_BLOCKS=BLOCK_K_BLOCKS,
        )
        x_dtype = x_tile.dtype
        block_ptrs = w_row_ptrs + cur_kb[None, :] * 18
        scale_mask = n_mask[:, None] & kb_mask[None, :]
        d = load_f16_from_u8(block_ptrs + 0, scale_mask).to(x_dtype)
        packed = tl.load(
            block_ptrs[:, :, None] + 2 + offs_nibble[None, None, :],
            mask=n_mask[:, None, None] & kb_mask[None, :, None],
            other=0,
        )
        low = (
            tl.load(values_ptr + (packed & 0x0F).to(tl.int32)).to(x_dtype)
            * d[:, :, None]
        )
        high = (
            tl.load(values_ptr + ((packed >> 4) & 0x0F).to(tl.int32)).to(x_dtype)
            * d[:, :, None]
        )
        q_tile = tl.reshape(tl.join(low, high), (BLOCK_N, BLOCK_K_BLOCKS * 32))
        acc = tl.dot(x_tile, tl.trans(q_tile), acc=acc)

    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    y_mask = token_mask[:, None] & n_mask[None, :]
    tl.store(y_ptrs, acc, mask=y_mask)


@triton.jit
def iq4_nl_w2_prefill_kernel(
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
    """Use BM16/BN32 ownership over canonical IQ4_NL W2 bytes."""
    tl.static_assert(BLOCK_M == 16)
    tl.static_assert(BLOCK_N == 32)
    tl.static_assert(BLOCK_K_BLOCKS == 4)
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
    offs_kb = tl.arange(0, BLOCK_K_BLOCKS)
    offs_nibble = tl.arange(0, 16)
    n_mask = offs_n < n
    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n[:, None] * stride_wn
    for kb_start in range(0, num_k_blocks, BLOCK_K_BLOCKS):
        x_tile, cur_kb, kb_mask = load_moe_x_tile(
            x_ptr,
            num_k_blocks,
            stride_xm,
            stride_xk,
            offs_token,
            token_mask,
            kb_start,
            offs_kb,
            offs_nibble,
            BLOCK_M=BLOCK_M,
            BLOCK_K_BLOCKS=BLOCK_K_BLOCKS,
        )
        block_ptrs = w_row_ptrs + cur_kb[None, :] * 18
        scale_mask = n_mask[:, None] & kb_mask[None, :]
        d = load_f16_from_u8(block_ptrs, scale_mask).to(tl.bfloat16)
        packed = tl.load(
            block_ptrs[:, :, None] + 2 + offs_nibble[None, None, :],
            mask=n_mask[:, None, None] & kb_mask[None, :, None],
            other=0,
        ).to(tl.int32)
        low = tl.load(values_ptr + (packed & 15)).to(tl.bfloat16)
        high = tl.load(values_ptr + ((packed >> 4) & 15)).to(tl.bfloat16)
        q_low = (low * d[:, :, None]).to(tl.bfloat16)
        q_high = (high * d[:, :, None]).to(tl.bfloat16)
        q_tile = tl.reshape(
            tl.join(q_low, q_high), (BLOCK_N, BLOCK_K_BLOCKS * 32)
        )
        acc = tl.dot(x_tile.to(tl.bfloat16), tl.trans(q_tile), acc=acc)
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
    block_k_blocks: int,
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
        GGML_TYPE_IQ4_NL,
        extra_args=(tables["kvalues_iq4nl"],),
        block_m=block_m,
        block_n=block_n,
        block_k_blocks=block_k_blocks,
        num_warps=num_warps,
        num_stages=num_stages,
        strict_metadata=strict_metadata,
    )


def ggml_moe_iq4_nl_triton(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    if iq4_nl_w2_prefill_enabled(X, W, row, top_k, tokens):
        block_m = get_triton_moe_block_m(
            GGML_TYPE_IQ4_NL, tokens, X=X, W=W, row=row, top_k=top_k
        )
        if block_m != 16:
            raise RuntimeError(
                f"IQ4_NL W2 prefill requires BLOCK_M=16, got {block_m}"
            )
        return _run_kernel(
            iq4_nl_w2_prefill_kernel,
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
            block_k_blocks=4,
            num_warps=2,
            num_stages=1,
            strict_metadata=True,
        )
    return _run_kernel(
        iq4_nl_moe_kernel,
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
        block_k_blocks=4,
        num_warps=2,
        num_stages=2,
    )
