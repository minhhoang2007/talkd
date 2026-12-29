#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

MODELS_DIR="$HOME/models"
LLAMA_DIR="$HOME/llama.cpp"
DOWNLOAD_DIR="/sdcard/Download"
REPORT_FILE="$HOME/bench_$(date +%Y%m%d_%H%M).md"

sync_models() {
  mkdir -p "$MODELS_DIR"
  cp -n "$DOWNLOAD_DIR/llm"/*.gguf "$MODELS_DIR/" 2>/dev/null || true
}

detect_a76_cores() {
  grep -E "processor|CPU part" /proc/cpuinfo \
    | paste - - \
    | grep 0xd0b \
    | awk '{print $3}' \
    | paste -sd, -
}

run_benchmarks() {
  local big_cores="$1"
  local model_path=""

  cd "$LLAMA_DIR"
  for model_path in "$MODELS_DIR"/*.gguf; do
    echo "== $(basename "$model_path")" | tee -a "$REPORT_FILE"
    taskset -c "$big_cores" ./build/bin/llama-bench -m "$model_path" -t 2 -p 512 -n 64 -o md | tee -a "$REPORT_FILE"
    ./build/bin/llama-bench -m "$model_path" -t 4,6,8 -p 512 -n 64 -o md | tee -a "$REPORT_FILE"
  done
}

main() {
  local big_cores=""
  sync_models
  big_cores="$(detect_a76_cores)"
  echo "A76 cores: $big_cores"

  run_benchmarks "$big_cores"
  cp "$REPORT_FILE" "$DOWNLOAD_DIR/"
  echo
  echo "Results saved to $REPORT_FILE (copy in Download folder). Send me this file."
}

main "$@"
