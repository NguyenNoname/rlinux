#!/usr/bin/env bash
set -Eeuo pipefail
CONFIG_DIR="$HOME/.config/eww"

eww reload
sleep 0.2
theme="$(bash "$CONFIG_DIR/scripts/theme.sh" get)"
eww update "theme_name=$theme"
eww update stats_open=true
eww close main-dock >/dev/null 2>&1 || true
eww close right-dock >/dev/null 2>&1 || true
eww open main-dock
eww open right-dock
