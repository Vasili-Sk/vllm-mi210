# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

import torch

from .iq4nl import IQ4NL_LAYOUT_PLANES, iq4nl_layout
from .settings import boolean_setting, q6_k_prefill_mfma
from .triton.dequantize.interface import ggml_dequantize_triton
from .triton.fused_moe.interface import ggml_moe_a8_triton
from .triton.fused_moe.utils import (
    Q2_LAYOUT_INTERLEAVED,
    get_triton_moe_block_m,
    iq4nl_planes_w2_prefill_enabled,
    require_q2_0_layout,
)
from .triton.gemm.interface import ggml_mul_mat_a8_triton
from .triton.gemm.utils import (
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
)
from .triton.platform import is_gfx90a_tensor

try:
    from torch.library import register_fake
except ImportError:
    from torch.library import impl_abstract as register_fake

# Backend selection: use CUDA kernels by default, unless explicitly disabled.
_USE_CUDA = boolean_setting("VLLM_GGUF_USE_CUDA", True)

# Try importing CUDA extension
try:
    from . import _C_gguf  # noqa: F401

    _CUDA_AVAILABLE = True
except ImportError:
    _C_gguf = None
    _CUDA_AVAILABLE = False


# Effective CUDA usage: only when enabled AND available.
_CUDA_ENABLED = _USE_CUDA and _CUDA_AVAILABLE

_CUDA_GEMV_QUANT_TYPES = frozenset(
    {
        GGML_TYPE_Q4_0,
        GGML_TYPE_Q4_1,
        GGML_TYPE_Q5_0,
        GGML_TYPE_Q5_1,
        GGML_TYPE_Q8_0,
        GGML_TYPE_Q2_K,
        GGML_TYPE_Q3_K,
        GGML_TYPE_Q4_K,
        GGML_TYPE_Q5_K,
        GGML_TYPE_Q6_K,
        GGML_TYPE_IQ2_XXS,
        GGML_TYPE_IQ2_XS,
        GGML_TYPE_IQ3_XXS,
        GGML_TYPE_IQ1_S,
        GGML_TYPE_IQ4_NL,
        GGML_TYPE_IQ3_S,
        GGML_TYPE_IQ2_S,
        GGML_TYPE_IQ4_XS,
        GGML_TYPE_IQ1_M,
    }
)
_CUDA_GEMM_QUANT_TYPES = frozenset(
    {
        GGML_TYPE_Q4_0,
        GGML_TYPE_Q4_1,
        GGML_TYPE_Q5_0,
        GGML_TYPE_Q5_1,
        GGML_TYPE_Q8_0,
        GGML_TYPE_Q2_K,
        GGML_TYPE_Q3_K,
        GGML_TYPE_Q4_K,
        GGML_TYPE_Q5_K,
        GGML_TYPE_Q6_K,
    }
)


def _cuda_kernel_available(op_name: str, quant_type: int | None = None) -> bool:
    if not _CUDA_ENABLED:
        return False
    namespace = getattr(torch.ops, "_C_gguf", None)
    if namespace is None or not hasattr(namespace, op_name):
        return False
    if quant_type is None:
        return True
    return int(quant_type) in _CUDA_GEMV_QUANT_TYPES


def _cuda_gemm_kernel_available(op_name: str, quant_type: int) -> bool:
    return _cuda_kernel_available(op_name) and int(quant_type) in _CUDA_GEMM_QUANT_TYPES


# --- Fake implementations for CUDA custom ops (needed for torch.compile) ---

if (
    _CUDA_AVAILABLE
    and hasattr(torch.ops, "_C_gguf")
    and hasattr(torch.ops._C_gguf, "ggml_dequantize")
):

    @register_fake("_C_gguf::ggml_dequantize")
    def _ggml_dequantize_fake(
        W: torch.Tensor,
        quant_type: int,
        m: torch.SymInt,
        n: torch.SymInt,
        dtype: torch.dtype | None = None,
    ) -> torch.Tensor:
        return torch.empty((m, n), dtype=dtype or torch.float16, device=W.device)

    @register_fake("_C_gguf::ggml_mul_mat_vec_a8")
    def _ggml_mul_mat_vec_a8_fake(
        W: torch.Tensor,
        X: torch.Tensor,
        quant_type: int,
        row: torch.SymInt,
    ) -> torch.Tensor:
        return torch.empty((X.shape[0], row), dtype=X.dtype, device=W.device)

    @register_fake("_C_gguf::ggml_mul_mat_a8")
    def _ggml_mul_mat_a8_fake(
        W: torch.Tensor,
        X: torch.Tensor,
        quant_type: int,
        row: torch.SymInt,
    ) -> torch.Tensor:
        return torch.empty((X.size(0), row), dtype=X.dtype, device=W.device)

    @register_fake("_C_gguf::ggml_moe_a8")
    def _ggml_moe_a8_fake(
        X: torch.Tensor,
        W: torch.Tensor,
        sorted_token_ids: torch.Tensor,
        expert_ids: torch.Tensor,
        num_tokens_post_padded: torch.Tensor,
        quant_type: int,
        row: torch.SymInt,
        top_k: torch.SymInt,
        tokens: torch.SymInt,
    ) -> torch.Tensor:
        return torch.empty((X.size(0) * top_k, row), dtype=X.dtype, device=W.device)


if (
    _CUDA_AVAILABLE
    and hasattr(torch.ops, "_C_gguf")
    and hasattr(torch.ops._C_gguf, "ggml_moe_a8_vec")
):

    @register_fake("_C_gguf::ggml_moe_a8_vec")
    def _ggml_moe_a8_vec_fake(
        X: torch.Tensor,
        W: torch.Tensor,
        topk_ids: torch.Tensor,
        top_k: int,
        quant_type: int,
        row: torch.SymInt,
        tokens: torch.SymInt,
    ) -> torch.Tensor:
        return torch.empty((X.size(0) * top_k, row), dtype=X.dtype, device=W.device)


# --- Public API ---


def ggml_dequantize(
    W: torch.Tensor, quant_type: int, m: int, n: int, dtype: torch.dtype | None
) -> torch.Tensor:
    if _cuda_kernel_available("ggml_dequantize", quant_type):
        return torch.ops._C_gguf.ggml_dequantize(W, quant_type, m, n, dtype)
    return ggml_dequantize_triton(W, quant_type, m, n, dtype)


def ggml_mul_mat_vec_a8(
    W: torch.Tensor,
    X: torch.Tensor,
    quant_type: int,
    row: int,
) -> torch.Tensor:
    from . import iq4nl

    if _CUDA_ENABLED and iq4nl.dense_eligible(W, X, quant_type, row):
        return iq4nl.dense(W, X)
    if _cuda_kernel_available("ggml_mul_mat_vec_a8", quant_type):
        return torch.ops._C_gguf.ggml_mul_mat_vec_a8(W, X, quant_type, row)
    return ggml_mul_mat_a8_triton(W, X, quant_type, row)


def _q6_k_prefill_mfma_enabled(
    W: torch.Tensor, X: torch.Tensor, quant_type: int, row: int
) -> bool:
    if not q6_k_prefill_mfma() or int(quant_type) != GGML_TYPE_Q6_K:
        return False
    if not is_gfx90a_tensor(X) or W.device != X.device:
        return False
    if X.dtype is not torch.bfloat16 or X.dim() not in (2, 3):
        return False
    if W.dtype is not torch.uint8 or W.dim() != 2:
        return False
    if not X.is_contiguous() or not W.is_contiguous():
        return False
    if X.data_ptr() % 16 != 0 or W.data_ptr() % 16 != 0:
        return False
    if X.numel() // X.shape[-1] <= 64:
        return False
    shape = (row, X.shape[-1])
    if shape not in {
        (2560, 6144),
        (512, 2560),
        (640, 2560),
        (6144, 2560),
        (10240, 2560),
        (12288, 2560),
    }:
        return False
    return tuple(W.shape) == (row, X.shape[-1] // 256 * 210)


def ggml_mul_mat_a8(
    W: torch.Tensor,
    X: torch.Tensor,
    quant_type: int,
    row: int,
) -> torch.Tensor:
    if _q6_k_prefill_mfma_enabled(W, X, quant_type, row):
        from .triton.gemm.k_quant.q6_k_prefill import run_q6_k_prefill

        return run_q6_k_prefill(W, X, row)
    if _cuda_gemm_kernel_available("ggml_mul_mat_a8", quant_type):
        return torch.ops._C_gguf.ggml_mul_mat_a8(W, X, quant_type, row)
    return ggml_mul_mat_a8_triton(W, X, quant_type, row)


def ggml_moe_a8(
    X: torch.Tensor,
    W: torch.Tensor,
    sorted_token_ids: torch.Tensor,
    expert_ids: torch.Tensor,
    num_tokens_post_padded: torch.Tensor,
    quant_type: int,
    row: int,
    top_k: int,
    tokens: int,
) -> torch.Tensor:
    # The native grouped kernel expands the 18-byte interleaved IQ4_NL block, so
    # a Q486 plane slab must fall through to the Triton path, whose IQ4_NL
    # consumer has a plane reader.
    if _cuda_gemm_kernel_available("ggml_moe_a8", quant_type) and not (
        int(quant_type) == GGML_TYPE_IQ4_NL and iq4nl_layout(W) == IQ4NL_LAYOUT_PLANES
    ):
        if int(quant_type) == GGML_TYPE_Q2_0:
            require_q2_0_layout(
                W, Q2_LAYOUT_INTERLEAVED, "ggml_moe_a8 native grouped kernel"
            )
        return torch.ops._C_gguf.ggml_moe_a8(
            X,
            W,
            sorted_token_ids,
            expert_ids,
            num_tokens_post_padded,
            quant_type,
            row,
            top_k,
            tokens,
        )
    return ggml_moe_a8_triton(
        X,
        W,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        quant_type,
        row,
        top_k,
        tokens,
    )


def ggml_moe_a8_vec(
    X: torch.Tensor,
    W: torch.Tensor,
    topk_ids: torch.Tensor,
    top_k: int,
    quant_type: int,
    row: int,
    tokens: int,
) -> torch.Tensor:
    # The native vector kernel reads the interleaved 18-byte IQ4_NL block, so a
    # Q486 plane slab must fall through to the Triton path, whose IQ4_NL
    # consumer has a plane reader.
    if _cuda_kernel_available("ggml_moe_a8_vec", quant_type) and not (
        int(quant_type) == GGML_TYPE_IQ4_NL and iq4nl_layout(W) == IQ4NL_LAYOUT_PLANES
    ):
        if int(quant_type) == GGML_TYPE_Q2_0:
            # The native Q2_0 vector kernel expands the 18-byte interleaved
            # block in registers. It cannot read aligned planes.
            require_q2_0_layout(
                W, Q2_LAYOUT_INTERLEAVED, "moe_vec_q native Q2_0 kernel"
            )
        if boolean_setting(
            "VLLM_GGUF_MOE_CLAMP_IDS",
            False,
            legacy_name="VLLM_GSQ_MOE_CLAMP_IDS",
        ):
            # Graph mode: -1 marks dummy/padded routes. The native
            # vec kernel has no sentinel guard, so remap them to 0.
            topk_ids = topk_ids.clamp_min(0)
        return torch.ops._C_gguf.ggml_moe_a8_vec(
            X, W, topk_ids, top_k, quant_type, row, tokens
        )
    from vllm.model_executor.layers.fused_moe.fused_moe import moe_align_block_size

    E = W.shape[0]
    # Alignment and consumer must use the same token-aware BLOCK_M. This is
    # especially important for W2: ``tokens`` is the routed-row count
    # (logical tokens * top_k), so Q2_0 switches to its wider prefill tile.
    # Aligning with the decode default while the consumer uses the prefill
    # tile mismatches expert_ids and sorted_token_ids, producing skipped or
    # wrongly-owned routes.
    block_m = get_triton_moe_block_m(
        quant_type,
        tokens,
        X=X,
        W=W,
        row=row,
        top_k=top_k,
    )
    sorted_token_ids, expert_ids, num_tokens_post_padded = moe_align_block_size(
        topk_ids, block_m, E
    )
    return ggml_moe_a8_triton(
        X,
        W,
        sorted_token_ids,
        expert_ids,
        num_tokens_post_padded,
        quant_type,
        row,
        top_k,
        tokens,
    )


def ggml_moe_get_block_size(
    quant_type: int,
    tokens: int | None = None,
    *,
    X: torch.Tensor | None = None,
    W: torch.Tensor | None = None,
    row: int | None = None,
    top_k: int | None = None,
) -> int:
    if int(quant_type) == GGML_TYPE_IQ4_NL and iq4nl_planes_w2_prefill_enabled(
        X, W, row, top_k, tokens
    ):
        # The native grouped kernel will not run on this slab, so the native
        # block size must not be used to align it.
        return get_triton_moe_block_m(
            quant_type, tokens, X=X, W=W, row=row, top_k=top_k
        )
    if _cuda_gemm_kernel_available("ggml_moe_get_block_size", quant_type):
        return torch.ops._C_gguf.ggml_moe_get_block_size(quant_type)
    return get_triton_moe_block_m(quant_type, tokens, X=X, W=W, row=row, top_k=top_k)


def moe_sum(input: torch.Tensor, output: torch.Tensor) -> None:
    torch.ops._moe_C.moe_sum(input, output)
