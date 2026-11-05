# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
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


@pytest.mark.parametrize(
    "quant,m,k",
    [(19, 1, 10), (20, 2, 10), (20, 1, 9), (20, 0, 10), (20, 64, 10), (20, 65, 10)],
)
def test_logical_geometry_not_inferred_from_physical_shape(inputs, quant, m, k):
    assert not iq4nl.eligible(*inputs, quant, m, k)


@pytest.mark.parametrize(
    "index,attribute,value",
    [
        (0, "dtype", torch.float16),
        (0, "_strides", (641, 1)),
        (0, "_pointer", 0x30000002),
        (0, "shape", (9, 640)),
        (1, "_strides", (921601, 360, 1)),
        (1, "dtype", torch.int8),
        (1, "shape", (511, 2560, 360)),
        (1, "_pointer", 0x10000001),
        (2, "dtype", torch.int64),
        (2, "_strides", (20, 2)),
        (2, "device", torch.device("cuda:1")),
        (2, "_pointer", 0x30000000),
    ],
)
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


@pytest.mark.parametrize(
    "value,expected",
    [
        (None, False),
        ("0", False),
        ("false", False),
        ("1", True),
        ("true", True),
        ("invalid", None),
    ],
)
def test_flag_is_validated_once_before_capture(value, expected):
    env = os.environ.copy()
    env.pop("VLLM_GGUF_IQ4NL_M1_BF16", None)
    if value is not None:
        env["VLLM_GGUF_IQ4NL_M1_BF16"] = value
    code = (
        "from vllm_gguf_plugin import iq4nl; import os; "
        "print('enabled',iq4nl._ENABLED); "
        "os.environ['VLLM_GGUF_IQ4NL_M1_BF16']='invalid'; "
        "print('cached',iq4nl._ENABLED)"
    )
    result = subprocess.run(
        [sys.executable, "-c", code],
        env=env,
        capture_output=True,
        text=True,
        timeout=60,
    )
    if expected is None:
        assert result.returncode != 0
        assert "VLLM_GGUF_IQ4NL_M1_BF16 must be" in result.stderr
    else:
        assert result.returncode == 0, result.stderr
        assert f"enabled {expected}" in result.stdout
        assert f"cached {expected}" in result.stdout


def test_enabled_missing_extension_keeps_reference_import():
    """An optional implementation must not make feature-on imports fatal."""
    code = """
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
"""
    result = subprocess.run(
        [sys.executable, "-c", code],
        env={**os.environ, "VLLM_GGUF_IQ4NL_M1_BF16": "1"},
        capture_output=True,
        text=True,
        timeout=60,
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
    data = bytearray(64 + 56 * len(module.EXPECTED_PROGRAM_HEADERS))
    struct.pack_into(
        "<16sHHIQQQIHHHHHH",
        data,
        0,
        module.EXPECTED_IDENT,
        3,
        224,
        1,
        0,
        64,
        len(data),
        0x53F,
        64,
        56,
        len(module.EXPECTED_PROGRAM_HEADERS),
        64,
        65535,
        0,
    )
    # Supply bounded program contents before the invalid section table.
    data.extend(bytes(20784 - len(data)))
    for index, program in enumerate(module.EXPECTED_PROGRAM_HEADERS):
        struct.pack_into("<IIQQQQQQ", data, 64 + index * 56, *program)
    with pytest.raises(RuntimeError, match="section table"):
        module.verify_object(bytes(data))


@pytest.mark.parametrize(
    "quant,m,k",
    [(19, 1, 10), (20, 2, 10), (20, 1, 9), (20, 0, 10), (20, 64, 10), (20, 65, 10)],
)
def test_logical_fallback_preserves_exact_arguments(monkeypatch, inputs, quant, m, k):
    monkeypatch.setattr(ops, "_CUDA_ENABLED", True)
    calls = []
    monkeypatch.setattr(ops, "ggml_moe_a8_vec", lambda *a: calls.append(a) or "old")
    assert iq4nl.routed_w2(*inputs, quant, m, k) == "old"
    assert calls == [(*inputs, 1, quant, 2560, m * k)]


@pytest.mark.parametrize("clamp", [False, True])
def test_successful_wrapper_and_clamp_forwarding(monkeypatch, inputs, clamp):
    from types import SimpleNamespace

    monkeypatch.setattr(ops, "_CUDA_ENABLED", True)
    monkeypatch.setenv("VLLM_GGUF_MOE_CLAMP_IDS", "1" if clamp else "0")
    calls = []
    clamped = object()
    inputs[2].clamp_min = lambda minimum: calls.append(minimum) or clamped
    monkeypatch.setattr(
        torch.ops,
        "_C_gguf_iq4nl",
        SimpleNamespace(w2=lambda *a: calls.append(a) or "native"),
    )
    monkeypatch.setattr(ops, "ggml_moe_a8_vec", lambda *a: pytest.fail("fallback"))
    assert iq4nl.routed_w2(*inputs, 20, 1, 10) == "native"
    x, w, ids = inputs
    assert calls == ([0] if clamp else []) + [(x, w, clamped if clamp else ids)]


def test_fake_meta_and_dynamo_without_hip():
    """Trace the real Python fake; optionally use a freshly built host schema."""
    code = """
import os
import sys
import types
import torch
assert not torch.cuda.is_initialized()
def forbidden(*a, **kw):
    raise AssertionError('HIP initialization forbidden')
torch.cuda._lazy_init = forbidden
torch.cuda.is_available = lambda: False
extension = os.environ.get('IQ4NL_TEST_HOST_LIBRARY')
if extension:
    torch.ops.load_library(extension)
else:
    library = torch.library.Library('_C_gguf_iq4nl', 'DEF')
    library.define('w2(Tensor X, Tensor W, Tensor ids) -> Tensor')
sys.modules['vllm_gguf_plugin._C_iq4nl'] = types.ModuleType('_C_iq4nl')
from vllm_gguf_plugin import iq4nl
from torch._subclasses.fake_tensor import FakeTensorMode
for device in ('meta', 'cuda:0'):
    with FakeTensorMode():
        x = torch.empty((10,640), dtype=torch.bfloat16, device=device)
        w = torch.empty((512,2560,360), dtype=torch.uint8, device=device)
        ids = torch.empty((1,10), dtype=torch.int32, device=device)
        def operation(x,w,ids):
            return torch.ops._C_gguf_iq4nl.w2(x,w,ids)
        y = operation(x,w,ids)
        assert y.shape == (10,2560) and y.stride() == (2560,1)
        assert y.dtype == torch.bfloat16 and y.device == x.device
        compiled = torch.compile(operation, backend='eager', fullgraph=True)
        z = compiled(x,w,ids)
        assert z.shape == y.shape and z.stride() == y.stride()
assert not torch.cuda.is_initialized()
print('fake/meta/Dynamo passed; HIP uninitialized')
"""
    result = subprocess.run(
        [sys.executable, "-c", code],
        env={**os.environ, "VLLM_GGUF_IQ4NL_M1_BF16": "1"},
        capture_output=True,
        text=True,
        timeout=90,
    )
    assert result.returncode == 0, result.stdout + result.stderr
    assert "HIP uninitialized" in result.stdout
