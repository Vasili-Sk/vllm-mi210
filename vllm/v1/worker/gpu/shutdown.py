# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
import torch.nn as nn

from vllm.config import VllmConfig
from vllm.logger import init_logger

logger = init_logger(__name__)


def free_before_shutdown(
    vllm_config: VllmConfig,
    model: nn.Module | None = None,
    draft_model: nn.Module | None = None,
) -> None:
    from vllm.compilation.wrapper import TorchCompileWithNoGuardsWrapper
    from vllm.model_executor.layers.rotary_embedding import _ROPE_DICT
    from vllm.model_executor.model_loader.reload.layerwise import (
        _release_model_reload_state,
    )
    from vllm.models.qwen4_exp.amd.ops.qsa_fused import _release_model_prepared_state
    from vllm.v1.worker.workspace import reset_workspace_manager

    for owned_model in (model, draft_model):
        if owned_model is not None:
            for module in owned_model.modules():
                if isinstance(module, TorchCompileWithNoGuardsWrapper):
                    module.cleanup()
            _release_model_reload_state(owned_model)
            _release_model_prepared_state(owned_model)

    cache_config = vllm_config.cache_config
    cache_config.num_gpu_blocks = None

    compilation_config = vllm_config.compilation_config
    compilation_config.static_forward_context.clear()

    _ROPE_DICT.clear()
    reset_workspace_manager()
