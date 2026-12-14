#!/usr/bin/env bash
# Installs and enables SDDM (pure Wayland via KWin/Weston + Qt6 QML) with the
# Cathedral Liquid Chrome theme, synced automatically with ~/dotfiles/scripts/set-chrome-style.sh.
#
# Usage:
#   ./install-sddm.sh          # Install packages, fonts, theme, config & enable sddm.service
#   ./install-sddm.sh --test   # Preview the live Qt6 SDDM greeter in a window (no reboot needed)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
THEME_SRC="${SCRIPT_DIR}/cathedral-chrome"
THEME_DST="/usr/share/sddm/themes/cathedral-chrome"
CONF_DIR="/etc/sddm.conf.d"
CONF_FILE="${CONF_DIR}/cathedral-chrome.conf"

if [[ "${1:-}" == "--test" ]]; then
  if ! command -v sddm-greeter-qt6 >/dev/null 2>&1; then
    echo "⚠ sddm-greeter-qt6 no está instalado aún. Ejecuta primero: $0" >&2
    exit 1
  fi
  target="${THEME_DST}"
  [[ -d "${target}" ]] || target="${THEME_SRC}"
  echo "✠ Abriendo vista previa interactiva de SDDM (${target})..."
  exec sddm-greeter-qt6 --test-mode --theme "${target}"
fi

echo "✠ 1/5 — Instalando dependencias de SDDM (greeter Wayland puro, sin Xorg)..."
if command -v kwin_wayland >/dev/null 2>&1; then
  sudo pacman -S --needed sddm qt6-wayland qt6-declarative qt6-svg
else
  sudo pacman -S --needed sddm weston qt6-wayland qt6-declarative qt6-svg
fi

echo "✠ 2/5 — Instalando fuentes góticas (Cinzel / Cormorant / EB Garamond) a nivel de sistema..."
USER_FONTS="${HOME}/.local/share/fonts/cathedral-gothic"
if [[ -d "${USER_FONTS}" ]]; then
  sudo mkdir -p /usr/local/share/fonts/cathedral-gothic
  sudo cp -f "${USER_FONTS}"/* /usr/local/share/fonts/cathedral-gothic/
  sudo chmod -R a+rX /usr/local/share/fonts/cathedral-gothic
  sudo fc-cache -f
else
  echo "   (Aviso: ${USER_FONTS} no encontrado; SDDM usará las fuentes serif del sistema)"
fi

echo "✠ 3/5 — Asegurando assets 3D Liquid Chrome del estilo actual..."
CURRENT_STYLE="chrome"
if [[ -f "${DOTFILES_DIR}/.current-chrome-style" ]]; then
  CURRENT_STYLE="$(tr -d '[:space:]' < "${DOTFILES_DIR}/.current-chrome-style")"
fi
"${DOTFILES_DIR}/scripts/set-chrome-style.sh" "${CURRENT_STYLE}" --skip-border --no-reload

echo "✠ 4/5 — Instalando tema en ${THEME_DST} (con permisos de sincronización sin sudo)..."
sudo rm -rf "${THEME_DST}"
sudo cp -r "${THEME_SRC}" "${THEME_DST}"
# Owned by current user so set-chrome-style.sh updates SDDM automatically without sudo,
# while world-readable (a+rX) so the 'sddm' system user can read all QML/PNG assets.
sudo chown -R "${USER}:${USER}" "${THEME_DST}"
chmod -R a+rX "${THEME_DST}"

echo "✠ 5/5 — Configurando ${CONF_FILE} y habilitando sddm.service..."
sudo mkdir -p "${CONF_DIR}"
CURSOR_THEME="Adwaita"
if [[ -d "/usr/share/icons/Bibata-Modern-Classic" ]]; then
  CURSOR_THEME="Bibata-Modern-Classic"
fi

if command -v kwin_wayland >/dev/null 2>&1; then
  sudo tee "${CONF_FILE}" >/dev/null <<EOF
[General]
DisplayServer=wayland
GreeterEnvironment=QT_WAYLAND_SHELL_INTEGRATION=layer-shell

[Wayland]
CompositorCommand=kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1

[Theme]
Current=cathedral-chrome
EnableAvatars=false
CursorTheme=${CURSOR_THEME}
CursorSize=24
EOF
else
  sudo tee "${CONF_FILE}" >/dev/null <<EOF
[General]
DisplayServer=wayland

[Wayland]
CompositorCommand=weston --shell=kiosk

[Theme]
Current=cathedral-chrome
EnableAvatars=false
CursorTheme=${CURSOR_THEME}
CursorSize=24
EOF
fi

sudo systemctl enable sddm.service

echo ""
echo "✓ SDDM Cathedral Liquid Chrome instalado y habilitado."
echo ""
echo "  • Probar la pantalla de login ahora mismo sin reiniciar:"
echo "      ${SCRIPT_DIR}/install-sddm.sh --test"
echo ""
echo "  • Al cambiar de estilo con set-chrome-style.sh (o make style-bordeaux / Rofi),"
echo "    SDDM se sincronizará automáticamente con el mismo acabado."
