# SPDX-License-Identifier: Apache-2.0
"""Extension interface for external Qwen4Exp PLE table backends."""

from __future__ import annotations

from abc import ABC, abstractmethod
from collections.abc import Callable
from typing import Any

import torch
from torch import nn


class Qwen4ExpPLEEmbeddingBackend(nn.Module, ABC):
    """Base interface for a PLE table owned by an external package."""

    @abstractmethod
    def initialize_staging(
        self,
        max_tokens: int,
        ngram_heads: int,
        head_dim: int,
        device: torch.device,
    ) -> None:
        """Allocate stable host and device staging buffers."""

    @abstractmethod
    def prepare_rows(
        self,
        ngram_ids: torch.Tensor,
        actual_tokens: int,
        padded_tokens: int,
    ) -> None:
        """Load selected rows into stable device staging."""

    @abstractmethod
    def prepare_dummy_rows(self, padded_tokens: int) -> None:
        """Prepare rows for a profile or warm-up batch."""

    @abstractmethod
    def staged_rows(self, num_tokens: int) -> torch.Tensor:
        """Return the prepared device rows."""

    @abstractmethod
    def dequantize(
        self, values: torch.Tensor, output_dtype: torch.dtype
    ) -> torch.Tensor:
        """Return decoded PLE rows in the requested model dtype."""

    @abstractmethod
    def telemetry(self) -> dict[str, int | str]:
        """Return backend memory and input/output counters."""


PLEBackendFactory = Callable[..., Qwen4ExpPLEEmbeddingBackend]
_PLE_BACKENDS: dict[str, PLEBackendFactory] = {}


def register_ple_embedding_backend(name: str, factory: PLEBackendFactory) -> None:
    """Register one external PLE backend factory."""

    current = _PLE_BACKENDS.get(name)
    if current is not None and current is not factory:
        raise ValueError(f"Qwen4Exp PLE backend is already registered: {name}")
    _PLE_BACKENDS[name] = factory


def create_ple_embedding_backend(
    name: str, **kwargs: Any
) -> Qwen4ExpPLEEmbeddingBackend:
    """Create one registered external PLE backend."""

    try:
        factory = _PLE_BACKENDS[name]
    except KeyError as error:
        raise ValueError(f"Qwen4Exp PLE backend is not registered: {name}") from error
    backend = factory(**kwargs)
    if not isinstance(backend, Qwen4ExpPLEEmbeddingBackend):
        raise TypeError(f"Qwen4Exp PLE backend {name} returned {type(backend)!r}")
    return backend
