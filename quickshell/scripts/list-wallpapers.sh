#!/usr/bin/env bash
# Liệt kê ảnh trong thư mục wallpaper, mỗi dòng một đường dẫn tuyệt đối.
# Dùng cho theme/WallpaperPicker.qml.

dir="${1:-$HOME/Pictures/Wallpapers}"

[ -d "$dir" ] || exit 0

find "$dir" -maxdepth 1 -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \
       -o -iname '*.webp' -o -iname '*.gif' \) \
    -print0 2>/dev/null | LC_ALL=C sort -z | tr '\0' '\n'
