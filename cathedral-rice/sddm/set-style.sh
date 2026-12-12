#!/usr/bin/env bash
# Delegates to the global Liquid-Chrome suite synchronizer (updates SDDM + Border + Waybar + Quickshell + Rofi + Hyprlock)
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/scripts/set-chrome-style.sh" "$@"
