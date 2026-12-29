#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CALIBRATION_FILE="$SCRIPT_DIR/calibration.txt"
WORK_DIR="$HOME/phone-llm"
VENV_DIR="$HOME/hf-venv"
QUANT_TYPES=(Q4_0 IQ4_NL Q4_K_M)
MODE="${1:-all}"

require_calibration_file() {
  if [ ! -f "$CALIBRATION_FILE" ]; then
    echo "calibration.txt not found next to this script"
    exit 1
  fi
}

ensure_dependencies() {
  brew list llama.cpp >/dev/null 2>&1 || brew install llama.cpp
  python3 -m venv "$VENV_DIR"
  . "$VENV_DIR/bin/activate"
  pip install -q -U huggingface_hub
}

download_source_models() {
  hf download unsloth/Qwen3.5-0.8B-GGUF --include "*Q8_0*.gguf" --local-dir src-0.8b
  if [ "$MODE" != "small" ]; then
    hf download unsloth/Qwen3.5-2B-GGUF --include "*Q8_0*.gguf" --local-dir src-2b
  fi
}

quantize_model() {
  local src_gguf="$1"
  local model_prefix="$2"
  local imatrix_file="${model_prefix}.imatrix"
  local quant=""
  local out_gguf=""

  if [ ! -f "$imatrix_file" ]; then
    llama-imatrix -m "$src_gguf" -f "$CALIBRATION_FILE" -o "$imatrix_file" -c 512
  fi

  for quant in "${QUANT_TYPES[@]}"; do
    out_gguf="${model_prefix}-${quant}.gguf"
    if [ ! -f "$out_gguf" ]; then
      llama-quantize \
        --allow-requantize \
        --imatrix "$imatrix_file" \
        --token-embedding-type q8_0 \
        --output-tensor-type q8_0 \
        "$src_gguf" \
        "$out_gguf" \
        "$quant"
    fi
  done
}

resolve_base_gguf() {
  local dir="$1"
  ls "$dir"/*.gguf | grep -v mmproj | head -1
}

push_models_to_device() {
  local file=""
  echo
  echo "Pushing to phone (USB debugging on, cable in)..."
  adb shell mkdir -p /sdcard/Download/llm
  for file in qwen35-*.gguf; do
    adb push "$file" /sdcard/Download/llm/
  done
  echo "Done. In Termux run: bash ~/storage/downloads/benchmark_models.sh"
}

main() {
  require_calibration_file
  ensure_dependencies
  mkdir -p "$WORK_DIR"
  cd "$WORK_DIR"

  download_source_models
  quantize_model "$(resolve_base_gguf src-0.8b)" "qwen35-0.8b"
  if [ "$MODE" != "small" ]; then
    quantize_model "$(resolve_base_gguf src-2b)" "qwen35-2b"
  fi

  ls -lh qwen35-*.gguf
  push_models_to_device
}

main "$@"
