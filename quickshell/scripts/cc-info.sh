#!/usr/bin/env bash

case "${1:-sync}" in
  sync)
    v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{print int($2*100)}')
    m=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | grep -q MUTED && echo 1 || echo 0)
    b_cur=$(brightnessctl g 2>/dev/null || echo 0)
    b_max=$(brightnessctl m 2>/dev/null || echo 1)
    b=$((b_max > 0 ? (b_cur * 100) / b_max : 0))
    w=$(nmcli -t -f WIFI g 2>/dev/null | grep -qi enabled && echo 1 || echo 0)
    bt=$(bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo 1 || echo 0)
    nl=$(pgrep -x hyprsunset >/dev/null 2>&1 && echo 1 || echo 0)
    obs=$(pgrep -x obs >/dev/null 2>&1 || pgrep -x gpu-screen-recorder >/dev/null 2>&1 && echo 1 || echo 0)
    usr=$(whoami)
    up=$(uptime -p 2>/dev/null | sed 's/^up //')
    ssid=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{sub(/^[^:]*:/,""); print; exit}' | tr '|' ' ')
    profile=$(powerprofilesctl get 2>/dev/null || echo balanced)
    bat_dir=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
    bat_pct=-1
    bat_st=""
    if [ -n "$bat_dir" ]; then
      bat_pct=$(cat "$bat_dir/capacity" 2>/dev/null || echo -1)
      bat_st=$(cat "$bat_dir/status" 2>/dev/null || echo "")
    fi
    echo "${v:-50}|${m:-0}|${b:-60}|${w:-1}|${bt:-0}|${nl:-0}|${obs:-0}|${usr}|${up:-up}|${ssid}|${profile}|${bat_pct}|${bat_st}"
    ;;
  weather)
    cache="/tmp/qs_weather_cache"
    if [ -f "$cache" ] && [ $(( $(date +%s) - $(stat -c %Y "$cache" 2>/dev/null || echo 0) )) -lt 900 ]; then
      cat "$cache"
      exit 0
    fi
    raw=$(curl -sf --max-time 3 "https://wttr.in/?format=%t|%C|%l" 2>/dev/null | tr -d '+')
    if [ -n "$raw" ]; then
      echo "$raw" > "$cache"
      echo "$raw"
    elif [ -f "$cache" ]; then
      cat "$cache"
    else
      echo "--°C|Offline|Local"
    fi
    ;;
esac
