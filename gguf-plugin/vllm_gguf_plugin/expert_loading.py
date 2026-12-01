# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Select and place stored Qwen4Exp expert slabs without changing their layout."""

from __future__ import annotations

import logging
import os
import re
from collections.abc import Iterator
from contextlib import contextmanager

import gguf
import numpy as np
import torch

from .iq4nl import IQ4NL_LAYOUT_PLANES, iq4nl_layout
from .load_options import GGUFLoadOptions
from .mmap_gpu import MmapGPUCopier, _memory_guard
from .quantization.params import _materialize_gguf_moe_param
from .triton.fused_moe.utils import Q2_LAYOUT_PLANES, q2_0_weight_layout
from .weights_adapter.qwen4_exp import Qwen4ExpGGUFAdapter

logger = logging.getLogger(__name__)
_EXPERT_NAME = re.compile(
    r"(?P<module>.+\.experts)\.0\.(?P<role>gate|up|down)_proj\.weight$"
)


def _unsupported_reason(model, adapter) -> str | None:
    if type(adapter) is not Qwen4ExpGGUFAdapter:
        return "mmap_gpu supports the Qwen4Exp backbone only"
    if not torch.version.hip:
        return "mmap_gpu requires ROCm PyTorch"
    parallel = model.vllm_config.parallel_config
    if (
        parallel.tensor_parallel_size != 1
        or parallel.pipeline_parallel_size != 1
        or parallel.enable_eplb
    ):
        return "mmap_gpu requires TP=PP=1 with EPLB disabled"
    found = False
    for module in model.modules():
        layer = getattr(module, "routed_experts", None)
        if layer is None:
            continue
        found = True
        config = layer.moe_config
        if (
            config.moe_parallel_config.tp_size != 1
            or config.moe_parallel_config.ep_size != 1
            or config.num_experts != config.num_logical_experts
            or layer.expert_map_manager.num_fused_shared_experts != 0
        ):
            return "mmap_gpu requires TP=EP=1 with no expert remapping"
        for param in (layer.w13_weight, layer.w2_weight):
            if param.device.type != "cuda":
                return "mmap_gpu requires GPU expert storage"
            if getattr(param, "is_transposed", False):
                return "mmap_gpu does not support transposed expert storage"
            if (
                not isinstance(param, torch.nn.parameter.UninitializedParameter)
                and param.numel()
            ):
                return "mmap_gpu supports initial loads, not reloads"
    return None if found else "mmap_gpu found no routed expert layers"


@contextmanager
def expert_loader(
    model, adapter, options: GGUFLoadOptions
) -> Iterator[GGUFExpertMmapLoader | None]:
    """Use the fast path when supported; never hide a transfer or data error."""
    if options.mmap_gpu is False:
        yield None
        return
    reason = _unsupported_reason(model, adapter)
    if reason is not None:
        if options.mmap_gpu is True:
            raise ValueError(reason)
        logger.debug("Use the normal GGUF expert loader: %s", reason)
        yield None
        return
    transfer = GGUFExpertMmapLoader(model, options.window_bytes, options.transfer_mode)
    try:
        yield transfer
        if options.mmap_gpu is True and transfer.copier.stats.tensors == 0:
            raise RuntimeError("mmap_gpu did not load any expert tensors")
    finally:
        transfer.report()


class GGUFExpertMmapLoader:
    def __init__(
        self, model: torch.nn.Module, window_bytes: int, mode: str = "auto"
    ) -> None:
        self.model = model
        self.copier = MmapGPUCopier(window_bytes, mode)
        self._loaded: set[str] = set()
        self._parameters: set[int] = set()

    def __call__(self, path: str, name: str, tensor: gguf.ReaderTensor) -> bool:
        match = _EXPERT_NAME.fullmatch(name)
        if match is None or tensor.data.ndim != 3:
            return False
        if tensor.data.dtype != np.uint8 or tensor.tensor_type.name in {
            "F32",
            "F16",
            "BF16",
        }:
            return False
        layer = self.model.get_submodule(match["module"]).routed_experts
        role = match["role"]
        shard_id = {"gate": "w1", "up": "w3", "down": "w2"}[role]
        param = getattr(layer, "w2_weight" if role == "down" else "w13_weight")
        parallel = layer.moe_config.moe_parallel_config
        if (
            parallel.tp_size != 1
            or parallel.ep_size != 1
            or layer.expert_map_manager.num_fused_shared_experts != 0
            or layer.moe_config.num_experts != tensor.data.shape[0]
            or layer.moe_config.num_logical_experts != tensor.data.shape[0]
        ):
            raise ValueError("mmap_gpu requires TP=EP=1 with no expert remapping")
        if (
            id(param) not in self._parameters
            and not isinstance(param, torch.nn.parameter.UninitializedParameter)
            and param.numel() != 0
        ):
            raise ValueError("mmap_gpu only supports initial expert loads, not reloads")
        if getattr(param, "is_transposed", False):
            raise ValueError("mmap_gpu does not support transposed expert storage")
        if name in self._loaded:
            raise ValueError(f"Duplicate GGUF expert slab: {name}")
        shape = tuple(int(value) for value in tensor.data.shape)
        if np.prod(shape, dtype=object) != int(tensor.n_bytes):
            raise ValueError("GGUF expert shape and byte count differ")
        offset, size = int(tensor.data_offset), int(tensor.n_bytes)
        if offset < 0 or size <= 0 or size > os.stat(path).st_size - offset:
            raise ValueError("GGUF expert range exceeds the file")
        self.copier.stats.min_available_bytes = min(
            self.copier.stats.min_available_bytes, _memory_guard()
        )
        _materialize_gguf_moe_param(
            layer, param, torch.empty(shape, device="meta", dtype=torch.uint8), shard_id
        )
        if q2_0_weight_layout(param.data) == Q2_LAYOUT_PLANES:
            raise ValueError("mmap_gpu cannot reload plane-repacked storage")
        if iq4nl_layout(param.data) == IQ4NL_LAYOUT_PLANES:
            raise ValueError("mmap_gpu cannot reload IQ4_NL plane-repacked storage")
        dst = param.data
        if role != "down":
            dst = dst.narrow(1, 0 if role == "gate" else shape[1], shape[1])
        if tuple(dst.shape) != shape:
            raise ValueError(f"GGUF expert destination shape mismatch for {name}")
        self.copier.copy(path, offset, dst)
        self._loaded.add(name)
        self._parameters.add(id(param))
        return True

    def report(self) -> None:
        self.copier.close()
        logger.info("GGUF mmap_gpu transfer totals: %s", self.copier.stats)
