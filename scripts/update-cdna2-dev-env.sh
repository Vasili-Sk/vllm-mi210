#!/usr/bin/env bash
# Update a static development environment without building wheels.
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TARGET=${TARGET:-$HOME/venvs/vllm-cdna2-dev}
BASE_VENV=${BASE_VENV:-$HOME/venvs/vllm-cdna2-base}
ROCM_PATH=${ROCM_PATH:-/opt/rocm-7.2.1}
BUILD_ROOT=${BUILD_ROOT:-$HOME/scratch/vllm-cdna2-dev-build}
RECREATE=0
BUILD_CORE=0
BUILD_PLUGIN=0

for argument in "$@"; do
  case "$argument" in
    --recreate) RECREATE=1 ;;
    --native-core) BUILD_CORE=1 ;;
    --native-plugin) BUILD_PLUGIN=1 ;;
    --native-all) BUILD_CORE=1; BUILD_PLUGIN=1 ;;
    *) echo "Unknown argument: $argument" >&2; exit 2 ;;
  esac
done

if (( RECREATE )); then
  rm -rf -- "$TARGET"
fi
if [[ ! -e "$TARGET" ]]; then
  mkdir -p "$(dirname -- "$TARGET")"
  tmp="${TARGET}.new.$$"
  trap 'rm -rf -- "$tmp"' EXIT
  cp -a --reflink=auto "$BASE_VENV" "$tmp"
  mv -- "$tmp" "$TARGET"
  trap - EXIT
fi

site=$(find "$TARGET/lib" -maxdepth 2 -type d -name site-packages -print -quit)
[[ -d "$site" ]] || { echo "site-packages not found in $TARGET" >&2; exit 3; }

# Keep compiled extensions and generated version metadata from the base install.
rsync -a --delete \
  --exclude='*.so' --exclude='_version.py' --exclude='__pycache__/' \
  "$ROOT/vllm/" "$site/vllm/"
rsync -a --delete \
  --exclude='*.so' --exclude='__pycache__/' \
  "$ROOT/gguf-plugin/vllm_gguf_plugin/" "$site/vllm_gguf_plugin/"
rsync -a --delete --exclude='__pycache__/' \
  "$ROOT/gguf-plugin/gguf-py/gguf/" "$site/gguf/"
find "$site/vllm" "$site/vllm_gguf_plugin" "$site/gguf" \
  -type d -name __pycache__ -prune -exec rm -rf {} +

source "$HOME/scratch/env.sh" vllm-cdna2-dev-build >/dev/null 2>&1 || {
  # The author-machine scratch helper is optional: fall back to a local scratch
  # directory so the script also works on a fresh machine.
  BUILD_SCRATCH=${BUILD_SCRATCH:-${TMPDIR:-/tmp}/cdna2-dev-build}
  mkdir -p "$BUILD_SCRATCH"/{tmp,inductor,torch_ext,triton,xdg}
  export TMPDIR="$BUILD_SCRATCH/tmp" TORCHINDUCTOR_CACHE_DIR="$BUILD_SCRATCH/inductor"
  export TORCH_EXTENSIONS_DIR="$BUILD_SCRATCH/torch_ext" TRITON_CACHE_DIR="$BUILD_SCRATCH/triton"
  export XDG_CACHE_HOME="$BUILD_SCRATCH/xdg"
}
export ROCM_PATH
# This fork has non-semantic tags (e.g. flashnext_v1); setuptools-scm cannot parse
# them, so a native build of the core must pin the version.
export SETUPTOOLS_SCM_PRETEND_VERSION=${SETUPTOOLS_SCM_PRETEND_VERSION:-0.28.1rc0+cdna2}
export ROCM_PATH
export PYTORCH_ROCM_ARCH=gfx90a
export VLLM_TARGET_DEVICE=rocm
export MAX_JOBS=${MAX_JOBS:-32}
export CMAKE_BUILD_PARALLEL_LEVEL=${CMAKE_BUILD_PARALLEL_LEVEL:-$MAX_JOBS}
export CMAKE_PREFIX_PATH="$ROCM_PATH${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"
export FETCHCONTENT_BASE_DIR="$BUILD_ROOT/fetchcontent"
export CARGO_TARGET_DIR="$BUILD_ROOT/cargo-target"
export PYTHONPYCACHEPREFIX="$BUILD_ROOT/pycache"
mkdir -p "$BUILD_ROOT"

if (( BUILD_CORE )); then
  (
    cd "$ROOT"
    "$TARGET/bin/python" setup.py build_ext \
      --build-temp "$BUILD_ROOT/core-temp" \
      --build-lib "$site"
  )
fi
if (( BUILD_PLUGIN )); then
  (
    cd "$ROOT/gguf-plugin"
    "$TARGET/bin/python" setup.py build_ext \
      --build-temp "$BUILD_ROOT/plugin-temp" \
      --build-lib "$site"
  )
fi

(
  cd "$TARGET"
  "$TARGET/bin/python" - <<'PY'
import gguf
import torch
import vllm
import vllm._rocm_C
import vllm_gguf_plugin._C_gguf
from vllm_gguf_plugin.plugin import register

register()
assert int(gguf.GGMLQuantizationType.Q2_0) == 42
assert hasattr(torch.ops._rocm_C, "qwen4_exp_qsa_project")
print(vllm.__version__)
PY
)
{
  printf 'source_commit %s\n' "$(git -C "$ROOT" rev-parse HEAD)"
  printf 'source_status\n'
  git -C "$ROOT" status --short
  printf 'source_diff_sha256 '
  git -C "$ROOT" diff --binary HEAD | sha256sum | awk '{print $1}'
} >"$TARGET/CDNA2-DEV-MANIFEST.txt"
printf 'Updated: %s\n' "$TARGET"
