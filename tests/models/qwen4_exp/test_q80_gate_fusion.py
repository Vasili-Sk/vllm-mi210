# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Guard, contract, counter and dispatch tests for the Q8_0 gate fusion.

The whole safety case of ``VLLM_GGUF_USE_CUDA``-gated Q8_0 shared-expert gate
fusion is the guard: the promoted body indexes the (1,513) FP32 score buffer at
element 512, and the host shim reconstructs the buffer base from the (1,1) view
the plugin hands it.  These tests pin that contract, the per-reason rejection
counter that makes a fallback visible in the log, and the model-side dispatch
hook.  They are CPU-only: the device launch itself is covered by the served
census and by the executed probes in
``evidence/MGR-q80-gate-fusion-integration-2026-11-10/``.
"""

import logging
from types import SimpleNamespace

import pytest
import torch
from vllm_gguf_plugin import q80gf
from vllm_gguf_plugin.quantization.linear import GGUFLinearMethod

GATE_INDEX = q80gf.GATE_INDEX
SCORE_COLUMNS = q80gf.SCORE_COLUMNS


def _inputs(device: str = "cpu"):
    """Return (scores, weight, activation, gate) in the served shape.

    ``scores`` is a (2,513) FP32 score buffer; the served view is row 0, so the
    served gate is element 512 of a 513-wide row.
    """
    scores = torch.zeros(2, SCORE_COLUMNS, dtype=torch.float32, device=device)
    weight = torch.zeros(2560, 680, dtype=torch.uint8, device=device)
    activation = torch.zeros(1, 640, dtype=torch.bfloat16, device=device)
    gate = scores[:1][:, GATE_INDEX:]
    return scores, weight, activation, gate


@pytest.fixture
def fused(monkeypatch):
    """Make the guard reachable on a CPU-only host and reset its counters."""
    monkeypatch.setattr(q80gf, "_AVAILABLE", True)
    monkeypatch.setattr(q80gf, "is_gfx90a_tensor", lambda tensor: True)
    monkeypatch.setattr(q80gf, "_cuda_enabled", lambda: True)
    q80gf._REJECTIONS.clear()
    q80gf._ARMED_LOGGED = False
    yield q80gf
    q80gf._REJECTIONS.clear()
    q80gf._ARMED_LOGGED = False


# --------------------------------------------------------------------------
# 1. The gate contract: the served view passes, every near miss fails.
# --------------------------------------------------------------------------

GUARD_CASES = [
    ("served scores[:1][:, 512:]", lambda s: s[:1][:, 512:], True),
    ("row 0 of a (2,513) buffer", lambda s: s[0:1, 512:], True),
    ("s[:1][:, 512:514] (clamps to one element)", lambda s: s[:1][:, 512:514], True),
    ("row 1 of a (2,513) buffer", lambda s: s[1:2, 512:], False),
    ("s[:1][:, 511:512]", lambda s: s[:1][:, 511:512], False),
    ("s[:1][:, 0:1]", lambda s: s[:1][:, 0:1], False),
    ("clone (new storage)", lambda s: s[:1][:, 512:].clone(), False),
    (
        "as_strided stride (1,1)",
        lambda s: torch.as_strided(s[:1], (1, 1), (1, 1), 512),
        False,
    ),
    (
        "as_strided stride (1,513)",
        lambda s: torch.as_strided(s[:1], (1, 1), (1, 513), 512),
        False,
    ),
    (
        "flattened view (stride (1,1))",
        lambda s: s[:1].reshape(-1)[512:513].view(1, 1),
        False,
    ),
    ("0-d s[0, 512]", lambda s: s[0, 512], False),
    ("float64 gate", lambda s: s[:1][:, 512:].double(), False),
]


@pytest.mark.parametrize(
    "label,view,passes", GUARD_CASES, ids=[case[0] for case in GUARD_CASES]
)
def test_gate_contract(fused, label, view, passes):
    del label
    scores, weight, activation, _ = _inputs()
    gate = view(scores)
    contract = fused.gate_contract(weight, activation, gate)
    if passes:
        assert contract == GATE_INDEX
    else:
        assert contract is None


def test_gate_pointer_reconstruction(fused):
    """The shim's base = gate.data_ptr() - 512*4 is the score buffer base."""
    scores, weight, activation, gate = _inputs()
    assert fused.gate_contract(weight, activation, gate) == GATE_INDEX
    assert gate.data_ptr() - GATE_INDEX * 4 == scores.data_ptr()
    assert gate.storage_offset() == GATE_INDEX
    # The promoted body reads base[512], which is the view's own element.
    assert scores.view(-1)[GATE_INDEX].data_ptr() == gate.data_ptr()


def test_gate_storage_must_cover_element_512(fused):
    """The storage guard is defence in depth behind the offset and stride checks.

    A valid ``(1,1)`` view at ``storage_offset == 512`` with stride ``(513,1)``
    always covers element 512, so the ``nbytes`` check cannot be the first
    failing condition on a tensor PyTorch will build. This test pins that fact:
    the smallest storage that can express the served view is exactly 513 FP32
    elements, and a 512-element storage cannot express it at all.
    """
    _, weight, activation, _ = _inputs()
    exact = torch.zeros(GATE_INDEX + 1, dtype=torch.float32)
    gate = torch.as_strided(exact, (1, 1), (SCORE_COLUMNS, 1), GATE_INDEX)
    assert gate.storage_offset() == GATE_INDEX
    assert gate.untyped_storage().nbytes() == (GATE_INDEX + 1) * 4
    assert fused.gate_contract(weight, activation, gate) == GATE_INDEX
    tiny = torch.zeros(GATE_INDEX, dtype=torch.float32)
    with pytest.raises(RuntimeError):
        torch.as_strided(tiny, (1, 1), (SCORE_COLUMNS, 1), GATE_INDEX)
    # The same 512-element storage expressed at offset 511 fails the offset gate.
    near = torch.as_strided(tiny, (1, 1), (SCORE_COLUMNS, 1), GATE_INDEX - 1)
    assert fused.gate_contract(weight, activation, near) is None


def test_weight_contract(fused):
    scores, _, activation, gate = _inputs()
    for shape in ((2560, 672), (2560, 680, 1), (1280, 680)):
        assert (
            fused.gate_contract(torch.zeros(shape, dtype=torch.uint8), activation, gate)
            is None
        )
    assert (
        fused.gate_contract(
            torch.zeros(2560, 680, dtype=torch.float32), activation, gate
        )
        is None
    )


def test_activation_contract(fused):
    scores, weight, _, gate = _inputs()
    # Non-contiguous row of a wider buffer.
    wide = torch.zeros(1, 648, dtype=torch.bfloat16)[:, :640]
    assert fused.gate_contract(weight, wide, gate) is None
    # 16-byte misaligned activation plane.
    raw = torch.zeros(1280 + 16, dtype=torch.uint8)
    misaligned = raw[8 : 8 + 1280].view(torch.bfloat16).view(1, 640)
    assert misaligned.data_ptr() % 16 != 0
    assert fused.gate_contract(weight, misaligned, gate) is None
    assert (
        fused.gate_contract(weight, torch.zeros(1, 640, dtype=torch.float32), gate)
        is None
    )


def test_weight_activation_overlap_is_rejected(fused):
    scores, _, _, gate = _inputs()
    plane = torch.zeros(2560 * 680 + 1280, dtype=torch.uint8)
    weight = plane[: 2560 * 680].view(2560, 680)
    activation = plane[1024 : 1024 + 1280].view(torch.bfloat16).view(1, 640)
    assert fused.gate_contract(weight, activation, gate) is None
    # Disjoint placement of the same buffers passes.
    activation = plane[2560 * 680 :].view(torch.bfloat16).view(1, 640)
    assert fused.gate_contract(weight, activation, gate) == GATE_INDEX


def test_kill_switches(fused, monkeypatch):
    scores, weight, activation, gate = _inputs()
    assert fused.gate_contract(weight, activation, gate) == GATE_INDEX
    monkeypatch.setattr(q80gf, "_AVAILABLE", False)
    assert fused.gate_contract(weight, activation, gate) is None
    assert fused.enabled() is False
    monkeypatch.setattr(q80gf, "_AVAILABLE", True)
    monkeypatch.setattr(q80gf, "_cuda_enabled", lambda: False)
    assert fused.enabled() is False
    contract, reason = fused._contract(weight, activation, gate)
    assert contract is None
    assert "VLLM_GGUF_USE_CUDA" in reason
    monkeypatch.setattr(q80gf, "_cuda_enabled", lambda: True)
    monkeypatch.setattr(q80gf, "is_gfx90a_tensor", lambda tensor: False)
    assert fused.gate_contract(weight, activation, gate) is None


# --------------------------------------------------------------------------
# 2. Rejections are counted and logged; the armed line follows a real launch.
# --------------------------------------------------------------------------


def test_rejection_counter_and_log(fused, caplog):
    scores, weight, activation, _ = _inputs()
    bad = scores[:, 0:1]
    with caplog.at_level(logging.WARNING, logger="vllm_gguf_plugin.q80gf"):
        for _ in range(3):
            assert fused.down_proj_gate(weight, activation, bad) is None
    counts = fused.rejections()
    assert sum(counts.values()) == 3
    assert any("gate" in reason for reason in counts)
    warnings = [r for r in caplog.records if r.levelno == logging.WARNING]
    assert len(warnings) == 1
    assert "not used" in warnings[0].getMessage()


def test_armed_log_only_after_the_contract_passes(fused, caplog):
    scores, weight, activation, gate = _inputs()
    sentinel = torch.zeros(1, 2560, dtype=torch.bfloat16)
    calls = []

    def fake_launch(x, w, g, contract):
        calls.append(contract)
        return sentinel

    monkeypatch = pytest.MonkeyPatch()
    monkeypatch.setattr(q80gf, "_launch", fake_launch)
    with caplog.at_level(logging.WARNING, logger="vllm_gguf_plugin.q80gf"):
        assert fused.down_proj_gate(weight, activation, gate) is sentinel
        # A rejection after the armed line must not burn the armed log slot.
        assert fused.down_proj_gate(weight, activation, scores[:, 0:1]) is None
    monkeypatch.undo()
    assert calls == [GATE_INDEX]
    assert fused.rejections() and sum(fused.rejections().values()) == 1
    armed = [r.getMessage() for r in caplog.records if "armed" in r.getMessage()]
    assert len(armed) == 1
    # m2: the armed line states the logical K (640), not the stored row bytes.
    assert "K=640" in armed[0]
    assert "K=680" not in armed[0]
    assert "N=2560" in armed[0]
    assert "row_bytes=680" in armed[0]


# --------------------------------------------------------------------------
# 3. The plugin-side guard in GGUFLinearMethod counts every rejection.
# --------------------------------------------------------------------------


def _layer(scores, weight, activation, gate, **overrides):
    layer = SimpleNamespace(
        weight=weight,
        weight_type=SimpleNamespace(weight_type=q80gf.Q8_0),
        bias=None,
        reduce_results=False,
        tp_size=1,
    )
    for key, value in overrides.items():
        setattr(layer, key, value)
    del scores, activation, gate
    return layer


def test_linear_method_guards(fused, monkeypatch):
    scores, weight, activation, gate = _inputs()
    sentinel = torch.zeros(1, 2560, dtype=torch.bfloat16)
    monkeypatch.setattr(q80gf, "_launch", lambda *args: sentinel)
    monkeypatch.setattr(q80gf, "q80_gate_fusion", lambda: True)
    method = GGUFLinearMethod(quant_config=None, layout=None)
    layer = _layer(scores, weight, activation, gate)
    assert method.shared_expert_gate_fused(layer, activation, gate) is sentinel
    assert fused.rejections() == {}

    cases = {
        "flag off": lambda: monkeypatch.setattr(
            q80gf, "q80_gate_fusion", lambda: False
        ),
        "layout attached": lambda: setattr(method, "layout", object()),
        "bias present": lambda: setattr(layer, "bias", torch.zeros(1)),
        "reduce results": lambda: setattr(layer, "reduce_results", True),
        "tensor parallel": lambda: setattr(layer, "tp_size", 2),
        "not Q8_0": lambda: setattr(layer.weight_type, "weight_type", q80gf.Q8_0 + 1),
    }
    for reason, break_it in cases.items():
        break_it()
        assert method.shared_expert_gate_fused(layer, activation, gate) is None
        assert sum(fused.rejections().values()) == 1, reason
        q80gf._REJECTIONS.clear()


# --------------------------------------------------------------------------
# 4. The model-side dispatch hook.
# --------------------------------------------------------------------------


class _RecordingMethod:
    def __init__(self, answer):
        self.answer = answer
        self.calls = 0

    def shared_expert_gate_fused(self, layer, activation, native_shared_gate):
        self.calls += 1
        return self.answer


def test_model_dispatch_asks_the_quant_method_once():
    from vllm.model_executor.models.qwen2_moe import _shared_expert_gate_fused

    answer = torch.zeros(1, 2560, dtype=torch.bfloat16)
    method = _RecordingMethod(answer)
    activation = torch.zeros(1, 640, dtype=torch.bfloat16)
    gate = torch.zeros(1, 1, dtype=torch.float32)
    got = _shared_expert_gate_fused(
        SimpleNamespace(quant_method=method), activation, gate
    )
    assert got is answer
    assert method.calls == 1


def test_model_dispatch_falls_back_without_a_hook():
    from vllm.model_executor.models.qwen2_moe import _shared_expert_gate_fused

    activation = torch.zeros(1, 640, dtype=torch.bfloat16)
    gate = torch.zeros(1, 1, dtype=torch.float32)
    assert _shared_expert_gate_fused(None, activation, gate) is None
    assert (
        _shared_expert_gate_fused(SimpleNamespace(quant_method=None), activation, gate)
        is None
    )
    assert (
        _shared_expert_gate_fused(
            SimpleNamespace(quant_method=object()), activation, gate
        )
        is None
    )


def test_model_mlp_forward_uses_the_fused_path(monkeypatch):
    """Qwen2MoeMLP.forward issues the fused call and skips the scale launch."""
    from vllm.model_executor.models import qwen2_moe

    calls = {"fused": 0, "down": 0}

    def fused(down_proj, activation, native_shared_gate):
        del down_proj, activation, native_shared_gate
        calls["fused"] += 1
        return torch.ones(1, 2560, dtype=torch.bfloat16)

    def boom(*args, **kwargs):
        del args, kwargs
        calls["down"] += 1
        raise AssertionError("unfused path ran on the fused branch")

    monkeypatch.setattr(qwen2_moe, "_shared_expert_gate_fused", fused)
    mlp = qwen2_moe.Qwen2MoeMLP.__new__(qwen2_moe.Qwen2MoeMLP)
    mlp.gate_up_proj = lambda x: (torch.zeros(1, 1280, dtype=torch.bfloat16), None)
    mlp.act_fn = lambda gate_up: torch.zeros(1, 640, dtype=torch.bfloat16)
    mlp.down_proj = boom
    mlp.expert_gate = None
    out = qwen2_moe.Qwen2MoeMLP.forward(
        mlp,
        torch.zeros(1, 640, dtype=torch.bfloat16),
        native_shared_gate=torch.zeros(1, 1, dtype=torch.float32),
    )
    assert calls["fused"] == 1
    assert calls["down"] == 0
    assert out.shape == (1, 2560)


def test_model_mlp_forward_falls_back_without_the_fused_answer(monkeypatch):
    """A None from the hook returns to the down projection plus scale launch."""
    from vllm.model_executor.models import qwen2_moe

    calls = {"fused": 0, "scale": 0}

    def fake_fused(*args):
        calls["fused"] += 1
        return None

    monkeypatch.setattr(qwen2_moe, "_shared_expert_gate_fused", fake_fused)
    mlp = qwen2_moe.Qwen2MoeMLP.__new__(qwen2_moe.Qwen2MoeMLP)
    mlp.gate_up_proj = lambda x: (torch.zeros(1, 1280, dtype=torch.bfloat16), None)
    mlp.act_fn = lambda gate_up: torch.zeros(1, 640, dtype=torch.bfloat16)
    mlp.down_proj = lambda act: (torch.ones(1, 2560, dtype=torch.bfloat16), None)
    mlp.expert_gate = None

    import vllm._custom_ops as ops

    def fake_scale(out, gate):
        calls["scale"] += 1
        return out

    monkeypatch.setattr(ops, "qwen4_exp_native_shared_scale", fake_scale, False)
    out = qwen2_moe.Qwen2MoeMLP.forward(
        mlp,
        torch.zeros(1, 640, dtype=torch.bfloat16),
        native_shared_gate=torch.zeros(1, 1, dtype=torch.float32),
    )
    assert calls["fused"] == 1
    assert calls["scale"] == 1
    assert out.shape == (1, 2560)
