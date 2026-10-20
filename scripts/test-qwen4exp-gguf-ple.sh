#!/usr/bin/env bash
# Validate the real Qwen4Exp GGUF PLE descriptor and bounded row reads.
set -euo pipefail

MODEL=${1:-$HOME/llm/Swift-1.5-Qwen3.8-Flash-Next-GSQ-RCO-GGUF/IQ3_S}
SCRATCH_ID=${SCRATCH_ID:-vllm-cdna2-gguf-test}
export SCRATCH_ID
"$(dirname -- "${BASH_SOURCE[0]}")/test-gguf-plugin-wheels.sh"
TEST_VENV="$HOME/scratch/$SCRATCH_ID/venv"

"$TEST_VENV/bin/python" - "$MODEL" <<'PY'
import sys
from pathlib import Path

import numpy as np
import torch

from vllm_gguf_plugin.models.qwen4_exp import (
    FileBackedPLETable,
    GGUFFilePLEEmbedding,
)
from vllm_gguf_plugin.weight_utils import get_gguf_shard_files
from vllm_gguf_plugin.weights_adapter.qwen4_exp import (
    find_qwen4_exp_ple_descriptor,
)

model = Path(sys.argv[1])
if model.is_dir():
    candidates = sorted(model.glob("*.gguf"))
    if not candidates:
        raise SystemExit(f"No GGUF files in {model}")
    model = candidates[0]
files = get_gguf_shard_files(str(model))
descriptor = find_qwen4_exp_ple_descriptor(files)
ids = np.array([0, descriptor.rows // 2, descriptor.rows - 1], dtype=np.int64)
with FileBackedPLETable(descriptor) as table:
    rows = table.gather_numpy(ids)
    telemetry = table.telemetry()
embedding = GGUFFilePLEEmbedding(
    descriptor_value=descriptor.to_dict(),
    vocab_size=descriptor.rows,
    embedding_dim=descriptor.columns,
    params_dtype=torch.bfloat16,
    expected_multipliers=list(descriptor.layer_multipliers),
    expected_head_sizes=list(descriptor.head_vocab_sizes),
    expected_head_offsets=list(descriptor.head_offsets),
    expected_eos_token_id=descriptor.eos_token_id,
)
assert embedding.weight.numel() == 0
embedding.table.close()
assert rows.shape == (3, descriptor.columns)
assert np.isfinite(rows).all()
print("ple_type", descriptor.tensor_type_name)
print("ple_shape", descriptor.rows, descriptor.columns)
print("ple_sample_shape", rows.shape)
print("ple_telemetry", telemetry)
PY
