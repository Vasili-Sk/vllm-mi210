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
    monkeypatch.setattr(iq4nl, "_AVAILABLE", True)
    monkeypatch.setattr(iq4nl, "is_gfx90a_tensor", lambda _: True)
    x = TensorMetadata((10, 640), torch.bfloat16, (640, 1), 0x30000000)
    w = TensorMetadata((512, 2560, 360), torch.uint8, (921600, 360, 1), 0x10000000)
    ids = TensorMetadata((1, 10), torch.int32, (10, 1), 0x40000000)
    return x, w, ids


@pytest.fixture
def dense_inputs(monkeypatch):
    monkeypatch.setattr(iq4nl, "_AVAILABLE", True)
    monkeypatch.setattr(iq4nl, "is_gfx90a_tensor", lambda _: True)
    w = TensorMetadata((2560, 360), torch.uint8, (360, 1), 0x10000000)
    x = TensorMetadata((1, 640), torch.bfloat16, (640, 1), 0x30000000)
    return w, x


def test_exact_contract_accepts_metadata(inputs):
    assert iq4nl.eligible(*inputs, 20, 1, 10)


def test_exact_dense_contract_accepts_metadata(dense_inputs):
    assert iq4nl.dense_eligible(*dense_inputs, 20, 2560)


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


@pytest.mark.parametrize(
    "index,attribute,value",
    [
        (0, "dtype", torch.int8),
        (0, "shape", (2559, 360)),
        (0, "_strides", (361, 1)),
        (0, "_pointer", 0x10000001),
        (1, "dtype", torch.float16),
        (1, "shape", (2, 640)),
        (1, "_strides", (641, 1)),
        (1, "device", torch.device("cuda:1")),
        (1, "_pointer", 0x10000000),
    ],
)
def test_unsupported_dense_metadata_rejects(dense_inputs, index, attribute, value):
    setattr(dense_inputs[index], attribute, value)
    assert not iq4nl.dense_eligible(*dense_inputs, 20, 2560)


@pytest.mark.parametrize("quant,row", [(19, 2560), (20, 2559), (20, 512)])
def test_wrong_dense_operation_rejects(dense_inputs, quant, row):
    assert not iq4nl.dense_eligible(*dense_inputs, quant, row)


@pytest.mark.parametrize("reason", ["absent", "architecture", "backend-off"])
def test_unavailable_keeps_old_dispatch(monkeypatch, inputs, reason):
    if reason == "absent":
        monkeypatch.setattr(iq4nl, "_AVAILABLE", False)
    elif reason == "architecture":
        monkeypatch.setattr(iq4nl, "is_gfx90a_tensor", lambda _: False)
    else:
        monkeypatch.setattr(ops, "_CUDA_ENABLED", False)
    calls = []
    monkeypatch.setattr(ops, "ggml_moe_a8_vec", lambda *a: calls.append(a) or "old")
    assert iq4nl.routed_w2(*inputs, 20, 1, 10) == "old"
    assert calls == [(*inputs, 1, 20, 2560, 10)]


@pytest.mark.parametrize("legacy_value", ["0", "1", "invalid"])
def test_legacy_runtime_flag_does_not_control_dispatch(
    monkeypatch, inputs, legacy_value
):
    monkeypatch.setenv("VLLM_GGUF_IQ4NL_M1_BF16", legacy_value)
    assert iq4nl.eligible(*inputs, 20, 1, 10)


def test_missing_extension_keeps_reference_import():
    """A missing platform extension must keep reference dispatch available."""
    code = """
import importlib.abc
import sys
class MissingExtension(importlib.abc.MetaPathFinder):
    def find_spec(self, fullname, path, target=None):
        if fullname == 'vllm_gguf_plugin._C_iq4nl':
            raise ImportError('test: optional extension unavailable')
sys.meta_path.insert(0, MissingExtension())
from vllm_gguf_plugin import iq4nl
assert not iq4nl._AVAILABLE
print('reference import preserved')
"""
    result = subprocess.run(
        [sys.executable, "-c", code],
        env={**os.environ, "VLLM_GGUF_IQ4NL_M1_BF16": "0"},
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


def test_dense_dispatch_and_fallback_coexist(monkeypatch, dense_inputs, inputs):
    from types import SimpleNamespace

    monkeypatch.setattr(ops, "_CUDA_ENABLED", True)
    calls = []
    monkeypatch.setattr(
        torch.ops,
        "_C_gguf_iq4nl",
        SimpleNamespace(
            dense=lambda *a: calls.append(("dense", a)) or "dense-native",
            w2=lambda *a: calls.append(("w2", a)) or "w2-native",
        ),
    )
    monkeypatch.setattr(
        torch.ops,
        "_C_gguf",
        SimpleNamespace(
            ggml_mul_mat_vec_a8=lambda *a: calls.append(("old", a)) or "old"
        ),
    )
    monkeypatch.setattr(ops, "_CUDA_GEMV_QUANT_TYPES", frozenset({20}))

    w, x = dense_inputs
    assert ops.ggml_mul_mat_vec_a8(w, x, 20, 2560) == "dense-native"
    wrong_x = TensorMetadata((2, 640), torch.bfloat16, (640, 1), 0x30000000)
    assert ops.ggml_mul_mat_vec_a8(w, wrong_x, 20, 2560) == "old"
    assert iq4nl.routed_w2(*inputs, 20, 1, 10) == "w2-native"
    assert [name for name, _ in calls] == ["dense", "old", "w2"]


def test_prepare_resolves_dense_before_capture(monkeypatch, dense_inputs):
    from types import SimpleNamespace

    calls = []
    monkeypatch.setattr(ops, "_CUDA_ENABLED", True)
    monkeypatch.setattr(
        torch.ops,
        "_C_gguf_iq4nl",
        SimpleNamespace(prepare=lambda device: calls.append(device)),
    )
    w, _ = dense_inputs
    iq4nl.prepare(w, 20)
    assert calls == [0]
    w.shape = (2560, 359)
    iq4nl.prepare(w, 20)
    assert calls == [0]


def test_linear_lifecycle_prepares_final_dense_weight(monkeypatch, dense_inputs):
    from types import SimpleNamespace

    from vllm_gguf_plugin.quantization.linear import GGUFLinearMethod

    w, _ = dense_inputs
    layer = SimpleNamespace(weight=w, weight_type=SimpleNamespace(weight_type=20))
    method = object.__new__(GGUFLinearMethod)
    order = []
    monkeypatch.setattr(
        method,
        "_materialize_gguf_parameters",
        lambda target: order.append(("materialize", target)),
    )
    monkeypatch.setattr(
        method,
        "_create_padded_weight_param",
        lambda target: order.append(("pad", target)),
    )
    monkeypatch.setattr(
        iq4nl,
        "prepare",
        lambda weight, quant: order.append(("prepare", weight, quant)),
    )
    method.process_weights_after_loading(layer)
    assert order == [
        ("materialize", layer),
        ("pad", layer),
        ("prepare", w, 20),
    ]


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
    library.define('dense(Tensor X, Tensor W) -> Tensor')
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
        dense_x = torch.empty((1,640), dtype=torch.bfloat16, device=device)
        dense_w = torch.empty((2560,360), dtype=torch.uint8, device=device)
        def dense_operation(x,w):
            return torch.ops._C_gguf_iq4nl.dense(x,w)
        dense_y = dense_operation(dense_x,dense_w)
        assert dense_y.shape == (1,2560) and dense_y.stride() == (2560,1)
        assert dense_y.dtype == torch.bfloat16 and dense_y.device == dense_x.device
        dense_compiled = torch.compile(dense_operation, backend='eager', fullgraph=True)
        dense_z = dense_compiled(dense_x,dense_w)
        assert dense_z.shape == dense_y.shape and dense_z.stride() == dense_y.stride()
assert not torch.cuda.is_initialized()
print('fake/meta/Dynamo passed; HIP uninitialized')
"""
    result = subprocess.run(
        [sys.executable, "-c", code],
        env=os.environ.copy(),
        capture_output=True,
        text=True,
        timeout=90,
    )
    assert result.returncode == 0, result.stdout + result.stderr
    assert "HIP uninitialized" in result.stdout
