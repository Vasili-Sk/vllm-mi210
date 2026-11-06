#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# One graph-mode engine start for a predeclared base/arm campaign.
set -Eeuo pipefail

variant=${1:?usage: run_iq4nl_engine_graph.sh base|arm RESULT_JSON RUN_ID PORT}
result=${2:?}
run_id=${3:?}
port=${4:?}
[[ $variant == base || $variant == arm ]] || exit 2
[[ ${MI210_LOCK_HELD:-0} == 1 ]] || {
  echo "run through ~/mi210_lock" >&2
  exit 3
}

root=/home/vasilisk/src/vllm-cdna2-worktrees/C198-iq4nl-m1
python=${VENV:-/home/vasilisk/venvs/vllm-cdna2-dev}/bin/python
telemetry=$root/gguf-plugin/tools/mi210_window_telemetry.py
mkdir -p "$(dirname "$result")"
rm -f "$result" "$result.telemetry-start.json" "$result.telemetry-end.json"

if [[ $variant == arm ]]; then
  : "${IQ4NL_WHEEL_TARGET:?arm requires IQ4NL_WHEEL_TARGET from pip --target}"
  export PYTHONPATH="$IQ4NL_WHEEL_TARGET${PYTHONPATH:+:$PYTHONPATH}"
else
  unset PYTHONPATH
fi
export PYTHONDONTWRITEBYTECODE=1
export VLLM_GGUF_IQ4NL_M1_BF16=1
export VENV=${VENV:-/home/vasilisk/venvs/vllm-cdna2-dev}
export RUN_ID=$run_id RESULT=$result PORT=$port
export PLE_PRE_CMD="nohup $python $telemetry --start $result.telemetry-start.json --end $result.telemetry-end.json --wait-for $result --timeout 120 >/dev/null 2>&1 &"

$root/scripts/bench-iq3s-2k-512.sh
for _ in $(seq 1 200); do
  [[ -f "$result.telemetry-end.json" ]] && exit 0
  sleep 0.05
done
echo "telemetry watcher did not finish" >&2
exit 4
