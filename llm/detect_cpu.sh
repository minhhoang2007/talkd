#!/data/data/com.termux/files/usr/bin/bash

detect_cpu_topology() {
  local cpuinfo="/proc/cpuinfo"
  local little_parts=" 0xd03 0xd05 0xd46 0xd80 0xd04 "
  local cpu_id=""
  local part_id=""
  local line=""

  N_CORES="$(nproc 2>/dev/null || echo 4)"
  BIG_CORES=""
  N_BIG=0

  if [ -r "$cpuinfo" ]; then
    while IFS= read -r line; do
      case "$line" in
        processor*)
          cpu_id="${line##*: }"
          ;;
        "CPU part"*)
          part_id="${line##*: }"
          case "$little_parts" in
            *" $part_id "*) ;;
            *)
              BIG_CORES="${BIG_CORES:+$BIG_CORES,}$cpu_id"
              N_BIG=$((N_BIG + 1))
              ;;
          esac
          ;;
      esac
    done < "$cpuinfo"
  fi

  if [ "$N_BIG" -eq 0 ] || [ "$N_BIG" -gt 4 ]; then
    local fallback_count=$(( N_CORES < 4 ? N_CORES : 4 ))
    BIG_CORES="$(seq -s, $((N_CORES - fallback_count)) $((N_CORES - 1)))"
    BIG_CORES="${BIG_CORES%,}"
    N_BIG="$fallback_count"
  fi

  BIG_RANGE="${BIG_CORES%%,*}-${BIG_CORES##*,}"
}

detect_arm_arch() {
  local features=""
  features="$(grep -m1 -i '^Features' /proc/cpuinfo 2>/dev/null || true)"
  ARM_ARCH="armv8-a"

  case "$features" in
    *asimddp*) ARM_ARCH="armv8.2-a+dotprod" ;;
  esac
  case "$features" in
    *fphp*) [ "$ARM_ARCH" != "armv8-a" ] && ARM_ARCH="${ARM_ARCH}+fp16" ;;
  esac
  case "$features" in
    *i8mm*) [ "$ARM_ARCH" != "armv8-a" ] && ARM_ARCH="${ARM_ARCH}+i8mm" ;;
  esac
}

detect_cpu_topology
detect_arm_arch

export N_CORES BIG_CORES BIG_RANGE N_BIG ARM_ARCH
