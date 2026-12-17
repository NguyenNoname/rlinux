
#!/usr/bin/env bash

set -euo pipefail

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/waybar"
CACHE="$CACHE_DIR/weather.json"
mkdir -p "$CACHE_DIR"

# Get approximate location from IP
LOCATION=$(curl -fsS --max-time 8 https://ipapi.co/json/)

LAT=$(jq -r '.latitude // empty' <<< "$LOCATION")
LON=$(jq -r '.longitude // empty' <<< "$LOCATION")
CITY=$(jq -r '.city // "Unknown location"' <<< "$LOCATION")

if [[ -z "$LAT" || -z "$LON" ]]; then
    echo '{"text":"󰖪 Weather N/A","tooltip":"Cannot determine location"}'
    exit 0
fi

DATA=$(curl -fsS --max-time 10 \
    "https://api.open-meteo.com/v1/forecast?latitude=$LAT&longitude=$LON&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m&timezone=auto")

TEMP=$(jq -r '.current.temperature_2m' <<< "$DATA")
FEELS=$(jq -r '.current.apparent_temperature' <<< "$DATA")
HUMIDITY=$(jq -r '.current.relative_humidity_2m' <<< "$DATA")
WIND=$(jq -r '.current.wind_speed_10m' <<< "$DATA")
RAIN=$(jq -r '.current.precipitation' <<< "$DATA")
CODE=$(jq -r '.current.weather_code' <<< "$DATA")

case "$CODE" in
    0) ICON="󰖙"; DESC="Clear sky" ;;
    1|2) ICON="󰖕"; DESC="Partly cloudy" ;;
    3) ICON="󰖐"; DESC="Overcast" ;;
    45|48) ICON="󰖑"; DESC="Fog" ;;
    51|53|55|56|57) ICON="󰖗"; DESC="Drizzle" ;;
    61|63|65|66|67|80|81|82) ICON="󰖖"; DESC="Rain" ;;
    71|73|75|77|85|86) ICON="󰖘"; DESC="Snow" ;;
    95|96|99) ICON="󰙾"; DESC="Thunderstorm" ;;
    *) ICON="󰖐"; DESC="Unknown" ;;
esac

jq -cn \
    --arg text "$ICON  ${TEMP}°C" \
    --arg tooltip "$CITY\n$DESC\nFeels like: ${FEELS}°C\nHumidity: ${HUMIDITY}%\nWind: ${WIND} km/h\nPrecipitation: ${RAIN} mm" \
    '{text:$text,tooltip:$tooltip}'
