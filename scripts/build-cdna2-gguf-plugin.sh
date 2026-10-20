#!/usr/bin/env bash
# Build the bundled GGUF reader and gfx90a GGUF plugin wheels.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
PLUGIN="$ROOT/gguf-plugin"
SCRATCH_ID=${1:-vllm-cdna2-gguf-wheel}
BASE_VENV=${BASE_VENV:-$HOME/llama_build/davetha-vllm-venv-gguf}
ROCM_PATH=${ROCM_PATH:-/opt/rocm-7.2.1}

source "$HOME/scratch/env.sh" "$SCRATCH_ID" >/dev/null
OUT="$HOME/scratch/$SCRATCH_ID/dist"

for generated in "$PLUGIN/build" "$PLUGIN/vllm_gguf_plugin.egg-info"; do
  if [[ -e "$generated" ]]; then
    echo "Refuse to overwrite existing generated path: $generated" >&2
    exit 2
  fi
done
cleanup() {
  rm -rf -- "$PLUGIN/build" "$PLUGIN/vllm_gguf_plugin.egg-info"
}
trap cleanup EXIT

rm -rf -- "$OUT"
mkdir -p "$OUT"
export ROCM_PATH
export PYTHONPYCACHEPREFIX="$HOME/scratch/$SCRATCH_ID/pycache"
export PYTORCH_ROCM_ARCH=gfx90a
export MAX_JOBS=${MAX_JOBS:-32}
export PIP_INDEX_URL=${PIP_INDEX_URL:-https://pypi.tuna.tsinghua.edu.cn/simple}

"$BASE_VENV/bin/python" -m pip wheel \
  --no-deps --wheel-dir "$OUT" "$PLUGIN/gguf-py"
cd "$PLUGIN"
"$BASE_VENV/bin/python" -m pip wheel \
  --no-build-isolation --no-deps --wheel-dir "$OUT" .

sha256sum "$OUT"/*.whl
printf 'Wheels: %s\n' "$OUT"
