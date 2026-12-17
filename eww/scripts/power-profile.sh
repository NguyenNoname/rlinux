#!/usr/bin/env bash
set -euo pipefail
mode="${1:-icon}"
profile="unknown"
if command -v powerprofilesctl >/dev/null 2>&1; then
  profile="$(powerprofilesctl get 2>/dev/null || printf 'unknown')"
fi
case "$profile" in
  performance) icon='' ;;
  balanced) icon='' ;;
  power-saver) icon='' ;;
  *) icon='' ;;
esac
if [[ "$mode" == "--tooltip" ]]; then
  printf 'Chế độ: %s\n' "$profile"
else
  printf '%s\n' "$icon"
fi
