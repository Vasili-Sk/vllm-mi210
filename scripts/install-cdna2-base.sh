#!/usr/bin/env bash
# Install one matched vLLM, GGUF reader, and GGUF plugin base environment.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TARGET=${TARGET:-$HOME/venvs/vllm-cdna2-base}
BASE_VENV=${BASE_VENV:-$HOME/llama_build/davetha-vllm-venv-gguf}
CORE_DIST=${CORE_DIST:-$HOME/scratch/vllm-cdna2-wheel/dist}
PLUGIN_DIST=${PLUGIN_DIST:-$HOME/scratch/vllm-cdna2-gguf-wheel/dist}

[[ ! -e "$TARGET" ]] || {
  echo "Refuse to replace existing environment: $TARGET" >&2
  exit 2
}
core=$(find "$CORE_DIST" -maxdepth 1 -type f -name 'vllm-*.whl' -print -quit)
gguf=$(find "$PLUGIN_DIST" -maxdepth 1 -type f -name 'gguf-*.whl' -print -quit)
plugin=$(find "$PLUGIN_DIST" -maxdepth 1 -type f \
  -name 'vllm_gguf_plugin-*.whl' -print -quit)
for wheel in "$core" "$gguf" "$plugin"; do
  [[ -f "$wheel" ]] || { echo "Wheel not found: $wheel" >&2; exit 2; }
done

mkdir -p "$(dirname -- "$TARGET")"
tmp="${TARGET}.new.$$"
trap 'rm -rf -- "$tmp"' EXIT
cp -a --reflink=auto "$BASE_VENV" "$tmp"
"$tmp/bin/python" -m pip install --no-deps --force-reinstall \
  "$core" "$gguf" "$plugin"
site=$(find "$tmp/lib" -maxdepth 2 -type d -name site-packages -print -quit)
aiter_source="$site/aiter/ops/triton/configs/gfx942/triton/attention"
aiter_target="$site/aiter/ops/triton/configs/gfx90a/triton/attention"
[[ -f "$aiter_source/mha/DEFAULT.json" ]] || {
  echo "Missing source AITER attention configuration: $aiter_source" >&2
  exit 3
}
rm -rf -- "$aiter_target"
mkdir -p "$(dirname -- "$aiter_target")"
cp -a --reflink=auto "$aiter_source" "$aiter_target"
diff -qr "$aiter_source" "$aiter_target" >/dev/null
"$tmp/bin/python" - <<'PY'
import gguf
import torch
import vllm
import vllm._rocm_C
import vllm_gguf_plugin._C_gguf
from vllm_gguf_plugin.plugin import register

register()
assert int(gguf.GGMLQuantizationType.Q2_0) == 42
assert hasattr(torch.ops._rocm_C, "qwen4_exp_qsa_project")
assert hasattr(torch.ops._rocm_C, "qwen4_exp_qsa_normalize_key")
print(vllm.__version__)
PY
{
  printf 'source_commit %s\n' "$(git -C "$ROOT" rev-parse HEAD)"
  sha256sum "$core" "$gguf" "$plugin"
} >"$tmp/CDNA2-MANIFEST.txt"
mv -- "$tmp" "$TARGET"
trap - EXIT
printf 'Installed: %s\n' "$TARGET"
