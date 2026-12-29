#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

MODEL="${MODEL:-$HOME/models/qwen35-0.8b-Q4_K_M.gguf}"
HOST="127.0.0.1"
PORT="8080"
HEALTH_URL="http://${HOST}:${PORT}/health"
SLOT_CACHE_DIR="$HOME/.cache/llm-slots"
LOG_FILE="$HOME/llama-server.log"
SERVER_BIN="$HOME/llama.cpp/build/bin/llama-server"
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

is_server_healthy() {
  curl -s "$HEALTH_URL" | grep -q ok
}

load_cpu_profile() {
  if [ -r "$SCRIPT_DIR/detect_cpu.sh" ]; then
    . "$SCRIPT_DIR/detect_cpu.sh"
  else
    N_BIG=2
    BIG_RANGE="6-7"
    N_CORES=8
  fi
}

wait_for_server() {
  local attempt=0
  echo -n "Loading model"
  for attempt in $(seq 1 60); do
    if is_server_healthy; then
      echo " ready."
      return 0
    fi
    echo -n "."
    sleep 1
  done
  echo
  echo "Server did not start. Last log lines:"
  tail -20 "$LOG_FILE"
  return 1
}

main() {
  if is_server_healthy; then
    echo "Server already running."
    exit 0
  fi

  termux-wake-lock 2>/dev/null || true
  load_cpu_profile
  mkdir -p "$SLOT_CACHE_DIR"

  nohup "$SERVER_BIN" \
    -m "$MODEL" \
    --host "$HOST" \
    --port "$PORT" \
    -t "$N_BIG" \
    -Cr "$BIG_RANGE" \
    --cpu-strict 1 \
    -tb "$N_CORES" \
    -c 4096 \
    -np 1 \
    --jinja \
    --reasoning-budget 0 \
    --slot-save-path "$SLOT_CACHE_DIR" \
    > "$LOG_FILE" 2>&1 &

  wait_for_server
}

main "$@"
