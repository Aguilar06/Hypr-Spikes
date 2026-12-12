#!/usr/bin/env bash
# Builds local icon theme ~/.local/share/icons/Papirus-Cathedral (inheriting Papirus-Dark)
# with recolored folders: grey (pewter silver), carmine (oxblood crimson), black, red, white.

set -euo pipefail

COLOR="${1:-grey}"
SRC_ROOT="/usr/share/icons/Papirus-Dark"
DST_ROOT="${HOME}/.local/share/icons/Papirus-Cathedral"

if [[ ! -f "${SRC_ROOT}/64x64/places/folder-${COLOR}.svg" ]]; then
    echo "Color '${COLOR}' no encontrado en ${SRC_ROOT}/64x64/places/." >&2
    echo "Opciones recomendadas: grey, carmine, black, white, red" >&2
    exit 1
fi

rm -rf "${DST_ROOT}"
mkdir -p "${DST_ROOT}"

SIZES=(16x16 22x22 24x24 32x32 48x48 64x64 96x96 128x128)
DIRS_LIST=""

for sz in "${SIZES[@]}"; do
    src_dir="${SRC_ROOT}/${sz}/places"
    [[ -d "${src_dir}" ]] || continue
    dst_dir="${DST_ROOT}/${sz}/places"
    mkdir -p "${dst_dir}"
    DIRS_LIST+="${sz}/places,"

    # Pass 1: Direct -blue symlinks (skip variant aliases like folder-blue-* / folder-bluegrey-*)
    for link in "${src_dir}"/*.svg; do
        [[ -L "${link}" ]] || continue
        name="$(basename "${link}")"
        case "${name}" in
            folder-blue*.svg|user-blue*.svg) continue ;;
        esac
        target="$(readlink "${link}")"
        if [[ "${target}" == *"-blue"* ]]; then
            new_target="${target//-blue/-${COLOR}}"
            if [[ -e "${src_dir}/${new_target}" ]]; then
                ln -s "${src_dir}/${new_target}" "${dst_dir}/${name}"
            fi
        fi
    done

    # Pass 2: Indirect symlinks pointing to names created in Pass 1 (e.g., inode-directory.svg -> folder.svg)
    for link in "${src_dir}"/*.svg; do
        [[ -L "${link}" ]] || continue
        name="$(basename "${link}")"
        [[ -e "${dst_dir}/${name}" || -L "${dst_dir}/${name}" ]] && continue
        target="$(readlink "${link}")"
        if [[ -L "${dst_dir}/${target}" ]]; then
            ln -s "${target}" "${dst_dir}/${name}"
        fi
    done
done

# Write index.theme inheriting Papirus-Dark
{
    echo "[Icon Theme]"
    echo "Name=Papirus-Cathedral"
    echo "Comment=Cathedral Gothic folder variant (${COLOR}) over Papirus-Dark"
    echo "Inherits=Papirus-Dark"
    echo "Example=folder"
    echo "Directories=${DIRS_LIST%,}"
    echo ""
    for sz in "${SIZES[@]}"; do
        [[ -d "${DST_ROOT}/${sz}/places" ]] || continue
        px="${sz%%x*}"
        echo "[${sz}/places]"
        echo "Context=Places"
        echo "Size=${px}"
        echo "Type=Fixed"
        echo ""
    done
} > "${DST_ROOT}/index.theme"

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "${DST_ROOT}" >/dev/null 2>&1 || true
fi

if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Cathedral' 2>/dev/null || true
fi

echo "✓ Papirus-Cathedral generado con carpetas '${COLOR}' en ${DST_ROOT}"
