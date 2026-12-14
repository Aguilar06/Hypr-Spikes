#!/usr/bin/env bash
# hyper-spikes — Instalador maestro idempotente
# Respalda tus configuraciones previas antes de enlazar y sincroniza toda la suite 3D.
#
# Uso:
#   ./install.sh                    # Instalación base (paquetes + fuentes + plugin + configs + tema)
#   ./install.sh --style bordeaux   # Elegir acabado inicial
#   ./install.sh --all-styles       # Pre-renderizar los 8 acabados Liquid Chrome
#   ./install.sh --no-pkgs          # Omitir instalación de paquetes pacman/AUR
#   ./install.sh --extras           # Aplicar también temas de Firefox y Code-OSS
#   ./install.sh --sddm             # Instalar pantalla de login SDDM Cathedral Chrome
#   ./install.sh --system           # Aplicar optimizaciones root (GameMode, BBR, GRUB)

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

STYLE=""
INSTALL_PKGS=1
ALL_STYLES=0
INSTALL_EXTRAS=0
INSTALL_SDDM=0
INSTALL_SYSTEM=0

usage() {
    cat <<'EOF'
Uso: ./install.sh [opciones]

Opciones:
  --style <nombre>  Acabado inicial: chrome, dark_chrome, bordeaux, gold,
                    cyber_pink, iridescent, aubergine, dark_sapphire
  --all-styles      Pre-renderizar y cachear los 8 acabados en la instalación
  --no-pkgs         Omitir la instalación automática de paquetes (Arch/CachyOS)
  --extras          Instalar también temas de Code-OSS y Firefox
  --sddm            Instalar y habilitar el greeter Wayland SDDM Cathedral Chrome
  --system          Ejecutar ajustes de sistema/gaming/GRUB (requiere sudo)
  -h, --help        Mostrar esta ayuda
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --style)
            [[ $# -ge 2 ]] || { echo "Error: --style requiere un nombre de acabado." >&2; exit 1; }
            STYLE="$2"
            shift 2
            ;;
        --all-styles) ALL_STYLES=1; shift ;;
        --no-pkgs)    INSTALL_PKGS=0; shift ;;
        --extras)     INSTALL_EXTRAS=1; shift ;;
        --sddm)       INSTALL_SDDM=1; shift ;;
        --system)     INSTALL_SYSTEM=1; shift ;;
        -h|--help)    usage; exit 0 ;;
        *)
            echo "Opción desconocida: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [[ -z "${STYLE}" ]]; then
    if [[ -f "${DOTFILES_DIR}/.current-chrome-style" ]]; then
        STYLE="$(tr -d '[:space:]' < "${DOTFILES_DIR}/.current-chrome-style")"
    fi
    [[ -n "${STYLE}" ]] || STYLE="bordeaux"
fi

step() {
    echo ""
    echo "═══════════════════════════════════════════════════════════════"
    echo "  ✠ $1"
    echo "═══════════════════════════════════════════════════════════════"
}

backup_if_needed() {
    local dst="$1"
    local expected_src="${2:-}"

    if [[ -n "${expected_src}" && -L "${dst}" ]]; then
        local current_target
        current_target="$(readlink "${dst}" || true)"
        if [[ "${current_target}" == "${expected_src}" ]]; then
            return 0
        fi
    fi

    if [[ -e "${dst}" || -L "${dst}" ]]; then
        local bak="${dst}.bak-${STAMP}"
        echo "  → Respaldando ${dst} → ${bak}"
        mv "${dst}" "${bak}"
    fi
}

link_item() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "${dst}")"
    if [[ -L "${dst}" && "$(readlink "${dst}")" == "${src}" ]]; then
        return 0
    fi
    backup_if_needed "${dst}" "${src}"
    ln -s "${src}" "${dst}"
    echo "  ✓ ${dst} → ${src}"
}

write_templated_file() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "${dst}")"
    backup_if_needed "${dst}"
    sed "s|/home/bonga|${HOME}|g" "${src}" > "${dst}"
    echo "  ✓ ${dst} (generado para ${HOME})"
}

# 1. Submódulos
step "1/6 — Verificando submódulos (Hypr-chrome-border, Waybarroque, Rofi-barroque)"
if [[ ! -f "${DOTFILES_DIR}/Hypr-chrome-border/Makefile" \
   || ! -d "${DOTFILES_DIR}/waybarroque/waybar" \
   || ! -f "${DOTFILES_DIR}/rofi-barroque/launch.sh" ]]; then
    echo "  → Inicializando submódulos git..."
    git -C "${DOTFILES_DIR}" submodule update --init --recursive
else
    echo "  ✓ Submódulos presentes."
fi

# 2. Paquetes (Arch / CachyOS)
if [[ "${INSTALL_PKGS}" -eq 1 ]]; then
    step "2/6 — Instalando paquetes desde packages.txt"
    mapfile -t PKGS < <(grep -Ev '^\s*(#|$)' "${DOTFILES_DIR}/packages.txt")
    if command -v paru >/dev/null 2>&1; then
        paru -S --needed --noconfirm "${PKGS[@]}"
    elif command -v yay >/dev/null 2>&1; then
        yay -S --needed --noconfirm "${PKGS[@]}"
    elif command -v pacman >/dev/null 2>&1; then
        repo_pkgs=()
        missing_pkgs=()
        for p in "${PKGS[@]}"; do
            if pacman -Si "$p" >/dev/null 2>&1 || pacman -Sg "$p" >/dev/null 2>&1; then
                repo_pkgs+=("$p")
            else
                missing_pkgs+=("$p")
            fi
        done
        if [[ "${#repo_pkgs[@]}" -gt 0 ]]; then
            sudo pacman -S --needed --noconfirm "${repo_pkgs[@]}"
        fi
        if [[ "${#missing_pkgs[@]}" -gt 0 ]]; then
            echo "  ⚠ Paquetes no encontrados en repos oficiales (instálalos con paru/yay): ${missing_pkgs[*]}"
        fi
    else
        echo "  ⚠ No se detectó pacman/paru/yay; omite con --no-pkgs o instala las dependencias de packages.txt manualmente."
    fi
else
    step "2/6 — Omitiendo instalación de paquetes (--no-pkgs)"
fi

# 3. Fuentes góticas e iconos Papirus-Cathedral
step "3/6 — Instalando fuentes góticas e iconos Papirus-Cathedral"
"${DOTFILES_DIR}/waybarroque/scripts/install-fonts.sh"
if [[ -d /usr/share/icons/Papirus-Dark ]]; then
    "${DOTFILES_DIR}/cathedral-rice/scripts/set-folder-color.sh" grey
else
    echo "  ⚠ /usr/share/icons/Papirus-Dark no encontrado; instala papirus-icon-theme y ejecuta cathedral-rice/scripts/set-folder-color.sh."
fi

# 4. Compilar plugin 3D Hypr-chrome-border para la versión instalada de Hyprland
step "4/6 — Compilando plugin Hypr-chrome-border"
if [[ -d /usr/include/hyprland ]]; then
    make -C "${DOTFILES_DIR}/Hypr-chrome-border" clean
    make -C "${DOTFILES_DIR}/Hypr-chrome-border"
    echo "  ✓ hypr-chrome-border.so compilado."
else
    echo "  ⚠ Cabeceras /usr/include/hyprland no encontradas. Instala hyprland y compila con: make -C ${DOTFILES_DIR}/Hypr-chrome-border"
fi

# 5. Enlazar configuraciones de usuario
step "5/6 — Enlazando configuraciones en ~/.config y ~/.local"

# Hyprland + ecosistema
link_item "${DOTFILES_DIR}/cathedral-rice/hypr/hyprland.lua"      "${HOME}/.config/hypr/hyprland.lua"
link_item "${DOTFILES_DIR}/cathedral-rice/hyprpaper/hyprpaper.conf" "${HOME}/.config/hypr/hyprpaper.conf"
if [[ "${DOTFILES_DIR}" == "${HOME}/dotfiles" ]]; then
    link_item "${DOTFILES_DIR}/cathedral-rice/hyprlock/hyprlock.conf" "${HOME}/.config/hypr/hyprlock.conf"
else
    mkdir -p "${HOME}/.config/hypr"
    backup_if_needed "${HOME}/.config/hypr/hyprlock.conf"
    sed "s|~/dotfiles|${DOTFILES_DIR}|g" "${DOTFILES_DIR}/cathedral-rice/hyprlock/hyprlock.conf" > "${HOME}/.config/hypr/hyprlock.conf"
    echo "  ✓ ${HOME}/.config/hypr/hyprlock.conf (generado para ${DOTFILES_DIR})"
fi
link_item "${DOTFILES_DIR}/cathedral-rice/hypridle/hypridle.conf"   "${HOME}/.config/hypr/hypridle.conf"

# Waybar + Quickshell
link_item "${DOTFILES_DIR}/waybarroque/waybar"                             "${HOME}/.config/waybar"
link_item "${DOTFILES_DIR}/waybarroque/quickshell/cathedral-notifications" "${HOME}/.config/quickshell/cathedral-notifications"

# Rofi
mkdir -p "${HOME}/.config/rofi"
backup_if_needed "${HOME}/.config/rofi/config.rasi"
printf '@theme "%s/rofi-barroque/gothic-cathedral.rasi"\n' "${DOTFILES_DIR}" > "${HOME}/.config/rofi/config.rasi"
echo "  ✓ ${HOME}/.config/rofi/config.rasi"

# Terminal, shell y monitoreo
link_item "${DOTFILES_DIR}/cathedral-rice/kitty/kitty.conf"                "${HOME}/.config/kitty/kitty.conf"
link_item "${DOTFILES_DIR}/cathedral-rice/fish/config.fish"                "${HOME}/.config/fish/config.fish"
link_item "${DOTFILES_DIR}/cathedral-rice/fastfetch"                       "${HOME}/.config/fastfetch"
link_item "${DOTFILES_DIR}/cathedral-rice/btop/btop.conf"                  "${HOME}/.config/btop/btop.conf"
link_item "${DOTFILES_DIR}/cathedral-rice/btop/themes/cathedral-gothic.theme" "${HOME}/.config/btop/themes/cathedral-gothic.theme"

# GTK 3 / GTK 4
link_item "${DOTFILES_DIR}/cathedral-rice/gtk/gtk-3.0/settings.ini" "${HOME}/.config/gtk-3.0/settings.ini"
link_item "${DOTFILES_DIR}/cathedral-rice/gtk/gtk-3.0/gtk.css"      "${HOME}/.config/gtk-3.0/gtk.css"
link_item "${DOTFILES_DIR}/cathedral-rice/gtk/gtk-4.0/settings.ini" "${HOME}/.config/gtk-4.0/settings.ini"
link_item "${DOTFILES_DIR}/cathedral-rice/gtk/gtk-4.0/gtk.css"      "${HOME}/.config/gtk-4.0/gtk.css"

# Qt5ct / Qt6ct
link_item "${DOTFILES_DIR}/cathedral-rice/qt6ct/colors/cathedral-gothic.conf" "${HOME}/.config/qt5ct/colors/cathedral-gothic.conf"
link_item "${DOTFILES_DIR}/cathedral-rice/qt6ct/colors/cathedral-gothic.conf" "${HOME}/.config/qt6ct/colors/cathedral-gothic.conf"
write_templated_file "${DOTFILES_DIR}/cathedral-rice/qt5ct/qt5ct.conf" "${HOME}/.config/qt5ct/qt5ct.conf"
write_templated_file "${DOTFILES_DIR}/cathedral-rice/qt6ct/qt6ct.conf" "${HOME}/.config/qt6ct/qt6ct.conf"

# Cursor por defecto
link_item "${DOTFILES_DIR}/cathedral-rice/icons/default/index.theme" "${HOME}/.local/share/icons/default/index.theme"

# Preferencias GTK en gsettings (si está disponible)
if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Cathedral' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface font-name 'EB Garamond 11' 2>/dev/null || true
fi

# 6. Sincronizar suite Liquid Chrome 3D
step "6/6 — Compilando renderizadores 3D y aplicando acabado '${STYLE}'"
SYNC_FLAGS=()
if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    SYNC_FLAGS+=(--no-reload)
fi

if [[ "${ALL_STYLES}" -eq 1 ]]; then
    "${DOTFILES_DIR}/scripts/set-chrome-style.sh" --all --no-reload
fi
"${DOTFILES_DIR}/scripts/set-chrome-style.sh" "${STYLE}" "${SYNC_FLAGS[@]}"

# Opcionales
if [[ "${INSTALL_EXTRAS}" -eq 1 ]]; then
    step "Extras — Aplicando temas de Code-OSS y Firefox"
    link_item "${DOTFILES_DIR}/cathedral-rice/code-oss/settings.json" "${HOME}/.config/Code - OSS/User/settings.json"

    FF_BASE="${HOME}/.mozilla/firefox"
    if [[ -d "${FF_BASE}" ]]; then
        FF_PROFILE="$(find "${FF_BASE}" -maxdepth 1 -type d \( -name '*.default-release' -o -name '*.default' \) | head -n 1 || true)"
        if [[ -n "${FF_PROFILE}" ]]; then
            link_item "${DOTFILES_DIR}/cathedral-rice/firefox/user.js" "${FF_PROFILE}/user.js"
            link_item "${DOTFILES_DIR}/cathedral-rice/firefox/chrome"  "${FF_PROFILE}/chrome"
        else
            echo "  ⚠ No se encontró un perfil de Firefox en ${FF_BASE}. Abre Firefox una vez y vuelve a correr --extras."
        fi
    fi
fi

if [[ "${INSTALL_SDDM}" -eq 1 ]]; then
    step "Opcional — Instalando pantalla de login SDDM Cathedral Chrome"
    "${DOTFILES_DIR}/cathedral-rice/sddm/install-sddm.sh"
fi

if [[ "${INSTALL_SYSTEM}" -eq 1 ]]; then
    step "Opcional — Aplicando configuración de sistema, gaming y GRUB (sudo)"
    sudo "${DOTFILES_DIR}/cathedral-rice/system-setup/apply-root.sh"
fi

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ Instalación completada — hyper-spikes (${STYLE})"
echo "═══════════════════════════════════════════════════════════════"
echo "  • Cambia de acabado en vivo con:  Super + Shift + T"
echo "    o desde terminal:               ${DOTFILES_DIR}/scripts/set-chrome-style.sh <estilo>"
echo "  • Revisa monitor y variables NVIDIA en:"
echo "    ${DOTFILES_DIR}/cathedral-rice/hypr/hyprland.lua"
echo "  • Si aún no estás en Hyprland, inicia sesión en Hyprland para ver el rice completo."
