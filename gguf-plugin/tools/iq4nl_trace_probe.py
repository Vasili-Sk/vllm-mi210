#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Emit original and packaged dense IQ4_NL kernels for a rocprofv3 trace."""

import argparse
import importlib.util
from pathlib import Path

import torch


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--repeats", type=int, default=4)
    parser.add_argument("--acceptance-harness", type=Path, required=True)
    parser.add_argument("--include-routed", action="store_true")
    args = parser.parse_args()

    spec = importlib.util.spec_from_file_location(
        "iq4nl_gpu_acceptance", args.acceptance_harness
    )
    if spec is None or spec.loader is None:
        raise RuntimeError("cannot load acceptance harness")
    harness = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(harness)

    iq4nl, ops = harness.load_plugin()
    _, w = harness.make_weights(264990, False)
    x = harness.make_x(265990, "ordinary")
    iq4nl.prepare(w, 20)
    for _ in range(args.repeats):
        torch.ops._C_gguf.ggml_mul_mat_vec_a8(w, x, 20, 2560)
        ops.ggml_mul_mat_vec_a8(w, x, 20, 2560)
    if args.include_routed:
        routed_w = w.unsqueeze(0).expand(512, -1, -1).contiguous()
        routed_x = x.expand(10, -1).contiguous()
        routed_ids = torch.arange(10, dtype=torch.int32, device="cuda").reshape(1, 10)
        iq4nl.prepare(routed_w, 20)
        for _ in range(args.repeats):
            iq4nl.routed_w2(routed_x, routed_w, routed_ids, 20, 1, 10)
    torch.accelerator.synchronize()


if __name__ == "__main__":
    main()
