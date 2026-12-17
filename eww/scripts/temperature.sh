#!/usr/bin/env bash
set -euo pipefail
mode="${1:-value}"
value=""

# Prefer thermal-zone 0 to mirror Waybar's thermal-zone: 0 setting.
for file in /sys/class/thermal/thermal_zone0/temp /sys/class/thermal/thermal_zone*/temp; do
  [[ -r "$file" ]] || continue
  read -r raw < "$file" || continue
  [[ "$raw" =~ ^[0-9]+$ ]] || continue
  candidate=$((raw / 1000))
  if ((candidate > 0 && candidate < 150)); then
    value="$candidate"
    break
  fi
done

if [[ "$mode" == "--state" ]]; then
  if [[ -n "$value" ]] && ((value >= 80)); then printf 'critical\n'; else printf 'normal\n'; fi
elif [[ -n "$value" ]]; then
  printf '%s\n' "$value"
else
  printf -- '--\n'
fi
