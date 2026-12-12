#!/usr/bin/env bash
# Delegates to the global Liquid-Chrome suite synchronizer (updates Hyprlock + Border + Waybar + Quickshell + Rofi)
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/scripts/set-chrome-style.sh" "$@"
