#!/usr/bin/env bash
# Install the combined wheel set into a disposable venv and test imports.
set -euo pipefail

SCRATCH_ID=${SCRATCH_ID:-vllm-cdna2-gguf-test}
BASE_VENV=${BASE_VENV:-$HOME/llama_build/davetha-vllm-venv-gguf}
CORE_DIST=${CORE_DIST:-$HOME/scratch/vllm-cdna2-wheel/dist}
PLUGIN_DIST=${PLUGIN_DIST:-$HOME/scratch/vllm-cdna2-gguf-wheel/dist}

source "$HOME/scratch/env.sh" "$SCRATCH_ID" >/dev/null
TEST_VENV="$HOME/scratch/$SCRATCH_ID/venv"
rm -rf -- "$TEST_VENV"
cp -a --reflink=auto "$BASE_VENV" "$TEST_VENV"

core=$(find "$CORE_DIST" -maxdepth 1 -type f -name 'vllm-*.whl' -print -quit)
gguf=$(find "$PLUGIN_DIST" -maxdepth 1 -type f -name 'gguf-*.whl' -print -quit)
plugin=$(find "$PLUGIN_DIST" -maxdepth 1 -type f \
  -name 'vllm_gguf_plugin-*.whl' -print -quit)
for wheel in "$core" "$gguf" "$plugin"; do
  [[ -f "$wheel" ]] || { echo "Wheel not found: $wheel" >&2; exit 2; }
done

"$TEST_VENV/bin/python" -m pip install --no-deps --force-reinstall \
  "$core" "$gguf" "$plugin"
"$TEST_VENV/bin/python" - <<'PY'
import gguf
import torch
import vllm
import vllm_gguf_plugin
import vllm_gguf_plugin._C_gguf
from vllm_gguf_plugin.models.qwen4_exp import FileBackedPLETable
from vllm_gguf_plugin.plugin import register
from vllm_gguf_plugin.settings import Q2PackedKernelSettings
from vllm_gguf_plugin.weights_adapter.qwen4_exp import Qwen4ExpGGUFAdapter

register()
assert int(gguf.GGMLQuantizationType.Q2_0) == 42
assert hasattr(torch.ops, "_C_gguf")
print("vllm", vllm.__version__)
print("gguf_q2_0", int(gguf.GGMLQuantizationType.Q2_0))
print("plugin", vllm_gguf_plugin.__file__)
print("ple", FileBackedPLETable.__name__)
print("adapter", Qwen4ExpGGUFAdapter.__name__)
print(
    "q2_settings",
    Q2PackedKernelSettings.from_environment(
        block_n=128, block_k_blocks=4, num_warps=4, num_stages=2
    ),
)
PY
