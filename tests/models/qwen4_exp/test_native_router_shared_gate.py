# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""CPU tests for selection and call-local state, not native GPU arithmetic."""

import gc
import weakref
from contextlib import nullcontext
from types import SimpleNamespace
from unittest.mock import Mock

import pytest
import torch
from torch import nn

from vllm import _custom_ops as ops
from vllm import forward_context as execution_context
from vllm.config import get_current_vllm_config_or_none
from vllm.config.compilation import CUDAGraphMode
from vllm.forward_context import create_forward_context
from vllm.model_executor.layers.fused_moe.runner import (
    native_router_shared_gate as native,
)
from vllm.model_executor.layers.fused_moe.runner.moe_runner import MoERunner
from vllm.model_executor.layers.fused_moe.runner.shared_experts import (
    SharedExperts,
    SharedExpertsOrder,
)
from vllm.model_executor.layers.linear import ReplicatedLinear, UnquantizedLinearMethod
from vllm.model_executor.models.qwen2_moe import Qwen2MoeMLP
from vllm.v1.worker.gpu.cudagraph_utils import (
    BatchExecutionDescriptor,
    _is_compatible,
    _is_single_token_decode_capture,
)


class CudaMetadataTensor(torch.Tensor):
    """Keep storage and execution on CPU; expose CUDA selection metadata."""

    @property
    def is_cuda(self):
        return True

    @property
    def device(self):
        return torch.device("cuda:0")


def _activation():
    return torch.ones((1, 2560), dtype=torch.bfloat16).as_subclass(CudaMetadataTensor)


def _gate(rows):
    gate = ReplicatedLinear.__new__(ReplicatedLinear)
    nn.Module.__init__(gate)
    gate.weight = nn.Parameter(
        torch.ones((rows, 2560), dtype=torch.bfloat16).as_subclass(CudaMetadataTensor),
        requires_grad=False,
    )
    gate.bias = None
    gate.skip_bias_add = False
    gate.return_bias = True
    gate.prefix = "model.layers.0.mlp.gate"
    gate.quant_method = UnquantizedLinearMethod.__new__(UnquantizedLinearMethod)

    def linear_impl(layer, x, weight, bias):
        return torch.nn.functional.linear(x, weight, bias)

    gate.quant_method._gemm_impl = linear_impl
    return gate


def _runner():
    shared = Qwen2MoeMLP.__new__(Qwen2MoeMLP)
    nn.Module.__init__(shared)
    shared.expert_gate = _gate(1)
    return SimpleNamespace(
        gate=_gate(512),
        _shared_experts=SimpleNamespace(
            _layer=shared,
            _determine_shared_experts_order=lambda _: SharedExpertsOrder.NO_OVERLAP,
            maybe_forward_async=lambda _: False,
        ),
        _fse_fuse_gate=False,
        enable_dbo=False,
        routed_input_transform=None,
        routed_output_transform=None,
        moe_config=SimpleNamespace(
            is_sequence_parallel=False,
            tp_size=1,
            dp_size=1,
            ep_size=1,
            pcp_size=1,
            sp_size=1,
        ),
    )


@pytest.mark.parametrize("value,expected", [(None, True), ("0", False), ("1", True)])
def test_native_router_shared_gate_default_and_override(monkeypatch, value, expected):
    name = "VLLM_ROCM_NATIVE_ROUTER_SHARED_GATE"
    if value is None:
        monkeypatch.delenv(name, raising=False)
    else:
        monkeypatch.setenv(name, value)
    assert native.envs.environment_variables[name]() is expected


@pytest.fixture
def contract(monkeypatch):
    config = SimpleNamespace(
        kernel_config=SimpleNamespace(linear_backend="auto"),
        lora_config=None,
        speculative_config=None,
        parallel_config=SimpleNamespace(pipeline_parallel_size=1, enable_eplb=False),
        compilation_config=SimpleNamespace(
            cudagraph_mode=CUDAGraphMode.NONE,
            fast_moe_cold_start=False,
            static_forward_context={},
        ),
    )
    phase = SimpleNamespace(is_prefill=False, vllm_config=config)
    monkeypatch.setattr(native.envs, "VLLM_ROCM_NATIVE_ROUTER_SHARED_GATE", True)
    monkeypatch.setattr(native.envs, "VLLM_BATCH_INVARIANT", False)
    monkeypatch.setattr(
        native, "current_platform", SimpleNamespace(is_rocm=lambda: True)
    )
    monkeypatch.setattr(native, "is_forward_context_available", lambda: True)
    monkeypatch.setattr(native, "get_forward_context", lambda: phase)
    monkeypatch.setattr(
        torch.cuda,
        "get_device_properties",
        lambda _: SimpleNamespace(gcnArchName="gfx90a:sramecc+:xnack-"),
    )
    # Use a controlled namespace. Deleting a real Torch operator attribute can
    # expose its lazy dispatcher lookup instead of making the operator absent.
    monkeypatch.setattr(
        torch.ops,
        "_rocm_C",
        SimpleNamespace(
            qwen4_exp_router_shared_gate=Mock(),
            qwen4_exp_native_shared_scale=Mock(),
        ),
    )
    producer = Mock(
        side_effect=lambda *_: torch.arange(513, dtype=torch.float32).reshape(1, 513)
    )
    monkeypatch.setattr(ops, "qwen4_exp_router_shared_gate", producer)
    return config, phase, producer


def _select(runner, x, shared=None):
    with torch.inference_mode():
        return native.try_native_router_shared_gate(
            runner, x, x if shared is None else shared
        )


@pytest.mark.parametrize("is_prefill", [True, False, None])
def test_forward_context_preserves_explicit_phase(is_prefill):
    config = SimpleNamespace(
        compilation_config=SimpleNamespace(
            fast_moe_cold_start=False, static_forward_context={}
        )
    )
    context = create_forward_context(None, config, is_prefill=is_prefill)
    assert context.is_prefill is is_prefill
    assert context.vllm_config is config


def test_real_forward_context_works_without_ambient_config(contract, monkeypatch):
    config, _, producer = contract
    assert get_current_vllm_config_or_none() is None
    context = create_forward_context(None, config, is_prefill=False)
    monkeypatch.setattr(
        native, "get_forward_context", execution_context.get_forward_context
    )
    monkeypatch.setattr(
        native,
        "is_forward_context_available",
        execution_context.is_forward_context_available,
    )
    with execution_context.override_forward_context(context):
        scores = _select(_runner(), _activation())
    assert scores is not None and scores[0].dtype == torch.float32
    producer.assert_called_once()


def test_missing_execution_config_uses_original_path(contract):
    _, phase, producer = contract
    phase.vllm_config = None
    assert _select(_runner(), _activation()) is None
    producer.assert_not_called()


@pytest.mark.parametrize(
    "mode,uniform,max_query,decode_len,expected",
    [
        (CUDAGraphMode.FULL, 1, None, 1, True),
        (CUDAGraphMode.FULL, 1, 1, 1, True),
        (CUDAGraphMode.FULL, None, 1, 1, False),
        (CUDAGraphMode.FULL, 2, None, 1, False),
        (CUDAGraphMode.FULL, 1, None, 4, False),
        (CUDAGraphMode.PIECEWISE, 1, None, 1, False),
        (CUDAGraphMode.NONE, 1, None, 1, False),
    ],
)
def test_real_capture_descriptor_recognizes_only_uniform_decode(
    mode, uniform, max_query, decode_len, expected
):
    descriptor = BatchExecutionDescriptor(
        cg_mode=mode,
        num_tokens=1,
        num_reqs=1,
        uniform_token_count=uniform,
        max_query_len=max_query,
    )
    assert _is_single_token_decode_capture(descriptor, decode_len) is expected


def test_uniform_decode_graph_rejects_one_token_prefill():
    descriptor = BatchExecutionDescriptor(
        cg_mode=CUDAGraphMode.FULL,
        num_tokens=1,
        num_reqs=1,
        uniform_token_count=1,
    )
    assert _is_compatible(descriptor, 1, 1, 1, 0, 1, 1)
    assert not _is_compatible(descriptor, 1, 1, None, 0, 1, 1)


@pytest.mark.parametrize(
    "register",
    [
        nn.modules.module.register_module_forward_hook,
        nn.modules.module.register_module_forward_pre_hook,
        nn.modules.module.register_module_full_backward_hook,
        nn.modules.module.register_module_full_backward_pre_hook,
    ],
)
def test_global_module_hook_selects_original_path(contract, register):
    runner, x = _runner(), _activation()
    with register(lambda *_: None):
        assert _select(runner, x) is None
    contract[2].assert_not_called()
    assert _select(runner, x) is not None


@pytest.mark.parametrize("pre_hook", [False, True])
def test_global_hook_output_changes_remain_effective(contract, pre_hook):
    runner, x = _runner(), _activation()
    calls = []
    with torch.inference_mode():
        expected = runner.gate(x)[0]

    def pre(module, args):
        if module is runner.gate:
            calls.append(module)
            return (args[0] * 2,)

    def post(module, args, output):
        if module is runner.gate:
            calls.append(module)
            return output[0] + 32, output[1]

    register = (
        nn.modules.module.register_module_forward_pre_hook
        if pre_hook
        else nn.modules.module.register_module_forward_hook
    )
    with register(pre if pre_hook else post), torch.inference_mode():
        assert _select(runner, x) is None
        actual = runner.gate(x)[0]
    torch.testing.assert_close(actual, expected * 2 if pre_hook else expected + 32)
    assert len(calls) == 1
    contract[2].assert_not_called()


def test_supported_call_keeps_router_and_scalar_fp32(contract):
    _, _, producer = contract
    router, scalar = _select(_runner(), _activation())
    assert router.shape == (1, 512) and scalar.shape == (1, 1)
    assert router.dtype == scalar.dtype == torch.float32
    assert scalar.item() == 512
    assert router.untyped_storage().data_ptr() == scalar.untyped_storage().data_ptr()
    producer.assert_called_once()


@pytest.mark.parametrize("phase_value", [True, None])
def test_one_token_prefill_and_unknown_phase_keep_original_path(contract, phase_value):
    _, phase, producer = contract
    phase.is_prefill = phase_value
    assert _select(_runner(), _activation()) is None
    producer.assert_not_called()


@pytest.mark.parametrize(
    "case",
    [
        "flag_off",
        "batch_invariant",
        "linear_backend",
        "lora",
        "speculative",
        "pipeline",
        "eplb",
        "mixed_graph",
        "missing_router",
        "missing_shared",
        "fse",
        "dbo",
        "input_transform",
        "output_transform",
        "sequence_parallel",
        "tp",
        "dp",
        "ep",
        "pcp",
        "sp",
        "batch_two",
        "fp32",
        "cpu",
        "strided_input",
        "misaligned_input",
        "distinct_shared_input",
        "router_bias",
        "shared_bias",
        "strided_weight",
        "wrong_router_rows",
        "wrong_shared_width",
        "shared_type",
        "quantized_gate",
        "internal_overlap",
        "aux_overlap",
        "wrong_arch",
        "missing_op",
        "missing_scale_op",
        "autocast",
        "router_hook",
        "shared_hook",
        "backward_hook",
    ],
)
def test_unsupported_contract_never_launches_native(contract, monkeypatch, case):
    config, _, producer = contract
    runner = _runner()
    x = _activation()
    shared = None
    if case == "flag_off":
        monkeypatch.setattr(native.envs, "VLLM_ROCM_NATIVE_ROUTER_SHARED_GATE", False)
    elif case == "batch_invariant":
        monkeypatch.setattr(native.envs, "VLLM_BATCH_INVARIANT", True)
    elif case == "linear_backend":
        config.kernel_config.linear_backend = "torch"
    elif case == "autocast":
        monkeypatch.setattr(torch, "is_autocast_enabled", lambda _: True)
    elif case == "router_hook":
        runner.gate.register_forward_hook(lambda *_: None)
    elif case == "shared_hook":
        runner._shared_experts._layer.expert_gate.register_forward_pre_hook(
            lambda *_: None
        )
    elif case == "backward_hook":
        runner.gate.register_full_backward_hook(lambda *_: None)
    elif case in ("lora", "speculative"):
        setattr(config, f"{case}_config", object())
    elif case == "pipeline":
        config.parallel_config.pipeline_parallel_size = 2
    elif case == "eplb":
        config.parallel_config.enable_eplb = True
    elif case == "mixed_graph":
        config.compilation_config.cudagraph_mode = CUDAGraphMode.FULL
    elif case == "missing_router":
        runner.gate = None
    elif case == "missing_shared":
        runner._shared_experts = None
    elif case == "fse":
        runner._fse_fuse_gate = True
    elif case == "dbo":
        runner.enable_dbo = True
    elif case in ("input_transform", "output_transform"):
        setattr(runner, f"routed_{case}", object())
    elif case == "sequence_parallel":
        runner.moe_config.is_sequence_parallel = True
    elif case in ("tp", "dp", "ep", "pcp", "sp"):
        setattr(runner.moe_config, f"{case}_size", 2)
    elif case == "batch_two":
        x = x.repeat(2, 1)
    elif case == "fp32":
        x = x.float()
    elif case == "cpu":
        x = x.as_subclass(torch.Tensor)
    elif case == "strided_input":
        x = torch.ones((1, 5120), dtype=torch.bfloat16)[:, ::2].as_subclass(
            CudaMetadataTensor
        )
    elif case == "misaligned_input":
        x = (
            torch.ones(2561, dtype=torch.bfloat16)[1:]
            .reshape(1, 2560)
            .as_subclass(CudaMetadataTensor)
        )
    elif case == "distinct_shared_input":
        shared = _activation()
    elif case in ("router_bias", "shared_bias"):
        gate = (
            runner.gate
            if case == "router_bias"
            else runner._shared_experts._layer.expert_gate
        )
        gate.bias = nn.Parameter(torch.ones(1), requires_grad=False)
    elif case == "strided_weight":
        runner.gate.weight = nn.Parameter(
            torch.ones((512, 5120), dtype=torch.bfloat16)[:, ::2].as_subclass(
                CudaMetadataTensor
            ),
            requires_grad=False,
        )
    elif case == "wrong_router_rows":
        runner.gate = _gate(511)
    elif case == "wrong_shared_width":
        runner._shared_experts._layer.expert_gate.weight = nn.Parameter(
            torch.ones((1, 1280), dtype=torch.bfloat16).as_subclass(CudaMetadataTensor),
            requires_grad=False,
        )
    elif case == "shared_type":
        runner._shared_experts._layer = nn.Identity()
    elif case == "quantized_gate":
        runner.gate.quant_method = object()
    elif case in ("internal_overlap", "aux_overlap"):
        order = (
            SharedExpertsOrder.MK_INTERNAL_OVERLAPPED
            if case == "internal_overlap"
            else SharedExpertsOrder.MULTI_STREAM_OVERLAPPED
        )
        runner._shared_experts._determine_shared_experts_order = lambda _: order
    elif case == "wrong_arch":
        monkeypatch.setattr(
            torch.cuda,
            "get_device_properties",
            lambda _: SimpleNamespace(gcnArchName="gfx1151"),
        )
    elif case in ("missing_op", "missing_scale_op"):
        missing = (
            "qwen4_exp_router_shared_gate"
            if case == "missing_op"
            else "qwen4_exp_native_shared_scale"
        )
        assert hasattr(torch.ops._rocm_C, missing)
        monkeypatch.delattr(torch.ops._rocm_C, missing)
        assert not hasattr(torch.ops._rocm_C, missing)
    assert _select(runner, x, shared) is None
    producer.assert_not_called()


def test_non_inference_call_keeps_original_path(contract):
    runner, x = _runner(), _activation()
    assert native.try_native_router_shared_gate(runner, x, x) is None
    contract[2].assert_not_called()


def test_two_models_reuse_prefixes_without_sharing_scores(contract):
    first, second = _runner(), _runner()
    x = _activation()
    first_scores = _select(first, x)
    second_scores = _select(second, x)
    assert (
        first_scores[0].untyped_storage().data_ptr()
        != second_scores[0].untyped_storage().data_ptr()
    )
    first_ref = weakref.ref(first.gate.weight)
    assert contract[2].call_count == 2
    # Mock call history owns arguments. It is not a cache in the implementation.
    contract[2].reset_mock()
    del first
    gc.collect()
    assert first_ref() is None
    reloaded = _runner()
    _select(reloaded, x)
    assert contract[2].call_count == 1


@pytest.mark.parametrize("unsupported", [None, "strided", "router_bias", "shared_bias"])
def test_runner_consumes_local_scores_and_restores_original_path(
    contract, monkeypatch, unsupported
):
    runner = _runner()
    runner.routed_experts = SimpleNamespace(_ensure_moe_quant_config_init=lambda: None)
    runner._sequence_parallel_context = nullcontext
    runner._maybe_dispatch = lambda x, scores: (x, scores)
    runner._maybe_combine = lambda shared, routed: (shared, routed)
    quant_calls = []

    def apply_quant(**kwargs):
        quant_calls.append(kwargs)
        return kwargs.get("native_shared_gate"), kwargs["router_logits"]

    runner._apply_quant_method = apply_quant
    x = _activation()
    with torch.inference_mode():
        scalar, router = MoERunner._forward_impl(runner, x, torch.empty(0), x)
    assert scalar.dtype == router.dtype == torch.float32
    assert scalar.item() == 512
    # The original path stays live after a native call on the same runner.
    if unsupported is None:
        monkeypatch.setattr(native.envs, "VLLM_ROCM_NATIVE_ROUTER_SHARED_GATE", False)
    elif unsupported == "strided":
        x = torch.ones((1, 5120), dtype=torch.bfloat16)[:, ::2].as_subclass(
            CudaMetadataTensor
        )
    elif unsupported == "router_bias":
        runner.gate.bias = nn.Parameter(
            torch.full((512,), 32, dtype=torch.bfloat16), requires_grad=False
        )
    else:
        runner._shared_experts._layer.expert_gate.bias = nn.Parameter(
            torch.ones(1, dtype=torch.bfloat16), requires_grad=False
        )
    with torch.inference_mode():
        expected, _ = runner.gate(x)
        scalar, router = MoERunner._forward_impl(runner, x, torch.empty(0), x)
    assert scalar is None
    assert "native_shared_gate" not in quant_calls[-1]
    assert router.dtype == torch.bfloat16
    torch.testing.assert_close(router, expected)
    assert contract[2].call_count == 1


def _runner_with_shared_projections():
    runner = _runner()
    layer = runner._shared_experts._layer

    class Projection(nn.Module):
        def forward(self, x):
            return x, None

    layer.gate_up_proj = Projection()
    layer.act_fn = nn.Identity()
    layer.down_proj = Projection()
    layer.expert_gate.weight.data.fill_(1 / 2560)
    wrapper = SharedExperts.__new__(SharedExperts)
    nn.Module.__init__(wrapper)
    wrapper._layer = layer
    wrapper.enable_dbo = False
    wrapper._output = [None, None]
    wrapper._determine_shared_experts_order = lambda _: SharedExpertsOrder.NO_OVERLAP
    runner._shared_experts = wrapper
    return runner


@pytest.mark.parametrize("hook_site", ["wrapper", "layer"])
def test_shared_input_pre_hook_uses_original_gate(contract, hook_site):
    runner = _runner_with_shared_projections()
    wrapper = runner._shared_experts
    layer = wrapper._layer
    x = _activation()
    assert _select(runner, x) is not None
    contract[2].reset_mock()

    target = wrapper if hook_site == "wrapper" else layer

    def double_input(module, args):
        return (2 * args[0], *args[1:])

    with target.register_forward_pre_hook(double_input):
        assert _select(runner, x) is None
        contract[2].assert_not_called()
        with torch.inference_mode():
            wrapper(x, SharedExpertsOrder.NO_OVERLAP)
        output = wrapper.output.as_subclass(torch.Tensor)
    # BF16 dot and sigmoid rounding on the doubled input give this exact value.
    expected = torch.full((1, 2560), 1.7578125, dtype=torch.bfloat16)
    torch.testing.assert_close(output, expected, rtol=0, atol=0)
    assert wrapper._output == [None, None]


@pytest.mark.parametrize("hook_site", ["gate_up_proj", "act_fn", "down_proj"])
@pytest.mark.parametrize("hook_kind", ["pre", "post"])
def test_shared_descendant_input_mutation_uses_original_gate(
    contract, hook_site, hook_kind
):
    runner = _runner_with_shared_projections()
    wrapper = runner._shared_experts
    target = getattr(wrapper._layer, hook_site)
    x = _activation()
    assert _select(runner, x) is not None
    contract[2].reset_mock()

    def mutate_input(module, args, output=None):
        args[0].mul_(2)

    register = (
        target.register_forward_pre_hook
        if hook_kind == "pre"
        else target.register_forward_hook
    )
    with register(mutate_input):
        assert _select(runner, x) is None
        contract[2].assert_not_called()
        with torch.inference_mode():
            wrapper(x, SharedExpertsOrder.NO_OVERLAP)
        output = wrapper.output.as_subclass(torch.Tensor)
    expected = torch.full((1, 2560), 1.7578125, dtype=torch.bfloat16)
    torch.testing.assert_close(output, expected, rtol=0, atol=0)
    torch.testing.assert_close(
        x.as_subclass(torch.Tensor), torch.full_like(expected, 2)
    )
    assert wrapper._output == [None, None]
    assert _select(runner, _activation()) is not None


@pytest.mark.parametrize("hook_site", ["gate_up_proj", "act_fn", "down_proj"])
@pytest.mark.parametrize("hook_kind", ["pre", "post"])
def test_shared_descendant_backward_hook_uses_original_path(
    contract, hook_site, hook_kind
):
    runner = _runner_with_shared_projections()
    target = getattr(runner._shared_experts._layer, hook_site)
    register = (
        target.register_full_backward_pre_hook
        if hook_kind == "pre"
        else target.register_full_backward_hook
    )
    with register(lambda *_: None):
        assert _select(runner, _activation()) is None
        contract[2].assert_not_called()
    assert _select(runner, _activation()) is not None


def test_shared_wrapper_delivers_score_without_storing_it(contract):
    wrapper = SharedExperts.__new__(SharedExperts)
    nn.Module.__init__(wrapper)
    wrapper.enable_dbo = False
    wrapper._output = [None, None]
    wrapper._determine_shared_experts_order = lambda _: SharedExpertsOrder.NO_OVERLAP
    seen = []

    class SharedLayer(nn.Module):
        def forward(self, x, *, native_shared_gate=None):
            seen.append(native_shared_gate)
            return x + 1

    wrapper._layer = SharedLayer()
    x = torch.ones((1, 2560), dtype=torch.bfloat16)
    score = torch.tensor([[0.123456]], dtype=torch.float32)
    wrapper(x, SharedExpertsOrder.NO_OVERLAP, native_shared_gate=score)
    assert seen[-1] is score
    assert wrapper.output.dtype == torch.bfloat16
    wrapper(x, SharedExpertsOrder.NO_OVERLAP)
    assert seen[-1] is None
    assert wrapper.output is not None
    assert wrapper._output == [None, None]


def test_shared_mlp_passes_fp32_scalar_to_scale_without_original_dot(
    contract, monkeypatch
):
    layer = _runner()._shared_experts._layer

    class Projection(nn.Module):
        def forward(self, x):
            return x, None

    layer.gate_up_proj = Projection()
    layer.act_fn = nn.Identity()
    layer.down_proj = Projection()
    original_dot = Mock(side_effect=AssertionError("Original scalar dot executed"))
    layer.expert_gate.quant_method._gemm_impl = original_dot
    scale = Mock(
        side_effect=lambda out, gate: (out.float() * gate.sigmoid()).bfloat16()
    )
    monkeypatch.setattr(ops, "qwen4_exp_native_shared_scale", scale)
    shared = torch.full((1, 2560), 1.0078125, dtype=torch.bfloat16)
    score = torch.tensor([[0.123456]], dtype=torch.float32)
    with torch.inference_mode():
        output = layer(shared, native_shared_gate=score)
    assert scale.call_args.args[1] is score
    assert scale.call_args.args[1].dtype == torch.float32
    assert output.dtype == torch.bfloat16
    torch.testing.assert_close(output, (shared.float() * score.sigmoid()).bfloat16())
    original_dot.assert_not_called()
