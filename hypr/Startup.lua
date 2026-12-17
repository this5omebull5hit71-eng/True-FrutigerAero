hl.on("hyprland.start", function ()
    hl.exec_cmd("quickshell")
    hl.exec_cmd("waywallen-layer-shell --socket " .. os.getenv("XDG_RUNTIME_DIR") .. "/waywallen/display.sock")
    -- Fondo animado sin abrir la ventana de la app (--no-ui); la app se abre a mano desde el menú
    hl.exec_cmd("flatpak run org.waywallen.waywallen --no-ui")

    -- Apps GTK (mezclador, selector de archivos, apps de GNOME): oscuras, con el cursor y la
    -- fuente del rice. Los colores cian están en gtk/. "prefer-dark" también avisa a las webs.
    for clave, valor in pairs({
        ["color-scheme"] = "prefer-dark",
        ["gtk-theme"]    = "Adwaita-dark",
        ["accent-color"] = "teal",          -- lo más parecido al cian que ofrece GNOME
        ["icon-theme"]   = "breeze-dark",   -- los mismos iconos que Dolphin
        ["cursor-theme"] = "TrueFrutiger-Gota",
        ["cursor-size"]  = "32",
        ["font-name"]    = "JetBrainsMono Nerd Font 10",
    }) do
        hl.exec_cmd("gsettings set org.gnome.desktop.interface " .. clave .. " '" .. valor .. "'")
    end

    -- Agente de permisos: la ventana que pide tu contraseña cuando una app necesita ser administrador
    -- Sin QT_STYLE_OVERRIDE (ENVs.lua): con "kvantum" su ventana no carga y el agente se cae
    hl.exec_cmd("env -u QT_STYLE_OVERRIDE QT_QUICK_CONTROLS_STYLE=Fusion /usr/lib/polkit-kde-authentication-agent-1")
    -- Bloquea la pantalla antes de suspender (hypr/hypridle.conf)
    hl.exec_cmd("hypridle")
    -- Historial del portapapeles, texto e imágenes (Super + Shift + V). Guarda los últimos 100.
    hl.exec_cmd("command -v cliphist && exec wl-paste --type text  --watch cliphist -max-items 100 store")
    hl.exec_cmd("command -v cliphist && exec wl-paste --type image --watch cliphist -max-items 100 store")
end)
