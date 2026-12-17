#!/usr/bin/env bash

# idk 
if pidof rofi > /dev/null; then
    pkill rofi
fi

# idk
cliphist list | rofi -dmenu \
    -p "󰅍 Clipboard" \
    -theme "$HOME/.config/rofi/config.rasi" | cliphist decode | wl-copy