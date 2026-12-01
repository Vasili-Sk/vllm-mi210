# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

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
    IQ4NL_PLANES_PREFILL_F1_BLOCK_M,
    get_triton_moe_block_m,
    iq4_nl_w2_prefill_enabled,
    iq4nl_planes_w2_prefill_f1_enabled,
    load_moe_token_info,
    load_moe_x_tile,
    moe_output_buffer,
    run_triton_fused_moe_kernel,
)

# F1 arm tile, from evidence/Q520-iq4nl-prefill-64x64-2026-11-30 sections 15-22
# and evidence/VQ524-verify-Q520F1-2026-11-30. BLOCK_K_BLOCKS=1 means one 32-value
# IQ4_NL block per K step, so BLOCK_K=32.
F1_BLOCK_N = 256
F1_BLOCK_K_BLOCKS = 1
F1_NUM_WARPS = 4
F1_NUM_STAGES = 1


def _plane_views(W: torch.Tensor) -> tuple[torch.Tensor, torch.Tensor]:
    """Return (codes as uint32, scales as uint16) views of one plane slab.

    Both views share the slab's storage, so this allocates nothing: the plane the
    repack wrote is the plane the consumer reads.
    """
    from ....iq4nl import IQ4NL_CODES_BYTES, IQ4NL_SLAB_BYTES

    if not W.is_contiguous():
        raise ValueError("IQ4_NL plane MoE needs a contiguous slab")
    if W.numel() != IQ4NL_SLAB_BYTES:
        raise ValueError(
            f"IQ4_NL slab byte count {W.numel()} is not the plane size "
            f"{IQ4NL_SLAB_BYTES}"
        )
    flat = W.view(-1)
    return (
        flat[:IQ4NL_CODES_BYTES].view(torch.uint32),
        flat[IQ4NL_CODES_BYTES:].view(torch.uint16),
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
        q_tile = tl.reshape(tl.join(q_low, q_high), (BLOCK_N, BLOCK_K_BLOCKS * 32))
        acc = tl.dot(x_tile.to(tl.bfloat16), tl.trans(q_tile), acc=acc)
    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    tl.store(y_ptrs, acc, mask=token_mask[:, None] & n_mask[None, :])


@triton.jit
def iq4_nl_moe_x16_kernel(
    x_ptr,
    cod_ptr,
    sc_ptr,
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
    stride_ym,
    stride_yn,
    num_sorted,
    values_ptr,
    R: tl.constexpr,
    B: tl.constexpr,
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    """Read the x16 byte-neutral planes: codes dwords + a binary16 scale plane.

    Same arithmetic as iq4_nl_moe_kernel, same codebook table, same FP32
    accumulation and BF16 store. Only the byte source changes: the 16 code bytes
    of (expert, row, block) live at the four consecutive plane dwords
    base + i, base = (expert*R + rowblk)*80 + 256g + 64s + 4rl with g = block>>2,
    s = block&3, and the block scale lives at (expert*B + block)*R + row, copied
    as bits.
    """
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
    rowblk = offs_n & ~15
    rowlot = offs_n & 15

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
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
        kmask = n_mask[:, None] & kb_mask[None, :]
        base = (
            (expert * R + rowblk)[:, None] * 80
            + (cur_kb[None, :] >> 2) * 256
            + 64 * (cur_kb & 3)[None, :]
            + (rowlot * 4)[:, None]
        )
        words = tl.load(
            cod_ptr + base[:, :, None] + tl.arange(0, 4)[None, None, :],
            mask=kmask[:, :, None],
            other=0,
        ).to(tl.uint32)
        # dword i holds code bytes 4i..4i+3 of block cur_kb. Code byte c = 4i + b,
        # and the k index inside the block is c*2 + h = 8i + 2b + h, which is the
        # same (byte, low/high nibble) order the interleaved kernel uses, so the
        # two kernels pair x[k] with the same weight.
        nib = tl.reshape(
            (
                words[:, :, :, None, None]
                >> (
                    8 * tl.arange(0, 4)[None, None, None, :, None]
                    + 4 * tl.arange(0, 2)[None, None, None, None, :]
                )
            )
            & 0xF,
            (BLOCK_N, BLOCK_K_BLOCKS, 32),
        )
        nib = tl.reshape(nib, (BLOCK_N, BLOCK_K_BLOCKS * 32))
        bits = tl.load(
            sc_ptr + (expert * B + cur_kb[None, :]) * R + offs_n[:, None],
            mask=kmask,
            other=0,
        ).to(tl.uint16)
        d = tl.cast(bits, tl.float16, bitcast=True).to(x_tile.dtype)
        d = tl.reshape(
            tl.broadcast_to(d[:, :, None], (BLOCK_N, BLOCK_K_BLOCKS, 32)),
            (BLOCK_N, BLOCK_K_BLOCKS * 32),
        )
        q = tl.load(values_ptr + nib).to(x_tile.dtype) * d
        acc = tl.dot(x_tile, tl.trans(q), acc=acc)

    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    tl.store(y_ptrs, acc, mask=token_mask[:, None] & n_mask[None, :])


@triton.jit
def iq4_nl_moe_x16_f1_kernel(
    x_ptr,
    cod_ptr,
    sc_ptr,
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
    stride_ym,
    stride_yn,
    num_sorted,
    values_ptr,
    R: tl.constexpr,
    B: tl.constexpr,
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    """F1: the fat-N (BLOCK_N=256) plane reader for the served W2 prefill call.

    Ported verbatim in arithmetic from the Q520 round-2 winner F1, verified by
    VQ524 as bit-exact against ``iq4_nl_moe_x16_kernel`` (0 changed BF16 of
    52,428,800 at the served geometry, both scale strata). One CTA is one expert
    x one BLOCK_M row tile x one BLOCK_N column tile, and the column tiles
    partition N, so a wider tile pays the per-CTA fixed cost and the x gather
    fewer times instead of repeating weight traffic.

    Two things differ from ``iq4_nl_moe_x16_kernel``, and both are the arm:
    the grid order (the N tile is the fast dimension here), and the tile
    (BLOCK_N=256, BLOCK_K_BLOCKS=1 against 128 and 4). The byte source, the
    codebook table, the binary16 scale bitcast to the activation dtype, the FP32
    accumulation, and the BF16 store are the same, which is why the two kernels
    agree bit for bit.
    """
    pid_n = tl.program_id(axis=0)
    pid_m = tl.program_id(axis=1)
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
    rowblk = offs_n & ~15
    rowlot = offs_n & 15

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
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
        kmask = n_mask[:, None] & kb_mask[None, :]
        base = (
            (expert * R + rowblk)[:, None] * 80
            + (cur_kb[None, :] >> 2) * 256
            + 64 * (cur_kb & 3)[None, :]
            + (rowlot * 4)[:, None]
        )
        words = tl.load(
            cod_ptr + base[:, :, None] + tl.arange(0, 4)[None, None, :],
            mask=kmask[:, :, None],
            other=0,
        ).to(tl.uint32)
        nib = tl.reshape(
            (
                words[:, :, :, None, None]
                >> (
                    8 * tl.arange(0, 4)[None, None, None, :, None]
                    + 4 * tl.arange(0, 2)[None, None, None, None, :]
                )
            )
            & 0xF,
            (BLOCK_N, BLOCK_K_BLOCKS, 32),
        )
        nib = tl.reshape(nib, (BLOCK_N, BLOCK_K_BLOCKS * 32))
        bits = tl.load(
            sc_ptr + (expert * B + cur_kb[None, :]) * R + offs_n[:, None],
            mask=kmask,
            other=0,
        ).to(tl.uint16)
        d = tl.cast(bits, tl.float16, bitcast=True).to(x_dtype)
        d = tl.reshape(
            tl.broadcast_to(d[:, :, None], (BLOCK_N, BLOCK_K_BLOCKS, 32)),
            (BLOCK_N, BLOCK_K_BLOCKS * 32),
        )
        q = tl.load(values_ptr + nib).to(x_dtype) * d
        acc = tl.dot(x_tile, tl.trans(q), acc=acc)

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


def _run_planes_kernel(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    """Grouped MoE over the x16 byte-neutral planes of a routed IQ4_NL slab."""
    from ....iq4nl import IQ4NL_BLOCKS, IQ4NL_ROWS

    codes, scales = _plane_views(W)
    tables = get_iq_table_tensors(W.device)
    block_m = get_triton_moe_block_m(
        GGML_TYPE_IQ4_NL, tokens, X=X, W=W, row=row, top_k=top_k
    )
    out = moe_output_buffer((tokens * top_k, row), X.dtype, X.device)
    grid = (expert_ids.shape[0], triton.cdiv(row, 128))
    iq4_nl_moe_x16_kernel[grid](
        X,
        codes,
        scales,
        out,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        tokens * top_k,
        top_k,
        row,
        IQ4NL_BLOCKS,
        X.stride(0),
        X.stride(1),
        out.stride(0),
        out.stride(1),
        sorted_token_ids.numel(),
        tables["kvalues_iq4nl"],
        R=IQ4NL_ROWS,
        B=IQ4NL_BLOCKS,
        BLOCK_M=block_m,
        BLOCK_N=128,
        BLOCK_K_BLOCKS=4,
        num_warps=4 if block_m >= 64 else 2,
        num_stages=1,
    )
    return out


def _run_planes_f1_kernel(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    """Grouped MoE over the x16 planes with the F1 fat-N tile.

    Reads the same tensor object the plane repack produced: no second weight
    buffer is allocated here, and the codes and scales views share the slab's
    own storage.
    """
    from ....iq4nl import IQ4NL_BLOCKS, IQ4NL_ROWS

    block_m = get_triton_moe_block_m(
        GGML_TYPE_IQ4_NL, tokens, X=X, W=W, row=row, top_k=top_k
    )
    if block_m != IQ4NL_PLANES_PREFILL_F1_BLOCK_M:
        raise RuntimeError(
            f"IQ4_NL F1 prefill requires BLOCK_M={IQ4NL_PLANES_PREFILL_F1_BLOCK_M} "
            f"from get_triton_moe_block_m, got {block_m}"
        )
    codes, scales = _plane_views(W)
    tables = get_iq_table_tensors(W.device)
    out = moe_output_buffer((tokens * top_k, row), X.dtype, X.device)
    # The N tile is the fast grid dimension: one CTA owns a 256-column stripe of
    # one expert's weight block, so an expert's rows stay in L2 across its
    # column tiles.
    grid = (triton.cdiv(row, F1_BLOCK_N), expert_ids.shape[0])
    iq4_nl_moe_x16_f1_kernel[grid](
        X,
        codes,
        scales,
        out,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        tokens * top_k,
        top_k,
        row,
        IQ4NL_BLOCKS,
        X.stride(0),
        X.stride(1),
        out.stride(0),
        out.stride(1),
        sorted_token_ids.numel(),
        tables["kvalues_iq4nl"],
        R=IQ4NL_ROWS,
        B=IQ4NL_BLOCKS,
        BLOCK_M=block_m,
        BLOCK_N=F1_BLOCK_N,
        BLOCK_K_BLOCKS=F1_BLOCK_K_BLOCKS,
        num_warps=F1_NUM_WARPS,
        num_stages=F1_NUM_STAGES,
    )
    return out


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
    from ....iq4nl import IQ4NL_LAYOUT_PLANES, iq4nl_layout

    if iq4nl_layout(W) == IQ4NL_LAYOUT_PLANES:
        from .... import iq4nl as _iq4nl

        if _iq4nl.bump_plane_calls():
            tag = (
                "first-plane-call" if _iq4nl._PLANE_CALLS == 1 else "steady-plane-call"
            )
            _iq4nl.report_memory_once(tag)
        # The repack destroyed the interleaved storage. Every consumer of a
        # plane slab must read the planes; a native reader would compute noise.
        if iq4nl_planes_w2_prefill_f1_enabled(X, W, row, top_k, tokens):
            # I501: the served W2 prefill contract only. The F1 arm replaces the
            # P0b plane tile for this call and for no other.
            return _run_planes_f1_kernel(
                X,
                W,
                sorted_token_ids,
                expert_ids,
                num_tokens_post_padded,
                row,
                top_k,
                tokens,
            )
        return _run_planes_kernel(
            X,
            W,
            sorted_token_ids,
            expert_ids,
            num_tokens_post_padded,
            row,
            top_k,
            tokens,
        )
    if iq4_nl_w2_prefill_enabled(X, W, row, top_k, tokens):
        block_m = get_triton_moe_block_m(
            GGML_TYPE_IQ4_NL, tokens, X=X, W=W, row=row, top_k=top_k
        )
        if block_m != 16:
            raise RuntimeError(f"IQ4_NL W2 prefill requires BLOCK_M=16, got {block_m}")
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
