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
    blur  = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name  = "blur-dunst",
    match = { namespace = "^notifications$" },   -- así se llama la capa de dunst
    blur  = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name  = "blur-wlogout",
    match = { namespace = "^logout_dialog$" },
    blur  = true,
    ignore_alpha = 0.1,
})

-- Panel del reproductor (clic en la cápsula central de la barra)
hl.layer_rule({
    name  = "blur-reproductor",
    match = { namespace = "^quickshell-media$" },
    blur  = true,
    ignore_alpha = 0.1,
    no_anim = true,   -- la animación ya la pone Quickshell
})

-- Menú de atajos (Super + H)
hl.layer_rule({
    name  = "blur-atajos",
    match = { namespace = "^quickshell-keys$" },
    blur  = true,
    ignore_alpha = 0.1,
})
