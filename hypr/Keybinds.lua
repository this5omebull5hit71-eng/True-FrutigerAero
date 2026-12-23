---------------------
---- KEYBINDINGS ----
---------------------

-- 1. Declarar las variables PRIMERO para que existan en este archivo
local mainMod     = "SUPER"
local terminal    = "kitty"
local fileManager = "dolphin"
local browser     = "flatpak run app.zen_browser.zen"

-- DESCRIPCIONES: el menú de atajos (Super + H, quickshell/KeysMenu.qml) lee esta lista en vivo.
--   Formato: "Categoría: qué hace". Un atajo nuevo con descripción aparece solo en el menú.
--   Los que comparten modificadores y descripción (1-9, flechas) se juntan en una línea.

-- 2. Atajos principales
hl.bind(mainMod .. " + H",      hl.dsp.global("quickshell:keys"), { description = "Sistema: Este menú de atajos" })
hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd("quickshell ipc call bar lock || pidof hyprlock || hyprlock"), { description = "Sistema: Bloquear la pantalla" })
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal),        { description = "Aplicaciones: Terminal (Kitty)" })
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd("quickshell ipc call bar browser || " .. browser), { description = "Aplicaciones: Navegador (Zen)" })
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager),     { description = "Aplicaciones: Archivos (Dolphin)" })
hl.bind(mainMod .. " + D",      hl.dsp.global("quickshell:apps"), { description = "Aplicaciones: Buscar y abrir apps" })
hl.bind(mainMod .. " + Q",      hl.dsp.window.close(),            { description = "Ventana: Cerrar" })
hl.bind(mainMod .. " + V",      hl.dsp.window.float({ action = "toggle" }), { description = "Ventana: Flotante sí/no" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.global("quickshell:shot"), { description = "Sistema: Capturar ventana o zona" })
hl.bind("Print", hl.dsp.global("quickshell:shotfull"), { description = "Sistema: Capturar toda la pantalla" })
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.global("quickshell:clipboard"), { description = "Sistema: Historial de lo copiado" })
hl.bind(mainMod .. " + G", hl.dsp.exec_cmd("/home/true/True-Frutiger-Glass/hypr/scripts/gamemode.sh"), { description = "Sistema: Modo gaming sí/no" })
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("/home/true/True-Frutiger-Glass/hypr/scripts/lectura.sh"), { description = "Sistema: Modo lectura sí/no" })
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("sh -c 'pkill quickshell && quickshell'"), { description = "Sistema: Reiniciar la barra" })
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"), { description = "Sistema: Cerrar sesión (¡al instante!)" })

-- 3. Navegación de Workspaces
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i}),       { description = "Workspaces: Ir a ese workspace" })
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }), { description = "Workspaces: Llevar la ventana" })
end

-- 4. Ventanas
-- 4.1 Ratón: mantén Super y arrastra desde cualquier punto de la ventana
--     (272 = clic izquierdo, 273 = clic derecho)
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true, description = "Mover y tamaño: Arrastrar ventana" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Mover y tamaño: Cambiar tamaño" })

-- 4.2 Flechas: misma tecla, y el modificador cambia lo que hace
--     Super = foco | +Shift = mover | +Ctrl = tamaño | +Alt = intercambiar con la vecina
local resizeStep = 40  -- píxeles por pulsación (se repite al mantener)
local arrows = {
    left  = { x = -resizeStep, y = 0 },
    right = { x =  resizeStep, y = 0 },
    up    = { x = 0, y = -resizeStep },
    down  = { x = 0, y =  resizeStep },
}
for dir, step in pairs(arrows) do
    hl.bind(mainMod .. " + " .. dir,         hl.dsp.focus({ direction = dir }),       { description = "Mover y tamaño: Cambiar de ventana" })
    hl.bind(mainMod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }), { description = "Mover y tamaño: Mover" })
    hl.bind(mainMod .. " + ALT + " .. dir,   hl.dsp.window.swap({ direction = dir }), { description = "Mover y tamaño: Intercambiar" })
    hl.bind(mainMod .. " + CTRL + " .. dir,
        hl.dsp.window.resize({ x = step.x, y = step.y, relative = true }),
        { repeating = true, description = "Mover y tamaño: Ajustar tamaño" })
end

-- 4.3 Estados de la ventana (Super + V, arriba, la hace flotante)
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Ventana: Pantalla completa" })
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" }), { description = "Ventana: Maximizar (con barra)" })
hl.bind(mainMod .. " + C",         hl.dsp.window.center(),         { description = "Ventana: Centrar (flotante)" })
hl.bind(mainMod .. " + P",         hl.dsp.window.pin(),            { description = "Ventana: Fijar siempre visible (flotante)" })
hl.bind(mainMod .. " + J",         hl.dsp.layout("togglesplit"),   { description = "Ventana: Girar la división" })

-- 4.4 Alt + Tab: pasar por las ventanas del workspace y traer la elegida al frente
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end, { description = "Ventana: Pasar a la siguiente" })

-- 4.5 Grupos: varias ventanas en un mismo hueco, como pestañas
hl.bind(mainMod .. " + T",   hl.dsp.group.toggle(), { description = "Grupos y cajón: Agrupar en pestañas" })
hl.bind(mainMod .. " + Tab", hl.dsp.group.next(),   { description = "Grupos y cajón: Pestaña siguiente" })

-- 4.6 Cajón: workspace oculto que aparece por encima (música, notas...)
hl.bind(mainMod .. " + S",       hl.dsp.workspace.toggle_special("cajon"),             { description = "Grupos y cajón: Abrir/cerrar cajón" })
hl.bind(mainMod .. " + ALT + S", hl.dsp.window.move({ workspace = "special:cajon", follow = false }), { description = "Grupos y cajón: Guardar en el cajón" })

-- 4.7 Workspaces con la rueda del ratón y con 3 dedos en el touchpad
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Workspaces: Siguiente" })
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { description = "Workspaces: Anterior" })
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- 5. Volumen (rueda del teclado y teclas multimedia)
-- locked: funciona también con la pantalla bloqueada; repeating: repite al mantener
-- -l 1 limita el volumen al 100 %
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 2%+"), { locked = true, repeating = true, description = "Audio: Subir volumen" })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"),      { locked = true, repeating = true, description = "Audio: Bajar volumen" })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, description = "Audio: Silenciar" })
-- Música: el reproductor que muestra la barra (Quickshell); si no está, playerctl.
-- locked: también desde la pantalla de bloqueo
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("quickshell ipc call bar playPause || playerctl play-pause"), { locked = true, description = "Audio: Pausar o seguir la música" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("quickshell ipc call bar playPause || playerctl play-pause"), { locked = true, description = "Audio: Pausar o seguir la música" })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("quickshell ipc call bar next || playerctl next"),           { locked = true, description = "Audio: Canción siguiente" })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("quickshell ipc call bar previous || playerctl previous"),   { locked = true, description = "Audio: Canción anterior" })

-- 6. Brillo (teclas de función). La barra vigila el brillo y enseña el indicador sola.
-- --min-value: nunca baja del 5 %, para no dejar la pantalla en negro
local brillo = "brightnessctl -q -d intel_backlight --min-value=375 set "
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(brillo .. "5%+"), { locked = true, repeating = true, description = "Pantalla: Subir brillo" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(brillo .. "5%-"), { locked = true, repeating = true, description = "Pantalla: Bajar brillo" })
