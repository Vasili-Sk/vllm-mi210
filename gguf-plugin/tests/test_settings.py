# SPDX-License-Identifier: Apache-2.0

import pytest

from vllm_gguf_plugin.settings import (
    Q2PackedKernelSettings,
    boolean_setting,
    integer_setting,
    prefill_w2_block_m,
)


def test_boolean_setting(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("TEST_GGUF_BOOL", raising=False)
    assert boolean_setting("TEST_GGUF_BOOL", True)
    monkeypatch.setenv("TEST_GGUF_BOOL", "false")
    assert not boolean_setting("TEST_GGUF_BOOL", True)
    monkeypatch.setenv("TEST_GGUF_BOOL", "invalid")
    with pytest.raises(ValueError, match="TEST_GGUF_BOOL"):
        boolean_setting("TEST_GGUF_BOOL", True)


def test_integer_setting_bounds(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("TEST_GGUF_INT", "3")
    assert integer_setting("TEST_GGUF_INT", 1, minimum=1) == 3
    with pytest.raises(ValueError, match="TEST_GGUF_INT"):
        integer_setting("TEST_GGUF_INT", 1, choices=frozenset({1, 2}))


def test_prefill_w2_block_m(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("VLLM_GSQ_PREFILL_W2_BLOCK_M", "16")
    assert prefill_w2_block_m() == 16
    monkeypatch.setenv("VLLM_GSQ_PREFILL_W2_BLOCK_M", "32")
    with pytest.raises(ValueError, match="VLLM_GGUF_PREFILL_W2_BLOCK_M"):
        prefill_w2_block_m()


def test_q2_packed_kernel_settings(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("VLLM_GSQ_MOE_Q2_PACK_N", "64")
    monkeypatch.setenv("VLLM_GSQ_MOE_Q2_PACK_KB", "2")
    monkeypatch.setenv("VLLM_GSQ_MOE_Q2_PACK_WARPS", "4")
    monkeypatch.setenv("VLLM_GSQ_MOE_Q2_PACK_STAGES", "3")
    settings = Q2PackedKernelSettings.from_environment(
        block_n=32,
        block_k_blocks=1,
        num_warps=2,
        num_stages=1,
    )
    assert settings == Q2PackedKernelSettings(64, 2, 4, 3)
