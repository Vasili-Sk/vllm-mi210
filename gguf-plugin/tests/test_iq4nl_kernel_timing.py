# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

import importlib.util
from pathlib import Path

ROOT = Path(__file__).parents[1]
SPEC = importlib.util.spec_from_file_location(
    "iq4nl_kernel_timing", ROOT / "tools/iq4nl_kernel_timing.py"
)
TIMING = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(TIMING)


def test_kernel_type_classification():
    assert TIMING.classify_kernel("quantize_q8_1<float>") == "original_q8_1_producer"
    assert (
        TIMING.classify_kernel("mul_mat_vec_q<bf16,block_iq4_nl>")
        == "original_iq4_nl_dense_consumer"
    )
    assert (
        TIMING.classify_kernel("c252_iq4nl_dense_p027")
        == "new_iq4_nl_dense_bf16_mfma_consumer"
    )
    assert (
        TIMING.classify_kernel("c195_iq4nl_m1_w2") == "native_iq4_nl_routed_w2_consumer"
    )
    assert TIMING.classify_kernel("unrelated_kernel") is None


def test_rocprof_csv_summary_uses_device_timestamps(tmp_path):
    trace = tmp_path / "kernel_trace.csv"
    trace.write_text(
        "Kernel_Name,Start_Timestamp,End_Timestamp\n"
        "quantize_q8_1<float>,100,130\n"
        "mul_mat_vec_q<bf16;block_iq4_nl>,200,260\n"
        "c252_iq4nl_dense_p027,300,340\n"
        "c252_iq4nl_dense_p027,400,450\n"
        "c195_iq4nl_m1_w2,500,570\n"
        "other,600,999\n"
    )
    result = TIMING.summarize([trace])
    assert result == {
        "original_q8_1_producer": {"count": 1, "total_ns": 30, "median_ns": 30},
        "original_iq4_nl_dense_consumer": {
            "count": 1,
            "total_ns": 60,
            "median_ns": 60,
        },
        "new_iq4_nl_dense_bf16_mfma_consumer": {
            "count": 2,
            "total_ns": 90,
            "median_ns": 45.0,
        },
        "native_iq4_nl_routed_w2_consumer": {
            "count": 1,
            "total_ns": 70,
            "median_ns": 70,
        },
    }
