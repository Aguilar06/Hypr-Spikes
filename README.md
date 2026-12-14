<div align="center">

# ✠ hyper-spikes

**Hyprland Rice gótico-barroco para Arch / CachyOS**

Un escritorio oscuro con bordes metálicos 3D, barra flotante y 8 acabados Liquid Chrome sincronizados en vivo en toda la suite.

![OS](https://img.shields.io/badge/Arch_%2F_CachyOS-0a090d?style=flat-square&logo=archlinux&logoColor=d8d0ca)
![WM](https://img.shields.io/badge/Hyprland-0.57%2B_(Lua)-7a1c24?style=flat-square&logo=hyprland&logoColor=f5efec)
![Styles](https://img.shields.io/badge/Acabados-8_Liquid_Chrome-1c1824?style=flat-square)
![License](https://img.shields.io/badge/Licencia-MIT-3a3541?style=flat-square)

<br>

![Escritorio hyper-spikes — acabado Bordeaux](ss/desktop.png)

</div>

---

## Instalación rápida

> Requisitos: **Arch Linux** o **CachyOS** con **Hyprland 0.57+** (soporte de configuración Lua).  
> El instalador crea respaldos automáticos (`.bak-*`) antes de tocar cualquier archivo en `~/.config`.

```bash
git clone --recurse-submodules https://github.com/Aguilar06/Hypr-Spikes.git ~/hyper-spikes
cd ~/hyper-spikes
./install.sh
```

Con esos 3 comandos se instalan los paquetes (`packages.txt`), fuentes góticas (`Cinzel`, `Cormorant Garamond`, `EB Garamond`), iconos `Papirus-Cathedral`, se compila el plugin 3D `Hypr-chrome-border`, se enlazan todas las configuraciones (incluyendo Hyprland, Kitty, Fish y Fastfetch) y se aplica el acabado metálico.

### Opciones del instalador

| Flag | Qué hace |
| :--- | :--- |
| `--style <nombre>` | Elige el acabado inicial (ej. `./install.sh --style aubergine`) |
| `--all-styles` | Pre-renderiza los 8 acabados desde la instalación |
| `--no-pkgs` | Omite la instalación de paquetes con `pacman` / `paru` / `yay` |
| `--extras` | Aplica también los temas de **Firefox** (`userChrome.css`) y **Code-OSS** |
| `--sddm` | Instala y habilita la pantalla de inicio **SDDM** (Wayland + Qt6) |
| `--system` | Aplica ajustes opcionales de gaming, BBR, GameMode y tema **GRUB** (`sudo`) |

---

## 8 acabados Liquid Chrome (en vivo)

Un solo comando —o el selector visual **`Super + Shift + T`**— sincroniza simultáneamente los **7 componentes**: bordes de ventana 3D, fondos de pantalla, Waybar, Quickshell (notificaciones/OSD), Rofi, Hyprlock y SDDM.

![Galería de los 8 acabados Liquid Chrome de hyper-spikes](ss/styles-gallery.png)

```bash
./scripts/set-chrome-style.sh bordeaux
# Opciones: chrome | dark_chrome | bordeaux | gold | cyber_pink | iridescent | aubergine | dark_sapphire
```

---

## Qué incluye

| Componente | Herramienta / Módulo | Descripción |
| :--- | :--- | :--- |
| **Window Manager** | `Hyprland` ([`hyprland.lua`](cathedral-rice/hypr/hyprland.lua)) | Config en Lua con blur, opacidad y reglas de rendimiento para juegos |
| **Bordes 3D** | [`Hypr-chrome-border`](https://github.com/Aguilar06/Hypr-chrome-border) | Plugin nativo con marcos de espinas metálicas 3D |
| **Barra y OSD** | [`waybarroque`](https://github.com/Aguilar06/waybarroque) | Islas flotantes en Waybar + notificaciones, reloj y OSD en Quickshell |
| **Lanzador** | [`rofi-barroque`](https://github.com/Aguilar06/rofi-barroque) | Lanzador de apps, menú rápido, selector de ventanas y energía |
| **Bloqueo y Login** | `Hyprlock` · `Hypridle` · `SDDM` | Pantalla de bloqueo y greeter Wayland sincronizados con el acabado activo |
| **Terminal y Fetch** | `Kitty` · `Fish` · [`Fastfetch`](cathedral-rice/fastfetch/config.jsonc) · `Btop` | Paleta obsidiana/carmesí, prompt gótico, logo en Kitty y telemetría |
| **Apps y Sistema** | `GTK 3/4` · `Qt5/6ct` · `Firefox` · `Code-OSS` | Tema oscuro uniforme con iconos `Papirus-Cathedral` y cursor `Bibata` |

---

<details>
<summary><strong>Atajos principales (Hyprland)</strong></summary>

<br>

| Atajo | Acción |
| :--- | :--- |
| `Super + Enter` | Terminal (`kitty`) |
| `Super + Space` | Lanzador de aplicaciones (`rofi-barroque`) |
| `Super + Shift + Space` | Menú gótico rápido (apps, estilos, energía) |
| `Super + Shift + T` | Selector visual de acabados Liquid Chrome |
| `Super + Tab` | Cambiador de ventanas |
| `Super + E` / `Super + B` | Gestor de archivos (`thunar`) / Navegador (`firefox`) |
| `Super + N` / `Super + Shift + N` | Centro de notificaciones / No molestar |
| `Super + Shift + S` / `Super + Ctrl + S` | Captura de región / Captura con anotación (`satty`) |
| `Super + Shift + V` | Historial del portapapeles (`cliphist`) |
| `Super + L` | Bloquear pantalla (`hyprlock`) |
| `Super + Q` / `Super + F` / `Super + V` | Cerrar ventana / Pantalla completa / Flotante |
| `Super + 1..0` / `Super + Rueda` | Cambiar de escritorio |
| `Super + Shift + R` | Recargar Hyprland |

</details>

<details>
<summary><strong>Ajustes de hardware (monitor, teclado y GPU)</strong></summary>

<br>

Al replicar **hyper-spikes** en otro equipo, revisa la parte superior de [`cathedral-rice/hypr/hyprland.lua`](cathedral-rice/hypr/hyprland.lua):

- **Monitor**: viene configurado para `DP-1` a `1920x1080@239.76` (con respaldo automático para cualquier otra pantalla). Ajusta la salida/resolución según `hyprctl monitors`.
- **GPU AMD / Intel**: comenta las variables `LIBVA_DRIVER_NAME`, `NVD_BACKEND`, `__GLX_VENDOR_LIBRARY_NAME` y `__GL_SHADER_DISK_CACHE*` (están pensadas para NVIDIA).
- **Teclado**: `kb_layout` está en `"us"`. Cámbialo a `"es"` o `"latam"` si usas distribución en español.
- **Después de actualizar Hyprland**: recompila el plugin de bordes con:
  ```bash
  make -C ~/hyper-spikes/Hypr-chrome-border reload
  ```

</details>

---

<div align="center">
<sub>Hecho por <a href="https://github.com/Aguilar06">Aguilar06</a> · Licencia <a href="LICENSE">MIT</a></sub>
</div>
