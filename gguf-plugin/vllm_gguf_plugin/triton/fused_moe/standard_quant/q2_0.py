# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

import torch
import triton
import triton.language as tl

from ....settings import Q2PackedKernelSettings
from ...gemm.utils import GGML_TYPE_Q2_0, load_f16_from_u8
from ..utils import (
    Q2_LAYOUT_ATTR,
    Q2_LAYOUT_INTERLEAVED,
    Q2_LAYOUT_PLANES,
    get_triton_moe_block_m,
    load_moe_token_info,
    load_moe_x_chunk,
    q2_0_w2_packed_contract,
    q2_0_w2_packed_prefill_enabled,
    q2_0_weight_layout,
    require_q2_0_layout,
    run_triton_fused_moe_kernel,
)

# Default aligned-plane Q2_0 path. See q2_0_packed_moe_kernel below.
_Q2_PLANES_ATTR = "_gguf_q2_packed_planes"
PACK_BLOCK_N = 64
PACK_BLOCK_KB = 2
PACK_NUM_WARPS = 4
PACK_NUM_STAGES = 3


@triton.jit
def q2_0_moe_kernel(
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
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_K_BLOCKS: tl.constexpr,
):
    """Multiply selected expert rows by direct packed GGML Q2_0 weights.

    ``BLOCK_K_BLOCKS`` consecutive 64-value Q2_0 blocks are consumed per loop
    iteration, so each weight row is read as one contiguous ``18 *
    BLOCK_K_BLOCKS``-byte segment instead of ``BLOCK_K_BLOCKS`` separate
    18-byte segments.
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
    offs_q = tl.arange(0, 64)
    n_mask = offs_n < n

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    w_row_ptrs = w_u8_ptr + expert * stride_we + offs_n[:, None] * stride_wn

    for kb_start in range(0, num_k_blocks, BLOCK_K_BLOCKS):
        cur_kb = kb_start + offs_kb
        kb_mask = cur_kb < num_k_blocks
        offs_k = kb_start * 64 + tl.arange(0, BLOCK_K_BLOCKS * 64)
        x_tile = tl.load(
            x_ptr
            + offs_token[:, None] * stride_xm
            + offs_k[None, :] * stride_xk,
            mask=token_mask[:, None] & (offs_k[None, :] < num_k_blocks * 64),
            other=0.0,
        )
        x_dtype = x_tile.dtype
        block_ptrs = w_row_ptrs + cur_kb[None, :] * 18
        scale_mask = n_mask[:, None] & kb_mask[None, :]
        scale = load_f16_from_u8(block_ptrs, scale_mask).to(x_dtype)
        packed = tl.load(
            block_ptrs[:, :, None] + 2 + (offs_q[None, None, :] // 4),
            mask=n_mask[:, None, None] & kb_mask[None, :, None],
            other=0,
        )
        shift = (offs_q % 4) * 2
        q_tile = (((packed >> shift[None, None, :]) & 0x03).to(x_dtype) - 1.0)
        q_tile = q_tile * scale[:, :, None]
        q_tile = tl.reshape(q_tile, (BLOCK_N, BLOCK_K_BLOCKS * 64))
        acc = tl.dot(x_tile, tl.trans(q_tile), acc=acc)

    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    y_mask = token_mask[:, None] & n_mask[None, :]
    tl.store(y_ptrs, acc, mask=y_mask)


def ggml_moe_q2_0_triton(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    """Run selected Q2_0 experts without full-table dequantization."""
    layout = q2_0_weight_layout(W)
    use_packed_prefill = q2_0_w2_packed_prefill_enabled(
        X, W, row, top_k, tokens
    )
    if layout == Q2_LAYOUT_PLANES:
        # Repack destroys the interleaved storage. Keep decode on the same
        # consumer after prefill, but only for the exact contract that caused
        # the repack. An invalid later consumer must fail before launch.
        if not q2_0_w2_packed_contract(X, W, row, top_k, tokens):
            raise RuntimeError(
                "plane-packed Q2_0 weights require the gfx90a Q2_0 W2 "
                "contract: BF16 contiguous aligned X [tokens,640], uint8 "
                "contiguous aligned W [512,2560,180], row=2560, top_k=1"
            )
        return _ggml_moe_q2_0_packed(
            X,
            W,
            sorted_token_ids,
            expert_ids,
            num_tokens_post_padded,
            row,
            top_k,
            tokens,
        )
    if use_packed_prefill:
        return _ggml_moe_q2_0_packed(
            X,
            W,
            sorted_token_ids,
            expert_ids,
            num_tokens_post_padded,
            row,
            top_k,
            tokens,
        )
    # The old kernel reads the 18-byte interleaved block. The kill switch and
    # every unsupported input keep this safe fallback reachable.
    require_q2_0_layout(W, Q2_LAYOUT_INTERLEAVED, "q2_0_moe_kernel")
    return run_triton_fused_moe_kernel(
        q2_0_moe_kernel,
        W,
        X,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        row,
        top_k,
        tokens,
        GGML_TYPE_Q2_0,
        block_k_blocks=1,
        num_warps=4,
        strict_metadata=True,
    )

@triton.jit
def q2_0_repack_kernel(
    src_ptr,
    qs_ptr,
    sc_ptr,
    total_blocks,
    BLOCK: tl.constexpr,
):
    """Split flat Q2_0 blocks (18 bytes) into a qs plane and a scale plane.

    A Q2_0 block is one IEEE half scale (bytes 0-1) then 16 packed bytes. The
    qs plane holds those 16 bytes at a 16-byte-aligned offset per block, so a
    kernel can read 64 values with one 16-byte vector load. The scale plane
    holds the same two scale bytes, viewed as fp16 by the consumer.
    """
    pid = tl.program_id(0)
    idx = pid * BLOCK + tl.arange(0, BLOCK)
    mask = idx < total_blocks
    base = idx[:, None] * 18
    base1 = idx * 18
    qs = tl.load(src_ptr + base + 2 + tl.arange(0, 16)[None, :], mask=mask[:, None])
    tl.store(
        qs_ptr + idx[:, None] * 16 + tl.arange(0, 16)[None, :],
        qs,
        mask=mask[:, None],
    )
    lo = tl.load(src_ptr + base1 + 0, mask=mask, other=0)
    hi = tl.load(src_ptr + base1 + 1, mask=mask, other=0)
    tl.store(sc_ptr + idx * 2, lo, mask=mask)
    tl.store(sc_ptr + idx * 2 + 1, hi, mask=mask)


@triton.jit
def q2_0_packed_moe_kernel(
    x_ptr,
    qs_ptr,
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
    stride_qnum,
    stride_qrow,
    stride_snum,
    stride_srow,
    stride_ym,
    stride_yn,
    num_sorted,
    BLOCK_M: tl.constexpr,
    BLOCK_N: tl.constexpr,
    BLOCK_KB: tl.constexpr,
):
    """Q2_0 MoE GEMV reading the aligned 16-byte weight planes.

    The shipped kernel reads one 18-byte Q2_0 block per block-column as 16
    single-byte lane accesses. MI210 needs 16 B/lane loads to approach HBM peak,
    so that kernel is transaction limited (measured 31-43 GB/s of useful bytes).
    This kernel reads ``BLOCK_KB`` consecutive blocks as one contiguous run of
    ``16 * BLOCK_KB`` bytes per row.
    """
    pid_m = tl.program_id(axis=0)
    pid_n = tl.program_id(axis=1)
    if pid_m * BLOCK_M >= tl.load(num_tokens_post_padded_ptr):
        return

    offs_block = pid_m * BLOCK_M + tl.arange(0, BLOCK_M)
    offs_output = tl.load(
        sorted_token_ids_ptr + offs_block,
        mask=offs_block < num_sorted,
        other=-1,
    ).to(tl.int64)
    token_mask = (offs_output >= 0) & (offs_output < num_valid_tokens)
    offs_token = tl.where(token_mask, offs_output // top_k, 0)

    expert = tl.load(expert_ids_ptr + pid_m)
    if expert < 0:
        return

    offs_n = pid_n * BLOCK_N + tl.arange(0, BLOCK_N)
    n_mask = offs_n < n
    offs_kb = tl.arange(0, BLOCK_KB)
    offs_byte = tl.arange(0, 16 * BLOCK_KB)

    acc = tl.zeros((BLOCK_M, BLOCK_N), dtype=tl.float32)
    qs_rows = qs_ptr + expert * stride_qnum + offs_n[:, None] * stride_qrow
    sc_rows = sc_ptr + expert * stride_snum + offs_n[:, None] * stride_srow

    for kb_start in range(0, num_k_blocks, BLOCK_KB):
        cur_kb = kb_start + offs_kb
        kb_mask = cur_kb < num_k_blocks
        offs_k = kb_start * 64 + tl.arange(0, 64 * BLOCK_KB)
        x_tile = tl.load(
            x_ptr + offs_token[:, None] * stride_xm + offs_k[None, :] * stride_xk,
            mask=token_mask[:, None] & (offs_k[None, :] < num_k_blocks * 64),
            other=0.0,
        )
        x_dtype = x_tile.dtype
        packed = tl.load(
            qs_rows + kb_start * 16 + offs_byte[None, :],
            mask=n_mask[:, None]
            & (offs_byte[None, :] < (num_k_blocks - kb_start) * 16),
            other=0,
        )
        p3 = tl.reshape(packed, (BLOCK_N, BLOCK_KB, 16)).to(tl.int32)
        q0 = p3 & 3
        q1 = (p3 >> 2) & 3
        q2 = (p3 >> 4) & 3
        q3 = (p3 >> 6) & 3
        # tl.join appends the new axis last, so join(join(a, c), join(b, d))
        # flattens as a, b, c, d: the Q2_0 value order within a byte.
        q = tl.reshape(
            tl.join(tl.join(q0, q2), tl.join(q1, q3)),
            (BLOCK_N, BLOCK_KB, 64),
        ).to(x_dtype)
        q = q - 1.0
        scale = tl.load(
            sc_rows + cur_kb[None, :],
            mask=n_mask[:, None] & kb_mask[None, :],
            other=0.0,
        ).to(x_dtype)
        q = q * scale[:, :, None]
        q = tl.reshape(q, (BLOCK_N, 64 * BLOCK_KB))
        acc = tl.dot(x_tile, tl.trans(q), acc=acc)

    y_ptrs = y_ptr + offs_output[:, None] * stride_ym + offs_n[None, :] * stride_yn
    tl.store(y_ptrs, acc, mask=token_mask[:, None] & n_mask[None, :])


def _q2_packed_planes(
    W: torch.Tensor, row: int
) -> tuple[torch.Tensor, torch.Tensor, int, int]:
    """Repack a Q2_0 expert slab into planes once, then free the 18-byte slab.

    Runs on the first call for a weight tensor, which is warmup, outside CUDA
    graph capture. The planes cost the same bytes as the slab they replace.
    """
    planes = getattr(W, _Q2_PLANES_ATTR, None)
    if planes is not None:
        return planes
    experts, wrow, cols = W.shape
    if W.dtype is not torch.uint8:
        raise TypeError(f"Q2_0 MoE weights must be uint8, got {W.dtype}")
    if cols % 18:
        raise ValueError(f"Q2_0 row width {cols} is not a multiple of 18")
    if wrow != row:
        raise ValueError(f"row must match W.shape[1], got {row} vs {wrow}")
    k_blocks = cols // 18
    total = experts * row * k_blocks
    # One buffer, exactly the slab's byte count: 16 weight bytes plus one half
    # scale per 64 values. The slab is then re-pointed at this buffer, so the
    # steady-state allocation is unchanged and only the repack itself needs one
    # extra slab of headroom.
    buf = torch.empty(total * 18, dtype=torch.uint8, device=W.device)
    qs = buf[: total * 16]
    scales_u8 = buf[total * 16 :]
    q2_0_repack_kernel[(triton.cdiv(total, 256),)](
        W.view(-1), qs, scales_u8, total, BLOCK=256, num_warps=8
    )
    # Keep the slab's shape and strides: callers read W.shape after this call,
    # and the plugin's MoE wrapper uses w2.shape[1] to reshape the output.
    # set_ releases the interleaved slab's storage once its refcount drops.
    W.set_(buf, 0, W.shape, W.stride())
    planes = (qs, scales_u8.view(torch.float16), experts, k_blocks)
    setattr(W, _Q2_PLANES_ATTR, planes)
    setattr(W, Q2_LAYOUT_ATTR, Q2_LAYOUT_PLANES)
    return planes


def _require_route_metadata_block_m(
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    block_m: int,
) -> None:
    """Reject producer/consumer BLOCK_M mismatches before a Q2 launch."""
    actual_token_ids = sorted_token_ids.numel()
    expected_blocks = triton.cdiv(actual_token_ids, block_m)
    if expert_ids.numel() != expected_blocks:
        raise ValueError(
            "Q2_0 route metadata BLOCK_M mismatch before launch: "
            f"BLOCK_M={block_m}, sorted_token_ids.numel()={actual_token_ids}, "
            f"expert_ids.numel()={expert_ids.numel()}, "
            f"expected expert_ids.numel()={expected_blocks}"
        )
    if expert_ids.numel() * block_m - actual_token_ids >= block_m:
        raise ValueError("Q2_0 route metadata capacity exceeds one BLOCK_M tail")


def _ggml_moe_q2_0_packed(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    block_m = get_triton_moe_block_m(
        GGML_TYPE_Q2_0,
        tokens,
        X=X,
        W=W,
        row=row,
        top_k=top_k,
    )
    _require_route_metadata_block_m(sorted_token_ids, expert_ids, block_m)
    qs, scales, _experts, k_blocks = _q2_packed_planes(W, row)
    num_valid_tokens = tokens * top_k
    out = torch.zeros((num_valid_tokens, row), dtype=X.dtype, device=X.device)
    settings = Q2PackedKernelSettings.from_environment(
        block_n=PACK_BLOCK_N,
        block_k_blocks=PACK_BLOCK_KB,
        num_warps=PACK_NUM_WARPS,
        num_stages=PACK_NUM_STAGES,
    )
    q2_0_packed_moe_kernel[
        (expert_ids.shape[0], triton.cdiv(row, settings.block_n))
    ](
        X,
        qs,
        scales,
        out,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        num_valid_tokens,
        top_k,
        row,
        k_blocks,
        X.stride(0),
        X.stride(1),
        row * k_blocks * 16,
        k_blocks * 16,
        row * k_blocks,
        k_blocks,
        out.stride(0),
        out.stride(1),
        sorted_token_ids.numel(),
        BLOCK_M=block_m,
        BLOCK_N=settings.block_n,
        BLOCK_KB=settings.block_k_blocks,
        num_warps=settings.num_warps,
        num_stages=settings.num_stages,
    )
    return out
