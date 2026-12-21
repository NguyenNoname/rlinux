#!/usr/bin/env bash
# Thông tin máy cho trang Giới thiệu trong SettingsMenu (key|value mỗi dòng).

os=$(grep -m1 '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '"')
kernel=$(uname -r 2>/dev/null)
desktop="${XDG_CURRENT_DESKTOP:-Hyprland} (Wayland)"
display=$(hyprctl monitors 2>/dev/null | grep -m1 -oE '[0-9]+x[0-9]+@[0-9.]+' | cut -d@ -f1)
cpu=$(sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo 2>/dev/null | head -1)
mem=$(free -h 2>/dev/null | awk '/^Mem:/ {print $2}')
gpu=$(lspci 2>/dev/null | sed -n 's/.*VGA compatible controller: //p' | head -1)
[ -z "$gpu" ] && gpu=$(lspci 2>/dev/null | sed -n 's/.*Display controller: //p' | head -1)
uptime=$(uptime -p 2>/dev/null | sed 's/^up //')

printf 'os|%s\n' "${os:-Linux}"
printf 'kernel|%s\n' "${kernel:-—}"
printf 'desktop|%s\n' "$desktop"
printf 'display|%s\n' "${display:-—}"
printf 'cpu|%s\n' "${cpu:-—}"
printf 'memory|%s\n' "${mem:-—}"
printf 'gpu|%s\n' "${gpu:-—}"
printf 'uptime|%s\n' "${uptime:-—}"
