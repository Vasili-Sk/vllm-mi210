# SPDX-License-Identifier: Apache-2.0
"""Metadata-level dispatch tests; unsupported inputs must keep the reference."""

import os
import subprocess
import sys

import pytest
import torch

from vllm_gguf_plugin import iq4nl, ops


class TensorMetadata:
    def __init__(self, shape, dtype, strides, pointer):
        self.shape = shape
        self.dtype = dtype
        self._strides = strides
        self._pointer = pointer
        self.device = torch.device("cuda:0")
        self.is_cuda = True

    def stride(self):
        return self._strides

    def data_ptr(self):
        return self._pointer

    def numel(self):
        return torch.Size(self.shape).numel()

    def element_size(self):
        return torch.empty((), dtype=self.dtype).element_size()


@pytest.fixture
def inputs(monkeypatch):
    monkeypatch.setattr(iq4nl, "_ENABLED", True)
    monkeypatch.setattr(iq4nl, "_AVAILABLE", True)
    monkeypatch.setattr(iq4nl, "is_gfx90a_tensor", lambda _: True)
    x = TensorMetadata((10, 640), torch.bfloat16, (640, 1), 0x30000000)
    w = TensorMetadata((512, 2560, 360), torch.uint8, (921600, 360, 1), 0x10000000)
    ids = TensorMetadata((1, 10), torch.int32, (10, 1), 0x40000000)
    return x, w, ids


def test_exact_contract_accepts_metadata(inputs):
    assert iq4nl.eligible(*inputs, 20, 1, 10)


@pytest.mark.parametrize("quant,m,k", [(19, 1, 10), (20, 2, 10), (20, 1, 9),
                                      (20, 0, 10), (20, 64, 10), (20, 65, 10)])
def test_logical_geometry_not_inferred_from_physical_shape(inputs, quant, m, k):
    assert not iq4nl.eligible(*inputs, quant, m, k)


@pytest.mark.parametrize("index,attribute,value", [
    (0, "dtype", torch.float16), (0, "_strides", (641, 1)),
    (0, "_pointer", 0x30000002), (0, "shape", (9, 640)),
    (1, "_strides", (921601, 360, 1)), (1, "dtype", torch.int8),
    (1, "shape", (511, 2560, 360)), (1, "_pointer", 0x10000001),
    (2, "dtype", torch.int64), (2, "_strides", (20, 2)),
    (2, "device", torch.device("cuda:1")), (2, "_pointer", 0x30000000),
])
def test_unsupported_metadata_rejects(inputs, index, attribute, value):
    setattr(inputs[index], attribute, value)
    assert not iq4nl.eligible(*inputs, 20, 1, 10)


@pytest.mark.parametrize("reason", ["off", "absent", "architecture", "backend-off"])
def test_unavailable_or_off_keeps_old_dispatch(monkeypatch, inputs, reason):
    if reason == "off":
        monkeypatch.setattr(iq4nl, "_ENABLED", False)
    elif reason == "absent":
        monkeypatch.setattr(iq4nl, "_AVAILABLE", False)
    elif reason == "architecture":
        monkeypatch.setattr(iq4nl, "is_gfx90a_tensor", lambda _: False)
    else:
        monkeypatch.setattr(ops, "_CUDA_ENABLED", False)
    calls = []
    monkeypatch.setattr(ops, "ggml_moe_a8_vec", lambda *a: calls.append(a) or "old")
    assert iq4nl.routed_w2(*inputs, 20, 1, 10) == "old"
    assert calls == [(*inputs, 1, 20, 2560, 10)]


@pytest.mark.parametrize("value,expected", [(None, False), ("0", False),
                                          ("false", False), ("1", True),
                                          ("true", True), ("invalid", None)])
def test_flag_is_validated_once_before_capture(value, expected):
    env = os.environ.copy()
    env.pop("VLLM_GGUF_IQ4NL_M1_BF16", None)
    if value is not None:
        env["VLLM_GGUF_IQ4NL_M1_BF16"] = value
    code = ("from vllm_gguf_plugin import iq4nl; import os; "
            "print('enabled',iq4nl._ENABLED); "
            "os.environ['VLLM_GGUF_IQ4NL_M1_BF16']='invalid'; "
            "print('cached',iq4nl._ENABLED)")
    result = subprocess.run([sys.executable, "-c", code], env=env,
                            capture_output=True, text=True, timeout=60)
    if expected is None:
        assert result.returncode != 0
        assert "VLLM_GGUF_IQ4NL_M1_BF16 must be" in result.stderr
    else:
        assert result.returncode == 0, result.stderr
        assert f"enabled {expected}" in result.stdout
        assert f"cached {expected}" in result.stdout


def test_enabled_missing_extension_keeps_reference_import():
    """An optional implementation must not make feature-on imports fatal."""
    code = '''
import importlib.abc
import sys
class MissingExtension(importlib.abc.MetaPathFinder):
    def find_spec(self, fullname, path, target=None):
        if fullname == 'vllm_gguf_plugin._C_iq4nl':
            raise ImportError('test: optional extension unavailable')
sys.meta_path.insert(0, MissingExtension())
from vllm_gguf_plugin import iq4nl
assert iq4nl._ENABLED and not iq4nl._AVAILABLE
print('reference import preserved')
'''
    result = subprocess.run(
        [sys.executable, "-c", code],
        env={**os.environ, "VLLM_GGUF_IQ4NL_M1_BF16": "1"},
        capture_output=True, text=True, timeout=60,
    )
    assert result.returncode == 0, result.stderr
    assert "reference import preserved" in result.stdout
    assert "implementation unavailable" in result.stderr


@pytest.mark.parametrize("data", [b"", b"\x7fELF\x02\x01", bytes(64)])
def test_build_guard_rejects_truncated_elf(data):
    """Fail clearly before trusting any file-provided ELF length."""
    import importlib.util
    from pathlib import Path

    path = Path(__file__).parents[1] / "iq4nl_build.py"
    spec = importlib.util.spec_from_file_location("iq4nl_build_test", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    with pytest.raises(RuntimeError, match="ELF64"):
        module.verify_object(data)


def test_build_guard_bounds_section_table():
    import importlib.util
    import struct
    from pathlib import Path

    path = Path(__file__).parents[1] / "iq4nl_build.py"
    spec = importlib.util.spec_from_file_location("iq4nl_build_test", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    data = bytearray(64)
    data[:6] = b"\x7fELF\x02\x01"
    struct.pack_into("<H", data, 18, 224)
    struct.pack_into("<Q", data, 40, 64)
    struct.pack_into("<HHH", data, 58, 64, 65535, 0)
    with pytest.raises(RuntimeError, match="section table"):
        module.verify_object(bytes(data))
