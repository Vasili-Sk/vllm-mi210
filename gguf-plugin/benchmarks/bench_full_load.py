# SPDX-License-Identifier: Apache-2.0
"""Time complete GGUF model construction, weight loading, and post-processing.

Run one fresh process under mi210_lock. This starts no API server.
Source hashes and loaded-parameter hashes are outside the load timer.
"""

import argparse
import functools
import hashlib
import json
import os
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import asdict
from pathlib import Path

SHARDS = [
    (
        "Swift-Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00001-of-00002.gguf",
        44900816736,
        "46cb3996cd1a17fe8bc5ae1f9bb16869480de5a03f17f868d6047a20a46edd3b",
    ),
    (
        "Swift-Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00002-of-00002.gguf",
        38842920384,
        "70ce6fb48a94fe34bd7e9a53a526be68066c64b5a5077cdc82fb31350b66b608",
    ),
]


def emit(kind, **fields):
    print(json.dumps({"kind": kind, "time": time.time(), **fields}), flush=True)


def available():
    with open("/proc/meminfo") as file:
        values = dict(line.split(":", 1) for line in file)
    return int(values["MemAvailable"].split()[0]) * 1024


def io_bytes():
    with open("/proc/self/io") as file:
        return {key: int(value) for key, value in (line.split(":", 1) for line in file)}


def state():
    devices = [
        path
        for path in Path("/sys/bus/pci/devices").iterdir()
        if (path / "vendor").read_text().strip() == "0x1002"
        and (path / "device").read_text().strip() == "0x740f"
    ]
    if len(devices) != 1:
        raise RuntimeError("This benchmark requires exactly one MI210")
    pci = devices[0]
    values = {
        "pid": os.getpid(),
        "mem_available": available(),
        "kfd_pids": sorted(p.name for p in Path("/sys/class/kfd/kfd/proc").iterdir()),
    }
    for name in ("mem_info_vram_total", "mem_info_vram_used", "pp_dpm_sclk"):
        values[name] = (pci / name).read_text().strip()
    for path in sorted(pci.glob("hwmon/hwmon*/temp*_input")):
        label = path.with_name(path.name.replace("_input", "_label"))
        values[label.read_text().strip() if label.exists() else str(path)] = int(
            path.read_text()
        )
    holder = Path("/run/lock/mi210-gpu.holder")
    if holder.exists():
        values["lock_holder"] = holder.read_text()[:8192]
    return values


def verify_shards(folder):
    def verify_one(item):
        filename, expected_size, expected_hash = item
        path = folder / filename
        before = path.stat()
        if before.st_size != expected_size:
            raise RuntimeError(f"Wrong shard size: {path}")
        digest = hashlib.sha256()
        fd = os.open(path, os.O_RDONLY)
        try:
            for offset in range(0, before.st_size, 8 * 1024**2):
                if available() < 4 * 1024**3:
                    raise RuntimeError("MemAvailable below 4 GiB")
                count = min(8 * 1024**2, before.st_size - offset)
                block = os.pread(fd, count, offset)
                if len(block) != count:
                    raise RuntimeError("Short shard read")
                digest.update(block)
        finally:
            os.close(fd)
        after = path.stat()
        if (before.st_ino, before.st_size, before.st_mtime_ns, before.st_ctime_ns) != (
            after.st_ino,
            after.st_size,
            after.st_mtime_ns,
            after.st_ctime_ns,
        ) or digest.hexdigest() != expected_hash:
            raise RuntimeError(f"Shard identity changed: {path}")
        record = {
            "path": str(path),
            "size": before.st_size,
            "sha256": digest.hexdigest(),
        }
        emit("shard_verified", **record)
        return record

    with ThreadPoolExecutor(max_workers=2) as pool:
        return list(pool.map(verify_one, SHARDS))


def parameter_record(item):
    import torch

    from vllm_gguf_plugin.quantization.params import (
        GGUFUninitializedWeightTypeParameter,
    )

    name, param = item
    if isinstance(param, GGUFUninitializedWeightTypeParameter):
        return name, {
            "bytes": 0,
            "unallocated_type_metadata": True,
            "weight_type": int(param.weight_type),
            "shard_weight_type": {
                str(key): int(value) for key, value in param.shard_weight_type.items()
            },
        }
    if isinstance(param, torch.nn.parameter.UninitializedParameter):
        raise RuntimeError(f"Uninitialized model weight: {name}")
    if param.device.type == "cuda":
        torch.cuda.set_device(param.device)
    with torch.inference_mode():
        raw = param.detach().contiguous().reshape(-1).view(torch.uint8)
        digest = hashlib.sha256()
        for offset in range(0, raw.numel(), 8 * 1024**2):
            digest.update(raw[offset : offset + 8 * 1024**2].cpu().numpy())
    return name, {
        "shape": list(param.shape),
        "dtype": str(param.dtype),
        "bytes": param.numel() * param.element_size(),
        "sha256": digest.hexdigest(),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--arm", choices=("baseline", "candidate", "default", "legacy"), required=True
    )
    parser.add_argument("--outdir", type=Path, required=True)
    parser.add_argument(
        "--model-dir",
        type=Path,
        default=Path.home() / "llm/Swift-1.5-Qwen3.8-Flash-Next-GSQ-RCO-GGUF/IQ3_S",
    )
    parser.add_argument(
        "--tokenizer",
        default=str(Path.home() / "llm/Swift-1.5-Qwen3.8-Flash-Next-GGUF/tokenizer"),
    )
    args = parser.parse_args()
    args.outdir.mkdir(parents=True, exist_ok=True)
    emit("preflight", arm=args.arm, **state())
    if any(Path("/sys/class/kfd/kfd/proc").iterdir()):
        raise RuntimeError("A foreign KFD process is alive")
    shaders = verify_shards(args.model_dir)
    minimum = [available()]
    stop = threading.Event()

    def sample_memory():
        while not stop.wait(0.5):
            value = available()
            minimum[0] = min(minimum[0], value)
            if value < 4 * 1024**3:
                emit("memory_abort", available=value)
                os._exit(86)

    sampler = threading.Thread(target=sample_memory, daemon=True)
    sampler.start()
    process_start = time.perf_counter()
    import gguf
    import torch
    from vllm.plugins import load_general_plugins

    load_general_plugins()
    from vllm.config import set_current_vllm_config
    from vllm.distributed import (
        ensure_model_parallel_initialized,
        init_distributed_environment,
    )
    from vllm.engine.arg_utils import EngineArgs
    from vllm.model_executor.model_loader import get_model_loader

    import vllm_gguf_plugin.loader as loader_module

    if args.arm != "baseline":
        from vllm_gguf_plugin.expert_loading import GGUFExpertMmapLoader

        original_report = GGUFExpertMmapLoader.report

        def report(transfer):
            original_report(transfer)
            emit("transfer_totals", **asdict(transfer.copier.stats))

        GGUFExpertMmapLoader.report = report

    torch.set_num_threads(1)
    torch.cuda.set_device(0)
    # Collect tensor sizes from the existing parser calls. No extra shard parser runs.
    census = {}
    original_build_tensors = gguf.GGUFReader._build_tensors

    def record_tensors(reader, *args, **kwargs):
        original_build_tensors(reader, *args, **kwargs)
        key = str(Path(reader.data.filename).resolve())
        if key not in census:
            census[key] = {
                tensor.name: int(tensor.n_bytes) for tensor in reader.tensors
            }

    gguf.GGUFReader._build_tensors = record_tensors
    extra = {}
    if args.arm == "candidate":
        extra = {
            "mmap_gpu": True,
            "mmap_gpu_mode": "registered",
            "mmap_gpu_window_mb": 16,
        }
    elif args.arm == "legacy":
        extra = {"mmap_gpu": False}
    engine = EngineArgs(
        model=str(args.model_dir / SHARDS[0][0]),
        tokenizer=args.tokenizer,
        hf_config_path=args.tokenizer,
        trust_remote_code=True,
        dtype="bfloat16",
        max_model_len=4096,
        max_num_seqs=1,
        max_num_batched_tokens=2048,
        enforce_eager=True,
        enable_prefix_caching=False,
        model_loader_extra_config=extra,
        gpu_memory_utilization=0.90,
    ).create_engine_config()
    phases = {}
    plan_data = {}

    def timed(name, function):
        @functools.wraps(function)
        def wrapper(*positional, **keywords):
            emit("phase_start", phase=name)
            begin = time.perf_counter()
            result = function(*positional, **keywords)
            elapsed = time.perf_counter() - begin
            phases[name] = phases.get(name, 0.0) + elapsed
            emit("phase_end", phase=name, seconds=elapsed)
            return result

        return wrapper

    original_initialize = loader_module.initialize_model

    def initialize(*positional, **keywords):
        model = original_initialize(*positional, **keywords)
        model.load_weights = timed("weights", model.load_weights)
        return model

    loader_module.initialize_model = timed("initialize", initialize)
    loader_module.process_weights_after_loading = timed(
        "postprocess", loader_module.process_weights_after_loading
    )
    loader = get_model_loader(engine.load_config)
    original_prepare = loader._prepare_adapter

    def prepare(*positional, **keywords):
        adapter, plan = original_prepare(*positional, **keywords)
        plan_data["files"] = list(plan.files.all_files)
        plan_data["mapped_tensor_bytes"] = sum(
            size
            for path in plan.files.all_files
            for name, size in census[str(Path(path).resolve())].items()
            if name in plan.name_map
        )
        return adapter, plan

    loader._prepare_adapter = timed("prepare", prepare)
    with set_current_vllm_config(engine):
        rendezvous = Path(os.environ["TMPDIR"]) / ("dist-" + str(os.getpid()))
        init_distributed_environment(
            world_size=1,
            rank=0,
            local_rank=0,
            backend="nccl",
            distributed_init_method=f"file://{rendezvous}",
        )
        ensure_model_parallel_initialized(1, 1)
        gate = torch.ones((64, 64), dtype=torch.bfloat16, device="cuda")
        gate @ gate
        torch.cuda.synchronize()
        del gate
        torch.cuda.empty_cache()
        pre = state()
        free, total = torch.cuda.mem_get_info()
        if free < 57 * 1024**3 or available() < 4 * 1024**3:
            raise RuntimeError("Full-load memory gate failed")
        emit("load_start", free_vram=free, **pre)
        before_io = io_bytes()
        torch.cuda.reset_peak_memory_stats()
        begin = time.perf_counter()
        with torch.inference_mode():
            model = loader.load_model(
                vllm_config=engine, model_config=engine.model_config
            )
        torch.cuda.synchronize()
        seconds = time.perf_counter() - begin
        after_io = io_bytes()
        summary = {
            "arm": args.arm,
            "loader_options": extra,
            "load_seconds": seconds,
            "phase_seconds": phases,
            "setup_plus_load_seconds": time.perf_counter() - process_start,
            "physical_read_bytes": after_io["read_bytes"] - before_io["read_bytes"],
            "mapped_tensor_bytes": plan_data["mapped_tensor_bytes"],
            "effective_stored_GB_s": plan_data["mapped_tensor_bytes"] / seconds / 1e9,
            "files_bytes": sum(item["size"] for item in shaders),
            "allocated_bytes": torch.cuda.memory_allocated(),
            "reserved_bytes": torch.cuda.memory_reserved(),
            "peak_allocated_bytes": torch.cuda.max_memory_allocated(),
            "min_mem_available": minimum[0],
            "shards": shaders,
            "post_load_state": state(),
        }
        emit("load_complete", **summary)
        (args.outdir / "timing.json").write_text(json.dumps(summary, indent=2) + "\n")
        # Check the complete loaded parameter set, outside the load timer.
        with ThreadPoolExecutor(max_workers=2) as pool:
            manifest = dict(pool.map(parameter_record, model.named_parameters()))
        (args.outdir / "parameters.json").write_text(
            json.dumps(manifest, indent=2) + "\n"
        )
        emit(
            "parameter_check_complete",
            parameters=len(manifest),
            parameter_bytes=sum(item["bytes"] for item in manifest.values()),
        )
        stop.set()
        sampler.join()
        summary["min_mem_available"] = minimum[0]
        (args.outdir / "timing.json").write_text(json.dumps(summary, indent=2) + "\n")
        emit("complete", **summary)
        from vllm.distributed.parallel_state import cleanup_dist_env_and_memory

        del model
        cleanup_dist_env_and_memory()
        emit("post_cleanup", **state())


if __name__ == "__main__":
    main()
