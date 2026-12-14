#!/usr/bin/env bash
# Master Liquid-Chrome Suite Style Synchronizer
# Synchronizes ALL 7 components together:
#   1. Hypr-chrome-border  (3D liquid-chrome window borders)
#   2. Hyprpaper           (metallic color-graded desktop wallpaper)
#   3. Waybar              (floating liquid-chrome islands + accent theme.css)
#   4. Quickshell          (notifications, notification center, clock, power & volume OSD)
#   5. Rofi                (cathedral liquid-chrome launcher + menu)
#   6. Hyprlock            (3D liquid-chrome lockscreen ornaments + graded lock wallpaper)
#   7. SDDM                (Qt6/QML liquid-chrome cathedral login greeter + graded wallpaper)
#
# Usage:
#   ./set-chrome-style.sh <chrome|dark_chrome|bordeaux|gold|cyber_pink|iridescent|aubergine|dark_sapphire> [--force] [--no-reload] [--skip-border]
#   ./set-chrome-style.sh --all [--force]   # Pre-render and cache all 8 styles across the entire suite

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SUITE_SRC="${DOTFILES_DIR}/scripts/render-chrome-suite.cpp"
SUITE_BIN="${DOTFILES_DIR}/scripts/render-chrome-suite"
GRADE_SRC="${DOTFILES_DIR}/scripts/grade-wallpapers.cpp"
GRADE_BIN="${DOTFILES_DIR}/scripts/grade-wallpapers"

BORDER_DIR="${DOTFILES_DIR}/Hypr-chrome-border"
WAYBAR_SCRIPT="${DOTFILES_DIR}/waybarroque/scripts/set-style.sh"
QS_DIR="${DOTFILES_DIR}/waybarroque/quickshell/cathedral-notifications"
ROFI_DIR="${DOTFILES_DIR}/rofi-barroque"
HYPRLOCK_DIR="${DOTFILES_DIR}/cathedral-rice/hyprlock"
HYPRPAPER_DIR="${DOTFILES_DIR}/cathedral-rice/hyprpaper"
IMG_THEMES_DIR="${DOTFILES_DIR}/img/themes"
SDDM_DIR="${DOTFILES_DIR}/cathedral-rice/sddm/cathedral-chrome"
SDDM_SYS_DIR="/usr/share/sddm/themes/cathedral-chrome"

STYLE=""
FORCE=0
RELOAD=1
SKIP_BORDER=0
RENDER_ALL=0

for arg in "$@"; do
  case "${arg}" in
    --force|-f)      FORCE=1 ;;
    --no-reload)     RELOAD=0 ;;
    --skip-border)   SKIP_BORDER=1 ;;
    --all)           RENDER_ALL=1 ;;
    -h|--help)
      echo "Uso: $0 <chrome|dark_chrome|bordeaux|gold|cyber_pink|iridescent|aubergine|dark_sapphire> [--force] [--no-reload] [--skip-border]"
      echo "     $0 --all [--force]"
      exit 0
      ;;
    *)
      if [[ -z "${STYLE}" ]]; then
        STYLE="${arg}"
      fi
      ;;
  esac
done

normalize_style() {
  case "${1}" in
    chrome)                         echo "chrome" ;;
    dark_chrome|dark-chrome|dark)   echo "dark_chrome" ;;
    bordeaux|bordeaux_velvet|wine)  echo "bordeaux" ;;
    gold|oro)                       echo "gold" ;;
    cyber_pink|cyber-pink|pink)     echo "cyber_pink" ;;
    iridescent|holo|rainbow)        echo "iridescent" ;;
    aubergine|aubergine_velvet|berenjena|purple|morado|violet) echo "aubergine" ;;
    dark_sapphire|dark-sapphire|sapphire|zafiro|blue|azul)     echo "dark_sapphire" ;;
    *)
      echo "Estilo desconocido: '${1}'. Opciones: chrome, dark_chrome, bordeaux, gold, cyber_pink, iridescent, aubergine, dark_sapphire" >&2
      exit 1
      ;;
  esac
}

ensure_suite_renderer() {
  if [[ ! -x "${SUITE_BIN}" || "${SUITE_SRC}" -nt "${SUITE_BIN}" ]]; then
    echo "✠ Compilando renderizador 3D Liquid Chrome (Quickshell / Rofi / Hyprlock)..."
    g++ -O3 -std=c++17 -fopenmp "${SUITE_SRC}" $(pkg-config --cflags --libs cairo) -o "${SUITE_BIN}"
  fi
}

ensure_wallpaper_grader() {
  if [[ ! -x "${GRADE_BIN}" || "${GRADE_SRC}" -nt "${GRADE_BIN}" ]]; then
    echo "✠ Compilando gradador metálico de fondos..."
    g++ -O3 -std=c++17 -fopenmp "${GRADE_SRC}" $(pkg-config --cflags --libs cairo) -o "${GRADE_BIN}"
  fi
}

# ---- 0. Wallpapers (Hyprpaper + Lockscreen source) ----
sync_wallpaper() {
  local st="$1"
  local out_dir="${IMG_THEMES_DIR}/${st}"
  local src_dir="${IMG_THEMES_DIR}/_src"
  local desk_wp="${out_dir}/desktop.png"
  local lock_wp="${out_dir}/lock.png"

  if [[ "${FORCE}" -eq 1 || ! -f "${desk_wp}" || ! -f "${lock_wp}" ]]; then
    ensure_wallpaper_grader
    mkdir -p "${src_dir}" "${out_dir}"
    if [[ ! -f "${src_dir}/desktop.png" && -f "${DOTFILES_DIR}/img/w.jpg" ]]; then
      ffmpeg -y -loglevel error -i "${DOTFILES_DIR}/img/w.jpg" "${src_dir}/desktop.png"
    fi
    if [[ ! -f "${src_dir}/lock.png" && -f "${DOTFILES_DIR}/img/m.jpg" ]]; then
      ffmpeg -y -loglevel error -i "${DOTFILES_DIR}/img/m.jpg" "${src_dir}/lock.png"
    fi
    echo "✠ Generando fondos metálicos (${st})..."
    [[ -f "${src_dir}/desktop.png" ]] && "${GRADE_BIN}" --in "${src_dir}/desktop.png" --out "${desk_wp}" --style "${st}"
    [[ -f "${src_dir}/lock.png" ]]    && "${GRADE_BIN}" --in "${src_dir}/lock.png"    --out "${lock_wp}" --style "${st}"
  fi

  # Update Hyprpaper config (persistent across restarts)
  cat > "${HYPRPAPER_DIR}/hyprpaper.conf" <<EOF
# Cathedral Gothic — Hyprpaper 0.8+ configuration (active finish: ${st})
splash = false

wallpaper {
    monitor =
    path = ${desk_wp}
    fit_mode = cover
}
EOF

  local user_hp="${HOME}/.config/hypr/hyprpaper.conf"
  if [[ -f "${user_hp}" && ! -L "${user_hp}" ]]; then
    cp -f "${HYPRPAPER_DIR}/hyprpaper.conf" "${user_hp}"
  fi

  # Apply live in Hyprpaper 0.8+ (falls back gracefully to legacy preload or restart)
  if [[ "${RELOAD}" -eq 1 && -f "${desk_wp}" ]]; then
    if ! hyprctl hyprpaper wallpaper ",${desk_wp},cover" >/dev/null 2>&1; then
      hyprctl hyprpaper preload "${desk_wp}" >/dev/null 2>&1 || true
      hyprctl hyprpaper wallpaper ",${desk_wp}" >/dev/null 2>&1 || true
    fi
  fi
}

# ---- 1. Hypr-chrome-border ----
sync_border() {
  local st="$1"
  local cache_dir="${BORDER_DIR}/assets_cache/${st}"
  local live_dir="${BORDER_DIR}/assets"
  mkdir -p "${cache_dir}" "${live_dir}"

  if [[ "${SKIP_BORDER}" -eq 1 ]]; then
    # Only cache from live assets/ when called for a single style by Hypr-chrome-border Makefile
    if [[ "${RENDER_ALL}" -eq 0 && -f "${live_dir}/tl.png" ]]; then
      cp -f "${live_dir}"/*.png "${cache_dir}/" 2>/dev/null || true
    fi
    return 0
  fi

  if [[ "${FORCE}" -eq 1 || ! -f "${cache_dir}/tl.png" || ! -f "${cache_dir}/top_norm.png" ]]; then
    local bin="${BORDER_DIR}/tools/render_chrome_3d"
    local src="${BORDER_DIR}/tools/render_chrome_3d.cpp"
    if [[ ! -x "${bin}" || "${src}" -nt "${bin}" ]]; then
      echo "✠ Compilando renderizador 3D de Hypr-chrome-border..."
      g++ -std=c++20 -O3 -fopenmp "${src}" -o "${bin}" -lcairo
    fi
    echo "✠ Renderizando bordes de ventana 3D (${st})..."
    "${bin}" --out "${cache_dir}" --style "${st}" --scale 2 --ssaa 3
  fi

  cp -f "${cache_dir}"/*.png "${live_dir}/"
  touch "${live_dir}/right.png"
  if [[ "${RELOAD}" -eq 1 ]]; then
    hyprctl keyword plugin:chrome_border:assets_dir "${live_dir}" >/dev/null 2>&1 || true
  fi
}

# ---- 2. Waybar ----
sync_waybar() {
  local st="$1"
  local flags=(--local)
  [[ "${FORCE}" -eq 1 ]] && flags+=(--force)
  [[ "${RELOAD}" -eq 0 ]] && flags+=(--no-reload)
  CHROME_SUITE_SYNCING=1 "${WAYBAR_SCRIPT}" "${st}" "${flags[@]}"
}

# ---- 3. Quickshell ----
sync_quickshell() {
  local st="$1"
  local out_dir="${QS_DIR}/assets/themes/${st}"
  if [[ "${FORCE}" -eq 1 || ! -f "${out_dir}/card-frame.png" || ! -f "${out_dir}/notif-medallion.png" || ! -f "${out_dir}/osd-frame.png" ]]; then
    ensure_suite_renderer
    echo "✠ Renderizando assets 3D de Quickshell (${st})..."
    "${SUITE_BIN}" --target quickshell --out "${out_dir}" --style "${st}" --scale 2 --ssaa 2
  fi

  printf '%s\n' "${st}" > "${QS_DIR}/assets/current-style.txt"

  # If user installed Quickshell as a copy instead of symlink, sync theme assets + marker
  local cfg_qs="${HOME}/.config/quickshell/cathedral-notifications"
  if [[ -d "${cfg_qs}" && ! -L "${cfg_qs}" ]]; then
    local real_cfg real_repo
    real_cfg="$(realpath "${cfg_qs}" 2>/dev/null || echo "${cfg_qs}")"
    real_repo="$(realpath "${QS_DIR}" 2>/dev/null || echo "${QS_DIR}")"
    if [[ "${real_cfg}" != "${real_repo}" ]]; then
      mkdir -p "${cfg_qs}/assets/themes/${st}"
      cp -f "${out_dir}"/*.png "${cfg_qs}/assets/themes/${st}/"
      printf '%s\n' "${st}" > "${cfg_qs}/assets/current-style.txt"
    fi
  fi

  if [[ "${RELOAD}" -eq 1 ]]; then
    quickshell ipc -c cathedral-notifications call theme setStyle "${st}" >/dev/null 2>&1 || \
      quickshell ipc -p "${QS_DIR}" call theme setStyle "${st}" >/dev/null 2>&1 || true
  fi
}

# ---- 4. Rofi ----
write_rofi_theme() {
  local st="$1"
  local theme_dir="${ROFI_DIR}/assets/themes/${st}"
  local fg_primary fg_selected fg_muted fg_silver fg_urgent accent msg_border msg_bg

  case "${st}" in
    chrome)
      fg_primary="#d8d6e0"; fg_selected="#f5f3fa"; fg_muted="#9490a0"; fg_silver="#c2c0ce"
      fg_urgent="#e85a62"; accent="#9e2028"; msg_border="#7c2830"; msg_bg="rgba(20, 10, 14, 88%)" ;;
    dark_chrome)
      fg_primary="#c4c8d6"; fg_selected="#eef0f8"; fg_muted="#7e8496"; fg_silver="#9ea4b6"
      fg_urgent="#dc5660"; accent="#841c24"; msg_border="#5a2630"; msg_bg="rgba(14, 14, 18, 90%)" ;;
    bordeaux)
      fg_primary="#e0c8cc"; fg_selected="#faf0f2"; fg_muted="#a4848a"; fg_silver="#cfaab0"
      fg_urgent="#ef8a94"; accent="#7a202a"; msg_border="#8e3a42"; msg_bg="rgba(26, 10, 14, 90%)" ;;
    gold)
      fg_primary="#e6d9be"; fg_selected="#fdf7e8"; fg_muted="#a49474"; fg_silver="#d8bf88"
      fg_urgent="#f5cf72"; accent="#8e641c"; msg_border="#b48c3e"; msg_bg="rgba(22, 16, 8, 90%)" ;;
    cyber_pink)
      fg_primary="#e6c4dc"; fg_selected="#fff0fa"; fg_muted="#a67e9c"; fg_silver="#d9a0c8"
      fg_urgent="#ff72c4"; accent="#a81c6a"; msg_border="#c23c8a"; msg_bg="rgba(26, 10, 22, 90%)" ;;
    iridescent)
      fg_primary="#d2d6ee"; fg_selected="#f4f6ff"; fg_muted="#8c92b4"; fg_silver="#b4b8de"
      fg_urgent="#7de8ff"; accent="#5a36b8"; msg_border="#7c76c8"; msg_bg="rgba(16, 12, 28, 90%)" ;;
    aubergine)
      fg_primary="#d6c2d8"; fg_selected="#f4eaf6"; fg_muted="#947898"; fg_silver="#bfa4c2"
      fg_urgent="#c67ec8"; accent="#5a245c"; msg_border="#6e3470"; msg_bg="rgba(22, 10, 24, 90%)" ;;
    dark_sapphire)
      fg_primary="#bfd0e8"; fg_selected="#e8f0fc"; fg_muted="#738ab0"; fg_silver="#9ab2d6"
      fg_urgent="#6c9ef0"; accent="#143c8c"; msg_border="#254c96"; msg_bg="rgba(6, 16, 40, 90%)" ;;
  esac

  cat > "${ROFI_DIR}/theme.rasi" <<EOF
/* Auto-generated by scripts/set-chrome-style.sh — active finish: ${st} */

* {
    fg-primary:             ${fg_primary};
    fg-selected:            ${fg_selected};
    fg-muted:               ${fg_muted};
    fg-silver:              ${fg_silver};
    fg-urgent:              ${fg_urgent};
    crimson-accent:         ${accent};
}

window {
    background-image:       url("${theme_dir}/window-bg.png", both);
}

inputbar {
    background-image:       url("${theme_dir}/inputbar-bg.png", both);
}

textbox-divider-top {
    background-image:       url("${theme_dir}/divider-top.png", both);
}

textbox-divider-bottom {
    background-image:       url("${theme_dir}/divider-bottom.png", both);
}

element selected.normal,
element selected.active {
    background-image:       url("${theme_dir}/selected-bg.png", both);
    text-color:             @fg-selected;
}

element-text {
    highlight:              bold ${fg_selected};
}

message {
    border-color:           ${msg_border};
    background-color:       ${msg_bg};
}
EOF
}

sync_rofi() {
  local st="$1"
  local out_dir="${ROFI_DIR}/assets/themes/${st}"
  if [[ "${FORCE}" -eq 1 || ! -f "${out_dir}/window-bg.png" || ! -f "${out_dir}/selected-bg.png" ]]; then
    ensure_suite_renderer
    echo "✠ Renderizando assets 3D de Rofi (${st})..."
    "${SUITE_BIN}" --target rofi --out "${out_dir}" --style "${st}" --ssaa 2 \
      --backdrop "${ROFI_DIR}/assets/cathedral-raw.png"
  fi
  write_rofi_theme "${st}"
}

# ---- 5. Hyprlock ----
write_hyprlock_theme() {
  local st="$1"
  local theme_dir="${HYPRLOCK_DIR}/assets/themes/${st}"
  local fg_bright fg_muted fg_dim accent_a accent_b check_a check_b fail_a fail_b placeholder_hex fail_hex caps_col

  case "${st}" in
    chrome)
      fg_bright="rgba(242, 240, 248, 0.96)"; fg_muted="rgba(188, 184, 198, 0.88)"; fg_dim="rgba(154, 150, 166, 0.68)"
      accent_a="rgba(218, 222, 236, 0.65)"; accent_b="rgba(178, 34, 42, 0.80)"
      check_a="rgba(232, 236, 248, 0.92)"; check_b="rgba(226, 186, 94, 0.88)"
      fail_a="rgba(232, 74, 84, 0.96)"; fail_b="rgba(136, 22, 30, 0.96)"
      placeholder_hex="9b96a8"; fail_hex="e85a62"; caps_col="rgba(226, 186, 94, 0.92)" ;;
    dark_chrome)
      fg_bright="rgba(230, 232, 242, 0.95)"; fg_muted="rgba(162, 168, 184, 0.86)"; fg_dim="rgba(128, 134, 150, 0.66)"
      accent_a="rgba(148, 156, 176, 0.60)"; accent_b="rgba(156, 28, 36, 0.78)"
      check_a="rgba(196, 204, 222, 0.90)"; check_b="rgba(200, 168, 98, 0.86)"
      fail_a="rgba(220, 68, 78, 0.96)"; fail_b="rgba(116, 20, 28, 0.96)"
      placeholder_hex="848a9c"; fail_hex="dc5660"; caps_col="rgba(200, 168, 98, 0.90)" ;;
    bordeaux)
      fg_bright="rgba(246, 230, 232, 0.96)"; fg_muted="rgba(206, 174, 180, 0.88)"; fg_dim="rgba(164, 130, 136, 0.68)"
      accent_a="rgba(198, 92, 102, 0.72)"; accent_b="rgba(100, 32, 37, 0.92)"
      check_a="rgba(240, 182, 188, 0.92)"; check_b="rgba(168, 50, 61, 0.90)"
      fail_a="rgba(239, 102, 114, 0.96)"; fail_b="rgba(120, 24, 34, 0.96)"
      placeholder_hex="a4848a"; fail_hex="ef8a94"; caps_col="rgba(236, 166, 174, 0.92)" ;;
    gold)
      fg_bright="rgba(251, 244, 226, 0.96)"; fg_muted="rgba(218, 198, 154, 0.88)"; fg_dim="rgba(170, 152, 114, 0.68)"
      accent_a="rgba(245, 207, 114, 0.78)"; accent_b="rgba(152, 104, 28, 0.88)"
      check_a="rgba(255, 234, 168, 0.94)"; check_b="rgba(214, 163, 62, 0.92)"
      fail_a="rgba(232, 82, 74, 0.96)"; fail_b="rgba(148, 36, 28, 0.96)"
      placeholder_hex="a89674"; fail_hex="f27468"; caps_col="rgba(255, 224, 134, 0.94)" ;;
    cyber_pink)
      fg_bright="rgba(252, 236, 246, 0.96)"; fg_muted="rgba(214, 172, 202, 0.88)"; fg_dim="rgba(166, 126, 156, 0.68)"
      accent_a="rgba(255, 102, 196, 0.82)"; accent_b="rgba(56, 214, 245, 0.78)"
      check_a="rgba(110, 231, 255, 0.94)"; check_b="rgba(230, 50, 146, 0.92)"
      fail_a="rgba(255, 62, 122, 0.96)"; fail_b="rgba(146, 18, 72, 0.96)"
      placeholder_hex="a880a0"; fail_hex="ff72c4"; caps_col="rgba(110, 231, 255, 0.94)" ;;
    iridescent)
      fg_bright="rgba(240, 242, 255, 0.96)"; fg_muted="rgba(186, 192, 226, 0.88)"; fg_dim="rgba(140, 146, 180, 0.68)"
      accent_a="rgba(125, 232, 255, 0.80)"; accent_b="rgba(142, 92, 255, 0.84)"
      check_a="rgba(125, 232, 255, 0.94)"; check_b="rgba(182, 148, 255, 0.92)"
      fail_a="rgba(245, 86, 128, 0.96)"; fail_b="rgba(132, 34, 118, 0.96)"
      placeholder_hex="8e94b8"; fail_hex="ff7ea6"; caps_col="rgba(125, 232, 255, 0.94)" ;;
    aubergine)
      fg_bright="rgba(240, 228, 242, 0.96)"; fg_muted="rgba(196, 174, 198, 0.88)"; fg_dim="rgba(146, 120, 150, 0.68)"
      accent_a="rgba(154, 78, 158, 0.78)"; accent_b="rgba(49, 20, 50, 0.94)"
      check_a="rgba(204, 146, 208, 0.94)"; check_b="rgba(125, 52, 128, 0.92)"
      fail_a="rgba(232, 92, 128, 0.96)"; fail_b="rgba(116, 24, 62, 0.96)"
      placeholder_hex="947898"; fail_hex="e47e9e"; caps_col="rgba(207, 160, 210, 0.94)" ;;
    dark_sapphire)
      fg_bright="rgba(228, 236, 248, 0.96)"; fg_muted="rgba(168, 188, 220, 0.88)"; fg_dim="rgba(115, 138, 176, 0.68)"
      accent_a="rgba(68, 126, 224, 0.78)"; accent_b="rgba(8, 37, 103, 0.94)"
      check_a="rgba(126, 174, 245, 0.94)"; check_b="rgba(30, 82, 184, 0.92)"
      fail_a="rgba(232, 82, 96, 0.96)"; fail_b="rgba(122, 26, 46, 0.96)"
      placeholder_hex="738ab0"; fail_hex="ef7c88"; caps_col="rgba(140, 182, 245, 0.94)" ;;
  esac

  cat > "${HYPRLOCK_DIR}/theme.conf" <<EOF
# Auto-generated by scripts/set-chrome-style.sh — active finish: ${st}
\$chrome_theme    = ${theme_dir}
\$lock_wallpaper  = ${IMG_THEMES_DIR}/${st}/lock.png
\$fg_bright       = ${fg_bright}
\$fg_muted        = ${fg_muted}
\$fg_dim          = ${fg_dim}
\$accent_a        = ${accent_a}
\$accent_b        = ${accent_b}
\$check_a         = ${check_a}
\$check_b         = ${check_b}
\$fail_a          = ${fail_a}
\$fail_b          = ${fail_b}
\$placeholder_hex = ${placeholder_hex}
\$fail_hex        = ${fail_hex}
\$caps_col        = ${caps_col}
EOF
}

sync_hyprlock() {
  local st="$1"
  local out_dir="${HYPRLOCK_DIR}/assets/themes/${st}"
  if [[ "${FORCE}" -eq 1 || ! -f "${out_dir}/crest.png" || ! -f "${out_dir}/input-frame.png" ]]; then
    ensure_suite_renderer
    echo "✠ Renderizando assets 3D de Hyprlock (${st})..."
    "${SUITE_BIN}" --target hyprlock --out "${out_dir}" --style "${st}" --scale 2 --ssaa 2
  fi
  write_hyprlock_theme "${st}"

  # If ~/.config/hypr/hyprlock.conf is a separate copy (not symlink), keep it synced
  local user_hl="${HOME}/.config/hypr/hyprlock.conf"
  if [[ -f "${user_hl}" && ! -L "${user_hl}" ]]; then
    cp -f "${HYPRLOCK_DIR}/hyprlock.conf" "${user_hl}"
  fi
}

# ---- 6. SDDM Greeter ----
write_sddm_theme_conf() {
  local st="$1"
  local target_conf="$2"
  cat > "${target_conf}" <<EOF
[General]
# Auto-synced by scripts/set-chrome-style.sh — active finish: ${st}
Style=${st}
Background=assets/themes/${st}/wallpaper.png
FontDisplay=Cinzel
FontBody=Cormorant Garamond
FontInput=EB Garamond
FontIcon=MesloLGS Nerd Font
BlurStrength=0.45
EOF
}

sync_sddm() {
  local st="$1"
  local out_dir="${SDDM_DIR}/assets/themes/${st}"
  mkdir -p "${out_dir}"

  # Copy style-matched lock wallpaper into self-contained SDDM theme folder
  if [[ -f "${IMG_THEMES_DIR}/${st}/lock.png" ]]; then
    cp -f "${IMG_THEMES_DIR}/${st}/lock.png" "${out_dir}/wallpaper.png"
  elif [[ -f "${DOTFILES_DIR}/img/m.jpg" ]]; then
    cp -f "${DOTFILES_DIR}/img/m.jpg" "${SDDM_DIR}/assets/wallpaper.jpg"
  fi

  # Reuse freshly rendered 3D Liquid-Chrome assets from Hyprlock + Quickshell (zero extra render time!)
  cp -f \
    "${HYPRLOCK_DIR}/assets/themes/${st}/crest.png" \
    "${HYPRLOCK_DIR}/assets/themes/${st}/divider.png" \
    "${HYPRLOCK_DIR}/assets/themes/${st}/input-frame.png" \
    "${QS_DIR}/assets/themes/${st}/card-frame.png" \
    "${QS_DIR}/assets/themes/${st}/button-frame.png" \
    "${QS_DIR}/assets/themes/${st}/button-frame-hover.png" \
    "${out_dir}/"

  write_sddm_theme_conf "${st}" "${SDDM_DIR}/theme.conf"

  # Live-sync into installed /usr/share/sddm/themes/cathedral-chrome if writable (set up by install-sddm.sh)
  if [[ -d "${SDDM_SYS_DIR}" && -w "${SDDM_SYS_DIR}" ]]; then
    mkdir -p "${SDDM_SYS_DIR}/assets/themes/${st}"
    cp -f "${out_dir}"/*.png "${SDDM_SYS_DIR}/assets/themes/${st}/"
    write_sddm_theme_conf "${st}" "${SDDM_SYS_DIR}/theme.conf"
    chmod -R a+rX "${SDDM_SYS_DIR}/assets/themes/${st}" "${SDDM_SYS_DIR}/theme.conf" 2>/dev/null || true
  fi
}

apply_all_components() {
  local st="$1"
  echo "═══════════════════════════════════════════════════════════════"
  echo "  ✠ Liquid Chrome Suite — Aplicando acabado: ${st}"
  echo "═══════════════════════════════════════════════════════════════"
  sync_wallpaper "${st}"
  sync_border "${st}"
  sync_waybar "${st}"
  sync_quickshell "${st}"
  sync_rofi "${st}"
  sync_hyprlock "${st}"
  sync_sddm "${st}"
  printf '%s\n' "${st}" > "${DOTFILES_DIR}/.current-chrome-style"
  echo "✓ Suite completa sincronizada al estilo '${st}' (Fondos + Hypr-chrome-border + Waybar + Quickshell/OSD + Rofi + Hyprlock + SDDM)."
}

if [[ "${RENDER_ALL}" -eq 1 ]]; then
  for st in chrome dark_chrome bordeaux gold cyber_pink iridescent aubergine dark_sapphire; do
    echo "✠ Pre-cacheando suite completa para '${st}'..."
    RELOAD_PREV="${RELOAD}"
    RELOAD=0
    sync_wallpaper "${st}"
    sync_border "${st}"
    sync_waybar "${st}"
    sync_quickshell "${st}"
    sync_rofi "${st}"
    sync_hyprlock "${st}"
    sync_sddm "${st}"
    RELOAD="${RELOAD_PREV}"
  done
  if [[ -z "${STYLE}" ]]; then
    echo "✓ Los 8 estilos han sido pre-cacheados para toda la suite."
    exit 0
  fi
fi

if [[ -z "${STYLE}" ]]; then
  echo "Uso: $0 <chrome|dark_chrome|bordeaux|gold|cyber_pink|iridescent|aubergine|dark_sapphire> [--force] [--no-reload] [--skip-border]" >&2
  exit 1
fi

STYLE="$(normalize_style "${STYLE}")"
apply_all_components "${STYLE}"
