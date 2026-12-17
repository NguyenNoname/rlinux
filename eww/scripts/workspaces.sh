#!/usr/bin/env bash
set -euo pipefail

if ! command -v hyprctl >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
  printf '[]\n'
  exit 0
fi

active_json="$(hyprctl -j activeworkspace 2>/dev/null || printf '{}')"
hyprctl -j workspaces 2>/dev/null \
  | jq -c --argjson active "$active_json" '
      [
        .[]
        | select(((.name // "") | startswith("special:")) | not)
        | {
            id: .id,
            name: (.name // (.id | tostring)),
            active: (.id == ($active.id // null))
          }
      ]
      | sort_by(.id)
    ' \
  || printf '[]\n'
