# SPDX-License-Identifier: Apache-2.0
"""GGUF-backed implementation of the Qwen4Exp PLE backend interface."""

from __future__ import annotations

from typing import Any

import torch
from torch import nn
from vllm.models.qwen4_exp.ple_backend import Qwen4ExpPLEEmbeddingBackend

from .ple import FileBackedPLETable, PLETableDescriptor


class GGUFFilePLEEmbedding(Qwen4ExpPLEEmbeddingBackend):
    """Bounded quantized GGUF PLE table with stable staging tensors."""

    def __init__(
        self,
        *,
        descriptor_value: dict[str, Any],
        vocab_size: int,
        embedding_dim: int,
        params_dtype: torch.dtype,
        expected_multipliers: list[int],
        expected_head_sizes: list[int],
        expected_head_offsets: list[int],
        expected_eos_token_id: int,
    ) -> None:
        super().__init__()
        descriptor = PLETableDescriptor.from_dict(descriptor_value)
        descriptor.validate()
        if descriptor.rows != vocab_size:
            raise ValueError(
                f"GGUF PLE row count {descriptor.rows} != expected {vocab_size}"
            )
        if descriptor.columns != embedding_dim:
            raise ValueError(
                f"GGUF PLE row width {descriptor.columns} != expected "
                f"{embedding_dim}"
            )
        if descriptor.layer_multipliers != tuple(expected_multipliers):
            raise ValueError("GGUF PLE hash multipliers do not match the model config")
        if descriptor.head_vocab_sizes != tuple(expected_head_sizes):
            raise ValueError("GGUF PLE vocabulary sizes do not match the model config")
        if descriptor.head_offsets != tuple(expected_head_offsets):
            raise ValueError("GGUF PLE vocabulary offsets do not match the model config")
        if descriptor.eos_token_id != expected_eos_token_id:
            raise ValueError("GGUF PLE EOS token does not match the model config")

        self.descriptor = descriptor
        self.table = FileBackedPLETable(descriptor)
        self.org_vocab_size = vocab_size
        self.embedding_dim = embedding_dim
        self.params_dtype = params_dtype
        self.weight = nn.Parameter(
            torch.empty(0, dtype=params_dtype), requires_grad=False
        )
        self.weight._no_reinit = True
        self._ids_host: torch.Tensor | None = None
        self._rows_host: torch.Tensor | None = None
        self._rows_device: torch.Tensor | None = None
        self._pinned_bytes = 0
        self._max_tokens = 0
        self._ngram_heads = 0
        self._head_dim = 0

    def initialize_staging(
        self,
        max_tokens: int,
        ngram_heads: int,
        head_dim: int,
        device: torch.device,
    ) -> None:
        required_rows = max_tokens * ngram_heads
        if required_rows > self.descriptor.max_rows_per_lookup:
            raise RuntimeError(
                f"GGUF PLE needs {required_rows} rows for one scheduler batch, "
                f"but its limit is {self.descriptor.max_rows_per_lookup}"
            )
        self._max_tokens = max_tokens
        self._ngram_heads = ngram_heads
        self._head_dim = head_dim
        self._ids_host = torch.empty(
            (max_tokens, ngram_heads),
            dtype=torch.int64,
            device="cpu",
            pin_memory=True,
        )
        self._rows_host = torch.empty(
            (max_tokens, ngram_heads, head_dim),
            dtype=self.params_dtype,
            device="cpu",
            pin_memory=True,
        )
        self._rows_device = torch.empty(
            (max_tokens, ngram_heads, head_dim),
            dtype=self.params_dtype,
            device=device,
        )
        self._pinned_bytes = (
            self._ids_host.numel() * self._ids_host.element_size()
            + self._rows_host.numel() * self._rows_host.element_size()
        )

    def prepare_rows(
        self,
        ngram_ids: torch.Tensor,
        actual_tokens: int,
        padded_tokens: int,
    ) -> None:
        if (
            self._ids_host is None
            or self._rows_host is None
            or self._rows_device is None
        ):
            raise RuntimeError("GGUF PLE staging was not initialized")
        if padded_tokens > self._max_tokens or actual_tokens > padded_tokens:
            raise ValueError(
                f"Invalid GGUF PLE token counts: actual={actual_tokens}, "
                f"padded={padded_tokens}, max={self._max_tokens}"
            )
        expected = (actual_tokens, self._ngram_heads)
        if tuple(ngram_ids.shape) != expected:
            raise ValueError(
                f"GGUF PLE row-id shape must be {expected}, got "
                f"{tuple(ngram_ids.shape)}"
            )
        if actual_tokens:
            ids_host = self._ids_host[:actual_tokens]
            ids_host.copy_(ngram_ids, non_blocking=False)
            rows_host = self._rows_host[:actual_tokens]
            self.table.gather_into_torch(
                ids_host.reshape(-1),
                rows_host.reshape(-1, self._head_dim),
            )
            self._rows_device[:actual_tokens].copy_(rows_host, non_blocking=False)
        if padded_tokens > actual_tokens:
            self._rows_device[actual_tokens:padded_tokens].zero_()

    def prepare_dummy_rows(self, padded_tokens: int) -> None:
        if self._rows_device is None:
            raise RuntimeError("GGUF PLE staging was not initialized")
        if padded_tokens > self._max_tokens:
            raise ValueError(
                f"GGUF PLE dummy batch has {padded_tokens} tokens; "
                f"limit is {self._max_tokens}"
            )
        self._rows_device[:padded_tokens].zero_()

    def staged_rows(self, num_tokens: int) -> torch.Tensor:
        if self._rows_device is None:
            raise RuntimeError("GGUF PLE staging was not initialized")
        if num_tokens > self._max_tokens:
            raise ValueError(
                f"GGUF PLE forward has {num_tokens} tokens; limit is "
                f"{self._max_tokens}"
            )
        return self._rows_device[:num_tokens]

    def dequantize(
        self, values: torch.Tensor, output_dtype: torch.dtype
    ) -> torch.Tensor:
        return values.to(dtype=output_dtype)

    def telemetry(self) -> dict[str, int | str]:
        values = self.table.telemetry()
        values.update(
            {
                "pinned_staging_bytes": self._pinned_bytes,
                "device_staging_bytes": 0
                if self._rows_device is None
                else self._rows_device.numel() * self._rows_device.element_size(),
                "staging_max_tokens": self._max_tokens,
            }
        )
        return values
