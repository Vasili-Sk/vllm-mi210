# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Fused ROCm operations for the Qwen4Exp QSA indexer."""

from __future__ import annotations

from typing import Any, TypedDict

import torch

from vllm import _custom_ops as vllm_ops
from vllm import envs

_SUPPORTED_LAYERS = frozenset((3, 7, 11, 15, 19, 23, 27, 31, 35, 39, 43, 47))


class _PreparedState(TypedDict):
    weight: torch.Tensor
    query_gamma: torch.Tensor
    key_gamma: torch.Tensor
    rope_cache: torch.Tensor


_PREPARED: dict[int, _PreparedState] = {}


def _release_model_prepared_state(model: torch.nn.Module) -> None:
    """Release this model's prepared tensors after its graphs are torn down."""
    for module in model.modules():
        _PREPARED.pop(id(module), None)


def _native_ops_available() -> bool:
    return (
        hasattr(torch.ops, "_rocm_C")
        and hasattr(torch.ops._rocm_C, "qwen4_exp_qsa_project")
        and hasattr(torch.ops._rocm_C, "qwen4_exp_qsa_normalize_key")
    )


def _is_gfx90a(tensor: torch.Tensor) -> bool:
    if not tensor.is_cuda:
        return False
    properties = torch.cuda.get_device_properties(tensor.device)
    return str(getattr(properties, "gcnArchName", "")).startswith("gfx90a")


def _model_supported(module: Any) -> bool:
    return (
        int(module.index_n_heads) == 4
        and int(module.index_kv_heads) == 1
        and int(module.index_head_dim) == 128
        and int(module.compress_ratio) == 4
        and int(module.layer_id) in _SUPPORTED_LAYERS
    )


def _rope_state(module: Any, like: torch.Tensor) -> tuple[bool, torch.Tensor | None]:
    rotary = getattr(module, "rotary_emb", None)
    if rotary is None:
        return False, None
    try:
        section_value = getattr(rotary, "mrope_section", ())
        section = tuple(int(value) for value in section_value) if section_value else ()
        class_name = type(rotary).__qualname__.lower()
        cache = rotary._match_cos_sin_cache_dtype(like)  # noqa: SLF001
        supported = (
            int(getattr(rotary, "rotary_dim", -1)) == 64
            and bool(getattr(rotary, "is_neox_style", False))
            and "mrope" not in class_name
            and "mrotary" not in class_name
            and not section
            and cache.dtype == torch.bfloat16
            and tuple(cache.shape) == (262144, 64)
            and tuple(cache.stride()) == (64, 1)
            and cache.device == like.device
        )
        return supported, cache
    except (AttributeError, TypeError, ValueError):
        return False, None


def _common_supported(module: Any, like: torch.Tensor) -> bool:
    if not envs.VLLM_ROCM_QSA_FUSED or not _native_ops_available():
        return False
    if not _is_gfx90a(like) or not _model_supported(module):
        return False
    rope_supported, _ = _rope_state(module, like)
    return rope_supported


def supports_fused_project(
    module: Any,
    hidden_states: torch.Tensor,
    positions: torch.Tensor,
) -> bool:
    try:
        return (
            _common_supported(module, hidden_states)
            and hidden_states.dtype == torch.bfloat16
            and tuple(hidden_states.shape) == (1, 2560)
            and tuple(hidden_states.stride()) == (2560, 1)
            and positions.dtype == torch.int64
            and positions.device == hidden_states.device
            and tuple(positions.shape) == (1,)
            and tuple(positions.stride()) == (1,)
        )
    except (AttributeError, RuntimeError, TypeError, ValueError):
        return False


def _select_key_position(module: Any, first_positions: torch.Tensor) -> torch.Tensor:
    rotary = getattr(module, "rotary_emb", None)
    section = getattr(rotary, "mrope_section", ()) if rotary is not None else ()
    class_name = type(rotary).__qualname__.lower() if rotary is not None else ""
    if section or "mrope" in class_name or "mrotary" in class_name:
        raise ValueError("fused QSA does not support MRoPE key positions")
    return first_positions[:, 0]


def supports_fused_key_norm(
    module: Any,
    keys: torch.Tensor,
    first_positions: torch.Tensor,
) -> bool:
    try:
        selected_position = _select_key_position(module, first_positions)
        return (
            _common_supported(module, keys)
            and keys.dtype == torch.bfloat16
            and tuple(keys.shape) == (1, 1, 128)
            and tuple(keys.stride()) == (128, 128, 1)
            and first_positions.dtype == torch.int64
            and first_positions.device == keys.device
            and tuple(first_positions.shape) == (1, 3)
            and tuple(first_positions.stride()) == (3, 1)
            and tuple(selected_position.shape) == (1,)
            and tuple(selected_position.stride()) in ((1,), (3,))
        )
    except (AttributeError, RuntimeError, TypeError, ValueError):
        return False


def _prepare(module: Any, like: torch.Tensor) -> _PreparedState:
    cached = _PREPARED.get(id(module))
    if cached is not None:
        return cached
    if torch.cuda.is_current_stream_capturing():
        raise RuntimeError("QSA fused operation was not prepared before graph capture")

    projection = getattr(module, "index_qk_proj", None)
    weight = getattr(projection, "weight", None)
    rope_supported, rope_cache = _rope_state(module, like)
    if (
        weight is None
        or weight.dtype != torch.bfloat16
        or weight.device != like.device
        or tuple(weight.shape) != (640, 2560)
        or tuple(weight.stride()) != (2560, 1)
        or not weight.is_contiguous()
        or not rope_supported
        or rope_cache is None
    ):
        raise RuntimeError("QSA fused projection contract mismatch")

    gammas: list[torch.Tensor] = []
    for name in ("q_layernorm", "k_layernorm"):
        norm = getattr(module, name, None)
        source = getattr(norm, "weight", None)
        if (
            source is None
            or source.dtype != torch.bfloat16
            or source.device != like.device
            or tuple(source.shape) != (128,)
            or tuple(source.stride()) != (1,)
            or float(getattr(norm, "variance_epsilon", float("nan"))) != 1e-6
        ):
            raise RuntimeError(f"QSA fused {name} contract mismatch")
        gammas.append((source.float() + 1.0).contiguous())

    prepared: _PreparedState = {
        "weight": weight,
        "query_gamma": gammas[0],
        "key_gamma": gammas[1],
        "rope_cache": rope_cache,
    }
    _PREPARED[id(module)] = prepared
    return prepared


def qsa_fused_project(
    module: Any,
    hidden_states: torch.Tensor,
    positions: torch.Tensor,
) -> tuple[torch.Tensor, torch.Tensor] | None:
    """Run fused Q/K projection, query RMSNorm, and query RoPE."""

    if not supports_fused_project(module, hidden_states, positions):
        return None
    prepared = _prepare(module, hidden_states)
    output = vllm_ops.qwen4_exp_qsa_project(
        prepared["weight"],
        hidden_states,
        prepared["query_gamma"],
        positions,
        prepared["rope_cache"],
    )
    return output[:512].view(1, 4, 128), output[512:].view(1, 1, 128)


def qsa_fused_normalize_key(
    module: Any,
    keys: torch.Tensor,
    first_positions: torch.Tensor,
) -> torch.Tensor | None:
    """Run fused compressed-key RMSNorm and key RoPE."""

    if not supports_fused_key_norm(module, keys, first_positions):
        return None
    prepared = _prepare(module, keys)
    position = _select_key_position(module, first_positions)
    output = vllm_ops.qwen4_exp_qsa_normalize_key(
        keys.reshape(1, 128),
        prepared["key_gamma"],
        position,
        prepared["rope_cache"],
    )
    return output.view(1, 1, 128)


def qsa_fused_state() -> dict[str, int | bool]:
    """Return process-local diagnostics for the fused QSA route."""

    return {
        "enabled": envs.VLLM_ROCM_QSA_FUSED,
        "native_ops_available": _native_ops_available(),
        "prepared_modules": len(_PREPARED),
    }


__all__ = [
    "qsa_fused_normalize_key",
    "qsa_fused_project",
    "qsa_fused_state",
    "supports_fused_key_norm",
    "supports_fused_project",
]
