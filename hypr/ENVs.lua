----------------------------------------------------------------------------------------
-- VARIABLES DE ENTORNO (ENVs) - TRUE-FRUTIGER-GLASS (Lua)
----------------------------------------------------------------------------------------

-- 1. Especificaciones XDG (Para que el sistema sepa que estás en Hyprland)
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- 2. Forzar el uso de Wayland en las aplicaciones (GTK, Qt, SDL)
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")

-- 3. Configuración de Qt (Esencial para Dolphin y el tema de cristal con Kvantum)
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_QPA_PLATFORMTHEME", "qt5ct") 
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")

-- 4. Cursor: flecha de cristal plateada (Chrome Glass Remastered). No está en el repo porque
--    el dibujo es de su autor; cómo instalarlo: CLAUDE.md, "Cursor y apps GTK".
--    HYPRCURSOR_* lo usa Hyprland y XCURSOR_* las apps. 32 px es su tamaño original.
hl.env("XCURSOR_THEME",    "Chrome Glass Remastered")
hl.env("HYPRCURSOR_THEME", "Chrome Glass Remastered")
hl.env("XCURSOR_SIZE",     "32")
hl.env("HYPRCURSOR_SIZE",  "32")

-- 5. Forzar Wayland en navegadores (como Firefox o Chrome/Opera)
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("OZONE_PLATFORM", "wayland")

-- 6. Configuración global de fuentes GTK / Qt
hl.env("QT_FONT_FAMILY", "JetBrainsMono Nerd Font")
hl.env("GDK_FONT_NAME", "JetBrainsMono Nerd Font 10")


-- IDK LOOOOOOOOOOOL

hl.env("QT_STYLE_OVERRIDE", "kvantum")
