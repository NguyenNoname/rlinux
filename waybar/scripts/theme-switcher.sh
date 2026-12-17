
#!/usr/bin/env bash
set -Eeuo pipefail

BASE="$HOME/.config/waybar"
STATE="$BASE/.active-profile"
LOCK="$BASE/.switcher.lock"

PROFILES=(original original2 saneaspect)

notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Waybar" "$1" || true
    fi
}

current_profile() {
    if [[ -f "$STATE" ]]; then
        cat "$STATE"
    else
        echo "original"
    fi
}

validate_profile() {
    local profile="$1"

    [[ " ${PROFILES[*]} " == *" $profile "* ]] &&
    [[ -f "$BASE/$profile/config.jsonc" ]] &&
    [[ -f "$BASE/$profile/style.css" ]]
}

start_waybar() {
    local profile="$1"

    nohup waybar \
        -c "$BASE/$profile/config.jsonc" \
        -s "$BASE/$profile/style.css" \
        >"/tmp/waybar-$profile.log" 2>&1 &

    local pid=$!

    for _ in {1..20}; do
        if ! kill -0 "$pid" 2>/dev/null; then
            return 1
        fi

        sleep 0.1
    done

    return 0
}

switch_profile() {
    local target="$1"
    local previous

    if ! validate_profile "$target"; then
        echo "Invalid or incomplete profile: $target" >&2
        notify "Profile $target không hợp lệ"
        return 1
    fi

    previous="$(current_profile)"

    pkill -x waybar 2>/dev/null || true
    sleep 0.3

    if start_waybar "$target"; then
        printf '%s\n' "$target" > "$STATE"
        echo "Switched to: $target"
        notify "Đã chuyển sang $target"
        return 0
    fi

    echo "Failed to start $target. Rolling back..." >&2
    notify "Lỗi $target, đang khôi phục $previous"

    pkill -x waybar 2>/dev/null || true

    if validate_profile "$previous"; then
        start_waybar "$previous" || {
            echo "Rollback failed. Check /tmp/waybar-$previous.log" >&2
            return 1
        }
    fi

    return 1
}

mkdir -p "$BASE"

exec 9>"$LOCK"
flock 9

case "${1:-toggle}" in
    toggle)
        current="$(current_profile)"

        index=-1
        for i in "${!PROFILES[@]}"; do
            if [[ "${PROFILES[$i]}" == "$current" ]]; then
                index="$i"
                break
            fi
        done

        next_index=$(( (index + 1) % ${#PROFILES[@]} ))
        switch_profile "${PROFILES[$next_index]}"
        ;;

    original|original2|saneaspect)
        switch_profile "$1"
        ;;

    status)
        current_profile
        ;;

    *)
        echo "Usage: $0 [toggle|original|original2|saneaspect|status]"
        exit 2
        ;;
esac
