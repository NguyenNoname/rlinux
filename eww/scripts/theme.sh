#!/usr/bin/env bash
set -euo pipefail
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/eww-waybar-rice"
theme_file="$cache_dir/theme"
mkdir -p "$cache_dir"

read_theme() {
  local current="mocha"
  if [[ -r "$theme_file" ]]; then IFS= read -r current < "$theme_file" || current="mocha"; fi
  case "$current" in mocha|macchiato|frappe|latte) printf '%s\n' "$current" ;; *) printf 'mocha\n' ;; esac
}

set_theme() {
  local next="$1"
  case "$next" in mocha|macchiato|frappe|latte) ;; *) echo "Unknown theme: $next" >&2; exit 2 ;; esac
  printf '%s\n' "$next" > "$theme_file"
  if command -v eww >/dev/null 2>&1; then eww update "theme_name=$next" >/dev/null 2>&1 || true; fi
  printf '%s\n' "$next"
}

case "${1:-get}" in
  get|init) [[ -s "$theme_file" ]] || printf 'mocha\n' > "$theme_file"; read_theme ;;
  set) [[ -n "${2:-}" ]] || { echo "Usage: $0 set <mocha|macchiato|frappe|latte>" >&2; exit 2; }; set_theme "$2" ;;
  cycle)
    case "$(read_theme)" in
      mocha) set_theme macchiato ;;
      macchiato) set_theme frappe ;;
      frappe) set_theme latte ;;
      latte) set_theme mocha ;;
    esac
    ;;
  *) echo "Usage: $0 {get|init|cycle|set <theme>}" >&2; exit 2 ;;
esac
