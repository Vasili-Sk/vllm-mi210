# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

import os
import subprocess
import sys
from types import SimpleNamespace

import pytest
import torch

from vllm_gguf_plugin import ops, settings
from vllm_gguf_plugin.quantization import fused_moe
from vllm_gguf_plugin.triton.fused_moe import utils as moe_utils
from vllm_gguf_plugin.triton.fused_moe import standard_quant
from vllm_gguf_plugin.triton.fused_moe.iq_quant import (
    iq2_s,
    iq3_s,
    iq3_xxs,
    iq4_nl,
    iq4_xs,
)
from vllm_gguf_plugin.triton.gemm.k_quant.q6_k_prefill import SHAPE_GEOMETRY
from vllm_gguf_plugin.triton.gemm.utils import (
    GGML_TYPE_IQ2_S,
    GGML_TYPE_IQ3_S,
    GGML_TYPE_IQ3_XXS,
    GGML_TYPE_IQ4_NL,
    GGML_TYPE_IQ4_XS,
    GGML_TYPE_Q2_0,
    GGML_TYPE_Q6_K,
)


class FakeTensor:
    def __init__(
        self,
        shape,
        dtype,
        *,
        device="cuda:0",
        contiguous=True,
        pointer=0,
    ):
        self.shape = torch.Size(shape)
        self.dtype = dtype
        self.device = torch.device(device)
        self.is_cuda = self.device.type == "cuda"
        self._contiguous = contiguous
        self._pointer = pointer

    def dim(self):
        return len(self.shape)

    def numel(self):
        return self.shape.numel()

    def is_contiguous(self):
        return self._contiguous

    def data_ptr(self):
        return self._pointer


_CANONICAL_MFMA_FLAGS = [
    "VLLM_GGUF_Q6K_PREFILL_MFMA",
    "VLLM_GGUF_IQ2S_PREFILL_MFMA",
    "VLLM_GGUF_IQ3XXS_PREFILL_MFMA",
    "VLLM_GGUF_IQ3S_PREFILL_MFMA",
    "VLLM_GGUF_IQ4XS_PREFILL_MFMA",
    "VLLM_GGUF_MOE_Q2_PACK",
    "VLLM_GGUF_IQ4NL_W2_PREFILL_MFMA",
]
_LEGACY_MFMA_FLAGS = [name.replace("VLLM_GGUF_", "VLLM_GSQ_")
                      for name in _CANONICAL_MFMA_FLAGS]
_MFMA_READERS = [
    "q6_k_prefill_mfma",
    "iq2_s_prefill_mfma",
    "iq3_xxs_prefill_mfma",
    "iq3_s_prefill_mfma",
    "iq4_xs_prefill_mfma",
    "q2_0_w2_packed",
    "iq4_nl_w2_prefill_mfma",
]


def _isolated_settings_code(after_import: str) -> str:
    return (
        "import importlib.util,os,sys;"
        f"s=importlib.util.spec_from_file_location('isolated_settings',"
        f"{settings.__file__!r});"
        "m=importlib.util.module_from_spec(s);sys.modules[s.name]=m;"
        "s.loader.exec_module(m);"
        f"r={_MFMA_READERS!r};"
        "print(' '.join(str(int(getattr(m,n)())) for n in r));"
        f"{after_import};"
        "print(' '.join(str(int(getattr(m,n)())) for n in r))"
    )


@pytest.mark.parametrize(
    "canonical,legacy,expected",
    [
        (None, None, "1"),
        ("true", None, "1"),
        ("false", None, "0"),
        (None, "1", "1"),
        ("0", "1", "0"),
    ],
    ids=[
        "default-on",
        "canonical-true",
        "canonical-false",
        "legacy-alias",
        "precedence",
    ],
)
def test_mfma_flags_are_normalized_once_at_import(
    canonical, legacy, expected
):
    env = os.environ.copy()
    for name in _CANONICAL_MFMA_FLAGS + _LEGACY_MFMA_FLAGS:
        env.pop(name, None)
    for name in _CANONICAL_MFMA_FLAGS:
        if canonical is not None:
            env[name] = canonical
    for name in _LEGACY_MFMA_FLAGS:
        if legacy is not None:
            env[name] = legacy
    replacement = "0" if expected == "1" else "1"
    after_import = (
        f"[(os.environ.__setitem__(n,{replacement!r})) for n in "
        f"{_CANONICAL_MFMA_FLAGS + _LEGACY_MFMA_FLAGS!r}]"
    )
    result = subprocess.run(
        [sys.executable, "-c", _isolated_settings_code(after_import)],
        env=env,
        check=True,
        text=True,
        capture_output=True,
    )
    expected_line = " ".join([expected] * len(_MFMA_READERS))
    assert result.stdout.splitlines() == [expected_line, expected_line]


def test_dispatch_and_route_metadata_share_cached_flag_readers():
    assert ops.q6_k_prefill_mfma is settings.q6_k_prefill_mfma
    assert moe_utils.iq2_s_prefill_mfma is settings.iq2_s_prefill_mfma
    assert moe_utils.iq3_xxs_prefill_mfma is settings.iq3_xxs_prefill_mfma
    assert moe_utils.iq3_s_prefill_mfma is settings.iq3_s_prefill_mfma
    assert moe_utils.iq4_xs_prefill_mfma is settings.iq4_xs_prefill_mfma
    assert moe_utils.q2_0_w2_packed is settings.q2_0_w2_packed
    assert (
        moe_utils.iq4_nl_w2_prefill_mfma
        is settings.iq4_nl_w2_prefill_mfma
    )


def test_all_seven_prefill_kill_switches_default_on():
    assert all(getattr(settings, name)() for name in _MFMA_READERS)


@pytest.mark.parametrize("name", _CANONICAL_MFMA_FLAGS)
def test_invalid_mfma_flag_fails_during_import(name):
    env = os.environ.copy()
    for flag in _CANONICAL_MFMA_FLAGS + _LEGACY_MFMA_FLAGS:
        env.pop(flag, None)
    env[name] = "invalid"
    result = subprocess.run(
        [sys.executable, "-c", _isolated_settings_code("None")],
        env=env,
        text=True,
        capture_output=True,
    )
    assert result.returncode != 0
    assert f"{name} must be 0, 1, false, or true" in result.stderr


@pytest.mark.parametrize(
    "flag_name,guard,quant_type,packed,expected_block",
    [
        ("iq2_s_prefill_mfma", moe_utils.iq2_s_prefill_mfma_enabled,
         GGML_TYPE_IQ2_S, 820, 16),
        ("iq3_xxs_prefill_mfma", moe_utils.iq3_xxs_prefill_mfma_enabled,
         GGML_TYPE_IQ3_XXS, 980, 64),
        ("iq3_s_prefill_mfma", moe_utils.iq3_s_prefill_mfma_enabled,
         GGML_TYPE_IQ3_S, 1100, 16),
        ("iq4_xs_prefill_mfma", moe_utils.iq4_xs_prefill_mfma_enabled,
         GGML_TYPE_IQ4_XS, 1360, 16),
    ],
)
def test_w1_guards_and_alignment(
    monkeypatch, flag_name, guard, quant_type, packed, expected_block
):
    monkeypatch.setattr(moe_utils, flag_name, lambda: True)
    monkeypatch.setattr(moe_utils, "is_gfx90a_tensor", lambda _tensor: True)
    x = FakeTensor((2048, 2560), torch.bfloat16)
    w = FakeTensor((512, 1280, packed), torch.uint8)
    assert guard(x, w, 1280, 10, 2048)
    assert moe_utils.get_triton_moe_block_m(
        quant_type, 2048, X=x, W=w, row=1280, top_k=10
    ) == expected_block
    assert not guard(FakeTensor((64, 2560), torch.bfloat16), w, 1280, 10, 64)
    assert not guard(x, w, 1280, 9, 2048)
    assert not guard(
        FakeTensor((2048, 2560), torch.bfloat16, contiguous=False),
        w,
        1280,
        10,
        2048,
    )


@pytest.mark.parametrize(
    "module,guard_name,kernel_name,block_m,warps",
    [
        (iq2_s, "iq2_s_prefill_mfma_enabled",
         "iq2_s_prefill_mfma_grouped_kernel", 16, 4),
        (iq3_xxs, "iq3_xxs_prefill_mfma_enabled",
         "iq3_xxs_prefill_mfma_kernel", 64, 4),
        (iq3_s, "iq3_s_prefill_mfma_enabled",
         "iq3_s_prefill_mfma_kernel", 16, 1),
        (iq4_xs, "iq4_xs_prefill_mfma_enabled",
         "iq4_xs_prefill_mfma_kernel", 16, 4),
    ],
)
def test_w1_dispatch_selects_only_prefill_kernel(
    monkeypatch, module, guard_name, kernel_name, block_m, warps
):
    monkeypatch.setattr(module, guard_name, lambda *_args: True)
    if hasattr(module, "get_triton_moe_block_m"):
        monkeypatch.setattr(module, "get_triton_moe_block_m", lambda *_a, **_k: block_m)
    calls = []
    monkeypatch.setattr(
        module,
        "_run_kernel",
        lambda kernel, *_args, **kwargs: calls.append((kernel, kwargs)) or "ok",
    )
    entry = getattr(module, f"ggml_moe_{module.__name__.rsplit('.', 1)[-1]}_triton")
    assert entry(*([SimpleNamespace()] * 5), 1280, 10, 2048) == "ok"
    kernel, geometry = calls.pop()
    assert kernel is getattr(module, kernel_name)
    assert geometry["block_m"] == block_m
    assert geometry["num_warps"] == warps
    assert geometry["strict_metadata"] is True


@pytest.mark.parametrize("w1_block,w2_block", [(16, 4), (4, 16)])
def test_fused_moe_realigns_w1_and_w2_independently(
    monkeypatch, w1_block, w2_block
):
    x = torch.empty((65, 8), dtype=torch.bfloat16)
    w1 = torch.empty((1, 16, 1), dtype=torch.uint8)
    w2 = torch.empty((1, 8, 1), dtype=torch.uint8)
    topk_weights = torch.ones((65, 2), dtype=torch.float32)
    topk_ids = torch.zeros((65, 2), dtype=torch.int32)
    alignments = []

    def align(ids, block_size, experts):
        alignments.append(block_size)
        blocks = 9 if block_size == 16 else 33
        return (
            torch.empty((blocks * block_size,), dtype=torch.int32),
            torch.empty((blocks,), dtype=torch.int32),
            torch.empty((1,), dtype=torch.int32),
        )

    import vllm.model_executor.layers.fused_moe.fused_moe as vllm_fused_moe

    monkeypatch.setattr(vllm_fused_moe, "moe_align_block_size", align)
    blocks = iter((w1_block, w2_block))
    monkeypatch.setattr(
        ops, "ggml_moe_get_block_size", lambda *_args, **_kwargs: next(blocks)
    )
    calls = []

    def moe_call(_x, _w, *_args):
        width = 16 if not calls else 8
        calls.append(width)
        return torch.empty((130, width), dtype=torch.bfloat16)

    monkeypatch.setattr(ops, "ggml_moe_a8", moe_call)
    monkeypatch.setattr(
        fused_moe, "apply_moe_activation", lambda _act, out, _inp: out.zero_()
    )
    monkeypatch.setattr(ops, "moe_sum", lambda inp, out: out.copy_(inp.sum(dim=1)))
    monkeypatch.setattr(
        fused_moe,
        "TRITON_MOE_SUPPORTED_TYPES",
        frozenset({GGML_TYPE_IQ2_S, GGML_TYPE_IQ4_NL}),
    )

    result = fused_moe._fused_moe_gguf(
        x,
        w1,
        w2,
        topk_weights,
        topk_ids,
        GGML_TYPE_IQ2_S,
        GGML_TYPE_IQ4_NL,
        "silu",
    )
    assert result.shape == x.shape
    assert alignments == [w1_block, w2_block]
    assert calls == [16, 8]


@pytest.mark.parametrize(
    "module,guard_name,entry_name,old_kernel_name",
    [
        (iq2_s, "iq2_s_prefill_mfma_enabled", "ggml_moe_iq2_s_triton",
         "iq2_s_moe_kernel"),
        (iq3_xxs, "iq3_xxs_prefill_mfma_enabled", "ggml_moe_iq3_xxs_triton",
         "iq3_xxs_moe_kernel"),
        (iq3_s, "iq3_s_prefill_mfma_enabled", "ggml_moe_iq3_s_triton",
         "iq3_s_moe_kernel"),
        (iq4_xs, "iq4_xs_prefill_mfma_enabled", "ggml_moe_iq4_xs_triton",
         "iq4_xs_moe_kernel"),
        (iq4_nl, "iq4_nl_w2_prefill_enabled", "ggml_moe_iq4_nl_triton",
         "iq4_nl_moe_kernel"),
    ],
)
def test_explicit_off_uses_old_routed_kernel(
    monkeypatch, module, guard_name, entry_name, old_kernel_name
):
    monkeypatch.setattr(module, guard_name, lambda *_args: False)
    calls = []
    monkeypatch.setattr(
        module,
        "_run_kernel",
        lambda kernel, *_args, **kwargs: calls.append((kernel, kwargs)) or "old",
    )
    entry = getattr(module, entry_name)
    assert entry(*([SimpleNamespace()] * 5), 2560, 1, 2048) == "old"
    assert calls[0][0] is getattr(module, old_kernel_name)
    assert calls[0][1]["block_m"] == 4


def test_q6_explicit_off_uses_old_dispatch(monkeypatch):
    monkeypatch.setattr(ops, "q6_k_prefill_mfma", lambda: False)
    monkeypatch.setattr(ops, "_cuda_gemm_kernel_available", lambda *_args: False)
    monkeypatch.setattr(ops, "ggml_mul_mat_a8_triton", lambda *_args: "old")
    assert ops.ggml_mul_mat_a8(
        FakeTensor((512, 2100), torch.uint8),
        FakeTensor((65, 2560), torch.bfloat16),
        GGML_TYPE_Q6_K,
        512,
    ) == "old"


def test_iq4_nl_w2_guard_and_dispatch(monkeypatch):
    monkeypatch.setattr(moe_utils, "iq4_nl_w2_prefill_mfma", lambda: True)
    monkeypatch.setattr(moe_utils, "is_gfx90a_tensor", lambda _tensor: True)
    x = FakeTensor((20480, 640), torch.bfloat16)
    w = FakeTensor((512, 2560, 360), torch.uint8)
    assert moe_utils.iq4_nl_w2_prefill_enabled(x, w, 2560, 1, 20480)
    monkeypatch.setattr(iq4_nl, "iq4_nl_w2_prefill_enabled", lambda *_a: True)
    monkeypatch.setattr(iq4_nl, "get_triton_moe_block_m", lambda *_a, **_k: 16)
    calls = []
    monkeypatch.setattr(
        iq4_nl,
        "_run_kernel",
        lambda kernel, *_args, **kwargs: calls.append((kernel, kwargs)) or "ok",
    )
    assert iq4_nl.ggml_moe_iq4_nl_triton(
        x, w, object(), object(), object(), 2560, 1, 20480
    ) == "ok"
    assert calls[0][0] is iq4_nl.iq4_nl_w2_prefill_kernel
    assert calls[0][1]["strict_metadata"] is True


def test_q6_dense_guard_and_shape_table(monkeypatch):
    monkeypatch.setattr(ops, "q6_k_prefill_mfma", lambda: True)
    monkeypatch.setattr(ops, "is_gfx90a_tensor", lambda _tensor: True)
    x = FakeTensor((65, 2560), torch.bfloat16)
    w = FakeTensor((512, 2100), torch.uint8)
    assert ops._q6_k_prefill_mfma_enabled(w, x, GGML_TYPE_Q6_K, 512)
    assert not ops._q6_k_prefill_mfma_enabled(
        w, FakeTensor((64, 2560), torch.bfloat16), GGML_TYPE_Q6_K, 512
    )
    assert (512, 2560) in SHAPE_GEOMETRY


def test_packed_q2_w2_contract_is_default_on_and_exact(monkeypatch):
    monkeypatch.setenv("VLLM_GGUF_PREFILL_W2_BLOCK_M", "16")
    monkeypatch.setattr(moe_utils, "q2_0_w2_packed", lambda: True)
    monkeypatch.setattr(moe_utils, "is_gfx90a_tensor", lambda _tensor: True)
    x = FakeTensor((20480, 640), torch.bfloat16)
    weight = FakeTensor((512, 2560, 180), torch.uint8)
    assert moe_utils.q2_0_w2_packed_prefill_enabled(
        x, weight, 2560, 1, 20480
    )
    assert moe_utils.get_triton_moe_block_m(
        GGML_TYPE_Q2_0,
        20480,
        X=x,
        W=weight,
        row=2560,
        top_k=1,
    ) == 16
    assert not moe_utils.q2_0_w2_packed_prefill_enabled(
        FakeTensor((20480, 641), torch.bfloat16), weight, 2560, 1, 20480
    )
    assert not moe_utils.q2_0_w2_packed_prefill_enabled(
        x, FakeTensor((512, 1280, 180), torch.uint8), 1280, 1, 20480
    )
    assert not moe_utils.q2_0_w2_packed_prefill_enabled(
        x, weight, 2560, 2, 20480
    )
    assert not moe_utils.q2_0_w2_packed_prefill_enabled(
        FakeTensor((20480, 640), torch.float16), weight, 2560, 1, 20480
    )


def test_packed_q2_default_dispatch_and_explicit_off_fallback(monkeypatch):
    q2_0 = standard_quant.q2_0
    x = FakeTensor((20480, 640), torch.bfloat16)
    weight = FakeTensor((512, 2560, 180), torch.uint8)
    monkeypatch.setattr(q2_0, "_ggml_moe_q2_0_packed", lambda *_args: "packed")
    monkeypatch.setattr(
        q2_0, "q2_0_w2_packed_prefill_enabled", lambda *_args: True
    )
    assert q2_0.ggml_moe_q2_0_triton(
        x, weight, object(), object(), object(), 2560, 1, 20480
    ) == "packed"

    monkeypatch.setattr(
        q2_0, "q2_0_w2_packed_prefill_enabled", lambda *_args: False
    )
    monkeypatch.setattr(q2_0, "require_q2_0_layout", lambda *_args: None)
    monkeypatch.setattr(
        q2_0, "run_triton_fused_moe_kernel", lambda *_args, **_kwargs: "old"
    )
    assert q2_0.ggml_moe_q2_0_triton(
        x, weight, object(), object(), object(), 2560, 1, 20480
    ) == "old"


def test_packed_q2_decode_keeps_valid_consumer_after_repack(monkeypatch):
    q2_0 = standard_quant.q2_0
    x = FakeTensor((1, 640), torch.bfloat16)
    weight = FakeTensor((512, 2560, 180), torch.uint8)
    setattr(weight, moe_utils.Q2_LAYOUT_ATTR, moe_utils.Q2_LAYOUT_PLANES)
    monkeypatch.setattr(q2_0, "q2_0_w2_packed_contract", lambda *_args: True)
    monkeypatch.setattr(q2_0, "_ggml_moe_q2_0_packed", lambda *_args: "packed")
    assert q2_0.ggml_moe_q2_0_triton(
        x, weight, object(), object(), object(), 2560, 1, 1
    ) == "packed"

    monkeypatch.setattr(q2_0, "q2_0_w2_packed_contract", lambda *_args: False)
    with pytest.raises(RuntimeError, match="plane-packed Q2_0 weights require"):
        q2_0.ggml_moe_q2_0_triton(
            x, weight, object(), object(), object(), 1280, 1, 1
        )

    with pytest.raises(RuntimeError, match="stored in the 'planes' layout"):
        moe_utils.require_q2_0_layout(
            weight, moe_utils.Q2_LAYOUT_INTERLEAVED, "negative control"
        )


def test_vec_fallback_aligns_with_token_aware_consumer_block_m(monkeypatch):
    x = FakeTensor((640, 640), torch.bfloat16)
    weight = FakeTensor((512, 2560, 180), torch.uint8)
    topk_ids = torch.zeros((64, 10), dtype=torch.int32)
    block_size_calls = []
    alignment_calls = []

    monkeypatch.setattr(ops, "_cuda_kernel_available", lambda *_args: False)

    def block_size(quant_type, tokens, **kwargs):
        block_size_calls.append((quant_type, tokens, kwargs))
        return 16

    monkeypatch.setattr(ops, "get_triton_moe_block_m", block_size)

    import vllm.model_executor.layers.fused_moe.fused_moe as vllm_fused_moe

    def align(ids, block_m, experts):
        alignment_calls.append((ids, block_m, experts))
        return "sorted", "experts", "count"

    monkeypatch.setattr(vllm_fused_moe, "moe_align_block_size", align)
    monkeypatch.setattr(ops, "ggml_moe_a8_triton", lambda *_args: "ok")

    assert ops.ggml_moe_a8_vec(
        x, weight, topk_ids, 1, GGML_TYPE_Q2_0, 2560, 640
    ) == "ok"
    assert block_size_calls == [
        (
            GGML_TYPE_Q2_0,
            640,
            {"X": x, "W": weight, "row": 2560, "top_k": 1},
        )
    ]
    assert alignment_calls == [(topk_ids, 16, 512)]


def test_q2_route_metadata_rejects_block_m_mismatch():
    q2_0 = standard_quant.q2_0
    q2_0._require_route_metadata_block_m(
        torch.empty((160,), dtype=torch.int32),
        torch.empty((10,), dtype=torch.int32),
        16,
    )
    with pytest.raises(ValueError, match="route metadata BLOCK_M mismatch"):
        q2_0._require_route_metadata_block_m(
            torch.empty((40,), dtype=torch.int32),
            torch.empty((10,), dtype=torch.int32),
            16,
        )


def test_q2_interleaved_dispatch_requires_strict_metadata(monkeypatch):
    q2_0 = standard_quant.q2_0
    monkeypatch.setattr(
        q2_0, "q2_0_w2_packed_prefill_enabled", lambda *_args: False
    )
    monkeypatch.setattr(q2_0, "require_q2_0_layout", lambda *_args: None)
    calls = []
    monkeypatch.setattr(
        q2_0,
        "run_triton_fused_moe_kernel",
        lambda *_args, **kwargs: calls.append(kwargs) or "ok",
    )
    assert q2_0.ggml_moe_q2_0_triton(
        object(),
        FakeTensor((512, 2560, 180), torch.uint8),
        object(),
        object(),
        object(),
        2560,
        1,
        640,
    ) == "ok"
    assert calls == [
        {
            "block_k_blocks": 1,
            "num_warps": 4,
            "strict_metadata": True,
        }
    ]


@pytest.mark.skipif(
    not torch.cuda.is_available(), reason="requires real ROCm alignment"
)
@pytest.mark.parametrize(
    "logical_m,routed_rows,consumer_block_m,expect_padding",
    [
        (1, 10, 4, True),
        (64, 640, 16, False),
        (65, 650, 16, True),
        (130, 1300, 16, True),
    ],
)
def test_q2_real_route_metadata_contract(
    monkeypatch, logical_m, routed_rows, consumer_block_m, expect_padding
):
    from vllm.model_executor.layers.fused_moe.fused_moe import (
        moe_align_block_size,
    )

    monkeypatch.setenv("VLLM_GGUF_PREFILL_W2_BLOCK_M", "16")
    topk_ids = (
        torch.arange(routed_rows, dtype=torch.int32, device="cuda") % 8
    ).reshape(logical_m, 10)
    expert_map = torch.arange(8, dtype=torch.int32, device="cuda")
    expert_map[-1] = -1
    sorted_ids, expert_ids, num_tokens_post_pad = moe_align_block_size(
        topk_ids,
        consumer_block_m,
        8,
        expert_map=expert_map,
    )
    torch.cuda.synchronize()

    valid_metadata = int(num_tokens_post_pad.item())
    assert valid_metadata % consumer_block_m == 0
    assert (expert_ids[: valid_metadata // consumer_block_m] < 0).any().item()
    has_padding = (sorted_ids[:valid_metadata] >= routed_rows).any().item()
    assert has_padding is expect_padding

    q2_0 = standard_quant.q2_0
    q2_0._require_route_metadata_block_m(
        sorted_ids, expert_ids, consumer_block_m
    )

    x = torch.zeros((routed_rows, 64), dtype=torch.bfloat16, device="cuda")
    weight = torch.zeros((8, 1, 18), dtype=torch.uint8, device="cuda")
    validated = moe_utils._validate_args(
        weight,
        x,
        sorted_ids,
        expert_ids,
        num_tokens_post_pad,
        1,
        1,
        routed_rows,
        GGML_TYPE_Q2_0,
        consumer_block_m,
        True,
    )
    assert validated[6] == routed_rows
    assert validated[7] == sorted_ids.numel()


@pytest.mark.skipif(
    not torch.cuda.is_available(), reason="requires real ROCm alignment"
)
@pytest.mark.parametrize(
    "logical_m,routed_rows", [(64, 640), (65, 650), (130, 1300)]
)
def test_q2_explicit_off_accepts_old_block4_metadata_without_repack(
    monkeypatch, logical_m, routed_rows
):
    from vllm.model_executor.layers.fused_moe.fused_moe import (
        moe_align_block_size,
    )

    monkeypatch.setenv("VLLM_GGUF_PREFILL_W2_BLOCK_M", "16")
    topk_ids = (
        torch.arange(routed_rows, dtype=torch.int32, device="cuda") % 8
    ).reshape(logical_m, 10)
    sorted_ids, expert_ids, num_tokens_post_pad = moe_align_block_size(
        topk_ids, 4, 8
    )
    torch.cuda.synchronize()

    x = torch.zeros((routed_rows, 64), dtype=torch.bfloat16, device="cuda")
    weight = torch.zeros((8, 1, 18), dtype=torch.uint8, device="cuda")
    q2_0 = standard_quant.q2_0

    monkeypatch.setattr(
        q2_0, "q2_0_w2_packed_prefill_enabled", lambda *_args: False
    )
    result = q2_0.ggml_moe_q2_0_triton(
        x,
        weight,
        sorted_ids,
        expert_ids,
        num_tokens_post_pad,
        1,
        1,
        routed_rows,
    )
    torch.cuda.synchronize()
    assert result.shape == (routed_rows, 1)
    assert not hasattr(weight, q2_0._Q2_PLANES_ATTR)
    assert moe_utils.q2_0_weight_layout(weight) == moe_utils.Q2_LAYOUT_INTERLEAVED
