#!/usr/bin/env bash
set -Eeuo pipefail
echo "Stopping the current Eww daemon..."
eww kill 2>/dev/null || true
echo "Starting Eww in the foreground. Keep this terminal open."
echo "Config parse/SCSS errors should appear here. Press Ctrl+C to stop."
exec eww daemon --no-daemonize
