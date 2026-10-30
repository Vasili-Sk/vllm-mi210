# SPDX-License-Identifier: Apache-2.0
"""Check automatic selection, shared mappings, DMA lifetime, and expert placement."""

import os
from types import SimpleNamespace
from unittest.mock import Mock

import gguf
import numpy as np
import pytest
import torch
from vllm.config.load import LoadConfig

from vllm_gguf_plugin import expert_loading, mmap_gpu, weight_utils
from vllm_gguf_plugin.expert_loading import GGUFExpertMmapLoader
from vllm_gguf_plugin.loader import GGUFModelLoader
from vllm_gguf_plugin.mmap_gpu import HIPError, MmapGPUCopier, file_window
from vllm_gguf_plugin.quantization.params import GGUFUninitializedWeightParameter
from vllm_gguf_plugin.weights_adapter.qwen4_exp import (
    Qwen4ExpGGUFAdapter,
    Qwen4ExpMtpGGUFAdapter,
)


@pytest.mark.parametrize(
    "options",
    [
        {"mmap_gpu": "true"},
        {"mmap_gpu": 1},
        {"mmap_gpu_window_mb": True},
        {"mmap_gpu_window_mb": 0},
        {"mmap_gpu_window_mb": 2049},
        {"mmap_gpu_mode": "direct_nvme"},
        {"mmap_gpu_copy_threads": 4},
        {"mmap_gpu_prefault": True},
    ],
)
def test_loader_rejects_invalid_or_experimental_options(options):
    with pytest.raises(ValueError):
        GGUFModelLoader(
            LoadConfig(load_format="gguf", model_loader_extra_config=options)
        )


def _policy_model():
    def param():
        return SimpleNamespace(
            device=SimpleNamespace(type="cuda"), is_transposed=False, numel=lambda: 0
        )

    layer = SimpleNamespace(
        moe_config=SimpleNamespace(
            moe_parallel_config=SimpleNamespace(tp_size=1, ep_size=1),
            num_experts=4,
            num_logical_experts=4,
        ),
        expert_map_manager=SimpleNamespace(num_fused_shared_experts=0),
        w13_weight=param(),
        w2_weight=param(),
    )
    model = SimpleNamespace(
        vllm_config=SimpleNamespace(
            parallel_config=SimpleNamespace(
                tensor_parallel_size=1,
                pipeline_parallel_size=1,
                enable_eplb=False,
            )
        ),
        modules=lambda: [SimpleNamespace(routed_experts=layer)],
        load_weights=Mock(),
    )
    return model, layer


def test_default_loader_selects_registered_copy_for_supported_model(monkeypatch):
    monkeypatch.setattr(torch.version, "hip", "test")
    model, _ = _policy_model()
    transfer = Mock()
    transfer.copier.stats.tensors = 1
    factory = Mock(return_value=transfer)
    monkeypatch.setattr(expert_loading, "GGUFExpertMmapLoader", factory)
    loader = GGUFModelLoader(LoadConfig(load_format="gguf"))
    weights = iter([])
    iterator = Mock(return_value=weights)
    monkeypatch.setattr(loader, "_iter_weights", iterator)
    adapter = Qwen4ExpGGUFAdapter()
    loader._load_planned_weights(model, adapter, None, None)
    factory.assert_called_once_with(model, 16 * 1024**2, "auto")
    iterator.assert_called_once_with(adapter, None, None, transfer)
    model.load_weights.assert_called_once_with(weights)
    transfer.report.assert_called_once()


@pytest.mark.parametrize(
    "case",
    [
        "adapter",
        "mtp",
        "backend",
        "tp",
        "pp",
        "ep",
        "eplb",
        "shared",
        "transpose",
        "reload",
        "cpu",
    ],
)
@pytest.mark.parametrize("strict", [False, True])
def test_unsupported_model_falls_back_unless_fast_path_is_required(
    monkeypatch, case, strict
):
    monkeypatch.setattr(torch.version, "hip", "test")
    model, layer = _policy_model()
    adapter = Qwen4ExpGGUFAdapter()
    if case == "adapter":
        adapter = None
    elif case == "mtp":
        adapter = Qwen4ExpMtpGGUFAdapter()
    elif case == "backend":
        monkeypatch.setattr(torch.version, "hip", None)
    elif case == "tp":
        model.vllm_config.parallel_config.tensor_parallel_size = 2
    elif case == "pp":
        model.vllm_config.parallel_config.pipeline_parallel_size = 2
    elif case == "ep":
        layer.moe_config.moe_parallel_config.ep_size = 2
    elif case == "eplb":
        model.vllm_config.parallel_config.enable_eplb = True
    elif case == "shared":
        layer.expert_map_manager.num_fused_shared_experts = 1
    elif case == "transpose":
        layer.w13_weight.is_transposed = True
    elif case == "reload":
        layer.w13_weight.numel = lambda: 1
    elif case == "cpu":
        layer.w13_weight.device.type = "cpu"
    factory = Mock()
    monkeypatch.setattr(expert_loading, "GGUFExpertMmapLoader", factory)
    extra = {"mmap_gpu": True} if strict else {}
    loader = GGUFModelLoader(
        LoadConfig(load_format="gguf", model_loader_extra_config=extra)
    )
    weights = iter([])
    monkeypatch.setattr(loader, "_iter_weights", lambda *args: weights)
    if strict:
        with pytest.raises(ValueError, match="mmap_gpu"):
            loader._load_planned_weights(model, adapter, None, None)
        model.load_weights.assert_not_called()
    else:
        loader._load_planned_weights(model, adapter, None, None)
        model.load_weights.assert_called_once_with(weights)
    factory.assert_not_called()


def test_false_option_disables_fast_path_before_eligibility_checks(monkeypatch):
    loader = GGUFModelLoader(
        LoadConfig(load_format="gguf", model_loader_extra_config={"mmap_gpu": False})
    )
    model = Mock()
    monkeypatch.setattr(
        expert_loading, "_unsupported_reason", Mock(side_effect=AssertionError)
    )
    monkeypatch.setattr(loader, "_iter_weights", lambda *args: iter([]))
    loader._load_planned_weights(model, None, None, None)
    model.load_weights.assert_called_once()


@pytest.mark.parametrize("offset,size", [(-1, 1), (0, 0), (4095, 2), (4097, 1)])
def test_file_window_rejects_ranges_outside_file(tmp_path, offset, size):
    path = tmp_path / "bytes"
    path.write_bytes(bytes(4096))
    fd = os.open(path, os.O_RDONLY)
    try:
        with pytest.raises(ValueError), file_window(fd, offset, size):
            pass
    finally:
        os.close(fd)


def test_file_window_reuses_read_only_shared_pages(tmp_path):
    path = tmp_path / "bytes"
    source = bytes(range(256)) * 64
    path.write_bytes(source)
    fd = os.open(path, os.O_RDONLY)
    try:
        with file_window(fd, 4103, 5000) as data:
            assert data[7:].tobytes() == source[4103:9103]
            assert not data.flags.writeable
    finally:
        os.close(fd)
    assert path.read_bytes() == source


def test_iterator_keeps_type_markers_and_only_skips_handled_payload(monkeypatch):
    tensor = SimpleNamespace(
        name="blk.0.ffn_gate_exps.weight",
        tensor_type=gguf.GGMLQuantizationType.IQ3_S,
        data=np.zeros((2, 2, 110), dtype=np.uint8),
    )
    ordinary = SimpleNamespace(
        name="blk.0.attn_norm.weight",
        tensor_type=gguf.GGMLQuantizationType.F32,
        data=np.array([1, 2], dtype=np.float32),
    )
    monkeypatch.setattr(
        weight_utils,
        "get_gguf_reader",
        lambda path: SimpleNamespace(tensors=[tensor, ordinary], byte_order="I"),
    )
    callback = Mock(side_effect=lambda path, name, item: item is tensor)
    weights = list(
        weight_utils.gguf_quant_weights_iterator_multi(
            ["shard"], tensor_loader=callback
        )
    )
    assert [name for name, _ in weights] == [
        "blk.0.ffn_gate_exps.weight_type",
        "blk.0.attn_norm.weight",
    ]
    assert int(weights[0][1]) == int(gguf.GGMLQuantizationType.IQ3_S)
    assert torch.equal(weights[1][1], torch.tensor([1.0, 2.0]))
    assert callback.call_count == 2


def _model(device):
    layer = torch.nn.Module()
    for name in ("w13_weight", "w2_weight"):
        layer.register_parameter(
            name, GGUFUninitializedWeightParameter(requires_grad=False, device=device)
        )
        getattr(layer, name).tensor_shape = (4, 6, 5)
    layer.moe_config = SimpleNamespace(
        moe_parallel_config=SimpleNamespace(tp_size=1, ep_size=1),
        num_experts=4,
        num_logical_experts=4,
    )
    layer.expert_map_manager = SimpleNamespace(num_fused_shared_experts=0)
    runner, model, root = torch.nn.Module(), torch.nn.Module(), torch.nn.Module()
    runner.routed_experts = layer
    model.add_module("experts", runner)
    root.add_module("model", model)
    return root, layer


def test_bulk_loader_places_gate_up_and_down_in_final_storage(monkeypatch, tmp_path):
    copier = Mock()
    copier.stats.min_available_bytes = 2**63 - 1
    values = {}
    copier.copy.side_effect = lambda path, offset, dst: dst.copy_(
        torch.from_numpy(values[offset])
    )
    monkeypatch.setattr(expert_loading, "MmapGPUCopier", lambda *args: copier)
    model, layer = _model("cpu")
    path = tmp_path / "source"
    path.write_bytes(bytes(1024))
    loader = GGUFExpertMmapLoader(model, 1024)
    for index, role in enumerate(("up", "down", "gate")):
        data = np.full((4, 3, 5), index + 1, dtype=np.uint8)
        values[index] = data
        tensor = SimpleNamespace(
            data=data,
            data_offset=index,
            n_bytes=data.size,
            tensor_type=gguf.GGMLQuantizationType.IQ3_S,
        )
        name = f"model.experts.0.{role}_proj.weight"
        assert loader(str(path), name, tensor)
    assert torch.all(layer.w13_weight[:, :3] == 3)
    assert torch.all(layer.w13_weight[:, 3:] == 1)
    assert torch.all(layer.w2_weight == 2)
    assert copier.copy.call_count == 3
    with pytest.raises(ValueError, match="Duplicate"):
        loader(str(path), name, tensor)


def test_bulk_loader_checks_file_bounds_before_gpu_allocation(monkeypatch, tmp_path):
    copier = Mock()
    monkeypatch.setattr(expert_loading, "MmapGPUCopier", lambda *args: copier)
    model, layer = _model("cpu")
    path = tmp_path / "source"
    path.write_bytes(bytes(10))
    loader = GGUFExpertMmapLoader(model, 1024)
    tensor = SimpleNamespace(
        data=np.zeros((4, 3, 5), dtype=np.uint8),
        n_bytes=60,
        data_offset=0,
        tensor_type=gguf.GGMLQuantizationType.IQ3_S,
    )
    with pytest.raises(ValueError, match="range exceeds"):
        loader(str(path), "model.experts.0.gate_proj.weight", tensor)
    assert isinstance(layer.w13_weight, torch.nn.parameter.UninitializedParameter)
    copier.copy.assert_not_called()


def test_registration_cleanup_runs_all_callbacks_after_unregistration_error(
    monkeypatch, tmp_path
):
    runtime = Mock()
    monkeypatch.setattr(mmap_gpu, "HIPRuntime", lambda: runtime)
    copier = MmapGPUCopier(4096)
    events = []
    stream = SimpleNamespace(cuda_stream=0, synchronize=lambda: events.append("drain"))

    def unregister(pointer):
        events.append("unregister")
        if events.count("unregister") == 1:
            raise HIPError("injected unregister failure")

    runtime.unregister.side_effect = unregister
    dst = SimpleNamespace(data_ptr=lambda: 4096, stride=lambda axis: 4096)
    path = tmp_path / "source"
    path.write_bytes(bytes(12288))
    fd = os.open(path, os.O_RDONLY)
    try:
        with pytest.raises(HIPError, match="unregister"):
            copier._copy_registered(fd, 0, dst, 12288, 4096, stream)
        assert events == ["drain", "unregister", "unregister", "unregister"]
    finally:
        os.close(fd)


hip = pytest.mark.skipif(
    os.environ.get("GGUF_TEST_HIP") != "1", reason="needs GPU lock"
)


@hip
@pytest.mark.parametrize("fallback", [False, True])
def test_hip_copy_preserves_pitched_storage_and_source(tmp_path, fallback):
    source = np.arange(17 + 60, dtype=np.uint8)
    path = tmp_path / "source"
    path.write_bytes(source.tobytes())
    allocation = torch.full((4, 6, 5), 255, dtype=torch.uint8, device="cuda")
    copier = MmapGPUCopier(32)
    if fallback:
        copier.runtime.register = Mock(
            side_effect=HIPError("injected registration failure")
        )
    try:
        copier.copy(str(path), 17, allocation[:, 3:])
        assert torch.equal(
            allocation[:, 3:].cpu(), torch.from_numpy(source[17:].reshape(4, 3, 5))
        )
        assert torch.all(allocation[:, :3] == 255)
        assert path.read_bytes() == source.tobytes()
        assert (
            copier.stats.staged_bytes if fallback else copier.stats.registered_bytes
        ) == 60
    finally:
        copier.close()


@hip
def test_bulk_loader_writes_three_slabs_without_cpu_weight_tensors(tmp_path):
    source = np.arange(17 + 180, dtype=np.uint8)
    path = tmp_path / "source"
    path.write_bytes(source.tobytes())
    model, layer = _model("cuda")
    loader = GGUFExpertMmapLoader(model, 32)
    for index, role in enumerate(("up", "down", "gate")):
        offset = 17 + index * 60
        tensor = SimpleNamespace(
            data=source[offset : offset + 60].reshape(4, 3, 5),
            n_bytes=60,
            data_offset=offset,
            tensor_type=gguf.GGMLQuantizationType.IQ3_S,
        )
        assert loader(str(path), f"model.experts.0.{role}_proj.weight", tensor)
    expected = torch.from_numpy(source[17:].reshape(3, 4, 3, 5))
    assert torch.equal(layer.w13_weight[:, :3].cpu(), expected[2])
    assert torch.equal(layer.w13_weight[:, 3:].cpu(), expected[0])
    assert torch.equal(layer.w2_weight.cpu(), expected[1])
    assert loader.copier.stats.registered_bytes == 180
    assert loader.copier.stats.staged_bytes == 0
    with pytest.raises(ValueError, match="not reloads"):
        GGUFExpertMmapLoader(model, 32)(
            str(path), "model.experts.0.gate_proj.weight", tensor
        )


@hip
@pytest.mark.parametrize("fail_registration", [False, True])
@pytest.mark.parametrize("group_bytes", [8192, 2 * 1024**3])
def test_partial_registered_copy_drains_before_full_staging_retry(
    tmp_path, monkeypatch, fail_registration, group_bytes
):
    monkeypatch.setattr(mmap_gpu, "MAX_REGISTERED_BYTES", group_bytes)
    source = np.random.default_rng(2029).integers(0, 256, size=13217, dtype=np.uint8)
    path = tmp_path / "source"
    path.write_bytes(source.tobytes())
    allocation = torch.full((4, 6, 1100), 255, dtype=torch.uint8, device="cuda")
    copier = MmapGPUCopier(4096)
    original = copier.runtime.register
    calls = []

    def register(pointer, size):
        calls.append(pointer)
        if fail_registration and len(calls) == 2:
            raise HIPError("injected second registration failure")
        original(pointer, size)

    copier.runtime.register = register
    try:
        copier.copy(str(path), 17, allocation[:, :3])
        assert np.array_equal(
            allocation[:, :3].cpu().numpy(), source[17:].reshape(4, 3, 1100)
        )
        assert torch.all(allocation[:, 3:] == 255)
        assert copier.stats.staged_bytes == (13200 if fail_registration else 0)
        assert copier.stats.registered_bytes == (4079 if fail_registration else 13200)
        assert copier.stats.peak_registered_bytes <= group_bytes
    finally:
        copier.close()


@hip
@pytest.mark.parametrize("hip_error", [False, True])
def test_copy_error_drains_and_does_not_trigger_staging_retry(tmp_path, hip_error):
    path = tmp_path / "source"
    path.write_bytes(bytes(4096))
    copier = MmapGPUCopier(4096)
    original = copier.runtime.copy_2d
    unregister = copier.runtime.unregister = Mock(wraps=copier.runtime.unregister)

    def fail_after_submit(*args):
        original(*args)
        raise (HIPError if hip_error else RuntimeError)("injected copy failure")

    copier.runtime.copy_2d = fail_after_submit
    dst = torch.empty((1, 1, 4096), device="cuda", dtype=torch.uint8)
    try:
        with pytest.raises(RuntimeError, match="injected"):
            copier.copy(str(path), 0, dst)
        unregister.assert_called_once()
        assert copier.stats.staged_bytes == 0
        assert torch.all(dst == 0)
    finally:
        copier.close()
