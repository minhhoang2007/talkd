#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LLAMA_REPO_DIR="$HOME/llama.cpp"
LLAMA_REPO_URL="https://github.com/ggml-org/llama.cpp"

install_build_packages() {
  yes | pkg upgrade -y
  pkg install -y git cmake clang make ninja util-linux python termux-api
}

prepare_source_tree() {
  if [ ! -d "$LLAMA_REPO_DIR" ]; then
    git clone --depth 1 "$LLAMA_REPO_URL" "$LLAMA_REPO_DIR"
  fi
  cd "$LLAMA_REPO_DIR"
}

configure_and_build() {
  cmake -B build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_SHARED_LIBS=OFF \
    -DGGML_NATIVE=OFF \
    -DGGML_CPU_ARM_ARCH="$ARM_ARCH" \
    -DGGML_CPU_KLEIDIAI=ON \
    -DGGML_OPENMP=ON \
    -DLLAMA_CURL=OFF

  cmake --build build -j "$N_CORES" --target llama-cli llama-server llama-bench
}

print_build_summary() {
  echo
  echo "Built:"
  ls -la build/bin/llama-cli build/bin/llama-server build/bin/llama-bench
  echo
  echo "Big cores (Cortex-A76 = CPU part 0xd0b):"
  grep -E "processor|CPU part" /proc/cpuinfo | paste - - | grep 0xd0b || true
}

main() {
  install_build_packages
  prepare_source_tree
  . "$SCRIPT_DIR/detect_cpu.sh"
  echo "CPU: $N_CORES cores, fast cores $BIG_CORES, arch $ARM_ARCH"
  configure_and_build
  print_build_summary
}

main "$@"
