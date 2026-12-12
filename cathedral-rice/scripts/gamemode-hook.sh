#!/usr/bin/env bash
# Cathedral Gothic — Gaming Mode Hook & Toggle
# Usage: gamemode-hook.sh [on|off|toggle|status]
# Can be triggered automatically by /etc/gamemode.ini or manually via SUPER+SHIFT+G.

set -u

FLAG_FILE="/tmp/cathedral-gamemode-active"
ACTION="${1:-toggle}"

# Ensure Hyprland IPC env is available even when launched from systemd/gamemoded
if [[ -z "${XDG_RUNTIME_DIR:-}" ]]; then
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
fi
if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" && -d "${XDG_RUNTIME_DIR}/hypr" ]]; then
    latest_sig="$(ls -1t "${XDG_RUNTIME_DIR}/hypr" 2>/dev/null | head -n 1 || true)"
    [[ -n "${latest_sig}" ]] && export HYPRLAND_INSTANCE_SIGNATURE="${latest_sig}"
fi

enable_gamemode() {
    touch "${FLAG_FILE}"

    if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        hyprctl --batch "\
            keyword animations:enabled 0;\
            keyword decoration:shadow:enabled 0;\
            keyword decoration:blur:enabled 0;\
            keyword general:gaps_in 0;\
            keyword general:gaps_out 0;\
            keyword decoration:rounding 0" >/dev/null 2>&1 || true
    fi

    notify-send -a "Modo Juego" -u low "Modo Juego activado" \
        "Animaciones, blur, sombras y polling NVIDIA pausados." 2>/dev/null || true
}

disable_gamemode() {
    rm -f "${FLAG_FILE}"

    if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        hyprctl reload >/dev/null 2>&1 || true
    fi

    notify-send -a "Modo Juego" -u low "Modo Juego desactivado" \
        "Efectos Cathedral Gothic restaurados." 2>/dev/null || true
}

case "${ACTION}" in
    on|start)
        enable_gamemode
        ;;
    off|end|stop)
        disable_gamemode
        ;;
    toggle)
        if [[ -f "${FLAG_FILE}" ]]; then
            disable_gamemode
        else
            enable_gamemode
        fi
        ;;
    status)
        if [[ -f "${FLAG_FILE}" ]]; then
            echo "active"
            exit 0
        else
            echo "inactive"
            exit 1
        fi
        ;;
    *)
        echo "Uso: $0 [on|off|toggle|status]" >&2
        exit 2
        ;;
esac
