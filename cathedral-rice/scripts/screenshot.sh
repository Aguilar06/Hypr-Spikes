#!/usr/bin/env bash
# Cathedral Gothic screenshot helper.
# Usage: screenshot.sh [full|window|region]
# Saves to $XDG_PICTURES_DIR/Capturas and copies the result to the clipboard.

set -euo pipefail

MODE="${1:-full}"
PICTURES="$(xdg-user-dir PICTURES 2>/dev/null || true)"
[[ -n "${PICTURES}" ]] || PICTURES="${HOME}/Imágenes"
DIR="${PICTURES}/Capturas"
mkdir -p "${DIR}"

geometry_args=()

case "${MODE}" in
    full)
        ;;
    window)
        geometry="$(hyprctl activewindow -j 2>/dev/null \
            | jq -er 'select(.at != null and .size != null) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' \
            2>/dev/null || true)"
        if [[ -z "${geometry}" ]]; then
            notify-send -a "Capturas" "Sin ventana activa" "No hay una ventana enfocada para capturar." 2>/dev/null || true
            exit 1
        fi
        geometry_args=(-g "${geometry}")
        ;;
    region)
        geometry="$(slurp 2>/dev/null || true)"
        # slurp sale sin geometría si se cancela con Esc.
        [[ -n "${geometry}" ]] || exit 0
        geometry_args=(-g "${geometry}")
        ;;
    annotate)
        geometry="$(slurp 2>/dev/null || true)"
        [[ -n "${geometry}" ]] || exit 0
        file="${DIR}/captura-$(date +%Y-%m-%d_%H-%M-%S)-$$.png"
        if command -v satty >/dev/null 2>&1; then
            grim -g "${geometry}" - | satty --filename - --copy-command wl-copy --output-filename "${file}"
            exit 0
        else
            geometry_args=(-g "${geometry}")
        fi
        ;;
    *)
        echo "Uso: $0 [full|window|region|annotate]" >&2
        exit 2
        ;;
esac

file="${DIR}/captura-$(date +%Y-%m-%d_%H-%M-%S)-$$.png"

if ! grim "${geometry_args[@]}" - | tee "${file}" | wl-copy; then
    rm -f "${file}"
    notify-send -a "Capturas" "Captura fallida" "No se pudo capturar la pantalla." 2>/dev/null || true
    exit 1
fi

notify-send -a "Capturas" "Captura guardada" "${file}" 2>/dev/null || true
