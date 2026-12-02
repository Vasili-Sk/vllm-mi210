#!/usr/bin/env bash
# One-command setup for the CDNA2 (MI210 / gfx90a) engine on a fresh machine.
# NO wheel build: the plugin native extension is compiled in place by pip
# (editable install), the core is installed with pip -e like any vLLM install.
#
# Steps:
#   1. preflight   ROCm 7.2.x, MI200 GPU visible, python 3.12, disk space
#   2. venv        fresh python 3.12 venv (or --base-venv to reuse one)
#   3. deps        pip install the ROCm dependency stack (torch first, see note)
#   4. core        pip install -e .            (vLLM core, editable)
#   5. plugin      pip install -e ./gguf-plugin --no-build-isolation
#                  then FORCE the bundled gguf reader over any PyPI gguf:
#                  pip install --no-deps --force-reinstall ./gguf-plugin/gguf-py
#   6. aiter       copy AITER gfx942 attention configs to gfx90a (MI210 needs it)
#   7. verify      import + assert everything, each failure names its step
#
# Not in the repo (script prints how to get them at the end):
#   model GGUF shards + the small config folder from
#   ukisai/Swift1.5-Qwen3.8-Flash-Next (config.json etc, no safetensors).
#
# Author-machine helpers (~/scratch/env.sh, ~/mi210_lock) are NOT required.
#
# Usage: scripts/setup-cdna2.sh [--venv PATH] [--base-venv PATH] [--rocm PATH]
#                               [--skip-deps] [--jobs N] [--fake-deps] [--dev]
#   --fake-deps  TEST MODE: no dependency downloads. Copies the reference venv
#                at REF_VENV (default ~/venvs/vllm-cdna2-base) as the deps.
#   --dev        also build the static development environment (calls
#                scripts/update-cdna2-dev-env.sh --recreate --native-all).
# Proxy note: pip here UNSETS *_proxy. Override with KEEP_PROXY=1.
set -euo pipefail

REF_VENV=${REF_VENV:-$HOME/venvs/vllm-cdna2-base}
FAKE_DEPS=0
MAKE_DEV=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --venv)      VENV=$2; shift 2 ;;
    --base-venv) VENV=$2; SKIP_DEPS=1; shift 2 ;;
    --fake-deps) FAKE_DEPS=1; shift ;;
    --dev)       MAKE_DEV=1; shift ;;
    --rocm)      ROCM=$2; shift 2 ;;
    --jobs)      JOBS=$2; shift 2 ;;
    --skip-deps) SKIP_DEPS=1; shift ;;
    -h|--help)   sed -n '2,28p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1 (see --help)" >&2; exit 2 ;;
  esac
done

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VENV=${VENV:-$HOME/venvs/vllm-cdna2}
ROCM=${ROCM:-/opt/rocm-7.2.1}
JOBS=${MAX_JOBS:-$(nproc 2>/dev/null || echo 8)}
SKIP_DEPS=0
[[ -n "${PIP_INDEX_URL:-}" ]] || PIP_INDEX_URL=https://pypi.org/simple

while [[ $# -gt 0 ]]; do
  case "$1" in
    --venv)      VENV=$2; shift 2 ;;
    --base-venv) VENV=$2; SKIP_DEPS=1; shift 2 ;;
    --rocm)      ROCM=$2; shift 2 ;;
    --jobs)      JOBS=$2; shift 2 ;;
    --skip-deps) SKIP_DEPS=1; shift ;;
    -h|--help)   sed -n '2,26p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1 (see --help)" >&2; exit 2 ;;
  esac
done

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mWARNING: %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[1;31mSTOP: %s\033[0m\n' "$*" >&2; exit 1; }

# hipcc (via its clang++ wrapper) does NOT honour TMPDIR for its own scratch
# files: point TMP too. A TMPDIR-only setting fails with "unable to make
# temporary file" (caught in the end-to-end test).
export TMP="${TMP:-${TMPDIR:-/tmp}}"

cleanup_pip_env() {
  # remove stale copies that shadow an editable install of this tree
  local site site2
  site=$("$VENV/bin/python" -c "import sysconfig; print(sysconfig.get_paths()['purelib'])" 2>/dev/null) || return 0
  if [[ -n "$site" && -e "$site/vllm_gguf_plugin" && -e "$site/__editable__.vllm_gguf_plugin-0.0.5.pth" ]]; then
    rm -rf "$site/vllm_gguf_plugin"
  fi
}

pip_run() {
  if [[ "${KEEP_PROXY:-0}" == 1 ]]; then "$@"
  else env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
           -u all_proxy -u ALL_PROXY "$@"
  fi
}

# repo.amd.com can be slow from some networks; default pip timeout of 15 s
# makes whole-index resolution fail on secondary packages.
PIP=""
pip() { pip_run $PIP --timeout 120 --retries 5 "$@"; }

# ------------------------------------------------------------- 1 preflight
log "step 1/7 preflight"
command -v python3.12 >/dev/null || die "python3.12 not found (this engine is built on 3.12)"
# python3-venv may be missing (no ensurepip). venv --without-pip + get-pip works
# without root, so this is a warning, not a stop.
python3.12 -c "import ensurepip" 2>/dev/null || warn "python3.12-venv not installed; venv is created without pip and bootstrapped via get-pip.py (sudo apt install python3.12-venv avoids this)"
[[ -d "$ROCM" ]] || die "ROCm not found at $ROCM; pass --rocm /opt/rocm-<ver>"
grep -q "7\.2" "$ROCM/.info/version" 2>/dev/null || warn "ROCm at $ROCM is not 7.2.x (verified stack: 7.2.1)"
gpu=0
for pci in /sys/bus/pci/devices/*; do
  [[ -r "$pci/device" ]] || continue
  case "$(<"$pci/device")" in 0x740*|0x744*|0x67*) gpu=1 ;; esac
done
(( gpu )) || warn "no MI-series GPU (PCI 0x740x/0x744x/0x67xx) visible; build works, serving will not"
free_gb=$(df -BG --output=avail "$HOME" | tail -1 | tr -dc '0-9')
(( free_gb >= 25 )) || die "only ${free_gb} GB free in \$HOME; need ~25 GB"
printf 'repo %s (%s)\nvenv %s\nrocm %s\n' "$ROOT" "$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo no-git)" "$VENV" "$ROCM"

# ------------------------------------------------------------------ 2 venv
log "step 2/7 venv"
if [[ -x "$VENV/bin/python" ]]; then
  printf 'reusing existing venv\n'
elif (( FAKE_DEPS )); then
  [[ -x "$REF_VENV/bin/python" ]] || die "--fake-deps needs a reference venv at $REF_VENV (or set REF_VENV)"
  if [[ "$REF_VENV" != "$VENV" ]]; then
    printf 'TEST MODE: copying reference venv %s -> %s (no downloads)\n' "$REF_VENV" "$VENV"
    mkdir -p "$(dirname "$VENV")"
    cp -a --reflink=auto "$REF_VENV" "$VENV" || die "venv copy failed"
  else
    printf 'TEST MODE in place: VENV == REF_VENV, nothing copied\n'
  fi
else
  if python3.12 -c "import ensurepip" 2>/dev/null; then
    python3.12 -m venv "$VENV" || die "venv creation failed"
  else
    python3.12 -m venv --without-pip "$VENV" || die "venv creation failed"
    printf 'bootstrapping pip (python3-venv not installed) ...\n'
    pip_run curl -fsSL https://bootstrap.pypa.io/get-pip.py -o "$VENV/get-pip.py" \
      || die "could not download get-pip.py (needed because python3-venv is absent). Install python3.12-venv or provide a proxy for bootstrap.pypa.io."
    "$VENV/bin/python" "$VENV/get-pip.py" -q || die "get-pip.py failed"
    rm -f "$VENV/get-pip.py"
  fi
fi
PIP="$VENV/bin/python -m pip"
pip install -q -U pip >/dev/null

# ------------------------------------------------------------------ 3 deps
log "step 3/7 dependencies"
if (( FAKE_DEPS )); then
  printf 'TEST MODE: dependency download skipped (deps came from the copied venv)\n'
elif (( SKIP_DEPS )); then
  printf 'skipped (--base-venv)\n'
else
  printf 'Installing the repo-pinned build dependencies (requirements/build/rocm.txt:\n'
  printf 'torch/torchvision/torchaudio/triton from the AMD wheel index, cmake, setuptools).\n'
  printf 'If your network needs a mirror, export PIP_INDEX_URL before running.\n'
  pip install -r "$ROOT/requirements/build/rocm.txt" \
    || die "build-dependency install failed. Common causes: no network to repo.amd.com (the file's --extra-index-url), or a CUDA torch won resolution. Fallback: install a ROCm torch by hand and rerun with --base-venv."
  printf 'Installing the runtime dependency set (requirements/rocm.txt; the same file\n'
  printf 'pip install -e . reads at install time - installed now for clear errors).\n'
  pip install -r "$ROOT/requirements/rocm.txt" \
    || die "runtime dependency install failed; the message above names the package"
  printf 'NOTE aiter: not on PyPI. The verified stack uses the aiter gfx90a wheel\n'
  printf '(v0.1.21 line, built with PYTORCH_ROCM_ARCH=gfx90a). Without it vLLM still\n'
  printf 'serves (step 6 skips), attention uses non-AITER paths.\n'
fi
"$VENV/bin/python" -c 'import torch,sys; assert getattr(torch.version,"hip",None), "torch is not a ROCm build"; print("torch", torch.__version__, "hip", torch.version.hip)' \
  || die "torch in venv has no ROCm; fix step 3 or use --base-venv"

# ------------------------------------------------------------------ 4 core
log "step 4/7 vLLM core (editable install, compiles _rocm_C)"
export ROCM_PATH="$ROCM" ROCM_HOME="$ROCM" CMAKE_PREFIX_PATH="$ROCM"
export PYTORCH_ROCM_ARCH=gfx90a VLLM_TARGET_DEVICE=rocm MAX_JOBS=$JOBS
export PIP_INDEX_URL
# This fork has non-semantic tags (e.g. flashnext_v1); pin the version for
# setuptools-scm so an editable install never parses them.
export SETUPTOOLS_SCM_PRETEND_VERSION=${SETUPTOOLS_SCM_PRETEND_VERSION:-0.28.1rc0+cdna2}
# cmake must configure OUTSIDE the source tree: with an in-tree build_temp,
# editable installs leave build.ninja at the repo root and "cmake --build"
# then fails with "could not load cache".
BUILD_TMP=${CDNA2_BUILD_TMP:-/tmp/cdna2-build-$(id -u)}
mkdir -p "$BUILD_TMP"
( cd "$BUILD_TMP" && pip install -e "$ROOT" --no-build-isolation ) \
  || die "core install failed. Scroll up: cmake/hipcc errors name the cause. Common: ROCm cmake files missing (need $ROCM/lib/cmake), or ninja absent."

# ------------------------------------------------------------------ 5 plugin
log "step 5/7 GGUF plugin + bundled reader (order matters)"
( cd "$ROOT/gguf-plugin" && pip install -e . --no-build-isolation ) \
  || die "plugin failed to build. It compiles csrc/gguf/iq4_nl_m1_ed2sw.cu with hipcc (-O3 -ffp-contract=off --offload-arch=gfx90a). The error above names the tool or header."
cleanup_pip_env
# The bundled gguf-py is the ONLY reader that knows Swift Q2_0 = type 42.
# Install it AFTER the plugin so it wins over any PyPI gguf the plugin pulled.
pip install --no-deps --force-reinstall "$ROOT/gguf-plugin/gguf-py" \
  || die "bundled gguf reader install failed"

# ------------------------------------------------------------------ 6 aiter
log "step 6/7 AITER gfx90a attention configs"
site=$("$VENV/bin/python" -c "import sysconfig; print(sysconfig.get_paths()['purelib'])")
src="$site/aiter/ops/triton/configs/gfx942/triton/attention"
dst="$site/aiter/ops/triton/configs/gfx90a/triton/attention"
if [[ -f "$src/mha/DEFAULT.json" ]]; then
  rm -rf "$dst"; mkdir -p "$(dirname "$dst")"; cp -a "$src" "$dst"
  printf 'gfx942 -> gfx90a attention configs copied\n'
elif [[ -d "$site/aiter" ]]; then
  warn "aiter present but no gfx942 attention configs; attention may be slow or fall back"
else
  warn "aiter not installed; skipping (attention runs without its tuned configs)"
fi

# ------------------------------------------------------------------ 7 verify
log "step 7/7 verify"
"$VENV/bin/python" - <<'PY' || die "verification failed; the assertion names the broken step"
import gguf, torch, vllm
import vllm_gguf_plugin.ops, vllm_gguf_plugin._C_gguf, vllm_gguf_plugin._C_iq4nl
from vllm_gguf_plugin.plugin import register; register()
from vllm_gguf_plugin import iq4nl
from vllm_gguf_plugin.settings import iq4_nl_w2_prefill_f1
assert int(gguf.GGMLQuantizationType.Q2_0) == 42, "step 5 order wrong: PyPI gguf shadows the bundled reader"
import vllm.platforms.rocm  # registers the _rocm_C custom-op schemas
assert hasattr(torch.ops._rocm_C, "qwen4_exp_qsa_project"), "step 4: core built without Qwen4Exp kernels"
# NOTE: vllm.platforms.rocm must be imported first: it force-loads vllm._rocm_C,
# which populates the torch.ops._rocm_C namespace. A bare 'import vllm._rocm_C'
# gives a namespace object with no attributes (schemas register on load).
assert vllm_gguf_plugin.ops._CUDA_ENABLED, "_C_gguf missing or VLLM_GGUF_USE_CUDA=0"
assert iq4nl._AVAILABLE is True, "_C_iq4nl not built: IQ4_NL would run reference dispatch (slow)"
assert iq4_nl_w2_prefill_f1() is True and iq4nl.planes_enabled() is True, "star flags not default-on: branch too old?"
print("ALL OK — gguf Q2_0=42, Qwen4Exp kernels, _C_gguf + _C_iq4nl natives live (no reference dispatch), IQ4_NL stars ON; vllm", vllm.__version__)
PY

if (( MAKE_DEV )); then
  log "extra: static development environment (scripts/update-cdna2-dev-env.sh)"
  BASE_VENV="$VENV" TARGET="${DEV_VENV:-$HOME/venvs/vllm-cdna2-dev}" \
    "$ROOT/scripts/update-cdna2-dev-env.sh" --recreate --native-all \
    || die "update-cdna2-dev-env.sh failed"
fi

cat <<EOF

$(printf '\033[1;32mSETUP COMPLETE\033[0m') — engine venv: $VENV

Still needed (not in the repo):
  1. Model: Swift-1.5-Qwen3.8-Flash-Next-GSQ-RCO IQ3_S GGUF (2 shards).
  2. Config folder (small text files only):
       huggingface-cli download ukisai/Swift1.5-Qwen3.8-Flash-Next \\
         --include config.json generation_config.json tokenizer.json \\
           tokenizer_config.json vocab.json merges.txt chat_template.jinja \\
           preprocessor_config.json video_preprocessor_config.json \\
         --local-dir ~/llm/Swift-1.5-Qwen3.8-Flash-Next-GGUF/tokenizer
  3. Serve:
       $VENV/bin/python -m vllm.entrypoints.openai.api_server \\
         --model  ~/llm/.../Swift-...-IQ3_S-00001-of-00002.gguf \\
         --served-model-name qwen38-gsq-rco-iq3s \\
         --tokenizer <config folder> --hf-config-path <config folder> \\
         --trust-remote-code --reasoning-parser qwen3 --no-enable-prefix-caching \\
         --max-model-len 4096 --max-num-seqs 16 --gpu-memory-utilization 0.90 \\
         --num-gpu-blocks-override 16 \\
         --compilation-config '{"cudagraph_mode":"FULL_DECODE_ONLY","cudagraph_capture_sizes":[1]}' \\
         --port 1234
     Full runtime flag set: see scripts/bench-iq3s-2k-512.sh.
     IQ4_NL star kernels are ON by default (rollback: VLLM_GGUF_IQ4NL_W2_X16=0).
EOF
