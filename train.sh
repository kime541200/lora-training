#!/usr/bin/env bash
# usage: ./train.sh <trainer.py> <config.toml>   e.g. ./train.sh sdxl_train_network.py train.toml
set -euo pipefail
cd "$(dirname "$0")"
[ -f .env ] && set -a && . ./.env && set +a

# Pre-flight GPU VRAM guard (override with SKIP_VRAM_CHECK=1 or VRAM_GUARD_THRESHOLD_MB=<MB>).
if [[ "${SKIP_VRAM_CHECK:-0}" != "1" ]] && command -v nvidia-smi >/dev/null 2>&1; then
  if [[ -n "${COMFYUI_URL:-}" ]] && command -v curl >/dev/null 2>&1; then
    curl -fsS --max-time 3 -X POST "${COMFYUI_URL%/}/free" \
      -H "Content-Type: application/json" \
      -d '{"unload_models":true,"free_memory":true}' >/dev/null 2>&1 && sleep 1 || true
  fi

  threshold_mb="${VRAM_GUARD_THRESHOLD_MB:-1024}"
  vram_used_mb="$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -n 1 | tr -d '[:space:]')"
  vram_total_mb="$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -n 1 | tr -d '[:space:]')"
  if [[ "$vram_used_mb" =~ ^[0-9]+$ ]] && (( vram_used_mb > threshold_mb )); then
    echo "Error: GPU VRAM in use (${vram_used_mb} MiB / ${vram_total_mb} MiB > ${threshold_mb} MiB threshold)." >&2
    echo "Active GPU processes:" >&2
    nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv,noheader >&2 || true
    echo "Free GPU memory (e.g. stop ComfyUI / unload LLM) or re-run with SKIP_VRAM_CHECK=1." >&2
    exit 1
  fi
fi

mkdir -p output
./run.sh accelerate launch --num_cpu_threads_per_process 4 "sd-scripts/${1:?trainer}" --config_file "/work/${2:?config}" 2>&1 | tee output/train.log
