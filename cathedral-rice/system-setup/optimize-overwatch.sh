#!/usr/bin/env bash
# Optimización de CPU/kernel/ZRAM/scheduler para Overwatch 2 (Ryzen 5 3600 + GTX 1660 Ti)
# Ejecutar con: sudo /home/bonga/dotfiles/cathedral-rice/system-setup/optimize-overwatch.sh

set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "Ejecuta este script con sudo:" >&2
    echo "  sudo $0" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 1/4 — Añadiendo clearcpuid=umip a GRUB (elimina ~15k trampas SIDT)"
echo "═══════════════════════════════════════════════════════════════"
if [[ -f /etc/default/grub ]]; then
    cp -n /etc/default/grub /etc/default/grub.bak-pre-umip
    if ! grep -q 'clearcpuid=umip' /etc/default/grub; then
        sed -i -E "s|^(GRUB_CMDLINE_LINUX_DEFAULT=['\"])([^'\"]*)(['\"])|\1\2 clearcpuid=umip\3|" /etc/default/grub
    fi
    grep '^GRUB_CMDLINE_LINUX_DEFAULT=' /etc/default/grub
    grub-mkconfig -o /boot/grub/grub.cfg
fi

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 2/4 — Cambiando ZRAM a compresión lz4 (4-5x menos CPU jugando)"
echo "═══════════════════════════════════════════════════════════════"
install -m 644 "${SCRIPT_DIR}/zram-generator.conf" /etc/systemd/zram-generator.conf

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 3/4 — Cambiando scheduler a scx_lavd (baja latencia en gaming)"
echo "═══════════════════════════════════════════════════════════════"
install -m 644 "${SCRIPT_DIR}/scx_loader.toml" /etc/scx_loader.toml
systemctl restart scx_loader.service || true

echo "═══════════════════════════════════════════════════════════════"
echo "  ✠ 4/4 — Actualizando /etc/gamemode.ini limpio (sin Polkit)"
echo "═══════════════════════════════════════════════════════════════"
if [[ -f "${SCRIPT_DIR}/gamemode.ini" ]]; then
    install -m 644 "${SCRIPT_DIR}/gamemode.ini" /etc/gamemode.ini
fi

echo ""
echo "✓ Listo. Reinicia el PC para aplicar clearcpuid=umip y ZRAM lz4."
echo "  · Tras reiniciar, verifica con: cat /proc/cmdline && zramctl"
echo "  · Abre 'lact' y sube el Power Limit de tu GTX 1660 Ti de 125 W a 137 W."
