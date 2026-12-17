#!/usr/bin/env bash
set -euo pipefail
mode="${1:-icon}"

if ! command -v nmcli >/dev/null 2>&1; then
  [[ "$mode" == "--tooltip" ]] && printf 'NetworkManager CLI unavailable\n' || printf '󰤮\n'
  exit 0
fi

status="$(nmcli -t -f TYPE,STATE device status 2>/dev/null || true)"
if grep -Eq '^(wifi|802-11-wireless):connected$' <<<"$status"; then
  if [[ "$mode" == "--tooltip" ]]; then
    detail="$(nmcli -t -f IN-USE,SSID,SIGNAL device wifi 2>/dev/null | awk -F: '$1 == "*" {printf "%s (%s%%)", $2, $3; found=1; exit} END {if (!found) print "Wi-Fi connected"}')"
    printf '%s\n' "$detail"
  else
    printf '\n'
  fi
elif grep -Eq '^(ethernet|802-3-ethernet):connected$' <<<"$status"; then
  [[ "$mode" == "--tooltip" ]] && printf 'Ethernet connected\n' || printf '󰈀\n'
else
  [[ "$mode" == "--tooltip" ]] && printf 'Disconnected\n' || printf '󰤮\n'
fi
