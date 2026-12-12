#!/usr/bin/env bash
# Toggle the 3D Liquid-Chrome Visual Style Browser (bind to a Hyprland keybind!)
#
# Hyprland (Lua / 0.57+):
#   hl.bind("SUPER SHIFT", "T", function() hl.dsp.exec("/home/bonga/dotfiles/scripts/style-browser.sh") end)
#
# Hyprland (classic hyprland.conf):
#   bind = SUPER SHIFT, T, exec, /home/bonga/dotfiles/scripts/style-browser.sh

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QS_DIR="${DOTFILES_DIR}/waybarroque/quickshell/cathedral-notifications"

if quickshell ipc -c cathedral-notifications call styles toggle >/dev/null 2>&1; then
  exit 0
fi

if quickshell ipc -p "${QS_DIR}" call styles toggle >/dev/null 2>&1; then
  exit 0
fi

# Fallback: if Quickshell isn't running yet, launch it and open the Style Browser
nohup quickshell -c cathedral-notifications >/dev/null 2>&1 &
disown || true
sleep 0.7
quickshell ipc -c cathedral-notifications call styles open >/dev/null 2>&1 || \
  exec "${DOTFILES_DIR}/rofi-barroque/launch.sh" --styles
