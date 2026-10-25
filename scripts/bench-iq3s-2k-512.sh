#!/usr/bin/env bash
# Run the IQ3_S 2,048-token prefill and 512-token generation benchmark.
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VENV=${VENV:-$HOME/venvs/vllm-cdna2-dev}
MODEL=${MODEL:-$HOME/llm/Swift-1.5-Qwen3.8-Flash-Next-GSQ-RCO-GGUF/IQ3_S/Swift-Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00001-of-00002.gguf}
TOKENIZER=${TOKENIZER:-$HOME/llm/Swift-1.5-Qwen3.8-Flash-Next-GGUF/tokenizer}
PORT=${PORT:-1561}
RUN_ID=${RUN_ID:-cdna2-iq3s-2k512}
RESULT=${RESULT:-$ROOT/bench/results/cdna2-iq3s-2k512.json}
SCRATCH="$HOME/scratch/$RUN_ID"
SERVER_PID=""

[[ ${MI210_LOCK_HELD:-0} == 1 ]] || {
  echo "Run this script through ~/mi210_lock" >&2
  exit 2
}
cleanup() {
  local rc=$?
  trap - EXIT INT TERM
  if [[ -n "$SERVER_PID" ]] && kill -0 "$SERVER_PID" 2>/dev/null; then
    kill -TERM -- "-$SERVER_PID" 2>/dev/null || true
    for _ in $(seq 1 35); do
      kill -0 "$SERVER_PID" 2>/dev/null || break
      sleep 1
    done
    if kill -0 "$SERVER_PID" 2>/dev/null; then
      kill -KILL -- "-$SERVER_PID" 2>/dev/null || true
    fi
    wait "$SERVER_PID" 2>/dev/null || true
  fi
  exit "$rc"
}
trap cleanup EXIT INT TERM

source "$HOME/scratch/env.sh" "$RUN_ID" >/dev/null
mkdir -p "$SCRATCH" "$(dirname -- "$RESULT")"
mem_kib=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
(( mem_kib >= 8388608 )) || {
  echo "MemAvailable is below 8 GiB: $mem_kib KiB" >&2
  exit 3
}
if ss -ltn | grep -qE ":${PORT}[[:space:]]"; then
  echo "Port is busy: $PORT" >&2
  exit 4
fi

mi210=""
for pci in /sys/bus/pci/devices/*; do
  [[ -r "$pci/vendor" && -r "$pci/device" ]] || continue
  [[ "$(<"$pci/vendor")" == 0x1002 && "$(<"$pci/device")" == 0x740f ]] || continue
  mi210="$pci"
done
[[ -n "$mi210" ]] || { echo "MI210 not found" >&2; exit 5; }
vram_total=$(<"$mi210/mem_info_vram_total")
vram_used=$(<"$mi210/mem_info_vram_used")
vram_free=$((vram_total - vram_used))
(( vram_free >= vram_total * 90 / 100 )) || {
  echo "MI210 VRAM is not at least 90 percent free" >&2
  exit 6
}

export PYTHONFAULTHANDLER=1
export SPT_NOENV=1
export VLLM_PLUGINS=gguf
export VLLM_ROCM_QSA_FUSED=1
export VLLM_GGUF_QWEN4EXP_ALLOW_GRAPH=1
export VLLM_GGUF_MOE_Q2_PACK=${VLLM_GGUF_MOE_Q2_PACK:-0}
export VLLM_GGUF_MOE_CLAMP_IDS=1
export VLLM_GGUF_PREFILL_W2_BLOCK_M=16
export VLLM_GGUF_NO_REDUNDANT_ZEROS=1
export VLLM_GGUF_PLE_MAX_ROWS=524288
export VLLM_GGUF_PLE_DECODE_CHUNK_ROWS=4096
export VLLM_GGUF_PLE_PAGE_CACHE_BYTES=${VLLM_GGUF_PLE_PAGE_CACHE_BYTES:-268435456}
export VLLM_GGUF_PLE_SAMPLE_LOOKUPS=1024
# Warm-up controls. Defaults keep the original behavior of this script.
# VLLM_SKIP_EXECUTION_WARMUP is implemented in the GSQ attack worktree only;
# this runtime ignores it. VLLM_DEEP_GEMM_WARMUP=skip is honored here.
export VLLM_SKIP_EXECUTION_WARMUP=${VLLM_SKIP_EXECUTION_WARMUP:-0}
export VLLM_DEEP_GEMM_WARMUP=${VLLM_DEEP_GEMM_WARMUP:-relax}
COMPILATION_CONFIG=${COMPILATION_CONFIG:-'{"mode":3,"cudagraph_mode":"FULL_DECODE_ONLY","cudagraph_capture_sizes":[1],"cudagraph_num_of_warmups":1}'}
export COMPILATION_CONFIG
export LD_LIBRARY_PATH="$VENV/lib/python3.12/site-packages/torch/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export PYTHONPYCACHEPREFIX="$SCRATCH/pycache"
export TRITON_CACHE_DIR="$HOME/scratch/vllm-cdna2-shared-cache/triton"
export TORCHINDUCTOR_CACHE_DIR="$HOME/scratch/vllm-cdna2-shared-cache/inductor"
export TORCH_EXTENSIONS_DIR="$HOME/scratch/vllm-cdna2-shared-cache/torch_ext"
export TILELANG_CACHE_DIR="$HOME/scratch/vllm-cdna2-shared-cache/tilelang"
export XDG_CACHE_HOME="$HOME/scratch/vllm-cdna2-shared-cache/xdg"
mkdir -p "$TRITON_CACHE_DIR" "$TORCHINDUCTOR_CACHE_DIR" \
  "$TORCH_EXTENSIONS_DIR" "$TILELANG_CACHE_DIR" "$XDG_CACHE_HOME"

# Run from scratch, never from the repo root: `python -m` puts the cwd first on
# sys.path, so an un-built repo `vllm/` package shadows the venv install and the
# compiled extensions (vllm._C) are missing.
cd "$SCRATCH"

setsid "$VENV/bin/python" -m vllm.entrypoints.openai.api_server \
  --model "$MODEL" \
  --served-model-name qwen38-gsq-rco-iq3s \
  --tokenizer "$TOKENIZER" \
  --hf-config-path "$TOKENIZER" \
  --trust-remote-code \
  --reasoning-parser qwen3 \
  --no-enable-prefix-caching \
  --max-model-len 4096 \
  --max-num-seqs 1 \
  --max-num-batched-tokens 2048 \
  --gpu-memory-utilization 0.90 \
  --num-gpu-blocks-override 16 \
  --compilation-config "$COMPILATION_CONFIG" \
  --port "$PORT" >"$SCRATCH/server.log" 2>&1 &
SERVER_PID=$!

ready=0
for _ in $(seq 1 1200); do
  if ! kill -0 "$SERVER_PID" 2>/dev/null; then
    wait "$SERVER_PID" || true
    tail -200 "$SCRATCH/server.log" >&2
    exit 7
  fi
  if curl -fsS --max-time 2 "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 1
done
(( ready == 1 )) || { tail -200 "$SCRATCH/server.log" >&2; exit 8; }

# Optional command that runs after the server is ready and before the client.
# Used to preload the PLE/engram table into the Linux page cache (vmtouch).
if [[ -n "${PLE_PRE_CMD:-}" ]]; then
  echo "PLE pre-client command: $PLE_PRE_CMD"
  bash -c "$PLE_PRE_CMD"
fi

"$VENV/bin/python" "$ROOT/scripts/bench-2k-512.py" \
  --port "$PORT" \
  --output "$RESULT" \
  --repetitions 2 \
  ${PROMPT_MODE:+--prompt-mode "$PROMPT_MODE"} \
  ${PROMPT_SEED:+--prompt-seed "$PROMPT_SEED"} \
  ${VOCAB_SIZE:+--vocab-size "$VOCAB_SIZE"} | tee "$SCRATCH/client.log"
curl -fsS --max-time 10 "http://127.0.0.1:${PORT}/metrics" \
  >"$SCRATCH/metrics.prom" || true
printf 'Result: %s\n' "$RESULT"
