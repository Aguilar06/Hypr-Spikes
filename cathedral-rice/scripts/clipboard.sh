#!/usr/bin/env bash
# Cathedral Gothic — Clipboard History (cliphist + Rofi)
# Usage: clipboard.sh [--wipe]

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
THEME="${DOTFILES_DIR}/rofi-barroque/gothic-cathedral.rasi"

if ! command -v cliphist >/dev/null 2>&1; then
    notify-send -a "Portapapeles" "cliphist no instalado" \
        "Ejecuta el script root de configuración para instalar cliphist." 2>/dev/null || true
    exit 1
fi

if [[ "${1:-}" == "--wipe" ]]; then
    cliphist wipe
    wl-copy --clear 2>/dev/null || true
    notify-send -a "Portapapeles" "Historial vaciado" "Se borró todo el historial de cliphist." 2>/dev/null || true
    exit 0
fi

selection="$(cliphist list | rofi -dmenu -i \
    -theme "${THEME}" \
    -theme-str 'entry { placeholder: "Historial del Portapapeles..."; }' \
    -theme-str 'element { children: [ "element-text" ]; }' \
    -theme-str 'textbox-foot-hint { content: " entradas  •  [Enter] Copiar  •  [Esc] Salir"; }')" || exit 0

[[ -n "${selection}" ]] || exit 0

printf '%s\n' "${selection}" | cliphist decode | wl-copy
