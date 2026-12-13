hl.on("hyprland.start", function ()
    hl.exec_cmd("quickshell")
    hl.exec_cmd("waywallen-layer-shell --socket " .. os.getenv("XDG_RUNTIME_DIR") .. "/waywallen/display.sock")
    hl.exec_cmd("flatpak run org.waywallen.waywallen")

    -- Agente de permisos: la ventana que pide tu contraseña cuando una app necesita ser administrador
    -- Sin QT_STYLE_OVERRIDE (ENVs.lua): con "kvantum" su ventana no carga y el agente se cae
    hl.exec_cmd("env -u QT_STYLE_OVERRIDE QT_QUICK_CONTROLS_STYLE=Fusion /usr/lib/polkit-kde-authentication-agent-1")
    -- Bloquea la pantalla antes de suspender (hypr/hypridle.conf)
    hl.exec_cmd("hypridle")
    -- Historial del portapapeles, texto e imágenes (Super + Shift + V). Guarda los últimos 100.
    hl.exec_cmd("command -v cliphist && exec wl-paste --type text  --watch cliphist -max-items 100 store")
    hl.exec_cmd("command -v cliphist && exec wl-paste --type image --watch cliphist -max-items 100 store")
end)
