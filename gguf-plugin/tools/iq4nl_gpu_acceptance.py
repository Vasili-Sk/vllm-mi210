#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Short locked MI210 acceptance harness for the packaged IQ4_NL dense path.

Run from an installed wheel (or a build-lib directory on PYTHONPATH).  The
reference decodes GGUF IQ4_NL bytes directly; it does not share candidate
indexing, lane ownership, or address formulas.
"""

import argparse
import ctypes as C
import hashlib
import json
import math
import os
import random
import statistics
from pathlib import Path

import numpy as np
import regex as re
import torch

KV = np.array(
    [-127, -104, -83, -65, -49, -35, -22, -10, 1, 13, 25, 38, 53, 69, 89, 113],
    dtype=np.float64,
)
ROWS = 2560
K = 640
BLOCKS = 20
ROW_BYTES = 360
WEIGHT_BYTES = ROWS * ROW_BYTES


def sha_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def tensor_bytes(tensor: torch.Tensor) -> bytes:
    return tensor.detach().cpu().contiguous().view(torch.uint8).numpy().tobytes()


def bf16_values(tensor: torch.Tensor) -> np.ndarray:
    bits = (
        tensor.detach().cpu().contiguous().view(torch.uint16).numpy().astype(np.uint32)
    )
    return (bits << 16).view(np.float32).astype(np.float64)


def decode_iq4nl(raw: bytes) -> np.ndarray:
    if len(raw) != WEIGHT_BYTES:
        raise ValueError(f"expected {WEIGHT_BYTES} weight bytes, got {len(raw)}")
    blocks = np.frombuffer(raw, dtype=np.uint8).reshape(ROWS, BLOCKS, 18)
    scales = (
        np.frombuffer(blocks[:, :, :2].tobytes(), dtype="<f2")
        .astype(np.float64)
        .reshape(ROWS, BLOCKS)
    )
    codes = blocks[:, :, 2:]
    values = np.empty((ROWS, BLOCKS, 32), dtype=np.float64)
    values[:, :, :16] = KV[codes & 15]
    values[:, :, 16:] = KV[codes >> 4]
    return (values * scales[:, :, None]).reshape(ROWS, K)


def exact(raw: bytes, x: torch.Tensor) -> np.ndarray:
    return decode_iq4nl(raw) @ bf16_values(x).reshape(K)


def metrics(actual: torch.Tensor, expected) -> dict:
    a = bf16_values(actual).reshape(-1)
    b = (
        bf16_values(expected).reshape(-1)
        if torch.is_tensor(expected)
        else np.asarray(expected, dtype=np.float64).reshape(-1)
    )
    delta = a - b
    changed = int(np.count_nonzero(delta))
    denom = float(np.linalg.norm(b))
    sq = float(np.dot(delta, delta))
    signal = float(np.dot(b, b))
    return {
        "elements": int(a.size),
        "finite_actual": int(np.isfinite(a).sum()),
        "finite_expected": int(np.isfinite(b).sum()),
        "changed": changed,
        "max_abs": float(np.max(np.abs(delta))),
        "mean_abs": float(np.mean(np.abs(delta))),
        "relative_l2": float(np.linalg.norm(delta) / (denom or 1.0)),
        "cosine": float(
            np.dot(a, b) / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-300)
        ),
        "sqnr_db": (
            float("inf")
            if not sq
            else (
                float("-inf") if not signal else float(10.0 * math.log10(signal / sq))
            )
        ),
    }


def make_weights(seed: int, denormal_scales: bool) -> tuple[bytes, torch.Tensor]:
    rng = np.random.default_rng(seed)
    blocks = np.empty((ROWS, BLOCKS, 18), dtype=np.uint8)
    if denormal_scales:
        magnitude = rng.integers(1, 1024, size=(ROWS, BLOCKS), dtype=np.uint16)
        sign = rng.integers(0, 2, size=(ROWS, BLOCKS), dtype=np.uint16) << 15
        scale_bits = magnitude | sign
    else:
        values = rng.uniform(-0.025, 0.025, size=(ROWS, BLOCKS)).astype(np.float16)
        values[values == 0] = np.float16(2**-10)
        scale_bits = values.view(np.uint16)
    blocks[:, :, :2] = scale_bits.astype("<u2").view(np.uint8).reshape(ROWS, BLOCKS, 2)
    blocks[:, :, 2:] = rng.integers(0, 256, size=(ROWS, BLOCKS, 16), dtype=np.uint8)
    raw = blocks.tobytes()
    host = torch.from_numpy(
        np.frombuffer(raw, dtype=np.uint8).copy().reshape(ROWS, ROW_BYTES)
    )
    return raw, host.to(device="cuda")


def make_x(seed: int, stratum: str) -> torch.Tensor:
    gen = torch.Generator(device="cpu").manual_seed(seed)
    if stratum == "ordinary":
        x = torch.randn(K, generator=gen) * 0.25
    elif stratum == "cancellation":
        base = 0.25 + torch.rand(K, generator=gen) * 2**-8
        x = base * torch.where(torch.arange(K) % 2 == 0, 1.0, -1.0)
    elif stratum == "heavy":
        x = torch.randn(K, generator=gen) * torch.exp(
            torch.randn(K, generator=gen).clamp(-4, 4)
        )
    elif stratum == "denormact":
        mantissa = torch.randint(1, 32, (K,), generator=gen).float()
        sign = torch.where(torch.randint(0, 2, (K,), generator=gen) > 0, 1.0, -1.0)
        x = sign * mantissa * 2.0**-133
    elif stratum == "bftiny":
        mantissa = torch.randint(1, 128, (K,), generator=gen).float()
        sign = torch.where(torch.randint(0, 2, (K,), generator=gen) > 0, 1.0, -1.0)
        x = sign * mantissa * 2.0**-133
    elif stratum == "mixed":
        x = torch.randn(K, generator=gen) * 0.25
        mantissa = torch.randint(1, 32, (K // 2,), generator=gen).float()
        x[::2] = mantissa * 2.0**-133
        x[3] = 2.0**-126
    else:
        raise ValueError(stratum)
    return x.to(torch.bfloat16).reshape(1, K).to("cuda")


def load_plugin():
    from vllm_gguf_plugin import iq4nl, ops

    if not iq4nl._AVAILABLE or not ops._CUDA_ENABLED:
        raise RuntimeError("installed wheel does not expose both native extensions")
    return iq4nl, ops


def run_candidate(iq4nl, ops, w, x):
    iq4nl.prepare(w, 20)
    if not iq4nl.dense_eligible(w, x, 20, ROWS):
        raise RuntimeError(
            "canonical dense input unexpectedly failed dispatch eligibility"
        )
    return ops.ggml_mul_mat_vec_a8(w, x, 20, ROWS)


def controls(iq4nl, ops, raw: bytes, w, x, baseline) -> dict:
    changed = {}
    w_nibble = w.clone()
    w_nibble.view(ROWS, BLOCKS, 18)[:64, :, 2:] ^= 0x0F
    changed["corrupt_nibble_plane"] = int(
        (
            run_candidate(iq4nl, ops, w_nibble, x).view(torch.int16)
            != baseline.view(torch.int16)
        ).sum()
    )
    w_scale = w.clone()
    w_scale.view(ROWS, BLOCKS, 18)[:64, :, :2] = 0
    changed["zero_scale_plane"] = int(
        (
            run_candidate(iq4nl, ops, w_scale, x).view(torch.int16)
            != baseline.view(torch.int16)
        ).sum()
    )
    x_window = x.clone()
    x_window[:, 32:64] *= torch.tensor(3.0, dtype=torch.bfloat16, device="cuda")
    changed["corrupt_activation_window"] = int(
        (
            run_candidate(iq4nl, ops, w, x_window).view(torch.int16)
            != baseline.view(torch.int16)
        ).sum()
    )
    perm = torch.tensor(
        [19, 0, 17, 2, 15, 4, 13, 6, 11, 8, 9, 10, 7, 12, 5, 14, 3, 16, 1, 18],
        device="cuda",
    )
    w_perm = w.view(ROWS, BLOCKS, 18)[:, perm, :].contiguous().view(ROWS, ROW_BYTES)
    x_perm = x.view(BLOCKS, 32)[perm, :].contiguous().view(1, K)
    y_matched = run_candidate(iq4nl, ops, w_perm, x_perm)
    raw_matched = tensor_bytes(w_perm)
    matched_exact = exact(raw_matched, x_perm)
    changed["matched_permutation_changed_vs_baseline"] = int(
        (y_matched.view(torch.int16) != baseline.view(torch.int16)).sum()
    )
    changed["matched_permutation_vs_rounded_exact"] = metrics(
        y_matched, torch.from_numpy(matched_exact).to(torch.bfloat16)
    )
    y_unmatched = run_candidate(iq4nl, ops, w_perm, x)
    changed["unmatched_permutation"] = int(
        (y_unmatched.view(torch.int16) != baseline.view(torch.int16)).sum()
    )
    return changed


def correctness(args) -> dict:
    iq4nl, ops = load_plugin()
    cases = [
        ("ordinary", False),
        ("cancellation", False),
        ("heavy", False),
        ("denormact", False),
        ("ordinary", True),
        ("denormact", True),
        ("bftiny", False),
        ("mixed", True),
    ]
    records = []
    for index, (stratum, denormal_scales) in enumerate(cases):
        seed = args.seed + index
        raw, w = make_weights(seed, denormal_scales)
        x = make_x(seed + 1000, stratum)
        y = run_candidate(iq4nl, ops, w, x)
        torch.accelerator.synchronize()
        first = tensor_bytes(y)
        deterministic = True
        for _ in range(5):
            deterministic &= tensor_bytes(run_candidate(iq4nl, ops, w, x)) == first
        rounded = torch.from_numpy(exact(raw, x)).to(torch.bfloat16)
        engine = torch.ops._C_gguf.ggml_mul_mat_vec_a8(w, x, 20, ROWS)
        torch.accelerator.synchronize()
        control = controls(iq4nl, ops, raw, w, x, y)
        rec = {
            "stratum": stratum,
            "denormal_scales": denormal_scales,
            "seed": seed,
            "input_sha256": {"w": sha_bytes(raw), "x": sha_bytes(tensor_bytes(x))},
            "candidate_sha256": sha_bytes(first),
            "deterministic_6_launches": deterministic,
            "candidate_vs_rounded_exact": metrics(y, rounded),
            "candidate_vs_raw_exact": metrics(y, exact(raw, x)),
            "candidate_vs_original_engine": metrics(y, engine),
            "original_engine_vs_rounded_exact": metrics(engine, rounded),
            "controls": control,
        }
        if not deterministic or rec["candidate_vs_rounded_exact"]["changed"] > 1:
            raise RuntimeError(f"correctness failure in {stratum}: {rec}")
        if (
            min(
                control["corrupt_nibble_plane"],
                control["zero_scale_plane"],
                control["corrupt_activation_window"],
                control["unmatched_permutation"],
            )
            <= 0
        ):
            raise RuntimeError(f"positive control failed in {stratum}: {control}")
        if control["matched_permutation_vs_rounded_exact"]["changed"] > 1:
            raise RuntimeError(f"matched permutation failed in {stratum}: {control}")
        records.append(rec)
        print(json.dumps(rec, sort_keys=True), flush=True)
    return {"kind": "correctness", "records": records}


def graph(args) -> dict:
    iq4nl, ops = load_plugin()
    raw, w = make_weights(args.seed, False)
    x = make_x(args.seed + 1000, "ordinary")
    eager = run_candidate(iq4nl, ops, w, x)
    torch.accelerator.synchronize()
    graph_obj = torch.cuda.CUDAGraph()
    with torch.cuda.graph(graph_obj):
        captured = ops.ggml_mul_mat_vec_a8(w, x, 20, ROWS)
    hashes = []
    for _ in range(6):
        graph_obj.replay()
        torch.accelerator.synchronize()
        hashes.append(sha_bytes(tensor_bytes(captured)))
    result = {
        "kind": "graph",
        "replays": len(hashes),
        "all_replays_equal": len(set(hashes)) == 1,
        "equal_to_eager": tensor_bytes(captured) == tensor_bytes(eager),
        "relative_l2_vs_exact": metrics(captured, exact(raw, x))["relative_l2"],
        "output_sha256": hashes[0],
    }
    if not result["all_replays_equal"] or not result["equal_to_eager"]:
        raise RuntimeError(result)
    return result


def bounded_pread(path: Path, offset: int, length: int) -> bytes:
    stat = path.stat()
    if offset < 0 or length < 0 or offset + length > stat.st_size:
        raise ValueError("bounded tensor range exceeds file size")
    fd = os.open(path, os.O_RDONLY)
    try:
        data = os.pread(fd, length, offset)
    finally:
        os.close(fd)
    if len(data) != length:
        raise OSError(f"short pread: expected {length}, got {len(data)}")
    return data


def real(args) -> dict:
    iq4nl, ops = load_plugin()
    path = Path(args.model)
    before = path.stat()
    raw = bounded_pread(path, args.offset, WEIGHT_BYTES)
    after = path.stat()
    if (before.st_size, before.st_mtime_ns, before.st_ino) != (
        after.st_size,
        after.st_mtime_ns,
        after.st_ino,
    ):
        raise RuntimeError("model identity changed during bounded read")
    if args.payload_sha256 and sha_bytes(raw) != args.payload_sha256:
        raise RuntimeError("bounded payload SHA-256 mismatch")
    w = torch.from_numpy(
        np.frombuffer(raw, dtype=np.uint8).copy().reshape(ROWS, ROW_BYTES)
    ).to("cuda")
    x = make_x(args.seed, "ordinary")
    y = run_candidate(iq4nl, ops, w, x)
    torch.accelerator.synchronize()
    first = tensor_bytes(y)
    deterministic = all(
        tensor_bytes(run_candidate(iq4nl, ops, w, x)) == first for _ in range(5)
    )
    rounded = torch.from_numpy(exact(raw, x)).to(torch.bfloat16)
    perm = torch.tensor(
        [19, 0, 17, 2, 15, 4, 13, 6, 11, 8, 9, 10, 7, 12, 5, 14, 3, 16, 1, 18],
        device="cuda",
    )
    wrong_w = w.view(ROWS, BLOCKS, 18)[:, perm, :].contiguous().view(ROWS, ROW_BYTES)
    wrong = run_candidate(iq4nl, ops, wrong_w, x)
    result = {
        "kind": "real",
        "path": str(path),
        "file_size": before.st_size,
        "inode": before.st_ino,
        "mtime_ns": before.st_mtime_ns,
        "offset": args.offset,
        "bytes_read": len(raw),
        "payload_sha256": sha_bytes(raw),
        "input_sha256": sha_bytes(tensor_bytes(x)),
        "output_sha256": sha_bytes(first),
        "deterministic_6_launches": deterministic,
        "candidate_vs_rounded_exact": metrics(y, rounded),
        "candidate_vs_raw_exact": metrics(y, exact(raw, x)),
        "wrong_layout_changed_bf16": int(
            (wrong.view(torch.int16) != y.view(torch.int16)).sum()
        ),
    }
    if (
        not deterministic
        or result["candidate_vs_rounded_exact"]["changed"] > 1
        or result["wrong_layout_changed_bf16"] == 0
    ):
        raise RuntimeError(result)
    return result


class HipModule:
    def __init__(self, hip, path: Path, symbol: str, grid: int, block: int):
        self.hip = hip
        self.module = C.c_void_p()
        self.function = C.c_void_p()
        self.grid = grid
        self.block = block
        checked(hip.hipModuleLoad(C.byref(self.module), os.fsencode(path)))
        checked(
            hip.hipModuleGetFunction(
                C.byref(self.function), self.module, symbol.encode()
            )
        )

    def launch(self, stream, tensors):
        addresses = [C.c_void_p(t.data_ptr()) for t in tensors]
        params = (C.c_void_p * len(addresses))(
            *[C.addressof(value) for value in addresses]
        )
        checked(
            self.hip.hipModuleLaunchKernel(
                self.function,
                self.grid,
                1,
                1,
                self.block,
                1,
                1,
                0,
                stream,
                params,
                None,
            )
        )
        return addresses, params


def checked(status):
    if status:
        raise RuntimeError(f"HIP status {status}")


def telemetry_setup():
    pci = next(
        p
        for p in Path("/sys/bus/pci/devices").iterdir()
        if (p / "vendor").is_file()
        and (p / "vendor").read_text().strip() == "0x1002"
        and (p / "device").read_text().strip() == "0x740f"
    )
    smi = C.CDLL("/opt/rocm-7.2.1/lib/librocm_smi64.so")
    checked(smi.rsmi_init(C.c_uint64(0)))
    count = C.c_uint32()
    checked(smi.rsmi_num_monitor_devices(C.byref(count)))
    domain, bus, device_function = pci.name.split(":")
    device, function = device_function.split(".")
    bdf = (
        (int(domain, 16) << 32)
        | (int(bus, 16) << 8)
        | (int(device, 16) << 3)
        | int(function, 16)
    )
    index = None
    for i in range(count.value):
        value = C.c_uint64()
        checked(smi.rsmi_dev_pci_id_get(C.c_uint32(i), C.byref(value)))
        if value.value == bdf:
            index = i
            break
    if index is None:
        raise RuntimeError("MI210 RSMI device not found")
    return pci, smi, index


def telemetry(state) -> dict:
    pci, smi, index = state
    stacks = []
    for sensor in range(3, 7):
        value = C.c_int64()
        checked(
            smi.rsmi_dev_temp_metric_get(
                C.c_uint32(index), C.c_uint32(sensor), C.c_uint32(0), C.byref(value)
            )
        )
        stacks.append(value.value / 1000.0)
    text = (pci / "pp_dpm_sclk").read_text()
    match = re.search(r"([0-9]+)Mhz \*", text)
    return {
        "hbm_C": stacks,
        "hottest_HBM_C": max(stacks),
        "sclk_MHz": int(match.group(1)) if match else -1,
    }


def time_event(callable_):
    start = torch.cuda.Event(enable_timing=True)
    end = torch.cuda.Event(enable_timing=True)
    start.record()
    result = callable_()
    end.record()
    end.synchronize()
    return int(round(start.elapsed_time(end) * 1e6)), result


def timing(args) -> dict:
    iq4nl, ops = load_plugin()
    raw, w0 = make_weights(args.seed, False)
    x = make_x(args.seed + 1000, "ordinary")
    run_candidate(iq4nl, ops, w0, x)
    torch.accelerator.synchronize()
    scrub = torch.empty(128 * 1024 * 1024, device="cuda", dtype=torch.uint8)
    scrub.fill_(1)
    state = telemetry_setup()
    start_telemetry = telemetry(state)
    cold = []
    warm = []
    for _ in range(args.reps):
        scrub.add_(1)
        torch.accelerator.synchronize()
        duration, _ = time_event(lambda: ops.ggml_mul_mat_vec_a8(w0, x, 20, ROWS))
        cold.append(duration)
        duration, _ = time_event(lambda: ops.ggml_mul_mat_vec_a8(w0, x, 20, ROWS))
        warm.append(duration)
    end_telemetry = telemetry(state)

    hip = C.CDLL(str(Path(torch.__file__).parent / "lib/libamdhip64.so"))
    hip.hipModuleLoad.argtypes = [C.POINTER(C.c_void_p), C.c_char_p]
    hip.hipModuleGetFunction.argtypes = [C.POINTER(C.c_void_p), C.c_void_p, C.c_char_p]
    hip.hipModuleLaunchKernel.argtypes = (
        [C.c_void_p] + [C.c_uint] * 7 + [C.c_void_p, C.POINTER(C.c_void_p), C.c_void_p]
    )
    candidate = HipModule(hip, Path(args.artifact), "c252_iq4nl_dense_p027", 640, 64)
    empty = HipModule(hip, Path(args.empty_artifact), "c252_empty", 640, 64)
    stream = C.c_void_p(torch.cuda.current_stream().cuda_stream)
    y = torch.empty((1, ROWS), dtype=torch.bfloat16, device="cuda")
    planes = [w0.clone() for _ in range(args.subjects)]
    body_samples = []
    empty_samples = []
    total_samples = []
    rng = random.Random(args.seed)
    for _ in range(args.reps):
        order = ["subject", "empty"]
        rng.shuffle(order)
        measured = {}
        for arm in order:
            scrub.add_(1)
            torch.accelerator.synchronize()

            def launch_many(arm=arm):
                holders = []
                for plane in planes:
                    kernel = candidate if arm == "subject" else empty
                    holders.append(kernel.launch(stream, (plane, x, y)))
                return holders

            measured[arm], _ = time_event(launch_many)
        body = (measured["subject"] - measured["empty"]) / args.subjects
        body_samples.append(body)
        empty_samples.append(measured["empty"] / args.subjects)
        total_samples.append(measured["subject"] / args.subjects)
    body_median = statistics.median(body_samples)
    result = {
        "kind": "timing",
        "telemetry": {"start": start_telemetry, "end": end_telemetry},
        "full_operation_cold_ns": cold,
        "full_operation_warm_ns": warm,
        "direct_total_per_launch_ns": total_samples,
        "matched_empty_per_launch_ns": empty_samples,
        "launch_excluded_body_ns": body_samples,
        "summary": {
            "full_operation_cold_median_us": statistics.median(cold) / 1000.0,
            "full_operation_warm_median_us": statistics.median(warm) / 1000.0,
            "direct_total_median_us": statistics.median(total_samples) / 1000.0,
            "matched_empty_median_us": statistics.median(empty_samples) / 1000.0,
            "launch_excluded_body_median_us": body_median / 1000.0,
            "stored_weight_GB_s": WEIGHT_BYTES / body_median,
            "byte_factor": 1.0,
        },
        "identity": {
            "artifact": str(Path(args.artifact).resolve()),
            "artifact_sha256": sha_bytes(Path(args.artifact).read_bytes()),
            "empty_artifact": str(Path(args.empty_artifact).resolve()),
            "subjects_per_window": args.subjects,
            "stored_weight_bytes": WEIGHT_BYTES,
            "stored_bytes_per_row": ROW_BYTES,
        },
    }
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=("correctness", "graph", "real", "timing"))
    parser.add_argument("--seed", type=int, default=264000)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--model")
    parser.add_argument("--offset", type=int, default=36_711_509_056)
    parser.add_argument(
        "--payload-sha256",
        default="faa4d1fd809307cd0df49f7bb82326d73e0975bdc54977faee68d8db74f16309",
    )
    parser.add_argument("--artifact")
    parser.add_argument("--empty-artifact")
    parser.add_argument("--reps", type=int, default=9)
    parser.add_argument("--subjects", type=int, default=16)
    args = parser.parse_args()
    if args.mode == "correctness":
        result = correctness(args)
    elif args.mode == "graph":
        result = graph(args)
    elif args.mode == "real":
        if not args.model:
            parser.error("real mode requires --model")
        result = real(args)
    else:
        if not args.artifact or not args.empty_artifact:
            parser.error("timing mode requires --artifact and --empty-artifact")
        result = timing(args)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
