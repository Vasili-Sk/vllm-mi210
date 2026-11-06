#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Summarize IQ4_NL kernel-block device timing from rocprofv3 CSV traces."""

import argparse
import csv
import json
import statistics
from pathlib import Path

BUCKETS = (
    "original_q8_1_producer",
    "original_iq4_nl_dense_consumer",
    "new_iq4_nl_dense_bf16_mfma_consumer",
    "native_iq4_nl_routed_w2_consumer",
)


def classify_kernel(name: str) -> str | None:
    lowered = name.lower()
    if "c252_iq4nl_dense_p027" in lowered:
        return "new_iq4_nl_dense_bf16_mfma_consumer"
    if "c195_iq4nl_m1_w2" in lowered:
        return "native_iq4_nl_routed_w2_consumer"
    if "quantize_q8_1" in lowered:
        return "original_q8_1_producer"
    if "mul_mat_vec_q" in lowered and (
        "iq4_nl" in lowered or "block_iq4_nl" in lowered
    ):
        return "original_iq4_nl_dense_consumer"
    return None


def _field(row: dict[str, str], *names: str) -> str | None:
    lowered = {key.lower(): value for key, value in row.items()}
    for name in names:
        if name.lower() in lowered:
            return lowered[name.lower()]
    return None


def _duration_ns(row: dict[str, str]) -> int:
    duration = _field(row, "Duration", "Duration_Ns", "duration_ns")
    if duration not in (None, ""):
        return int(float(duration))
    start = _field(row, "Start_Timestamp", "Start", "start_ns")
    end = _field(row, "End_Timestamp", "End", "end_ns")
    if start in (None, "") or end in (None, ""):
        raise ValueError("trace row lacks duration or start/end timestamps")
    value = int(end) - int(start)
    if value < 0:
        raise ValueError("trace row has a negative duration")
    return value


def summarize(paths: list[Path]) -> dict:
    timings = {bucket: [] for bucket in BUCKETS}
    for path in paths:
        with path.open(newline="") as stream:
            for row in csv.DictReader(stream):
                name = _field(row, "Kernel_Name", "KernelName", "Name")
                if not name or (bucket := classify_kernel(name)) is None:
                    continue
                timings[bucket].append(_duration_ns(row))
    return {
        bucket: {
            "count": len(values),
            "total_ns": sum(values),
            "median_ns": statistics.median(values) if values else None,
        }
        for bucket, values in timings.items()
    }


def main() -> None:
    parser = argparse.ArgumentParser(
        description=(
            "Report device timing for the original Q8_1 producer, original "
            "IQ4_NL dense consumer, new BF16-MFMA dense consumer, and native "
            "routed-W2 consumer."
        )
    )
    parser.add_argument("trace", nargs="+", type=Path)
    parser.add_argument("--require-all", action="store_true")
    args = parser.parse_args()
    result = summarize(args.trace)
    if args.require_all:
        missing = [bucket for bucket, value in result.items() if not value["count"]]
        if missing:
            raise SystemExit("missing required kernel types: " + ", ".join(missing))
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
