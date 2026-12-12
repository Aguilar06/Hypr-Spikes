#!/usr/bin/env bash
# Cathedral Gothic + Gaming — Instalador root completo (idempotente)
# Ejecutar con: sudo /home/bonga/dotfiles/cathedral-rice/system-setup/apply-root.sh

set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "Este script debe ejecutarse con sudo:" >&2
    echo "  sudo $0" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${SUDO_USER:-bonga}"

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 1/5 — Instalando utilidades de escritorio y gaming"
echo "═══════════════════════════════════════════════════════════════"
pacman -S --needed --noconfirm \
    cliphist wl-clip-persist \
    gvfs tumbler thunar-volman thunar-archive-plugin file-roller udiskie \
    gnome-keyring \
    network-manager-applet blueman \
    satty qt5ct ddcutil brightnessctl \
    lact protonplus lutris heroic-games-launcher-bin vesktop-bin

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 2/5 — Configurando GameMode (/etc/gamemode.ini) y systemd-oomd"
echo "═══════════════════════════════════════════════════════════════"
install -m 644 "${SCRIPT_DIR}/gamemode.ini" /etc/gamemode.ini
mkdir -p /etc/systemd/oomd.conf.d
install -m 644 "${SCRIPT_DIR}/99-gaming-oomd.conf" /etc/systemd/oomd.conf.d/99-gaming.conf
systemctl reload-or-restart systemd-oomd.service || true

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 3/5 — Activando TCP BBR y módulos de kernel"
echo "═══════════════════════════════════════════════════════════════"
install -m 644 "${SCRIPT_DIR}/99-gaming-network.conf" /etc/sysctl.d/99-gaming-network.conf
printf 'tcp_bbr\n' > /etc/modules-load.d/bbr.conf
printf 'i2c-dev\n' > /etc/modules-load.d/i2c-dev.conf
modprobe tcp_bbr || true
modprobe i2c-dev || true
sysctl --system >/dev/null
if getent group i2c >/dev/null 2>&1; then
    usermod -aG i2c "${TARGET_USER}" || true
fi

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 4/5 — Habilitando servicios de rendimiento y GPU"
echo "═══════════════════════════════════════════════════════════════"
systemctl enable --now power-profiles-daemon.service
systemctl enable --now nvidia-persistenced.service
systemctl enable --now lactd.service

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 5/5 — Instalando tema GRUB Cathedral Chrome"
echo "═══════════════════════════════════════════════════════════════"
GRUB_DST="/usr/share/grub/themes/cathedral-chrome"
mkdir -p "${GRUB_DST}"
if [[ -d /usr/share/grub/themes/cachyos ]]; then
    cp -a /usr/share/grub/themes/cachyos/icons "${GRUB_DST}/" 2>/dev/null || true
    cp -f /usr/share/grub/themes/cachyos/*.pf2 "${GRUB_DST}/" 2>/dev/null || true
    cp -f /usr/share/grub/themes/cachyos/select_*.png "${GRUB_DST}/" 2>/dev/null || true
fi

BG_SRC="/home/${TARGET_USER}/dotfiles/img/themes/dark_chrome/lock.png"
if [[ -f "${BG_SRC}" ]]; then
    cp -f "${BG_SRC}" "${GRUB_DST}/background.png"
elif [[ -f /usr/share/grub/themes/cachyos/background.png ]]; then
    cp -f /usr/share/grub/themes/cachyos/background.png "${GRUB_DST}/background.png"
fi

install -m 644 "${SCRIPT_DIR}/grub-theme.txt" "${GRUB_DST}/theme.txt"
chmod -R a+rX "${GRUB_DST}"

if [[ -f /etc/default/grub ]]; then
    cp -n /etc/default/grub /etc/default/grub.bak-cathedral
    if grep -q '^GRUB_THEME=' /etc/default/grub; then
        sed -i "s|^GRUB_THEME=.*|GRUB_THEME='${GRUB_DST}/theme.txt'|" /etc/default/grub
    else
        printf "\nGRUB_THEME='%s/theme.txt'\n" "${GRUB_DST}" >> /etc/default/grub
    fi
    grub-mkconfig -o /boot/grub/grub.cfg
fi

echo ""
echo "✓ Todo aplicado a nivel de sistema."
echo "  · TCP congestion: $(sysctl -n net.ipv4.tcp_congestion_control)"
echo "  · power-profiles-daemon: $(systemctl is-active power-profiles-daemon.service)"
echo "  · nvidia-persistenced: $(systemctl is-active nvidia-persistenced.service)"
echo "  · lactd: $(systemctl is-active lactd.service)"
echo "  · Reinicia sesión (o ejecuta 'hyprctl reload') para iniciar cliphist, nm-applet, blueman y keyring."
