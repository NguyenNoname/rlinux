#!/usr/bin/env bash
# Đổi wallpaper bằng awww rồi cập nhật palette cho Theme.qml.
# bar-theme.py extract tự đổi accent khi mode đang là "wallpaper",
# còn mode theme/custom thì chỉ cập nhật wallpaper + palette.

set -u

wall="${1:-}"

if [ -z "$wall" ]; then
    echo "set-wallpaper: thiếu đường dẫn ảnh" >&2
    exit 2
fi

if [ ! -f "$wall" ]; then
    echo "set-wallpaper: không tìm thấy ảnh: $wall" >&2
    exit 1
fi

if ! command -v awww >/dev/null 2>&1; then
    echo "set-wallpaper: chưa cài awww" >&2
    exit 127
fi

shell_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# awww-daemon thường đã được autostart trong Hyprland; nếu chưa thì bật.
if ! awww query >/dev/null 2>&1; then
    setsid -f awww-daemon >/dev/null 2>&1
    for _ in $(seq 1 30); do
        awww query >/dev/null 2>&1 && break
        sleep 0.1
    done
fi

if ! awww img "$wall" \
        --transition-type grow \
        --transition-pos center \
        --transition-duration 0.8; then
    echo "set-wallpaper: awww không đổi được hình nền" >&2
    exit 1
fi

# Lỗi trích palette không nên chặn việc đổi wallpaper.
if [ -f "$shell_dir/scripts/bar-theme.py" ]; then
    python3 "$shell_dir/scripts/bar-theme.py" extract "$wall" >/dev/null 2>&1 || true
fi
