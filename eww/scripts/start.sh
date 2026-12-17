#!/usr/bin/env bash
set -Eeuo pipefail

CONFIG_DIR="$HOME/.config/eww"

if [[ ! -f "$CONFIG_DIR/eww.yuck" ]]; then
  echo "ERROR: $CONFIG_DIR/eww.yuck not found. Run install.sh first." >&2
  exit 1
fi

# Start the daemon if it is not already running.
eww daemon >/dev/null 2>&1 || true
sleep 0.4

# Do not hide reload errors: if Yuck/SCSS fails to load, stop here and show it.
if ! eww reload; then
  echo >&2
  echo "ERROR: Eww could not reload ~/.config/eww. The window-open errors below would only be symptoms." >&2
  echo "For full parser diagnostics, run: eww kill && eww daemon --no-daemonize" >&2
  exit 1
fi

sleep 0.2

theme="$(bash "$CONFIG_DIR/scripts/theme.sh" init)"
eww update "theme_name=$theme"
eww update stats_open=true

# Make repeated manual starts and Hyprland autostarts safe.
eww close main-dock >/dev/null 2>&1 || true
eww close right-dock >/dev/null 2>&1 || true
eww open main-dock
eww open right-dock
