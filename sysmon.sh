#!/bin/bash
# ============================================================
# System Resource Monitoring Tool
# Group 3 | CSE-3D+IT | Budge Budge Institute of Technology
# Monitors CPU, Memory and Disk usage and alerts when
# predefined limits are exceeded.
# ============================================================

CPU_LIMIT=80      # percent
MEM_LIMIT=80      # percent
DISK_LIMIT=80     # percent
INTERVAL=5        # seconds between checks (continuous mode)
COUNT=0           # 0 = run forever
LOG_DIR="$(dirname "$0")/logs"
LOG_FILE="$LOG_DIR/sysmon.log"
ALERT_FILE="$LOG_DIR/alerts.log"
mkdir -p "$LOG_DIR"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

usage() {
cat << USAGE
Usage: $0 [options]
  -c <num>   CPU threshold %      (default $CPU_LIMIT)
  -m <num>   Memory threshold %   (default $MEM_LIMIT)
  -d <num>   Disk threshold %     (default $DISK_LIMIT)
  -i <sec>   Interval in seconds  (default $INTERVAL)
  -n <num>   Number of checks, 0 = continuous (default $COUNT)
  -h         Show this help
USAGE
exit 0
}

while getopts "c:m:d:i:n:h" opt; do
  case $opt in
    c) CPU_LIMIT=$OPTARG ;;
    m) MEM_LIMIT=$OPTARG ;;
    d) DISK_LIMIT=$OPTARG ;;
    i) INTERVAL=$OPTARG ;;
    n) COUNT=$OPTARG ;;
    h) usage ;;
    *) usage ;;
  esac
done

for v in "$CPU_LIMIT" "$MEM_LIMIT" "$DISK_LIMIT" "$INTERVAL" "$COUNT"; do
  [[ "$v" =~ ^[0-9]+$ ]] || { echo "Error: all values must be positive integers."; exit 1; }
done

# ---- CPU usage: sample /proc/stat twice ----
get_cpu() {
  read -r _ u1 n1 s1 i1 w1 q1 sq1 _ < /proc/stat
  sleep 1
  read -r _ u2 n2 s2 i2 w2 q2 sq2 _ < /proc/stat
  local idle1=$((i1 + w1)) idle2=$((i2 + w2))
  local tot1=$((u1+n1+s1+i1+w1+q1+sq1)) tot2=$((u2+n2+s2+i2+w2+q2+sq2))
  local dt=$((tot2 - tot1)) di=$((idle2 - idle1))
  [ "$dt" -le 0 ] && { echo 0; return; }
  echo $(( (100 * (dt - di)) / dt ))
}

# ---- Memory usage percentage ----
get_mem() {
  free | awk '/^Mem:/ { printf "%d", ($3/$2)*100 }'
}

# ---- Disk usage percentage of root ----
get_disk() {
  df / | awk 'NR==2 { gsub("%","",$5); print $5 }'
}

# ---- Print status line with colour ----
status() {   # name value limit
  if [ "$2" -ge "$3" ]; then
    printf "%-8s : %3d%%  (limit %d%%)  ${RED}[ALERT]${NC}\n" "$1" "$2" "$3"
  elif [ "$2" -ge $(( $3 * 75 / 100 )) ]; then
    printf "%-8s : %3d%%  (limit %d%%)  ${YELLOW}[WARNING]${NC}\n" "$1" "$2" "$3"
  else
    printf "%-8s : %3d%%  (limit %d%%)  ${GREEN}[OK]${NC}\n" "$1" "$2" "$3"
  fi
}

raise_alert() {  # resource value limit
  local msg="$(date '+%F %T') ALERT: $1 usage ${2}% exceeded limit ${3}%"
  echo "$msg" >> "$ALERT_FILE"
  echo "$msg" >> "$LOG_FILE"
  echo -e "${RED}>>> $msg${NC}"
  echo -ne '\a'   # terminal bell
}

top_processes() {
  echo "Top 5 processes by CPU:"
  ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -6
}

run_check() {
  local cpu mem disk
  cpu=$(get_cpu); mem=$(get_mem); disk=$(get_disk)
  echo "=============================================="
  echo " System Resource Report - $(date '+%F %T')"
  echo " Host: $(hostname)   Uptime: $(uptime -p 2>/dev/null)"
  echo "=============================================="
  status "CPU"    "$cpu"  "$CPU_LIMIT"
  status "Memory" "$mem"  "$MEM_LIMIT"
  status "Disk"   "$disk" "$DISK_LIMIT"
  echo "$(date '+%F %T') CPU=${cpu}% MEM=${mem}% DISK=${disk}%" >> "$LOG_FILE"
  local alerted=0
  [ "$cpu"  -ge "$CPU_LIMIT"  ] && { raise_alert CPU    "$cpu"  "$CPU_LIMIT";  alerted=1; }
  [ "$mem"  -ge "$MEM_LIMIT"  ] && { raise_alert Memory "$mem"  "$MEM_LIMIT";  alerted=1; }
  [ "$disk" -ge "$DISK_LIMIT" ] && { raise_alert Disk   "$disk" "$DISK_LIMIT"; alerted=1; }
  [ "$alerted" -eq 1 ] && top_processes
  echo
}

trap 'echo -e "\nMonitoring stopped. Log: $LOG_FILE"; exit 0' INT TERM

i=0
while true; do
  run_check
  i=$((i+1))
  [ "$COUNT" -ne 0 ] && [ "$i" -ge "$COUNT" ] && break
  sleep "$INTERVAL"
done
