# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Validated runtime settings for the GGUF plugin."""

from __future__ import annotations

import os
from dataclasses import dataclass


def boolean_setting(
    name: str, default: bool, *, legacy_name: str | None = None
) -> bool:
    """Read one Boolean setting and reject an invalid value."""

    default_value = "1" if default else "0"
    raw = (
        os.environ.get(
            name,
            os.environ.get(legacy_name, default_value)
            if legacy_name
            else default_value,
        )
        .strip()
        .lower()
    )
    if raw in {"1", "true"}:
        return True
    if raw in {"0", "false"}:
        return False
    raise ValueError(f"{name} must be 0, 1, false, or true")


def integer_setting(
    name: str,
    default: int,
    *,
    choices: frozenset[int] | None = None,
    minimum: int | None = None,
    legacy_name: str | None = None,
) -> int:
    """Read one integer setting and apply its declared bounds."""

    default_value = str(default)
    raw = os.environ.get(
        name,
        os.environ.get(legacy_name, default_value) if legacy_name else default_value,
    )
    value = int(raw)
    if choices is not None and value not in choices:
        allowed = ", ".join(str(item) for item in sorted(choices))
        raise ValueError(f"{name} must be one of: {allowed}")
    if minimum is not None and value < minimum:
        raise ValueError(f"{name} must be at least {minimum}")
    return value


@dataclass(frozen=True)
class Q2PackedKernelSettings:
    """Launch settings for the aligned-plane Q2_0 MoE kernel."""

    block_n: int
    block_k_blocks: int
    num_warps: int
    num_stages: int

    @classmethod
    def from_environment(
        cls,
        *,
        block_n: int,
        block_k_blocks: int,
        num_warps: int,
        num_stages: int,
    ) -> Q2PackedKernelSettings:
        return cls(
            block_n=integer_setting(
                "VLLM_GGUF_MOE_Q2_PACK_N",
                block_n,
                minimum=1,
                legacy_name="VLLM_GSQ_MOE_Q2_PACK_N",
            ),
            block_k_blocks=integer_setting(
                "VLLM_GGUF_MOE_Q2_PACK_KB",
                block_k_blocks,
                minimum=1,
                legacy_name="VLLM_GSQ_MOE_Q2_PACK_KB",
            ),
            num_warps=integer_setting(
                "VLLM_GGUF_MOE_Q2_PACK_WARPS",
                num_warps,
                choices=frozenset({1, 2, 4, 8}),
                legacy_name="VLLM_GSQ_MOE_Q2_PACK_WARPS",
            ),
            num_stages=integer_setting(
                "VLLM_GGUF_MOE_Q2_PACK_STAGES",
                num_stages,
                minimum=1,
                legacy_name="VLLM_GSQ_MOE_Q2_PACK_STAGES",
            ),
        )


def prefill_w2_block_m() -> int:
    return integer_setting(
        "VLLM_GGUF_PREFILL_W2_BLOCK_M",
        4,
        choices=frozenset({4, 8, 16}),
        legacy_name="VLLM_GSQ_PREFILL_W2_BLOCK_M",
    )


@dataclass(frozen=True)
class _PrefillSettings:
    q6_k: bool
    iq2_s: bool
    iq3_xxs: bool
    iq3_s: bool
    iq4_xs: bool
    q2_0_w2: bool
    iq4_nl_w2: bool


# These settings are kill switches. Strict dispatch guards decide whether an
# input is eligible. A value of 0 keeps the previous implementation reachable.
_PREFILL_SETTINGS = _PrefillSettings(
    q6_k=boolean_setting(
        "VLLM_GGUF_Q6K_PREFILL_MFMA",
        True,
        legacy_name="VLLM_GSQ_Q6K_PREFILL_MFMA",
    ),
    iq2_s=boolean_setting(
        "VLLM_GGUF_IQ2S_PREFILL_MFMA",
        True,
        legacy_name="VLLM_GSQ_IQ2S_PREFILL_MFMA",
    ),
    iq3_xxs=boolean_setting(
        "VLLM_GGUF_IQ3XXS_PREFILL_MFMA",
        True,
        legacy_name="VLLM_GSQ_IQ3XXS_PREFILL_MFMA",
    ),
    iq3_s=boolean_setting(
        "VLLM_GGUF_IQ3S_PREFILL_MFMA",
        True,
        legacy_name="VLLM_GSQ_IQ3S_PREFILL_MFMA",
    ),
    iq4_xs=boolean_setting(
        "VLLM_GGUF_IQ4XS_PREFILL_MFMA",
        True,
        legacy_name="VLLM_GSQ_IQ4XS_PREFILL_MFMA",
    ),
    q2_0_w2=boolean_setting(
        "VLLM_GGUF_MOE_Q2_PACK",
        True,
        legacy_name="VLLM_GSQ_MOE_Q2_PACK",
    ),
    iq4_nl_w2=boolean_setting(
        "VLLM_GGUF_IQ4NL_W2_PREFILL_MFMA",
        True,
        legacy_name="VLLM_GSQ_IQ4NL_W2_PREFILL_MFMA",
    ),
)


def q6_k_prefill_mfma() -> bool:
    return _PREFILL_SETTINGS.q6_k


def iq2_s_prefill_mfma() -> bool:
    return _PREFILL_SETTINGS.iq2_s


def iq3_xxs_prefill_mfma() -> bool:
    return _PREFILL_SETTINGS.iq3_xxs


def iq3_s_prefill_mfma() -> bool:
    return _PREFILL_SETTINGS.iq3_s


def iq4_xs_prefill_mfma() -> bool:
    return _PREFILL_SETTINGS.iq4_xs


def q2_0_w2_packed() -> bool:
    return _PREFILL_SETTINGS.q2_0_w2


def iq4_nl_w2_prefill_mfma() -> bool:
    return _PREFILL_SETTINGS.iq4_nl_w2


# I501: the F1 fat-N plane reader for the served IQ4_NL routed-MoE W2 prefill
# call. Default ON (I503): the star arm R961 (-19.4 pct per launch vs P0b, -55.7
# pct vs the shipped interleaved reader; I502 served +8.815 pct prefill). Set 0
# to keep the P0b 64x128 plane reader. The value is read once at import, so an
# invalid value raises ValueError before any weight is touched.
_IQ4NL_W2_PREFILL_F1 = boolean_setting("VLLM_GGUF_IQ4NL_W2_PREFILL_F1", True)


def iq4_nl_w2_prefill_f1() -> bool:
    return _IQ4NL_W2_PREFILL_F1


# The Q8_0 shared-expert gate fusion is on by default: the promoted arm is
# bit-exact at the op level, graph-safe, and removes one launch per decode step on
# the served Q8_0 shared-expert layer. Set 0 for the two-launch shared-expert path.
_Q80_GATE_FUSION = boolean_setting("VLLM_GGUF_Q80_GATE_FUSION", True)


def q80_gate_fusion() -> bool:
    return _Q80_GATE_FUSION
