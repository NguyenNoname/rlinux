#!/usr/bin/env bash
set -euo pipefail
current="$(eww get stats_open 2>/dev/null || printf 'false')"
if [[ "$current" == "true" ]]; then
  eww update stats_open=false
else
  eww update stats_open=true
fi
