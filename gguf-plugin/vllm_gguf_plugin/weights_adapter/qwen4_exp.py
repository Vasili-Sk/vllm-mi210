# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Qwen3.8 Flash-Next (Qwen4Exp) GGUF adapters."""

from __future__ import annotations

import os
import re
from collections.abc import Iterable
from typing import TYPE_CHECKING, Any

import gguf
import numpy as np
import torch
from vllm.logger import init_logger

from ..gguf_files import GGUFModelFiles
from ..gguf_utils import maybe_patch_hf_config_from_gguf
from ..models.qwen4_exp import PLETableDescriptor
from ..quantization.layout import GGUFHeadTilingLayout, GGUFLinearLayout
from ..reader import get_gguf_reader
from ..weight_utils import get_gguf_tensor_names, split_stacked_experts
from .base import BaseGGUFWeightsAdapter, GGUFWeight

if TYPE_CHECKING:
    from transformers import PretrainedConfig
    from vllm.config import ModelConfig

logger = init_logger(__name__)

QWEN4_EXP_MODEL_TYPES = ("qwen4_exp", "qwen4_exp_text")
QWEN4_EXP_MTP_MODEL_TYPES = ("qwen4_exp_mtp",)
_PLE_TENSOR = "per_layer_token_embd.weight"
_PLE_TYPES = {
    int(gguf.GGMLQuantizationType.Q5_1),
    int(gguf.GGMLQuantizationType.IQ4_NL),
}

_ATTN_NAMES = {
    "attn_q": "self_attn.q_proj",
    "attn_k": "self_attn.k_proj",
    "attn_v": "self_attn.v_proj",
    "attn_output": "self_attn.o_proj",
    "attn_q_norm": "self_attn.q_norm",
    "attn_k_norm": "self_attn.k_norm",
    "attn_qkv": "linear_attn.in_proj_qkv",
    "attn_gate": "linear_attn.in_proj_z",
    "ssm_beta": "linear_attn.in_proj_b",
    "ssm_alpha": "linear_attn.in_proj_a",
    "ssm_conv1d": "linear_attn.conv1d",
    "ssm_norm": "linear_attn.norm",
    "ssm_out": "linear_attn.out_proj",
    "ssm_dt": "linear_attn.dt_bias",
    "ssm_a": "linear_attn.A_log",
}

_MLP_NAMES = {
    "ffn_gate_inp_shexp": "mlp.shared_expert_gate",
    "ffn_gate_inp": "mlp.gate",
    "ffn_gate_exps": "mlp.experts.0.gate_proj",
    "ffn_up_exps": "mlp.experts.0.up_proj",
    "ffn_down_exps": "mlp.experts.0.down_proj",
    "ffn_gate_shexp": "mlp.shared_expert.gate_proj",
    "ffn_up_shexp": "mlp.shared_expert.up_proj",
    "ffn_down_shexp": "mlp.shared_expert.down_proj",
}

_HC_NAMES = {
    "hc_attn_down": "attn_hyper_connection.input_mix_weight_down",
    "hc_attn_inject": "attn_hyper_connection.block_inject_weight",
    "hc_attn_norm": "attn_hyper_connection.hc_norm",
    "hc_attn_up": "attn_hyper_connection.input_mix_weight_up",
    "hc_ffn_down": "mlp_hyper_connection.input_mix_weight_down",
    "hc_ffn_inject": "mlp_hyper_connection.block_inject_weight",
    "hc_ffn_norm": "mlp_hyper_connection.hc_norm",
    "hc_ffn_up": "mlp_hyper_connection.input_mix_weight_up",
}

_PLE_NAMES = {
    "ple_key": "ple.key_proj",
    "ple_value": "ple.value_proj",
    "ple_conv1d": "ple.conv1d",
    "ple_norm_key": "ple.norm_key",
    "ple_norm_query": "ple.norm_query",
    "ple_norm_conv": "ple.norm_conv",
}

_INDEXER_NAMES = {
    "indexer.q_norm": "self_attn.indexer.q_layernorm",
    "indexer.k_norm": "self_attn.indexer.k_layernorm",
    "indexer.q_proj": "self_attn.indexer.__gguf_q_proj",
    "indexer.k_proj": "self_attn.indexer.__gguf_k_proj",
}


def _positive_env(name: str, default: int, *, allow_zero: bool = False) -> int:
    value = int(os.environ.get(name, default))
    if value < 0 or (value == 0 and not allow_zero):
        qualifier = "non-negative" if allow_zero else "positive"
        raise ValueError(f"{name} must be {qualifier}, got {value}")
    return value


def _field_value(reader: gguf.GGUFReader, key: str) -> Any:
    field = reader.get_field(key)
    if field is None:
        raise ValueError(f"Qwen4Exp GGUF is missing metadata field {key!r}")
    value = field.parts[-1]
    if isinstance(value, np.ndarray):
        if value.ndim == 0 or value.size == 1:
            return value.item()
        return value.tolist()
    if hasattr(value, "item"):
        return value.item()
    return value


def _field_list(reader: gguf.GGUFReader, key: str) -> list[Any]:
    field = reader.get_field(key)
    if field is None:
        raise ValueError(f"Qwen4Exp GGUF is missing metadata field {key!r}")
    value = field.contents()
    return value if isinstance(value, list) else [value]


def find_qwen4_exp_ple_descriptor(
    files: Iterable[str],
) -> PLETableDescriptor:
    """Find and validate the single supported file-backed PLE tensor."""
    matches: list[tuple[str, gguf.GGUFReader, Any]] = []
    readers: list[gguf.GGUFReader] = []
    try:
        for path in files:
            reader = get_gguf_reader(path)
            readers.append(reader)
            for tensor in reader.tensors:
                if tensor.name == _PLE_TENSOR:
                    matches.append((str(path), reader, tensor))
        if len(matches) != 1:
            raise RuntimeError(
                f"Expected one {_PLE_TENSOR!r} tensor, found {len(matches)}"
            )
        path, reader, tensor = matches[0]
        metadata_reader = next(
            (
                candidate
                for candidate in readers
                if candidate.get_field("qwen4exp.ple.layers") is not None
            ),
            None,
        )
        if metadata_reader is None:
            raise ValueError("Qwen4Exp GGUF has no PLE metadata")
        shape = tuple(int(value) for value in tensor.shape)
        if len(shape) != 2:
            raise ValueError(f"PLE tensor must have rank 2, got GGUF shape {shape}")
        columns, rows = shape
        if int(tensor.tensor_type) not in _PLE_TYPES:
            names = ", ".join(
                gguf.GGMLQuantizationType(value).name
                for value in sorted(_PLE_TYPES)
            )
            raise ValueError(
                f"Unsupported PLE tensor type {tensor.tensor_type}; "
                f"supported: {names}"
            )
        descriptor = PLETableDescriptor(
            path=path,
            tensor_name=tensor.name,
            data_offset=int(tensor.data_offset),
            data_bytes=int(tensor.n_bytes),
            rows=rows,
            columns=columns,
            row_bytes=int(tensor.n_bytes) // rows,
            tensor_type=int(tensor.tensor_type),
            tensor_type_name=tensor.tensor_type.name,
            layer_ids=tuple(
                int(value)
                for value in _field_list(metadata_reader, "qwen4exp.ple.layers")
            ),
            ngram_size=int(
                _field_value(metadata_reader, "qwen4exp.ple.ngram_size")
            ),
            heads_per_ngram=int(
                _field_value(metadata_reader, "qwen4exp.ple.heads_per_ngram")
            ),
            eos_token_id=int(
                _field_value(metadata_reader, "qwen4exp.ple.eos_token_id")
            ),
            layer_multipliers=tuple(
                int(value)
                for value in _field_list(
                    metadata_reader, "qwen4exp.ple.layer_multipliers"
                )
            ),
            head_offsets=tuple(
                int(value)
                for value in _field_list(
                    metadata_reader, "qwen4exp.ple.head_offsets"
                )
            ),
            head_vocab_sizes=tuple(
                int(value)
                for value in _field_list(
                    metadata_reader, "qwen4exp.ple.head_vocab_sizes"
                )
            ),
            max_rows_per_lookup=_positive_env(
                "VLLM_GGUF_PLE_MAX_ROWS", 524_288
            ),
            decode_chunk_rows=_positive_env(
                "VLLM_GGUF_PLE_DECODE_CHUNK_ROWS", 4_096
            ),
            page_cache_budget_bytes=_positive_env(
                "VLLM_GGUF_PLE_PAGE_CACHE_BYTES",
                268_435_456,
                allow_zero=True,
            ),
        )
        descriptor.validate()
        return descriptor
    finally:
        # Reader arrays are read-only mappings. Dropping every reference closes
        # those temporary header mappings. Runtime opens only the exact table map.
        matches.clear()
        readers.clear()


def _split_leaf(name: str) -> tuple[str, str] | None:
    match = re.fullmatch(r"blk\.(\d+)\.(.+)\.(weight|bias)", name)
    if match is None:
        return None
    return match.group(1), f"{match.group(2)}.{match.group(3)}"


def _map_qwen4_layer(name: str, *, mtp: bool = False) -> str | None:
    if match := re.fullmatch(r"blk\.(\d+)\.ssm_a", name):
        prefix = "mtp.layers.0" if mtp else f"model.layers.{match.group(1)}"
        return f"{prefix}.linear_attn.A_log"
    split = _split_leaf(name)
    if split is None:
        return None
    layer, leaf = split
    prefix = "mtp.layers.0" if mtp else f"model.layers.{layer}"
    stem, suffix = leaf.rsplit(".", 1)

    if stem in _ATTN_NAMES:
        mapped = _ATTN_NAMES[stem]
        if stem == "ssm_dt":
            return f"{prefix}.{mapped}"
        if stem == "ssm_a":
            return f"{prefix}.{mapped}"
        return f"{prefix}.{mapped}.{suffix}"
    if stem in _MLP_NAMES:
        return f"{prefix}.{_MLP_NAMES[stem]}.{suffix}"
    if stem in _HC_NAMES:
        return f"{prefix}.{_HC_NAMES[stem]}.{suffix}"
    if stem in _PLE_NAMES and not mtp:
        return f"{prefix}.{_PLE_NAMES[stem]}.{suffix}"
    for source, target in _INDEXER_NAMES.items():
        if stem == source:
            return f"{prefix}.{target}.{suffix}"
    return None


def _target_name(name: str) -> str | None:
    globals_map = {
        "token_embd.weight": "model.embed_tokens.weight",
        "output.weight": "lm_head.weight",
        "output_hc_down.weight": (
            "model.hyper_connection_mixer.input_mix_weight_down.weight"
        ),
        "output_hc_up.weight": (
            "model.hyper_connection_mixer.input_mix_weight_up.weight"
        ),
        "output_hc_norm.weight": "model.hyper_connection_mixer.hc_norm.weight",
    }
    if name == _PLE_TENSOR:
        return None
    return globals_map.get(name) or _map_qwen4_layer(name)


def _mtp_name(name: str, block_index: int) -> str | None:
    block_prefix = f"blk.{block_index}."
    if not name.startswith(block_prefix):
        return None
    nextn = {
        f"{block_prefix}nextn.eh_proj.weight": "__qwen4exp_mtp_eh__.weight",
        f"{block_prefix}nextn.enorm.weight": "mtp.pre_fc_norm_embedding.weight",
        f"{block_prefix}nextn.hnorm.weight": "mtp.pre_fc_norm_hidden.weight",
        f"{block_prefix}nextn.hc_head_down.weight": (
            "mtp.hyper_connection_mixer.input_mix_weight_down.weight"
        ),
        f"{block_prefix}nextn.hc_head_up.weight": (
            "mtp.hyper_connection_mixer.input_mix_weight_up.weight"
        ),
        f"{block_prefix}nextn.hc_head_norm.weight": (
            "mtp.hyper_connection_mixer.hc_norm.weight"
        ),
    }
    return nextn.get(name) or _map_qwen4_layer(name, mtp=True)


def _find_nextn_block(names: Iterable[str]) -> int:
    blocks = {
        int(match.group(1))
        for name in names
        if (match := re.match(r"blk\.(\d+)\.nextn\.", name))
    }
    if len(blocks) != 1:
        raise RuntimeError(f"Expected one MTP nextn block, found {sorted(blocks)}")
    return blocks.pop()


def _gdn_layout(text_config: "PretrainedConfig") -> GGUFHeadTilingLayout | None:
    key_heads = int(getattr(text_config, "linear_num_key_heads", 0) or 0)
    value_heads = int(getattr(text_config, "linear_num_value_heads", 0) or 0)
    if not key_heads or not value_heads:
        return None
    repeat, remainder = divmod(value_heads, key_heads)
    if remainder or repeat <= 1:
        return None
    return GGUFHeadTilingLayout(
        heads_per_group=repeat,
        head_dim=int(text_config.linear_value_head_dim),
    )


def _restore_gdn_weight(
    name: str,
    weight: torch.Tensor,
    text_config: "PretrainedConfig",
    layout: GGUFHeadTilingLayout,
    quantized_bases: set[str],
) -> torch.Tensor | None:
    if name.endswith("weight_type"):
        return None
    base = name.removesuffix(".weight")
    key_heads = int(text_config.linear_num_key_heads)
    key_dim = int(text_config.linear_key_head_dim)
    if (
        base.endswith("linear_attn.out_proj")
        and name.endswith(".weight")
        and base not in quantized_bases
    ):
        return layout.weight_to_vllm(weight, dim=1)
    if base.endswith(".A_log"):
        return layout.weight_to_vllm(torch.log(-weight), dim=0, head_dim=1)
    if base.endswith(".dt_bias"):
        return layout.weight_to_vllm(weight, dim=0, head_dim=1)
    if base.endswith("linear_attn.in_proj_z"):
        return layout.weight_to_vllm(weight, dim=0)
    if base.endswith(("linear_attn.in_proj_a", "linear_attn.in_proj_b")):
        return layout.weight_to_vllm(weight, dim=0, head_dim=1)
    if base.endswith("linear_attn.in_proj_qkv"):
        qk_rows = key_dim * key_heads * 2
        value = layout.weight_to_vllm(weight[qk_rows:], dim=0)
        return torch.cat([weight[:qk_rows], value], dim=0)
    if base.endswith("linear_attn.conv1d") and weight.dim() == 2:
        qk_rows = key_dim * key_heads * 2
        value = layout.weight_to_vllm(weight[qk_rows:], dim=0)
        return torch.cat([weight[:qk_rows], value], dim=0).unsqueeze(1)
    return None


def _is_hc_projection(name: str) -> bool:
    return "hyper_connection" in name and name.endswith(
        (
            ".input_mix_weight_down.weight",
            ".block_inject_weight.weight",
            ".input_mix_weight_up.weight",
        )
    )


def _dequantize(
    weight: torch.Tensor, weight_type: int, dtype: torch.dtype
) -> torch.Tensor:
    quant_type = gguf.GGMLQuantizationType(weight_type)
    array = gguf.quants.dequantize(weight.detach().cpu().numpy(), quant_type)
    return torch.from_numpy(np.asarray(array)).to(dtype=dtype)


def _transform_qwen4_weights(
    weights: Iterable[GGUFWeight],
    model_config: "ModelConfig",
    *,
    mtp: bool,
) -> Iterable[GGUFWeight]:
    text_config = model_config.hf_config.get_text_config()
    layout = _gdn_layout(text_config)
    quantized_bases: set[str] = set()
    weight_types: dict[str, int] = {}
    index_parts: dict[str, dict[str, torch.Tensor]] = {}
    eh_weight_type: int | None = None

    for name, weight in weights:
        if name.endswith(".weight_type"):
            base = name.removesuffix(".weight_type")
            quantized_bases.add(base)
            value = int(weight.item())
            if _is_hc_projection(base + ".weight"):
                weight_types[base] = value
                continue
            if mtp and base == "__qwen4exp_mtp_eh__":
                eh_weight_type = value
                continue
            yield name, weight
            continue

        if _is_hc_projection(name):
            base = name.removesuffix(".weight")
            if base in weight_types:
                value = _dequantize(
                    weight, weight_types[base], model_config.dtype
                )
            elif weight.is_floating_point():
                value = weight.to(dtype=model_config.dtype)
            else:
                raise RuntimeError(f"Missing GGUF weight type for {name}")
            yield name, value
            continue

        if mtp and name == "__qwen4exp_mtp_eh__.weight":
            if eh_weight_type is None:
                raise RuntimeError("Missing GGUF weight type for MTP eh_proj")
            if weight.dim() != 2 or weight.shape[1] % 2:
                raise ValueError(f"Unexpected packed MTP eh_proj shape {weight.shape}")
            split = weight.shape[1] // 2
            marker = weight.new_tensor(eh_weight_type, dtype=torch.int32)
            yield "mtp.fc_embedding.weight_type", marker
            yield "mtp.fc_hidden.weight_type", marker.clone()
            yield "mtp.fc_embedding.weight", weight[:, :split].contiguous()
            yield "mtp.fc_hidden.weight", weight[:, split:].contiguous()
            continue

        if ".indexer.__gguf_" in name:
            base, marker, suffix = name.partition(".__gguf_")
            part = suffix.removesuffix("_proj.weight")
            if part not in {"q", "k"}:
                raise ValueError(f"Unexpected QSA indexer part in {name}")
            parts = index_parts.setdefault(base, {})
            parts[part] = weight
            if parts.keys() >= {"q", "k"}:
                yield f"{base}.index_qk_proj.weight", torch.cat(
                    [parts["q"], parts["k"]], dim=0
                )
                del index_parts[base]
            continue

        if layout is not None:
            restored = _restore_gdn_weight(
                name, weight, text_config, layout, quantized_bases
            )
            if restored is not None:
                yield name, restored
                continue
        if name.endswith(".A_log"):
            yield name, torch.log(-weight)
            continue
        if name.endswith(
            (
                "norm.weight",
                "norm_embedding.weight",
                "norm_hidden.weight",
                "norm_key.weight",
                "norm_query.weight",
                "norm_conv.weight",
            )
        ) and not name.endswith("linear_attn.norm.weight"):
            yield name, weight - 1
            continue
        if name.endswith("conv1d.weight") and weight.dim() == 2:
            weight = weight.unsqueeze(1)
        elif (
            name.endswith(".weight")
            and weight.dim() == 1
            and "norm" not in name
            and name.removesuffix(".weight") not in quantized_bases
        ):
            weight = weight.unsqueeze(0)
        yield name, weight

    if index_parts:
        missing = {
            base: sorted({"q", "k"} - parts.keys())
            for base, parts in index_parts.items()
        }
        raise RuntimeError(f"Incomplete QSA indexer Q/K pairs: {missing}")


class Qwen4ExpGGUFAdapter(BaseGGUFWeightsAdapter):
    """Text-only Qwen3.8 Flash-Next target with a file-backed PLE table."""

    extra_unquantized_modules = (
        "attn_hyper_connection.input_mix_weight_down",
        "attn_hyper_connection.block_inject_weight",
        "attn_hyper_connection.input_mix_weight_up",
        "mlp_hyper_connection.input_mix_weight_down",
        "mlp_hyper_connection.block_inject_weight",
        "mlp_hyper_connection.input_mix_weight_up",
        "hyper_connection_mixer.input_mix_weight_down",
        "hyper_connection_mixer.input_mix_weight_up",
        "self_attn.indexer.index_qk_proj",
    )

    @classmethod
    def matches(cls, config: "PretrainedConfig") -> bool:
        return config.model_type in QWEN4_EXP_MODEL_TYPES

    @classmethod
    def architecture(cls, config: "PretrainedConfig") -> str | None:
        del config
        return "Qwen4ExpForCausalLM"

    def patch_hf_config(
        self,
        files: GGUFModelFiles,
        hf_config: "PretrainedConfig",
    ) -> "PretrainedConfig":
        patched = maybe_patch_hf_config_from_gguf(
            files.primary_backbone,
            hf_config,
            mmproj_path=None,
        )
        text_config = patched.get_text_config()
        # The pinned davetha config predates these Transformers fields. Keep
        # them explicit so reconstruction cannot silently discard them.
        text_config.seed = int(getattr(text_config, "seed", 1234))
        text_config.split_ngram_parts = int(
            getattr(text_config, "split_ngram_parts", 128)
        )
        text_config.number_of_conv_states = int(
            getattr(text_config, "number_of_conv_states", 3)
        )
        descriptor = find_qwen4_exp_ple_descriptor(files.backbone)
        expected_layers = [int(layer) + 1 for layer in descriptor.layer_ids]
        if list(text_config.ple_layer_ids) != expected_layers:
            raise ValueError(
                f"PLE layer mismatch: config={text_config.ple_layer_ids}, "
                f"GGUF={expected_layers}"
            )
        if int(text_config.ngram_size) != descriptor.ngram_size:
            raise ValueError("PLE ngram_size differs between config and GGUF")
        if int(text_config.heads_per_ngram) != descriptor.heads_per_ngram:
            raise ValueError("PLE heads_per_ngram differs between config and GGUF")
        if int(text_config.ple_embed_dim) != (
            descriptor.columns
            * (descriptor.ngram_size - 1)
            * descriptor.heads_per_ngram
        ):
            raise ValueError("PLE embedding width differs between config and GGUF")
        if int(text_config.eos_token_id) != descriptor.eos_token_id:
            raise ValueError(
                f"PLE EOS mismatch: config={text_config.eos_token_id}, "
                f"GGUF={descriptor.eos_token_id}"
            )
        text_config._vllm_qwen4exp_ple_backend = "gguf_file"
        text_config._vllm_qwen4exp_ple_descriptor = descriptor.to_dict()
        if hasattr(patched, "text_config"):
            patched.text_config = text_config
        patched.architectures = ["Qwen4ExpForCausalLM"]
        return patched

    def build_name_map(
        self,
        files: GGUFModelFiles,
        model_config: "ModelConfig",
    ) -> dict[str, str]:
        del model_config
        names = sorted(get_gguf_tensor_names(files.backbone))
        name_map = {name: mapped for name in names if (mapped := _target_name(name))}
        ignored = {name for name in names if name == _PLE_TENSOR}
        unmapped = sorted(set(names) - set(name_map) - ignored)
        if unmapped:
            raise RuntimeError(f"Unmapped Qwen4Exp GGUF tensors: {unmapped}")
        if ignored != {_PLE_TENSOR}:
            raise RuntimeError("Qwen4Exp PLE tensor was not isolated")
        return name_map

    def get_linear_layouts(
        self,
        files: GGUFModelFiles,
        model_config: "ModelConfig",
        name_map: dict[str, str],
    ) -> dict[str, GGUFLinearLayout]:
        del files
        layout = _gdn_layout(model_config.hf_config.get_text_config())
        if layout is None:
            return {}
        return {
            mapped.removesuffix(".weight"): layout
            for mapped in name_map.values()
            if mapped.endswith("linear_attn.out_proj.weight")
        }

    def transform_weights(
        self,
        weights: Iterable[GGUFWeight],
        model_config: "ModelConfig",
    ) -> Iterable[GGUFWeight]:
        yield from split_stacked_experts(
            _transform_qwen4_weights(weights, model_config, mtp=False)
        )
        descriptor = PLETableDescriptor.from_dict(
            model_config.hf_config.get_text_config()._vllm_qwen4exp_ple_descriptor
        )
        for layer in descriptor.layer_ids:
            prefix = f"model.layers.{layer}.ple.ple_embedding"
            yield (
                f"{prefix}.layer_multipliers",
                torch.tensor(descriptor.layer_multipliers, dtype=torch.int64),
            )
            yield (
                f"{prefix}.ngram_heads_offsets",
                torch.tensor(descriptor.head_offsets, dtype=torch.int64),
            )
            yield (
                f"{prefix}.ngram_heads_vocab_sizes",
                torch.tensor(descriptor.head_vocab_sizes, dtype=torch.int64),
            )


class Qwen4ExpMtpGGUFAdapter(BaseGGUFWeightsAdapter):
    """The local single-block Q8_0 Qwen4Exp MTP GGUF sidecar."""

    extra_unquantized_modules = Qwen4ExpGGUFAdapter.extra_unquantized_modules + (
        "embed_tokens",
        "lm_head",
    )

    @classmethod
    def matches(cls, config: "PretrainedConfig") -> bool:
        return config.model_type in QWEN4_EXP_MTP_MODEL_TYPES

    @classmethod
    def architecture(cls, config: "PretrainedConfig") -> str | None:
        del config
        return "Qwen4ExpMTP"

    def build_name_map(
        self,
        files: GGUFModelFiles,
        model_config: "ModelConfig",
    ) -> dict[str, str]:
        del model_config
        names = sorted(get_gguf_tensor_names(files.backbone))
        block = _find_nextn_block(names)
        name_map = {
            name: mapped
            for name in names
            if (mapped := _mtp_name(name, block))
        }
        unmapped = sorted(set(names) - set(name_map))
        if unmapped:
            raise RuntimeError(f"Unmapped Qwen4Exp MTP GGUF tensors: {unmapped}")
        logger.info("Loading Qwen4Exp MTP draft from GGUF block %d", block)
        return name_map

    def get_linear_layouts(
        self,
        files: GGUFModelFiles,
        model_config: "ModelConfig",
        name_map: dict[str, str],
    ) -> dict[str, GGUFLinearLayout]:
        del files
        layout = _gdn_layout(model_config.hf_config.get_text_config())
        if layout is None:
            return {}
        return {
            mapped.removesuffix(".weight"): layout
            for mapped in name_map.values()
            if mapped.endswith("linear_attn.out_proj.weight")
        }

    def transform_weights(
        self,
        weights: Iterable[GGUFWeight],
        model_config: "ModelConfig",
    ) -> Iterable[GGUFWeight]:
        yield from split_stacked_experts(
            _transform_qwen4_weights(weights, model_config, mtp=True)
        )
