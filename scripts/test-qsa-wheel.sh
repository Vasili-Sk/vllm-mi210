#!/usr/bin/env bash
# Install one built wheel into a disposable venv and test the gfx90a QSA ops.
set -euo pipefail

SCRATCH_ID=${SCRATCH_ID:-vllm-cdna2-qsa-test}
BASE_VENV=${BASE_VENV:-$HOME/llama_build/davetha-vllm-venv}
WHEEL=${1:-}

if [[ -z "$WHEEL" ]]; then
  WHEEL=$(find "$HOME/scratch/vllm-cdna2-wheel/dist" -maxdepth 1 \
    -type f -name 'vllm-*.whl' -print -quit)
fi
[[ -f "$WHEEL" ]] || { echo "Wheel not found: $WHEEL" >&2; exit 2; }

source "$HOME/scratch/env.sh" "$SCRATCH_ID" >/dev/null
TEST_VENV="$HOME/scratch/$SCRATCH_ID/venv"
rm -rf -- "$TEST_VENV"
cp -a --reflink=auto "$BASE_VENV" "$TEST_VENV"
"$TEST_VENV/bin/python" -m pip install --no-deps --force-reinstall "$WHEEL"

"$HOME/mi210_lock" --note qsa-wheel-test "$TEST_VENV/bin/python" - <<'PY'
import torch
import vllm._rocm_C  # Register the native operator schemas.

project = torch.ops._rocm_C.qwen4_exp_qsa_project
normalize = torch.ops._rocm_C.qwen4_exp_qsa_normalize_key
assert torch.cuda.get_device_properties(0).gcnArchName.startswith("gfx90a")

torch.manual_seed(20261020)
device = "cuda"
weight = torch.randn((640, 2560), device=device, dtype=torch.bfloat16)
activation = torch.randn((1, 2560), device=device, dtype=torch.bfloat16)
gamma = torch.randn((128,), device=device, dtype=torch.float32)
position = torch.tensor([17], device=device, dtype=torch.int64)
cache = torch.randn((262144, 64), device=device, dtype=torch.bfloat16)

key_input = torch.randn((1, 128), device=device, dtype=torch.bfloat16)
project_a = project(weight, activation, gamma, position, cache)
project_b = project(weight, activation, gamma, position, cache)
normalize_a = normalize(key_input, gamma, position, cache)
normalize_b = normalize(key_input, gamma, position, cache)
torch.cuda.synchronize()

assert project_a.shape == (640,)
assert normalize_a.shape == (128,)
assert torch.equal(project_a.view(torch.int16), project_b.view(torch.int16))
assert torch.equal(normalize_a.view(torch.int16), normalize_b.view(torch.int16))
assert torch.isfinite(project_a).all()
assert torch.isfinite(normalize_a).all()
print("QSA wheel deterministic smoke test passed")
print("project_bit_sum", int(project_a.view(torch.int16).to(torch.int64).sum()))
print("normalize_bit_sum", int(normalize_a.view(torch.int16).to(torch.int64).sum()))
PY
