#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Record MI210 per-stack HBM temperatures and active sclk around a result file."""

import argparse
import ctypes as C
import json
import time
from pathlib import Path

import regex as re


def checked(status: int) -> None:
    if status:
        raise RuntimeError(f"RSMI status {status}")


def setup():
    pci = next(
        path
        for path in Path("/sys/bus/pci/devices").iterdir()
        if (path / "vendor").is_file()
        and (path / "vendor").read_text().strip() == "0x1002"
        and (path / "device").read_text().strip() == "0x740f"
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
    for index in range(count.value):
        value = C.c_uint64()
        checked(smi.rsmi_dev_pci_id_get(C.c_uint32(index), C.byref(value)))
        if value.value == bdf:
            return pci, smi, index
    raise RuntimeError("MI210 RSMI device not found")


def read(state) -> dict:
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
    match = re.search(r"([0-9]+)Mhz \*", (pci / "pp_dpm_sclk").read_text())
    return {
        "monotonic_ns": time.monotonic_ns(),
        "wall_time_ns": time.time_ns(),
        "hbm_C": stacks,
        "hottest_HBM_C": max(stacks),
        "sclk_MHz": int(match.group(1)) if match else -1,
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--start", type=Path, required=True)
    parser.add_argument("--end", type=Path)
    parser.add_argument("--wait-for", type=Path)
    parser.add_argument("--timeout", type=float, default=120.0)
    args = parser.parse_args()
    state = setup()
    args.start.parent.mkdir(parents=True, exist_ok=True)
    args.start.write_text(json.dumps(read(state), indent=2) + "\n")
    if args.end is None or args.wait_for is None:
        return
    deadline = time.monotonic() + args.timeout
    while not args.wait_for.is_file():
        if time.monotonic() >= deadline:
            raise TimeoutError(f"timed out waiting for {args.wait_for}")
        time.sleep(0.01)
    args.end.write_text(json.dumps(read(state), indent=2) + "\n")


if __name__ == "__main__":
    main()
