-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
-- HYPER-SPIKES — HYPRLAND LUA CONFIG (0.57+)              --
-- Edit monitor / NVIDIA env vars if your hardware differs --
-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --

local home     = os.getenv("HOME") or "/home/bonga"
local dotfiles = home .. "/dotfiles"
do
    local probe = io.open(home .. "/hyper-spikes/install.sh", "r")
    if probe then
        probe:close()
        dotfiles = home .. "/hyper-spikes"
    end
end


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
    output   = "DP-1",
    mode     = "1920x1080@239.76",
    position = "0x0",
    scale    = 1,
})

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})


---------------------
---- MY PROGRAMS ----
---------------------

local terminal       = "kitty"
local fileManager    = "thunar"
local menu           = dotfiles .. "/rofi-barroque/launch.sh"
local gothicMenu     = dotfiles .. "/rofi-barroque/launch.sh --menu"
local windowSwitcher = dotfiles .. "/rofi-barroque/launch.sh --window"
local screenshot     = dotfiles .. "/cathedral-rice/scripts/screenshot.sh"
local clipboard      = dotfiles .. "/cathedral-rice/scripts/clipboard.sh"
local gamemodeToggle = dotfiles .. "/cathedral-rice/scripts/gamemode-hook.sh toggle"
local styleBrowser   = dotfiles .. "/scripts/style-browser.sh"


-------------------
---- AUTOSTART ----
-------------------

-- 3D Liquid-Chrome window border plugin
hl.plugin.load(dotfiles .. "/Hypr-chrome-border/hypr-chrome-border.so")

hl.on("hyprland.start", function ()
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("waybar")
    hl.exec_cmd("quickshell -c cathedral-notifications")
    -- Utilidades de escritorio (se lanzan solo si están instaladas)
    hl.exec_cmd("sh -c 'command -v gnome-keyring-daemon >/dev/null && exec gnome-keyring-daemon --start --components=secrets,pkcs11'")
    hl.exec_cmd("sh -c 'command -v cliphist >/dev/null && exec wl-paste --type text --watch cliphist store'")
    hl.exec_cmd("sh -c 'command -v cliphist >/dev/null && exec wl-paste --type image --watch cliphist store'")
    hl.exec_cmd("sh -c 'command -v wl-clip-persist >/dev/null && exec wl-clip-persist --clipboard regular'")
    hl.exec_cmd("sh -c 'command -v udiskie >/dev/null && exec udiskie --no-tray'")
    hl.exec_cmd("sh -c 'command -v nm-applet >/dev/null && exec nm-applet --indicator'")
    hl.exec_cmd("sh -c 'command -v blueman-applet >/dev/null && exec blueman-applet'")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- NVIDIA (comenta estas líneas si usas GPU AMD o Intel)
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("__GL_SHADER_DISK_CACHE", "1")
hl.env("__GL_SHADER_DISK_CACHE_SIZE", "10737418240")
hl.env("__GL_SHADER_DISK_CACHE_SKIP_CLEANUP", "1")
hl.env("PROTON_ENABLE_NVAPI", "1")
-- Activa PROTON_USE_NTSYNC=1 por juego en Steam cuando esté probado (en Overwatch 2 puede causar bucles en carga)
-- hl.env("PROTON_USE_NTSYNC", "1")


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 20,

        border_size = 0,

        col = {
            active_border   = { colors = {"rgba(c8c8d4ee)", "rgba(7a1c24ee)"}, angle = 45 },
            inactive_border = "rgba(3a3a44aa)",
        },

        resize_on_border        = true,
        extend_border_grab_area = 15,
        hover_icon_on_border    = true,

        -- Permitir tearing en juegos competitivos que lo soliciten (regla immediate)
        allow_tearing = true,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 0.9,
        inactive_opacity = 0.5,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = true,
            size      = 5,
            passes    = 2,
            vibrancy  = 0.2,
        },
    },

    animations = {
        enabled = true,
    },

    plugin = {
        chrome_border = {
            assets_dir        = dotfiles .. "/Hypr-chrome-border/assets",
            outset            = 20,
            inset             = 24,
            corner_size       = 84,
            tile_length       = 160,
            active_only       = true,
            hide_on_maximized = false,
            floating_only     = false,
            opacity           = 1.0,
            inactive_opacity  = 0.35,
            live_shader       = false, -- Desactivado para reducir consumo de GPU en reposo (true para animación continua)
            animate_speed     = 0.35,
            shimmer_strength  = 0.55,
            tint_r            = 1.0,
            tint_g            = 0.2,
            tint_b            = 0.75,
            tint_strength     = 0.0,
        },
    },
})

-- Curvas y animaciones
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

hl.config({
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    scrolling = {
        fullscreen_on_one_column = true,
    },
})


----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        vrr                     = 2, -- VRR/G-Sync solo en pantalla completa
    },

    render = {
        direct_scanout = 2, -- Direct Scanout automático para juegos en pantalla completa
    },

    cursor = {
        no_break_fs_vrr = 2,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0,

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

hl.bind(mainMod .. " + Return",        hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q",             hl.dsp.window.close())
hl.bind(mainMod .. " + M",             hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch exit"))
hl.bind(mainMod .. " + E",             hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V",             hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + Space",         hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + SHIFT + Space", hl.dsp.exec_cmd(gothicMenu))
hl.bind(mainMod .. " + D",             hl.dsp.exec_cmd("flatpak run dev.aunetx.deezer --disable-gpu --disable-gpu-compositing"))
hl.bind(mainMod .. " + SHIFT + D",     hl.dsp.exec_cmd("vesktop --disable-gpu --disable-gpu-compositing --ozone-platform-hint=auto"))
hl.bind(mainMod .. " + SHIFT + V",     hl.dsp.exec_cmd(clipboard))
hl.bind(mainMod .. " + SHIFT + G",     hl.dsp.exec_cmd(gamemodeToggle))
hl.bind(mainMod .. " + N",             hl.dsp.exec_cmd("quickshell ipc -c cathedral-notifications call notifications toggleCenter"))
hl.bind(mainMod .. " + SHIFT + N",     hl.dsp.exec_cmd("quickshell ipc -c cathedral-notifications call notifications toggleDnd"))
hl.bind(mainMod .. " + L",             hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + P",             hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J",             hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + B",             hl.dsp.exec_cmd("firefox"))
hl.bind(mainMod .. " + SHIFT + S",     hl.dsp.exec_cmd(screenshot .. " region"))
hl.bind(mainMod .. " + CTRL + S",      hl.dsp.exec_cmd(screenshot .. " annotate"))
hl.bind(mainMod .. " + Print",         hl.dsp.exec_cmd(screenshot .. " full"))
hl.bind(mainMod .. " + SHIFT + Print", hl.dsp.exec_cmd(screenshot .. " window"))
hl.bind(mainMod .. " + Tab",           hl.dsp.exec_cmd(windowSwitcher))
hl.bind(mainMod .. " + C",             hl.dsp.exec_cmd("code"))
hl.bind(mainMod .. " + O",             hl.dsp.exec_cmd(terminal .. " -e opencode"))
hl.bind(mainMod .. " + SHIFT + T",     hl.dsp.exec_cmd(styleBrowser))

-- Mantenimiento del rice
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(mainMod .. " + CTRL + R",  hl.dsp.exec_cmd("sh -c 'pkill -x waybar 2>/dev/null || true; sleep 0.3; exec waybar'"))
hl.bind(mainMod .. " + ALT + R",   hl.dsp.exec_cmd("sh -c 'pkill -x quickshell 2>/dev/null || true; sleep 0.5; exec quickshell -c cathedral-notifications'"))

-- Foco con flechas
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Workspaces 1–10
for i = 1, 10 do
    local key = i % 10 -- 10 mapea a la tecla 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad y pantalla completa
hl.bind(mainMod .. " + grave",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind("SUPER + F", hl.dsp.window.fullscreen({
    mode   = "fullscreen",
    action = "toggle",
}))

-- Mover en segundo plano (Silent)
hl.bind(mainMod .. " + CTRL + mouse_up",   hl.dsp.window.move({ workspace = "e+1", silent = true }))
hl.bind(mainMod .. " + CTRL + mouse_down", hl.dsp.window.move({ workspace = "e-1", silent = true }))

-- Ciclar por los escritorios 1-10 con SUPER + rueda
local function cycleWorkspace(delta)
    local active  = hl.get_active_workspace()
    local current = active and active.id or 1
    local total   = 10
    local target

    if current < 1 or current > total then
        target = delta > 0 and 1 or total
    else
        target = ((current - 1 + delta) % total) + 1
    end

    hl.dispatch(hl.dsp.focus({ workspace = target }))
end

hl.bind(mainMod .. " + mouse_down", function() cycleWorkspace(1)  end)
hl.bind(mainMod .. " + mouse_up",   function() cycleWorkspace(-1) end)

-- Mover / redimensionar ventanas con mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia y brillo
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("sh -c 'command -v brightnessctl >/dev/null && brightnessctl -e4 -n2 set 5%+ || ddcutil setvcp 10 + 10'"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c 'command -v brightnessctl >/dev/null && brightnessctl -e4 -n2 set 5%- || ddcutil setvcp 10 - 10'"), { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Cathedral Gothic blur layer rules (Waybar + Quickshell)
for _, ns in ipairs({
    "waybar",
    "cathedral-notifications",
    "cathedral-notification-center",
    "cathedral-clock-menu",
    "cathedral-power-menu",
}) do
    hl.layer_rule({
        name         = "cathedral-blur-" .. ns,
        match        = { namespace = "^" .. ns .. "$" },
        blur         = true,
        ignore_alpha = 0,
    })
end

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

-- Cathedral Gothic window rules
hl.window_rule({
    name    = "cathedral-thunar-glass",
    match   = { class = "^(thunar|Thunar|org\\.xfce\\.Thunar)$" },
    opacity = "0.94 0.88",
})

hl.window_rule({
    name   = "cathedral-floating-tools",
    match  = { class = "^(nwg-look|qt6ct|qt5ct|org\\.pulseaudio\\.pavucontrol|pavucontrol|nm-connection-editor|blueman-manager|lact|org\\.gnome\\.FileRoller|com\\.gabm\\.satty)$" },
    float  = true,
    center = true,
    size   = "900 620",
})

hl.window_rule({
    name   = "cathedral-portal-dialogs",
    match  = { class = "^(xdg-desktop-portal-gtk|org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde)$" },
    float  = true,
    center = true,
})

-- Gaming: Direct Scanout, menor uso de VRAM e inhibición de hypridle
hl.window_rule({
    name         = "gaming-fullscreen-performance",
    match        = { fullscreen = true },
    opaque       = true,
    opacity      = "1.0 1.0",
    no_blur      = true,
    no_shadow    = true,
    rounding     = 0,
    idle_inhibit = "fullscreen",
})

hl.window_rule({
    name         = "gaming-steam-apps",
    match        = { class = "^(steam_app_.*|gamescope|cs2|overwatch\\.exe|lutris|heroic|.*\\.exe)$" },
    opaque       = true,
    opacity      = "1.0 1.0",
    no_blur      = true,
    no_shadow    = true,
    rounding     = 0,
    immediate    = true,
    idle_inhibit = "focus",
})
