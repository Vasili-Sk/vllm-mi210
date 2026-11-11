# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Tests for the MoE fused topk kernel

Run `pytest tests/kernels/moe/test_fused_topk.py`.
"""

from typing import Any

import numpy as np
import pytest
import torch

import vllm._custom_ops as ops
import vllm.envs as envs
from vllm.model_executor.layers.fused_moe.router.fused_topk_bias_router import (
    fused_topk_bias,
)
from vllm.model_executor.layers.fused_moe.router.fused_topk_router import fused_topk
from vllm.platforms import current_platform


def torch_topk(
    gating_output: torch.Tensor,
    topk: int,
    renormalize: bool,
    e_score_correction_bias: torch.Tensor = None,
    scoring_func: str = "softmax",
):
    if scoring_func == "softmax":
        scores = torch.softmax(gating_output.float(), dim=-1)
    else:
        assert scoring_func == "sigmoid"
        scores = torch.sigmoid(gating_output.float())

    if e_score_correction_bias is not None:
        num_experts = gating_output.shape[-1]
        scores_for_choice = scores.view(
            -1, num_experts
        ) + e_score_correction_bias.unsqueeze(0)
        _, topk_ids = torch.topk(scores_for_choice, k=topk, dim=-1)
        topk_weights = scores.gather(1, topk_ids)
    else:
        topk_weights, topk_ids = torch.topk(scores, k=topk, dim=-1)

    if renormalize:
        topk_weights = topk_weights / topk_weights.sum(dim=-1, keepdim=True)

    return topk_weights, topk_ids


@pytest.mark.skipif(
    not current_platform.is_cuda_alike(),
    reason="This test is skipped on non-CUDA platform.",
)
@pytest.mark.parametrize("num_tokens", [1, 33, 56])
@pytest.mark.parametrize("hidden_size", [1024, 2048])
@pytest.mark.parametrize("num_experts", [6, 16])
@pytest.mark.parametrize("topk", [3, 4])
@pytest.mark.parametrize("renormalize", [True, False])
@pytest.mark.parametrize("scoring_func", ["softmax", "sigmoid"])
@pytest.mark.parametrize("dtype", [torch.bfloat16, torch.half, torch.float32])
def test_fused_topk(
    num_tokens: int,
    hidden_size: int,
    num_experts: int,
    topk: int,
    renormalize: bool,
    scoring_func: str,
    dtype: torch.dtype,
):
    torch.manual_seed(0)
    hidden_states = torch.randn((num_tokens, hidden_size), dtype=dtype, device="cuda")
    gating_output = torch.randn((num_tokens, num_experts), dtype=dtype, device="cuda")

    topk_weights_ref, topk_ids_ref = torch_topk(
        gating_output=gating_output,
        topk=topk,
        renormalize=renormalize,
        scoring_func=scoring_func,
    )

    topk_weights, topk_ids, _ = fused_topk(
        hidden_states=hidden_states,
        gating_output=gating_output,
        topk=topk,
        renormalize=renormalize,
        scoring_func=scoring_func,
    )

    torch.testing.assert_close(
        topk_weights_ref.to(torch.float32), topk_weights, atol=1e-2, rtol=1e-2
    )
    torch.testing.assert_close(topk_ids_ref.to(torch.int32), topk_ids, atol=0, rtol=0)


@pytest.mark.skipif(
    not current_platform.is_cuda_alike(),
    reason="This test is skipped on non-CUDA platform.",
)
@pytest.mark.parametrize("num_tokens", [1, 33, 56])
@pytest.mark.parametrize("hidden_size", [1024, 2048])
@pytest.mark.parametrize("num_experts", [6, 16])
@pytest.mark.parametrize("topk", [3, 4])
@pytest.mark.parametrize("renormalize", [True, False])
@pytest.mark.parametrize("scoring_func", ["softmax", "sigmoid"])
@pytest.mark.parametrize("dtype", [torch.bfloat16, torch.half, torch.float32])
def test_fused_topk_bias(
    num_tokens: int,
    hidden_size: int,
    num_experts: int,
    topk: int,
    renormalize: bool,
    scoring_func: str,
    dtype: torch.dtype,
):
    torch.manual_seed(0)
    hidden_states = torch.randn((num_tokens, hidden_size), dtype=dtype, device="cuda")
    gating_output = torch.randn((num_tokens, num_experts), dtype=dtype, device="cuda")
    e_score_correction_bias = torch.randn(
        (num_experts,), dtype=torch.float32, device="cuda"
    )

    topk_weights_ref, topk_ids_ref = torch_topk(
        gating_output=gating_output,
        topk=topk,
        renormalize=renormalize,
        e_score_correction_bias=e_score_correction_bias,
        scoring_func=scoring_func,
    )

    topk_weights, topk_ids = fused_topk_bias(
        hidden_states=hidden_states,
        gating_output=gating_output,
        e_score_correction_bias=e_score_correction_bias,
        topk=topk,
        renormalize=renormalize,
        scoring_func=scoring_func,
    )

    torch.testing.assert_close(
        topk_weights_ref.to(torch.float32), topk_weights, atol=1e-2, rtol=1e-2
    )
    torch.testing.assert_close(topk_ids_ref.to(torch.int32), topk_ids, atol=0, rtol=0)


@pytest.mark.skipif(
    not current_platform.is_cuda_alike(),
    reason="This test is skipped on non-CUDA platform.",
)
@pytest.mark.parametrize("num_experts", [6, 8, 16])
@pytest.mark.parametrize("topk", [3, 4])
@pytest.mark.parametrize("scoring_func", ["softmax", "sigmoid"])
@pytest.mark.parametrize("bad_value", [float("nan"), float("inf")])
@pytest.mark.parametrize("dtype", [torch.bfloat16, torch.half, torch.float32])
def test_fused_topk_nan_inf_clamp(
    num_experts: int,
    topk: int,
    scoring_func: str,
    bad_value: float,
    dtype: torch.dtype,
):
    """Regression test for the NaN/Inf clamp in topk_softmax_kernels.cu.

    Degenerate hidden states (e.g., from CUDA graph padding) can produce
    NaN/Inf gating logits. Without the clamp, softmax/sigmoid outputs are
    NaN and the argmax loop picks expert 0 for every top-k slot (since
    "NaN > NaN" is false per IEEE 754), yielding duplicate expert IDs that
    crash downstream MoE sort kernels. The fix clamps NaN/Inf to 0 before
    argmax so index tie-breaking selects unique experts [0, 1, ..., k-1].
    """
    torch.manual_seed(0)
    num_tokens = 4
    hidden_size = 1024
    hidden_states = torch.randn((num_tokens, hidden_size), dtype=dtype, device="cuda")

    # Row 0: all normal. Rows 1-3: fully poisoned with NaN or Inf.
    gating_output = torch.randn((num_tokens, num_experts), dtype=dtype, device="cuda")
    gating_output[1:, :] = bad_value

    topk_weights, topk_ids, _ = fused_topk(
        hidden_states=hidden_states,
        gating_output=gating_output,
        topk=topk,
        renormalize=False,
        scoring_func=scoring_func,
    )

    # Normal row must still match the torch reference.
    ref_weights, ref_ids = torch_topk(
        gating_output=gating_output[:1],
        topk=topk,
        renormalize=False,
        scoring_func=scoring_func,
    )
    torch.testing.assert_close(
        ref_weights.to(torch.float32), topk_weights[:1], atol=1e-2, rtol=1e-2
    )
    torch.testing.assert_close(ref_ids.to(torch.int32), topk_ids[:1], atol=0, rtol=0)

    # Poisoned rows: IDs must be unique (no duplicates) and weights must be
    # finite (no NaN/Inf propagation into downstream MoE kernels).
    for row in range(1, num_tokens):
        row_ids = topk_ids[row]
        assert row_ids.unique().numel() == topk, (
            f"Row {row} has duplicate expert IDs {row_ids.tolist()} "
            f"(bad_value={bad_value}, scoring_func={scoring_func})"
        )
        assert torch.isfinite(topk_weights[row]).all(), (
            f"Row {row} has non-finite weights {topk_weights[row].tolist()} "
            f"(bad_value={bad_value}, scoring_func={scoring_func})"
        )


@pytest.mark.skipif(
    not current_platform.is_cuda_alike(),
    reason="This test is skipped on non-CUDA platform.",
)
@pytest.mark.parametrize("num_experts", [6, 8, 16])
@pytest.mark.parametrize("topk", [3, 4])
@pytest.mark.parametrize("scoring_func", ["softmax", "sigmoid"])
@pytest.mark.parametrize("bad_value", [float("nan"), float("inf")])
@pytest.mark.parametrize("dtype", [torch.bfloat16, torch.half, torch.float32])
def test_fused_topk_bias_nan_inf_clamp(
    num_experts: int,
    topk: int,
    scoring_func: str,
    bad_value: float,
    dtype: torch.dtype,
):
    """Regression test: NaN/Inf in gating logits must not produce duplicate
    expert IDs or non-finite weights when e_score_correction_bias is present.

    Same scenario as test_fused_topk_nan_inf_clamp but exercising the bias
    path (fused_topk_bias) so the fix in topk_softmax_kernels.cu is covered
    for that entry point as well.
    """
    torch.manual_seed(0)
    num_tokens = 4
    hidden_size = 1024
    hidden_states = torch.randn((num_tokens, hidden_size), dtype=dtype, device="cuda")
    e_score_correction_bias = torch.randn(
        (num_experts,), dtype=torch.float32, device="cuda"
    )

    gating_output = torch.randn((num_tokens, num_experts), dtype=dtype, device="cuda")
    gating_output[1:, :] = bad_value

    topk_weights, topk_ids = fused_topk_bias(
        hidden_states=hidden_states,
        gating_output=gating_output,
        e_score_correction_bias=e_score_correction_bias,
        topk=topk,
        renormalize=False,
        scoring_func=scoring_func,
    )

    # Normal row must still match the torch reference.
    ref_weights, ref_ids = torch_topk(
        gating_output=gating_output[:1],
        topk=topk,
        renormalize=False,
        e_score_correction_bias=e_score_correction_bias,
        scoring_func=scoring_func,
    )
    torch.testing.assert_close(
        ref_weights.to(torch.float32), topk_weights[:1], atol=1e-2, rtol=1e-2
    )
    torch.testing.assert_close(ref_ids.to(torch.int32), topk_ids[:1], atol=0, rtol=0)

    # Poisoned rows: IDs must be unique (no duplicates) and weights must be
    # finite (no NaN/Inf propagation into downstream MoE kernels).
    for row in range(1, num_tokens):
        row_ids = topk_ids[row]
        assert row_ids.unique().numel() == topk, (
            f"Row {row} has duplicate expert IDs {row_ids.tolist()} "
            f"(bad_value={bad_value}, scoring_func={scoring_func})"
        )
        assert torch.isfinite(topk_weights[row]).all(), (
            f"Row {row} has non-finite weights {topk_weights[row].tolist()} "
            f"(bad_value={bad_value}, scoring_func={scoring_func})"
        )


def _is_gfx90a() -> bool:
    if not current_platform.is_rocm() or not torch.cuda.is_available():
        return False
    properties = torch.cuda.get_device_properties(0)
    return getattr(properties, "gcnArchName", "").startswith("gfx90a")


@pytest.mark.parametrize(
    ("value", "expected"),
    [(None, True), ("0", False), ("1", True), ("true", True), ("invalid", False)],
)
def test_qwen38_top10_environment_default(
    value: str | None, expected: bool, monkeypatch: pytest.MonkeyPatch
):
    name = "VLLM_ROCM_QWEN38_TOP10"
    if value is None:
        monkeypatch.delenv(name, raising=False)
    else:
        monkeypatch.setenv(name, value)
    assert envs.environment_variables[name]() is expected


def _selected_only_top10_reference(
    logits: torch.Tensor,
) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor]:
    if logits.dtype == torch.bfloat16:
        bits = logits.view(torch.uint16).cpu().numpy().astype(np.uint32)
        canonical = np.where((bits & 0x7FFF) == 0, 0, bits)
        is_nan = ((canonical & 0x7F80) == 0x7F80) & ((canonical & 0x007F) != 0)
        ordered = np.where(
            (canonical & 0x8000) != 0,
            (~canonical) & 0xFFFF,
            canonical ^ 0x8000,
        )
        rank = ordered - 0x7F + 2
        rank = np.where(canonical == 0xFF80, 0, rank)
        rank = np.where(is_nan, 1, rank).astype(np.uint64)
        selected_bias = 0x7F
        selected_mask = 0xFFFF
        selected_sign = 0x8000
    else:
        assert logits.dtype == torch.float32
        bits = logits.view(torch.uint32).cpu().numpy().astype(np.uint64)
        canonical = np.where((bits & 0x7FFFFFFF) == 0, 0, bits)
        is_nan = ((canonical & 0x7F800000) == 0x7F800000) & (
            (canonical & 0x007FFFFF) != 0
        )
        ordered = np.where(
            (canonical & 0x80000000) != 0,
            (~canonical) & 0xFFFFFFFF,
            canonical ^ 0x80000000,
        )
        rank = ordered - 0x007FFFFF + 2
        rank = np.where(canonical == 0xFF800000, 0, rank)
        rank = np.where(is_nan, 1, rank).astype(np.uint64)
        selected_bias = 0x007FFFFF
        selected_mask = 0xFFFFFFFF
        selected_sign = 0x80000000

    expert = np.arange(512, dtype=np.uint64)[None, :]
    keys = (rank << 9) | (511 - expert)
    ids = np.argsort(keys, axis=1)[:, -10:][:, ::-1].copy().astype(np.int32)
    selected_rank = np.take_along_axis(rank, ids, axis=1)
    selected_ordered = selected_rank + selected_bias - 2
    selected_bits = np.where(
        (selected_ordered & selected_sign) != 0,
        selected_ordered ^ selected_sign,
        (~selected_ordered) & selected_mask,
    ).astype(np.uint32)
    if logits.dtype == torch.bfloat16:
        selected_bits <<= 16
    selected = selected_bits.view(np.float32)
    selected = np.where(selected_rank == 0, -np.inf, selected)
    selected = np.where(selected_rank == 1, -np.finfo(np.float32).max, selected)
    weights = torch.softmax(torch.from_numpy(selected.copy()), dim=1)
    ids_tensor = torch.from_numpy(ids)
    rows = torch.arange(logits.shape[0], dtype=torch.int32)[:, None]
    slots = torch.arange(10, dtype=torch.int32)[None, :]
    token_expert_indices = slots * logits.shape[0] + rows
    return weights, ids_tensor, token_expert_indices


def _independent_selected_only_top10_reference(
    logits: torch.Tensor,
) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor]:
    values = logits.float().cpu().numpy()
    ids = np.empty((values.shape[0], 10), dtype=np.int32)
    selected = np.empty((values.shape[0], 10), dtype=np.float32)
    for row_index, row in enumerate(values):

        def order_key(
            expert: int, row_values: np.ndarray = row
        ) -> tuple[int, float, int]:
            value = float(row_values[expert])
            if np.isnan(value):
                return (1, 0.0, -expert)
            if np.isneginf(value):
                return (0, 0.0, -expert)
            return (2, value, -expert)

        row_ids = sorted(range(512), key=order_key, reverse=True)[:10]
        ids[row_index] = row_ids
        row_selected = row[row_ids].astype(np.float32, copy=True)
        row_selected[np.isnan(row_selected)] = -np.finfo(np.float32).max
        selected[row_index] = row_selected

    weights = torch.softmax(torch.from_numpy(selected), dim=1)
    ids_tensor = torch.from_numpy(ids)
    rows = torch.arange(logits.shape[0], dtype=torch.int32)[:, None]
    slots = torch.arange(10, dtype=torch.int32)[None, :]
    token_expert_indices = slots * logits.shape[0] + rows
    return weights, ids_tensor, token_expert_indices


def _run_topk_softmax(
    logits: torch.Tensor,
    *,
    renormalize: bool = True,
    topk: int = 10,
    indices_dtype: torch.dtype = torch.int32,
    bias: torch.Tensor | None = None,
    is_padding: torch.Tensor | None = None,
) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor]:
    rows = logits.shape[0]
    weights = torch.empty((rows, topk), dtype=torch.float32, device="cuda")
    ids = torch.empty((rows, topk), dtype=indices_dtype, device="cuda")
    token_expert_indices = torch.empty((rows, topk), dtype=torch.int32, device="cuda")
    ops.topk_softmax(
        weights,
        ids,
        token_expert_indices,
        logits,
        renormalize,
        bias,
        is_padding,
    )
    return weights, ids, token_expert_indices


def _assert_qwen38_special_values(logits: torch.Tensor) -> None:
    weights, ids, token_expert_indices = _run_topk_softmax(logits)
    ref_weights, ref_ids, ref_token_expert_indices = _selected_only_top10_reference(
        logits
    )
    independent = _independent_selected_only_top10_reference(logits)

    actual_outputs = (weights.cpu(), ids.cpu(), token_expert_indices.cpu())
    reference_outputs = (ref_weights, ref_ids, ref_token_expert_indices)
    for actual, expected in zip(actual_outputs, reference_outputs):
        torch.testing.assert_close(
            actual, expected, atol=5e-7, rtol=1e-6, equal_nan=True
        )
    for actual, expected in zip(actual_outputs, independent):
        torch.testing.assert_close(
            actual, expected, atol=5e-7, rtol=1e-6, equal_nan=True
        )
    assert actual_outputs[1][4].tolist() == list(range(10))
    assert actual_outputs[1][8].tolist() == list(range(1, 11))
    torch.testing.assert_close(
        actual_outputs[0][4], torch.full((10,), 0.1), atol=0, rtol=0
    )


_QWEN38_TOP10_SHAPES = sorted(
    set(range(1, 9))
    | {
        11,
        12,
        15,
        263,
        264,
        512,
        576,
        577,
        640,
        720,
        721,
        800,
        1424,
        1425,
        2048,
        3072,
        3073,
        4097,
        6144,
        6145,
        8192,
    }
)


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
@pytest.mark.parametrize("dtype", [torch.bfloat16, torch.float32])
@pytest.mark.parametrize("rows", _QWEN38_TOP10_SHAPES)
def test_qwen38_selected_only_top10(
    rows: int, dtype: torch.dtype, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "1")
    torch.manual_seed(rows)
    logits = torch.randn((rows, 512), dtype=dtype, device="cuda")

    weights, ids, token_expert_indices = _run_topk_softmax(logits)
    ref_weights, ref_ids, ref_token_expert_indices = _selected_only_top10_reference(
        logits
    )
    actual_weights = weights.cpu()
    actual_ids = ids.cpu()
    actual_token_expert_indices = token_expert_indices.cpu()

    assert torch.equal(actual_ids, ref_ids)
    assert torch.equal(actual_token_expert_indices, ref_token_expert_indices)
    assert torch.equal(torch.isnan(actual_weights), torch.isnan(ref_weights))
    finite = torch.isfinite(ref_weights)
    difference = (actual_weights - ref_weights).abs()
    assert difference[finite].max().item() <= 5e-7
    assert (
        torch.linalg.vector_norm((actual_weights - ref_weights)[finite].double())
        / torch.linalg.vector_norm(ref_weights[finite].double())
        <= 1e-6
    )
    finite_rows = torch.isfinite(ref_weights).all(dim=1)
    assert (actual_weights.sum(dim=1)[finite_rows] - 1).abs().max().item() <= 1e-6

    sampled_rows = sorted({0, rows // 2, rows - 1})
    sampled_logits = logits[sampled_rows]
    semantic_weights, semantic_ids, _ = _independent_selected_only_top10_reference(
        sampled_logits
    )
    torch.testing.assert_close(
        actual_weights[sampled_rows], semantic_weights, atol=5e-7, rtol=1e-6
    )
    assert torch.equal(actual_ids[sampled_rows], semantic_ids)
    sampled_row_tensor = torch.tensor(sampled_rows, dtype=torch.int32)[:, None]
    slots = torch.arange(10, dtype=torch.int32)[None, :]
    expected_sources = slots * rows + sampled_row_tensor
    assert torch.equal(actual_token_expert_indices[sampled_rows], expected_sources)


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
def test_qwen38_selected_only_top10_special_values(
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "true")
    bits = torch.zeros((9, 512), dtype=torch.uint16)
    bits[0].fill_(0x3FA0)
    bits[1, 0::2] = 0x8000
    bits[1, 1::2] = 0x0000
    bits[2].fill_(0x7F80)
    bits[3].fill_(0xFF80)
    bits[4].fill_(0x7FC1)
    bits[5, :20] = 0x7F80
    bits[5, 20:40] = 0x7FC1
    bits[5, 40:] = 0xFF80
    bits[6] = torch.arange(512, dtype=torch.int32).to(torch.uint16)
    bits[7] = torch.arange(512, dtype=torch.int32).flip(0).to(torch.uint16)
    bits[8].fill_(0x7FC1)
    bits[8, 0] = 0xFF80
    _assert_qwen38_special_values(bits.view(torch.bfloat16).cuda())


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
def test_qwen38_selected_only_top10_fp32_special_values(
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "true")
    bits = torch.zeros((9, 512), dtype=torch.uint32)
    bits[0].fill_(0x3FA00000)
    bits[1, 0::2] = 0x80000000
    bits[1, 1::2] = 0x00000000
    bits[2].fill_(0x7F800000)
    bits[3].fill_(0xFF800000)
    bits[4].fill_(0x7FC00001)
    bits[5, :20] = 0x7F800000
    bits[5, 20:40] = 0x7FC00001
    bits[5, 40:] = 0xFF800000
    adjacent = torch.arange(512, dtype=torch.int64) + 0x3F800000
    bits[6] = adjacent.to(torch.uint32)
    bits[7] = adjacent.flip(0).to(torch.uint32)
    bits[8].fill_(0x7FC00001)
    bits[8, 0] = 0xFF800000
    _assert_qwen38_special_values(bits.view(torch.float32).cuda())


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
@pytest.mark.parametrize("dtype", [torch.bfloat16, torch.float32])
@pytest.mark.parametrize("rows", [1, 2048])
def test_qwen38_selected_only_top10_matches_original_finite(
    rows: int, dtype: torch.dtype, monkeypatch: pytest.MonkeyPatch
):
    torch.manual_seed(31 + rows)
    logits = torch.randn((rows, 512), dtype=dtype, device="cuda")

    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "0")
    original = _run_topk_softmax(logits)
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "1")
    candidate = _run_topk_softmax(logits)

    assert torch.equal(candidate[1], original[1])
    assert torch.equal(candidate[2], original[2])
    assert torch.equal(torch.isnan(candidate[0]), torch.isnan(original[0]))
    difference = (candidate[0] - original[0]).abs()
    assert difference.max().item() <= 5e-7
    assert (
        torch.linalg.vector_norm(difference.double())
        / torch.linalg.vector_norm(original[0].double())
        <= 1e-6
    )
    assert (candidate[0].sum(dim=1) - 1).abs().max().item() <= 1e-6


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
@pytest.mark.parametrize(
    ("case", "error"),
    [
        ("shape", "is_padding size mismatch"),
        ("dtype", "is_padding tensor must be bool"),
        ("contiguity", "is_padding tensor must be contiguous"),
        ("device", "is_padding must be a CUDA tensor"),
    ],
)
def test_qwen38_fp32_rejects_malformed_padding(
    case: str, error: str, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "1")
    logits = torch.randn((8, 512), dtype=torch.float32, device="cuda")
    if case == "shape":
        padding = torch.zeros(9, dtype=torch.bool, device="cuda")
    elif case == "dtype":
        padding = torch.zeros(8, dtype=torch.int32, device="cuda")
    elif case == "contiguity":
        padding = torch.zeros((8, 2), dtype=torch.bool, device="cuda")[:, 0]
        assert not padding.is_contiguous()
    else:
        padding = torch.zeros(8, dtype=torch.bool, device="cpu")

    with pytest.raises(RuntimeError, match=error):
        _run_topk_softmax(logits, is_padding=padding)


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
@pytest.mark.parametrize("flag", ["0", "1"])
@pytest.mark.parametrize(
    "cpu_tensor",
    [
        "gating_output",
        "topk_weights",
        "topk_indices",
        "token_expert_indices",
        "bias",
        "is_padding",
    ],
)
def test_topk_softmax_rejects_cpu_tensor_before_dispatch(
    cpu_tensor: str, flag: str, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", flag)
    rows = 8
    tensors = {
        "gating_output": torch.randn((rows, 512), dtype=torch.float32, device="cuda"),
        "topk_weights": torch.empty((rows, 10), dtype=torch.float32, device="cuda"),
        "topk_indices": torch.empty((rows, 10), dtype=torch.int32, device="cuda"),
        "token_expert_indices": torch.empty(
            (rows, 10), dtype=torch.int32, device="cuda"
        ),
        "bias": torch.zeros(512, dtype=torch.float32, device="cuda"),
        "is_padding": torch.zeros(rows, dtype=torch.bool, device="cuda"),
    }
    tensors[cpu_tensor] = tensors[cpu_tensor].cpu()

    with pytest.raises(
        RuntimeError, match=rf"topk_softmax: {cpu_tensor} must be a CUDA tensor"
    ):
        ops.topk_softmax(
            tensors["topk_weights"],
            tensors["topk_indices"],
            tensors["token_expert_indices"],
            tensors["gating_output"],
            True,
            e_score_correction_bias=tensors["bias"],
            is_padding=tensors["is_padding"],
        )


@pytest.mark.skipif(
    not _is_gfx90a() or current_platform.device_count() < 2,
    reason="Requires at least two ROCm gfx90a devices",
)
@pytest.mark.parametrize(
    "other_device_tensor",
    ["topk_weights", "topk_indices", "token_expert_indices", "bias", "is_padding"],
)
def test_topk_softmax_rejects_other_cuda_device_before_dispatch(
    other_device_tensor: str, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "1")
    rows = 8
    tensors = {
        "gating_output": torch.randn((rows, 512), dtype=torch.float32, device="cuda:0"),
        "topk_weights": torch.empty((rows, 10), dtype=torch.float32, device="cuda:0"),
        "topk_indices": torch.empty((rows, 10), dtype=torch.int32, device="cuda:0"),
        "token_expert_indices": torch.empty(
            (rows, 10), dtype=torch.int32, device="cuda:0"
        ),
        "bias": torch.zeros(512, dtype=torch.float32, device="cuda:0"),
        "is_padding": torch.zeros(rows, dtype=torch.bool, device="cuda:0"),
    }
    tensors[other_device_tensor] = tensors[other_device_tensor].to("cuda:1")

    with pytest.raises(RuntimeError, match="must be on the same CUDA device"):
        ops.topk_softmax(
            tensors["topk_weights"],
            tensors["topk_indices"],
            tensors["token_expert_indices"],
            tensors["gating_output"],
            True,
            e_score_correction_bias=tensors["bias"],
            is_padding=tensors["is_padding"],
        )


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
def test_qwen38_fp32_padding_mask(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "1")
    torch.manual_seed(37)
    logits = torch.randn((8, 512), dtype=torch.float32, device="cuda")
    padding = torch.tensor(
        [False, True, False, True, False, False, True, False],
        dtype=torch.bool,
        device="cuda",
    )

    weights, ids, token_expert_indices = _run_topk_softmax(logits, is_padding=padding)
    ref_weights, ref_ids, ref_token_expert_indices = (
        _independent_selected_only_top10_reference(logits)
    )
    ref_ids[padding.cpu()] = -1

    assert torch.equal(ids.cpu(), ref_ids)
    assert torch.equal(token_expert_indices.cpu(), ref_token_expert_indices)
    torch.testing.assert_close(
        weights.cpu(), ref_weights, atol=5e-7, rtol=1e-6, equal_nan=True
    )


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
def test_qwen38_top10_flag_defaults_on(monkeypatch: pytest.MonkeyPatch):
    bits = torch.full((1, 512), 0x7FC00001, dtype=torch.uint32)
    logits = bits.view(torch.float32).cuda()

    monkeypatch.delenv("VLLM_ROCM_QWEN38_TOP10", raising=False)
    default = _run_topk_softmax(logits)
    torch.testing.assert_close(
        default[0].cpu(), torch.full((1, 10), 0.1), atol=0, rtol=0
    )
    assert default[1].cpu().tolist() == [list(range(10))]

    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "0")
    fallback = _run_topk_softmax(logits)
    assert not torch.equal(default[0], fallback[0])


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
@pytest.mark.parametrize("flag", ["0", "invalid"])
def test_qwen38_top10_flag_off_preserves_fallback(
    flag: str, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", flag)
    torch.manual_seed(17)
    logits = torch.randn((8, 512), dtype=torch.bfloat16, device="cuda")
    actual = _run_topk_softmax(logits)

    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "0")
    expected = _run_topk_softmax(logits)
    for actual_tensor, expected_tensor in zip(actual, expected):
        assert torch.equal(actual_tensor, expected_tensor)


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
@pytest.mark.parametrize(
    "case",
    [
        "renormalize",
        "dtype",
        "topk",
        "indices_dtype",
        "bias",
        "padding",
        "alignment",
    ],
)
def test_qwen38_top10_nonmatching_contract_uses_fallback(
    case: str, monkeypatch: pytest.MonkeyPatch
):
    torch.manual_seed(19)
    logits = torch.randn((8, 512), dtype=torch.bfloat16, device="cuda")
    kwargs: dict[str, Any] = {}
    if case == "renormalize":
        kwargs["renormalize"] = False
    elif case == "dtype":
        logits = logits.half()
    elif case == "topk":
        kwargs["topk"] = 9
    elif case == "indices_dtype":
        kwargs["indices_dtype"] = torch.int64
    elif case == "bias":
        kwargs["bias"] = torch.zeros(512, dtype=torch.float32, device="cuda")
    elif case == "padding":
        kwargs["is_padding"] = torch.zeros(8, dtype=torch.bool, device="cuda")
    else:
        storage = torch.randn(8 * 512 + 1, dtype=torch.bfloat16, device="cuda")
        logits = storage[1:].view(8, 512)
        assert logits.is_contiguous() and logits.data_ptr() % 16 != 0

    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "0")
    expected = _run_topk_softmax(logits, **kwargs)
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "1")
    actual = _run_topk_softmax(logits, **kwargs)
    for actual_tensor, expected_tensor in zip(actual, expected):
        assert torch.equal(actual_tensor, expected_tensor)


@pytest.mark.skipif(not _is_gfx90a(), reason="Requires ROCm gfx90a")
@pytest.mark.parametrize("dtype", [torch.bfloat16, torch.float32])
def test_qwen38_top10_is_deterministic(
    dtype: torch.dtype, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("VLLM_ROCM_QWEN38_TOP10", "1")
    torch.manual_seed(23)
    logits = torch.randn((15, 512), dtype=dtype, device="cuda")
    expected = tuple(tensor.clone() for tensor in _run_topk_softmax(logits))
    for _ in range(99):
        actual = _run_topk_softmax(logits)
        for actual_tensor, expected_tensor in zip(actual, expected):
            assert torch.equal(actual_tensor, expected_tensor)
