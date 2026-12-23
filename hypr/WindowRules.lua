----------------------------------------------------------------------------------------
-- REGLAS DE VENTANAS Y WORKSPACES (TRUE-FRUTIGER-GLASS)
----------------------------------------------------------------------------------------

local suppressMaximizeRule = hl.window_rule({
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

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

----------------------------------------------------------------------------------------
-- CRISTAL EN KITTY Y DOLPHIN: no necesitan regla. El blur se aplica a toda ventana
--   transparente (Theme.lua) y ellas ponen su transparencia (kitty: background_opacity;
--   Dolphin: tema de Kvantum). Añadir opacity aquí hace ilegible el texto de Dolphin.
----------------------------------------------------------------------------------------

----------------------------------------------------------------------------------------
-- VENTANAS QUE SE ABREN FLOTANDO Y CENTRADAS (diálogos y ajustes pequeños)
----------------------------------------------------------------------------------------
local flotantes = {
    { name = "float-dialogos",  match = { title = "^(Open File|Open Folder|Select a File|Save As|File Upload|Abrir archivo|Abrir carpeta|Guardar como).*" } },
    { name = "float-portal",    match = { class = "^(xdg-desktop-portal-gtk|org.freedesktop.impl.portal.desktop.kde)$" } },
    { name = "float-bluetooth", match = { class = "^(blueman-manager|.blueman-manager-wrapped)$" } },
    { name = "float-audio",     match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol)$" } },
    { name = "float-red",       match = { class = "^nm-connection-editor$" } },
    { name = "float-polkit",    match = { class = "^org.kde.polkit-kde-authentication-agent-1$" } },
}
for _, r in ipairs(flotantes) do
    hl.window_rule({ name = r.name, match = r.match, float = true, center = true })
end

-- Apps que abre la barra (quickshell/shell.qml, "APPS FLOTANTES")
hl.window_rule({
    name  = "barra-btop",      -- clic derecho en un workspace
    match = { class = "^barra-btop$" },
    float = true, center = true,
    size  = { "(monitor_w*0.75)", "(monitor_h*0.75)" },
    no_initial_focus = true,   -- se abre sin quitar el foco a lo que estás usando
})
hl.window_rule({
    name  = "barra-nmtui",     -- clic en la red (esta sí toma el foco: se usa con el teclado)
    match = { class = "^barra-nmtui$" },
    float = true, center = true,
    size  = { "(monitor_w*0.45)", "(monitor_h*0.62)" },
})

hl.window_rule({
    name  = "barra-audio",     -- clic en el volumen
    match = { class = "^org.pulseaudio.pavucontrol$" },
    size  = { "(monitor_w*0.5)", "(monitor_h*0.6)" },
})

hl.window_rule({
    name  = "barra-bluetooth", -- clic en el Bluetooth (blueman recuerda su tamaño: aquí se fija)
    match = { class = "^blueman-manager$", title = "^(Bluetooth Devices|Dispositivos Bluetooth)$" },
    size  = { "(monitor_w*0.5)", "(monitor_h*0.6)" },
})

-- Vídeo en ventanita (Picture-in-Picture): flotante, fijo en todos los workspaces, abajo a la derecha
hl.window_rule({
    name  = "pip",
    match = { title = "^([Pp]icture.in.[Pp]icture|Imagen en imagen).*" },
    float = true,
    pin   = true,
    size  = { "(monitor_w*0.28)", "(monitor_h*0.28)" },
    move  = { "(monitor_w*0.70)", "(monitor_h*0.67)" },
})

----------------------------------------------------------------------------------------
-- BLUR DE CAPAS (barra, lanzador y notificaciones) — API Lua hl.layer_rule
--   blur         = desenfoca lo que hay detrás
--   ignore_alpha = no desenfoca los píxeles con opacidad menor que este valor
--                  (así solo hay blur detrás de las cápsulas, no en el hueco transparente)
----------------------------------------------------------------------------------------
hl.layer_rule({
    name  = "blur-quickshell",
    match = { namespace = "^quickshell$" },
    blur  = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name  = "blur-rofi",
    match = { namespace = "^rofi$" },
    animation = "popin 1%",   -- nace de un punto, como las ventanas
    blur  = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name  = "blur-avisos",
    match = { namespace = "^quickshell-notif$" },   -- quickshell/NotifPopups.qml
    no_anim = true,   -- la animación ya la pone Quickshell
    blur  = true,
    ignore_alpha = 0.1,
})

-- Menú de apagado "pradera" (quickshell/Meadow.qml): escena opaca, sin blur
hl.layer_rule({
    name  = "pradera",
    match = { namespace = "^quickshell-pradera$" },
    no_anim = true,   -- la animación ya la pone Quickshell
})

hl.layer_rule({
    name  = "blur-wlogout",
    match = { namespace = "^logout_dialog$" },
    blur  = true,
    ignore_alpha = 0.1,
})

-- Agua que cae de la barra: reproductor (DropPanel.qml), avisos (NotifPanel.qml), calendario (AquariumPanel.qml), bandeja (TrayCluster.qml) y apps (AppDrop.qml)
hl.layer_rule({
    name  = "blur-gota",
    match = { namespace = "^quickshell-drop$" },
    blur  = true,
    ignore_alpha = 0.3,   -- más alto: solo el cristal. Con los halos, el blur corta la línea de la barra
    no_anim = true,   -- la animación ya la pone Quickshell
})

-- Burbuja: buscador de apps y portapapeles (quickshell/BubbleMenu.qml)
hl.layer_rule({
    name  = "blur-burbuja",
    match = { namespace = "^quickshell-bubble$" },
    blur  = true,
    ignore_alpha = 0.1,
    no_anim = true,   -- la animación ya la pone Quickshell
})

-- Capturas de pantalla (quickshell/ShotMenu.qml)
hl.layer_rule({
    name  = "blur-capturas",
    match = { namespace = "^quickshell-shot$" },
    blur  = true,
    ignore_alpha = 0.1,
    no_anim = true,   -- la animación ya la pone Quickshell
})

-- Paso al modo lectura (quickshell/Fireflies.qml): sin blur ni animación, se funde con la pantalla
hl.layer_rule({
    name  = "luciernagas",
    match = { namespace = "^quickshell-luciernagas$" },
    no_anim = true,
})

-- Volumen y brillo (quickshell/Osd.qml): sin blur, sus luces se funden con lo que haya detrás
hl.layer_rule({
    name  = "osd",
    match = { namespace = "^quickshell-osd$" },
    no_anim = true,   -- la animación ya la pone Quickshell
})

-- Menú de atajos (Super + H)
hl.layer_rule({
    name  = "blur-atajos",
    match = { namespace = "^quickshell-keys$" },
    blur  = true,
    ignore_alpha = 0.1,
})
