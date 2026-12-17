#!/usr/bin/env bash
set -euo pipefail

read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
idle_all=$((idle + iowait))
total=$((user + nice + system + idle + iowait + irq + softirq + steal))
state_dir="${XDG_CACHE_HOME:-$HOME/.cache}/eww-waybar-rice"
state_file="$state_dir/cpu.stat"
mkdir -p "$state_dir"

usage=0
if [[ -r "$state_file" ]]; then
  read -r old_total old_idle < "$state_file" || true
  delta_total=$((total - ${old_total:-total}))
  delta_idle=$((idle_all - ${old_idle:-idle_all}))
  if ((delta_total > 0)); then
    usage=$(( (100 * (delta_total - delta_idle)) / delta_total ))
  fi
fi
printf '%s %s\n' "$total" "$idle_all" > "$state_file"
((usage < 0)) && usage=0
((usage > 100)) && usage=100
printf '%s\n' "$usage"
