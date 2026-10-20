#!/usr/bin/env bash
# Build the gfx90a release wheel without keeping build products in this tree.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
SCRATCH_ID=${1:-vllm-cdna2-wheel}
BASE_VENV=${BASE_VENV:-$HOME/llama_build/davetha-vllm-venv}
ROCM_PATH=${ROCM_PATH:-/opt/rocm-7.2.1}
VERSION=${SETUPTOOLS_SCM_PRETEND_VERSION:-0.28.1rc0+cdna2}

source "$HOME/scratch/env.sh" "$SCRATCH_ID" >/dev/null
OUT="$HOME/scratch/$SCRATCH_ID/dist"
VERIFY="$HOME/scratch/$SCRATCH_ID/verify"

for generated in "$ROOT/build" "$ROOT/vllm.egg-info"; do
  if [[ -e "$generated" ]]; then
    echo "Refuse to overwrite existing generated path: $generated" >&2
    exit 2
  fi
done
cleanup() {
  rm -rf -- "$ROOT/build" "$ROOT/vllm.egg-info"
}
trap cleanup EXIT

rm -rf -- "$OUT" "$VERIFY"
mkdir -p "$OUT" "$VERIFY"
export ROCM_PATH
export FETCHCONTENT_BASE_DIR="$HOME/scratch/$SCRATCH_ID/fetchcontent"
export CARGO_TARGET_DIR="$HOME/scratch/$SCRATCH_ID/cargo-target"
export PYTHONPYCACHEPREFIX="$HOME/scratch/$SCRATCH_ID/pycache"
export PYTORCH_ROCM_ARCH=gfx90a
export VLLM_TARGET_DEVICE=rocm
export MAX_JOBS=${MAX_JOBS:-32}
export CMAKE_BUILD_PARALLEL_LEVEL=${CMAKE_BUILD_PARALLEL_LEVEL:-$MAX_JOBS}
export CMAKE_PREFIX_PATH="$ROCM_PATH${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"
export SETUPTOOLS_SCM_PRETEND_VERSION="$VERSION"
export PIP_INDEX_URL=${PIP_INDEX_URL:-https://pypi.tuna.tsinghua.edu.cn/simple}

cd "$ROOT"
"$BASE_VENV/bin/python" -m pip wheel \
  --no-build-isolation --no-deps --wheel-dir "$OUT" .

wheel=$(find "$OUT" -maxdepth 1 -type f -name 'vllm-*.whl' -print -quit)
[[ -n "$wheel" ]]
unzip -p "$wheel" 'vllm/_rocm_C*.so' >"$VERIFY/_rocm_C.so"
grep -aFq \
  'qwen4_exp_qsa_project(Tensor weight, Tensor activation, Tensor gamma' \
  "$VERIFY/_rocm_C.so"
grep -aFq \
  'qwen4_exp_qsa_normalize_key(Tensor input, Tensor gamma' \
  "$VERIFY/_rocm_C.so"
nm -D -C "$VERIFY/_rocm_C.so" >"$VERIFY/_rocm_C.symbols.txt"
grep -Fq 'qwen4_exp_qsa_project(' "$VERIFY/_rocm_C.symbols.txt"
grep -Fq 'qwen4_exp_qsa_normalize_key(' "$VERIFY/_rocm_C.symbols.txt"
sha256sum "$wheel"
printf 'Wheel: %s\n' "$wheel"
