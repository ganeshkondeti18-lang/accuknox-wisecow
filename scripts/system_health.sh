#!/usr/bin/env bash
set -euo pipefail

CPU_LIMIT="${CPU_LIMIT:-80}"
MEM_LIMIT="${MEM_LIMIT:-80}"
DISK_LIMIT="${DISK_LIMIT:-80}"
LOG_FILE="${LOG_FILE:-./system-health.log}"

alert() {
  local message="$1"
  printf '%s ALERT: %s\n' "$(date '+%F %T')" "$message" | tee -a "$LOG_FILE"
}

cpu_usage() {
  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  local idle1=$((idle + iowait))
  local total1=$((user + nice + system + idle + iowait + irq + softirq + steal))
  sleep 1
  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  local idle2=$((idle + iowait))
  local total2=$((user + nice + system + idle + iowait + irq + softirq + steal))
  local total_delta=$((total2 - total1))
  if (( total_delta == 0 )); then echo 0; else
    awk -v d="$((idle2-idle1))" -v t="$total_delta" 'BEGIN {printf "%.0f", (1-d/t)*100}'
  fi
}

cpu="$(cpu_usage)"
mem="$(free | awk '/Mem:/ {if ($2>0) printf "%.0f", ($3/$2)*100; else print 0}')"
disk="$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')"
processes="$(ps -e --no-headers | wc -l | tr -d ' ')"

printf '===== SYSTEM HEALTH =====\nCPU: %s%%\nMemory: %s%%\nRoot disk: %s%%\nRunning processes: %s\n' \
  "$cpu" "$mem" "$disk" "$processes"

(( cpu <= CPU_LIMIT )) || alert "CPU usage ${cpu}% exceeds ${CPU_LIMIT}%"
(( mem <= MEM_LIMIT )) || alert "Memory usage ${mem}% exceeds ${MEM_LIMIT}%"
(( disk <= DISK_LIMIT )) || alert "Root disk usage ${disk}% exceeds ${DISK_LIMIT}%"
