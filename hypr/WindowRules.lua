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
-- REGLAS DE CRISTAL / BLUR (KITTY & DOLPHIN)
----------------------------------------------------------------------------------------
hl.config({
    windowrulev2 = {
        -- Reglas para la terminal Kitty
        "blur, class:^(kitty)$",
        "ignorezero, class:^(kitty)$",
        
        -- Reglas para el gestor de archivos Dolphin (Blur + Opacidad de Cristal)
        "blur, class:^(org.kde.dolphin)$",
        "ignorezero, class:^(org.kde.dolphin)$",
        "opacity 0.80 0.70, class:^(org.kde.dolphin)$"
    }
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
