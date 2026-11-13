#!/bin/bash
# usage: ./run.sh <command...>  (runs inside the train-lora container, all caches kept in project dir)
cd "$(dirname "$0")"
[ -f .env ] && set -a && . ./.env && set +a

extra_mounts=()
[ -n "${EXTERNAL_MODELS_DIR:-}" ] && extra_mounts+=(-v "$EXTERNAL_MODELS_DIR:/ext_models:ro")

docker run --rm --gpus all --ipc=host -u $(id -u):$(id -g) -v "$PWD:/work" "${extra_mounts[@]}" \
  -e USER=$(id -un) -e LOGNAME=$(id -un) -e TORCHINDUCTOR_CACHE_DIR=/work/.home/inductor -e HF_HOME=/work/.hf -e HOME=/work/.home -e PYTHONPATH=/work/sd-scripts:/work/.pylibs \
  -e TRITON_CACHE_DIR=/work/.home/triton train-lora:latest "$@"
