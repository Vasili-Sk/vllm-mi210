#!/usr/bin/env bash
# One-command setup for the CDNA2 (MI210 / gfx90a) engine on a fresh machine.
#
# What this does, in order:
#   1. preflight    checks ROCm 7.2.x, an MI200-family GPU, python, disk
#   2. base venv    creates a python 3.12 venv and installs the pinned
#                   torch / triton / aiter stack (see BASE_DEPS below)
#   3. build        builds the vllm core wheel and the gguf wheels from THIS
#                   tree (same env as scripts/build-cdna2-wheel.sh)
#   4. install      installs the three wheels into the venv
#   5. aiter cfg    copies the gfx942 AITER attention configs to gfx90a
#                   (same step as scripts/install-cdna2-base.sh)
#   6. verify       imports everything and asserts: bundled gguf reader
#                   (Q2_0 == 42), core Qwen4Exp kernels, plugin native
#                   extensions, AITER gfx90a configs
#   7. optional     --with-dev also fills ~/venvs/vllm-cdna2-dev via
#                   scripts/update-cdna2-dev-env.sh --native-all
#
# What it does NOT do (you must provide these, they are not in the repo):
#   - the model:  Swift-1.5-Qwen3.8-Flash-Next-GSQ-RCO IQ3_S GGUF shards
#   - the config folder: small files from ukisai/Swift1.5-Qwen3.8-Flash-Next
#       config.json generation_config.json tokenizer.json tokenizer_config.json
#       vocab.json merges.txt chat_template.jinja preprocessor_config.json
#       video_preprocessor_config.json
#     The script prints the exact download command at the end.
#
# Machine-local helpers (~/scratch/env.sh, ~/mi210_lock) are NOT required.
# This script makes its own scratch directory.
#
# Usage:
#   scripts/setup-cdna2.sh [--venv PATH] [--scratch PATH] [--rocm PATH]
#                          [--with-dev] [--jobs N] [--skip-base-deps]
#          [--base-venv PATH]  reuse an existing venv that already has the
#                              base deps (torch/triton/aiter) installed
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VENV=${VENV:-$HOME/venvs/vllm-cdna2-setup}
SCRATCH=${SCRATCH:-$HOME/scratch/cdna2-setup}
ROCM=${ROCM:-/opt/rocm-7.2.1}
WITH_DEV=0
JOBS=${MAX_JOBS:-$(nproc 2>/dev/null || echo 8)}
SKIP_BASE_DEPS=0
BASE_DEPS_VENV=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --venv)        VENV=$2; shift 2 ;;
    --base-venv)   BASE_DEPS_VENV=$2; VENV=$2; SKIP_BASE_DEPS=1; shift 2 ;;
    --scratch)     SCRATCH=$2; shift 2 ;;
    --rocm)        ROCM=$2; shift 2 ;;
    --with-dev)    WITH_DEV=1; shift ;;
    --jobs)        JOBS=$2; shift 2 ;;
    --skip-base-deps) SKIP_BASE_DEPS=1; shift ;;
    -h|--help)     sed -n '2,40p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1 (see --help)" >&2; exit 2 ;;
  esac
done

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mWARNING: %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[1;31mSTOP: %s\033[0m\n' "$*" >&2; exit 1; }

# The base dependency pins this engine is built and served with on the author
# machine (torch ROCm 2.12 line, triton 3.7.x, aiter). Adjust for your network
# mirror with PIP_INDEX_URL. If you already have a working ROCm torch venv,
# pass --base-venv to skip this step entirely.
BASE_DEPS=(
  "torch>=2.9,<2.13"
  "triton-rocm>=3.7,<3.9"
  "aiter"
  "pyyaml" "ninja" "packaging" "setuptools>=77" "setuptools-scm>=8" "wheel"
  "regex" "safetensors>=0.4.3" "numpy" "requests" "tqdm" "pillow"
  "lm-format-enforcer" "partial-json-parser" "protobuf"
  "cloudpickle" "msgspec" "filelock" "einops"
)
# NOTE: the PyPI 'gguf' package is deliberately NOT in this list. The bundled
# reader gguf-plugin/gguf-py (installed in step 4) is the only gguf reader
# that knows the Swift Q2_0 type 42; a PyPI gguf in the venv shadows it.

# ---------------------------------------------------------------- 1 preflight
log "step 1/7 preflight"
command -v python3.12 >/dev/null || die "python3.12 not found. Install it (this engine is built on python 3.12)."
[[ -d "$ROCM" ]] || die "ROCm not found at $ROCM. Pass --rocm /opt/rocm-<ver>. The plugin and core build need it."
grep -q "7\.2" "$ROCM/.info/version" 2>/dev/null || warn "ROCm at $ROCM does not report 7.2.x. The verified stack is ROCm 7.2.1; other 7.x may work, untested."
gpu_found=0
for pci in /sys/bus/pci/devices/*; do
  [[ -r "$pci/device" ]] || continue
  case "$(<"$pci/device")" in
    0x740*|0x744*|0x67*) gpu_found=1 ;;  # MI200/MI100 family
  esac
done
(( gpu_found )) || warn "no AMD MI-series GPU (PCI device 0x740x/0x744x/0x67xx) found. This engine targets gfx90a (MI210); the build will still work, serving will not."
free_gb=$(df -BG --output=avail "$HOME" | tail -1 | tr -dc '0-9')
(( free_gb >= 40 )) || die "less than 40 GB free in \$HOME (have ${free_gb} GB). Need room for venv + build."
export CMAKE_PREFIX_PATH="$ROCM${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"
export ROCM_PATH="$ROCM" ROCM_HOME="$ROCM"
export PYTORCH_ROCM_ARCH=gfx90a VLLM_TARGET_DEVICE=rocm
printf 'repo:     %s (%s)\n' "$ROOT" "$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo not-a-git-checkout)"
printf 'venv:     %s\nscratch: %s\nrocm:     %s\njobs:     %s\n' "$VENV" "$SCRATCH" "$ROCM" "$JOBS"

# scratch: isolate every cache, same idea as the author's ~/scratch/env.sh
mkdir -p "$SCRATCH"/{tmp,triton,inductor,torch_ext,vllm_cache,cargo,fetchcontent,pycache,dist}
export TMPDIR="$SCRATCH/tmp"
export TRITON_CACHE_DIR="$SCRATCH/triton"
export TORCHINDUCTOR_CACHE_DIR="$SCRATCH/inductor"
export TORCH_EXTENSIONS_DIR="$SCRATCH/torch_ext"
export VLLM_CACHE_ROOT="$SCRATCH/vllm_cache"
export XDG_CACHE_HOME="$SCRATCH/pycache"
export CARGO_TARGET_DIR="$SCRATCH/cargo"
export FETCHCONTENT_BASE_DIR="$SCRATCH/fetchcontent"
export PYTHONPYCACHEPREFIX="$SCRATCH/pycache/py"

# ------------------------------------------------------------------ 2 venv
log "step 2/7 base venv"
if [[ -x "$VENV/bin/python" ]]; then
  printf 'venv exists, reusing: %s\n' "$VENV"
else
  python3.12 -m venv "$VENV" || die "could not create venv at $VENV"
fi
PIP="$VENV/bin/python -m pip"
$PIP install -q -U pip setuptools "wheel" >/dev/null
if (( SKIP_BASE_DEPS )); then
  printf 'base deps skipped (--skip-base-deps / --base-venv)\n'
else
  printf 'installing base deps (this is the big download; PIP_INDEX_URL=%s):\n  ' "${PIP_INDEX_URL:-pypi.org}"
  printf '%s ' "${BASE_DEPS[@]}"; printf '\n'
  $PIP install "${BASE_DEPS[@]}" || die "base dependency install failed. Common causes: no network to the index (set PIP_INDEX_URL to a mirror), or pip resolved a CUDA torch. On this engine the torch must be the ROCm build."
fi
"$VENV/bin/python" - <<'PY' || die "torch in the venv is not a ROCm build (hip version missing). Install the ROCm torch wheel for your ROCm, or pass --base-venv with a venv that has it."
import torch, sys
assert getattr(torch.version, "hip", None), f"torch {torch.__version__} has no ROCm (hip) support"
print(f"torch {torch.__version__} hip {torch.version.hip} ok")
PY

# ------------------------------------------------------------------ 3 build
log "step 3/7 build wheels from source (this compiles gfx90a code; long)"
OUT="$SCRATCH/dist"; rm -rf "$OUT"; mkdir -p "$OUT"
export MAX_JOBS=$JOBS CMAKE_BUILD_PARALLEL_LEVEL=$JOBS
export SETUPTOOLS_SCM_PRETEND_VERSION=${SETUPTOOLS_SCM_PRETEND_VERSION:-0.28.1rc0+cdna2}
printf '  [3a] vllm core wheel ...\n'
( cd "$ROOT" && $PIP wheel --no-build-isolation --no-deps --wheel-dir "$OUT" . >/dev/null ) \
  || die "core wheel build failed. Read the lines above; the usual cause is a missing ROCm cmake config (CMAKE_PREFIX_PATH=$CMAKE_PREFIX_PATH)."
printf '  [3b] bundled gguf reader wheel ...\n'
$PIP wheel --no-deps --wheel-dir "$OUT" "$ROOT/gguf-plugin/gguf-py" >/dev/null || die "gguf-py wheel build failed"
printf '  [3c] gguf plugin wheel (compiles ED2sw + host glue) ...\n'
( cd "$ROOT/gguf-plugin" && $PIP wheel --no-build-isolation --no-deps --wheel-dir "$OUT" . >/dev/null ) \
  || die "plugin wheel build failed. The plugin compiles csrc/gguf/iq4_nl_m1_ed2sw.cu with hipcc -O3 -ffp-contract=off --offload-arch=gfx90a; the error above usually names the missing tool."

# ------------------------------------------------------------------ 4 install
log "step 4/7 install wheels (order matters: bundled gguf AFTER plugin)"
core=$(find "$OUT" -maxdepth 1 -name 'vllm-*.whl' | head -1)
ggufwhl=$(find "$OUT" -maxdepth 1 -name 'gguf-*.whl' | head -1)
pluginwhl=$(find "$OUT" -maxdepth 1 -name 'vllm_gguf_plugin-*.whl' | head -1)
[[ -n "$core" && -n "$ggufwhl" && -n "$pluginwhl" ]] || die "wheel missing: core=$core gguf=$ggufwhl plugin=$pluginwhl"
$PIP install --no-deps --force-reinstall "$core" "$pluginwhl" "$ggufwhl" >/dev/null || die "wheel install failed"
printf 'installed:\n  %s\n  %s\n  %s\n' "$core" "$pluginwhl" "$ggufwhl"

# ------------------------------------------------------------------ 5 aiter cfg
log "step 5/7 AITER gfx90a attention configs"
site=$("$VENV/bin/python" -c "import sysconfig; print(sysconfig.get_paths()['purelib'])")
src="$site/aiter/ops/triton/configs/gfx942/triton/attention"
dst="$site/aiter/ops/triton/configs/gfx90a/triton/attention"
if [[ -f "$src/mha/DEFAULT.json" ]]; then
  rm -rf "$dst"; mkdir -p "$(dirname "$dst")"; cp -a "$src" "$dst"
  printf 'copied gfx942 -> gfx90a attention configs\n'
elif [[ -d "$site/aiter" ]]; then
  warn "aiter installed but no gfx942 attention configs at $src; AITER may fall back. Not fatal for serving, may cost attention speed."
else
  warn "aiter not installed; skipping its gfx90a configs."
fi

# ------------------------------------------------------------------ 6 verify
log "step 6/7 verify (this is the same block the author scripts run, plus plugin natives)"
"$VENV/bin/python" - <<'PY' || die "verification failed; the assertion names the missing step"
import gguf, torch, vllm, vllm._rocm_C, vllm_gguf_plugin, vllm_gguf_plugin.ops
import vllm_gguf_plugin._C_gguf, vllm_gguf_plugin._C_iq4nl
from vllm_gguf_plugin.plugin import register
register()
assert int(gguf.GGMLQuantizationType.Q2_0) == 42, "bundled gguf reader missing: PyPI gguf was installed over gguf-plugin/gguf-py (step 4 order)"
assert hasattr(torch.ops._rocm_C, "qwen4_exp_qsa_project"), "core built without Qwen4Exp kernels (step 3a env)"
from vllm_gguf_plugin import iq4nl
from vllm_gguf_plugin.settings import iq4_nl_w2_prefill_f1
assert iq4_nl_w2_prefill_f1() is True and iq4nl.planes_enabled() is True, "IQ4_NL star flags not default-on (branch too old?)"
print("ok: gguf Q2_0=42, _rocm_C Qwen4Exp, plugin natives, star flags default ON;",
      "vllm", vllm.__version__)
PY

# --------------------------------------------------------------- 7 optional dev
if (( WITH_DEV )); then
  log "step 7/7 dev environment (venvs/vllm-cdna2-dev, static copy + natives)"
  BASE_VENV="$VENV" TARGET="$HOME/venvs/vllm-cdna2-dev" \
    "$ROOT/scripts/update-cdna2-dev-env.sh" --recreate --native-all \
    || die "update-cdna2-dev-env.sh failed"
else
  log "step 7/7 dev environment skipped (pass --with-dev to create it)"
fi

log "done"
cat <<EOF
Next steps (not in the repo, you must provide):

1. Model:  Swift-1.5-Qwen3.8-Flash-Next-GSQ-RCO IQ3_S GGUF shards (2 files).

2. Config folder (small text files, from the model author's HF repo):
     huggingface-cli download ukisai/Swift1.5-Qwen3.8-Flash-Next \\
       --include config.json generation_config.json tokenizer.json \\
         tokenizer_config.json vocab.json merges.txt chat_template.jinja \\
         preprocessor_config.json video_preprocessor_config.json \\
       --local-dir ~/llm/Swift-1.5-Qwen3.8-Flash-Next-GGUF/tokenizer
   (behind a block: export HF_ENDPOINT=https://hf-mirror.com first)

3. Serve:
     ~/venvs/.../bin/python -m vllm.entrypoints.openai.api_server \\
       --model  ~/llm/.../Swift-...-IQ3_S-00001-of-00002.gguf \\
       --served-model-name qwen38-gsq-rco-iq3s \\
       --tokenizer     <config folder> --hf-config-path <config folder> \\
       --trust-remote-code --reasoning-parser qwen3 --no-enable-prefix-caching \\
       --max-model-len 4096 --max-num-seqs 16 --gpu-memory-utilization 0.90 \\
       --num-gpu-blocks-override 16 \\
       --compilation-config '{"cudagraph_mode":"FULL_DECODE_ONLY","cudagraph_capture_sizes":[1]}' \\
       --port 1234
   Runtime flags for the full served profile (from scripts/bench-iq3s-2k-512.sh):
     export VLLM_PLUGINS=gguf VLLM_ROCM_QSA_FUSED=1 VLLM_GGUF_QWEN4EXP_ALLOW_GRAPH=1
     export VLLM_GGUF_MOE_CLAMP_IDS=1 VLLM_GGUF_PREFILL_W2_BLOCK_M=16 VLLM_GGUF_NO_REDUNDANT_ZEROS=1
     export VLLM_GGUF_PLE_MAX_ROWS=524288 VLLM_GGUF_PLE_DECODE_CHUNK_ROWS=4096
     export VLLM_GGUF_PLE_PAGE_CACHE_BYTES=268435456 VLLM_GGUF_PLE_SAMPLE_LOOKUPS=1024
   IQ4_NL star kernels (plane repack + ED2sw decode + F1 prefill) are ON by
   default on this branch; set VLLM_GGUF_IQ4NL_W2_X16=0 to roll back.
   Expect in the server log: 39 lines of IQ4_NL plane repack and ~+1.8 s load.
EOF
