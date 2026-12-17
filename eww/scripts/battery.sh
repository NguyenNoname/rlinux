#!/usr/bin/env bash
set -euo pipefail
mode="${1:-text}"
shopt -s nullglob
batteries=(/sys/class/power_supply/BAT*)

if ((${#batteries[@]} == 0)) || [[ ! -r "${batteries[0]}/capacity" ]]; then
  if [[ "$mode" == "--tooltip" ]]; then
    printf 'No battery detected\n'
  else
    printf '  --%%\n'
  fi
  exit 0
fi

bat="${batteries[0]}"
read -r capacity < "$bat/capacity"
status="Unknown"
[[ -r "$bat/status" ]] && read -r status < "$bat/status"

# Estimate remaining/charging time from sysfs when the device exports power data.
time_text="time unavailable"
if [[ -r "$bat/energy_now" && -r "$bat/power_now" ]]; then
  read -r energy < "$bat/energy_now"
  read -r power < "$bat/power_now"
  if [[ "$power" =~ ^[0-9]+$ ]] && ((power > 0)); then
    if [[ "$status" == "Charging" && -r "$bat/energy_full" ]]; then
      read -r full < "$bat/energy_full"
      remaining=$((full - energy))
    else
      remaining="$energy"
    fi
    mins=$((remaining * 60 / power))
    time_text="$((mins / 60))h $((mins % 60))m"
  fi
elif [[ -r "$bat/charge_now" && -r "$bat/current_now" ]]; then
  read -r charge < "$bat/charge_now"
  read -r current < "$bat/current_now"
  if [[ "$current" =~ ^[0-9]+$ ]] && ((current > 0)); then
    if [[ "$status" == "Charging" && -r "$bat/charge_full" ]]; then
      read -r full < "$bat/charge_full"
      remaining=$((full - charge))
    else
      remaining="$charge"
    fi
    mins=$((remaining * 60 / current))
    time_text="$((mins / 60))h $((mins % 60))m"
  fi
fi

if [[ "$mode" == "--tooltip" ]]; then
  printf '%s%% - %s - %s\n' "$capacity" "$status" "$time_text"
  exit 0
fi

if ((capacity < 20)); then icon=''
elif ((capacity < 40)); then icon=''
elif ((capacity < 60)); then icon=''
elif ((capacity < 80)); then icon=''
else icon=''
fi
printf '%s  %s%%\n' "$icon" "$capacity"
