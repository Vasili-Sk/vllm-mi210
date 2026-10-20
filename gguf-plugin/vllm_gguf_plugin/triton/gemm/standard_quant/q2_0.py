# SPDX-License-Identifier: Apache-2.0

import torch
import triton
import triton.language as tl

from ..utils import GGML_TYPE_Q2_0, load_f16_from_u8, load_x_chunk, run_triton_kernel


@triton.jit
def q2_0_gemm_kernel(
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
    """Multiply activations by packed GGML Q2_0 rows.

    One 18-byte block stores one FP16 scale and 64 sequential two-bit codes.
    Code j is in bits ``2 * (j % 4)`` of byte ``j // 4``. Its value is
    ``(code - 1) * scale``.
    """
    pid_m = tl.program_id(axis=0)
    pid_n = tl.program_id(axis=1)

    offs_m = pid_m * BLOCK_M + tl.arange(0, BLOCK_M)
    offs_n = pid_n * BLOCK_N + tl.arange(0, BLOCK_N)
    offs_q = tl.arange(0, 64)
    n_mask = offs_n < n

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + offs_n * stride_wn

    for kb in range(0, num_k_blocks):
        block_ptrs = w_row_ptrs + kb * 18
        x_tile = load_x_chunk(
            x_ptr,
            stride_xm,
            stride_xk,
            offs_m,
            m,
            kb * 64,
            CHUNK=64,
        )
        x_dtype = x_tile.dtype
        scale = load_f16_from_u8(block_ptrs, n_mask).to(x_dtype)
        packed = tl.load(
            block_ptrs[:, None] + 2 + (offs_q[None, :] // 4),
            mask=n_mask[:, None],
            other=0,
        )
        shift = (offs_q % 4) * 2
        q_tile = (((packed >> shift[None, :]) & 0x03).to(x_dtype) - 1.0)
        q_tile *= scale[:, None]
        acc = tl.dot(x_tile, tl.trans(q_tile), acc=acc)

    y_ptrs = y_ptr + offs_m[:, None] * stride_ym + offs_n[None, :] * stride_yn
    y_mask = (offs_m[:, None] < m) & n_mask[None, :]
    tl.store(y_ptrs, acc, mask=y_mask)


def ggml_gemm_q2_0_triton(
    W: torch.Tensor, X: torch.Tensor, row: int
) -> torch.Tensor:
    """Run direct packed Q2_0 GEMM without a dequantized weight tensor."""
    return run_triton_kernel(q2_0_gemm_kernel, W, X, row, GGML_TYPE_Q2_0)
