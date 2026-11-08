# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Default-off M1 router/shared gate with call-local FP32 results."""

import torch

import vllm.envs as envs
from vllm.config.compilation import CUDAGraphMode
from vllm.forward_context import get_forward_context, is_forward_context_available
from vllm.model_executor.layers.fused_moe.runner.shared_experts import (
    SharedExpertsOrder,
)
from vllm.platforms import current_platform


def _input_supported(
    tensor: torch.Tensor, shape: tuple[int, int], device: torch.device
) -> bool:
    return (
        tensor.device == device
        and tensor.dtype == torch.bfloat16
        and tuple(tensor.shape) == shape
        and tensor.layout == torch.strided
        and tensor.is_contiguous()
        and tensor.data_ptr() % 16 == 0
    )


def _has_local_hooks(module: torch.nn.Module) -> bool:
    return any(
        getattr(module, name, None)
        for name in (
            "_forward_hooks",
            "_forward_pre_hooks",
            "_backward_hooks",
            "_backward_pre_hooks",
        )
    )


def try_native_router_shared_gate(
    runner,
    hidden_states: torch.Tensor,
    shared_experts_input: torch.Tensor | None,
) -> tuple[torch.Tensor, torch.Tensor] | None:
    """Return FP32 scores, or leave every original consumer unchanged."""
    if not envs.VLLM_ROCM_NATIVE_ROUTER_SHARED_GATE:
        return None
    if (
        not current_platform.is_rocm()
        or not torch.is_inference_mode_enabled()
        or torch.is_autocast_enabled("cuda")
    ):
        return None
    if not is_forward_context_available():
        return None
    context = get_forward_context()
    if context.is_prefill is not False or context.vllm_config is None:
        return None
    config = context.vllm_config
    global_hooks = torch.nn.modules.module
    if (
        global_hooks._global_forward_hooks
        or global_hooks._global_forward_pre_hooks
        or global_hooks._global_backward_hooks
        or global_hooks._global_backward_pre_hooks
    ):
        return None
    if (
        envs.VLLM_BATCH_INVARIANT
        or config.kernel_config.linear_backend != "auto"
        or config.lora_config is not None
        or config.speculative_config is not None
        or config.parallel_config.pipeline_parallel_size != 1
        or config.parallel_config.enable_eplb
        or config.compilation_config.cudagraph_mode
        not in (CUDAGraphMode.NONE, CUDAGraphMode.FULL_DECODE_ONLY)
    ):
        return None
    if (
        runner.gate is None
        or runner._shared_experts is None
        or runner._fse_fuse_gate
        or runner.enable_dbo
        or runner.routed_input_transform is not None
        or runner.routed_output_transform is not None
        or runner.moe_config.is_sequence_parallel
        or any(
            getattr(runner.moe_config, name) != 1
            for name in ("tp_size", "dp_size", "ep_size", "pcp_size", "sp_size")
        )
    ):
        return None
    if not hidden_states.is_cuda or not _input_supported(
        hidden_states, (1, 2560), hidden_states.device
    ):
        return None
    if (
        not isinstance(shared_experts_input, torch.Tensor)
        or not _input_supported(shared_experts_input, (1, 2560), hidden_states.device)
        or shared_experts_input.data_ptr() != hidden_states.data_ptr()
    ):
        return None

    # Import after the basic guards to avoid a model/runner import cycle.
    from vllm.model_executor.layers.linear import (
        ReplicatedLinear,
        UnquantizedLinearMethod,
    )
    from vllm.model_executor.models.qwen2_moe import Qwen2MoeMLP

    shared_layer = runner._shared_experts._layer
    if type(shared_layer) is not Qwen2MoeMLP:
        return None
    # A descendant hook can mutate the aliased input before the original gate.
    # Hoist the scalar only when the complete shared computation has no hooks.
    if _has_local_hooks(runner._shared_experts) or any(
        _has_local_hooks(module) for module in shared_layer.modules()
    ):
        return None
    shared_gate = shared_layer.expert_gate
    if shared_gate is None:
        return None
    for gate, shape in ((runner.gate, (512, 2560)), (shared_gate, (1, 2560))):
        if (
            type(gate) is not ReplicatedLinear
            or type(gate.quant_method) is not UnquantizedLinearMethod
            or gate.bias is not None
            or _has_local_hooks(gate)
            or not _input_supported(gate.weight, shape, hidden_states.device)
        ):
            return None
    if (
        runner._shared_experts._determine_shared_experts_order(shared_experts_input)
        != SharedExpertsOrder.NO_OVERLAP
    ):
        return None
    arch = torch.cuda.get_device_properties(hidden_states.device).gcnArchName
    if arch.split(":", 1)[0] != "gfx90a":
        return None
    if not hasattr(torch.ops._rocm_C, "qwen4_exp_router_shared_gate") or not hasattr(
        torch.ops._rocm_C, "qwen4_exp_native_shared_scale"
    ):
        return None

    from vllm import _custom_ops as ops

    scores = ops.qwen4_exp_router_shared_gate(
        runner.gate.weight, shared_gate.weight, hidden_states
    )
    return scores[:, :512], scores[:, 512:]
