---------------------
---- KEYBINDINGS ----
---------------------

-- 1. Declarar las variables PRIMERO para que existan en este archivo
local mainMod     = "SUPER"
local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "rofi -show drun -show-icons"
local browser     = "flatpak run app.zen_browser.zen"

-- 2. Atajos principales
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))  -- Super + Enter para abrir Kitty
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(browser))   -- Super + B para abrir Zen Browser
hl.bind(mainMod .. " + Q",      hl.dsp.window.close())
hl.bind(mainMod .. " + M",      hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V",      hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D",      hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"))
hl.bind(mainMod .. " + G", hl.dsp.exec_cmd("/home/true/True-Frutiger-Glass/hypr/scripts/gamemode.sh"))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("sh -c 'pkill quickshell && quickshell'"))

-- 3. Navegación de Workspaces
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- 4. Ventanas
-- 4.1 Ratón: mantén Super y arrastra desde cualquier punto de la ventana
--     (272 = clic izquierdo, 273 = clic derecho)
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true, description = "Mover ventana" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Cambiar tamaño" })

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
    hl.bind(mainMod .. " + " .. dir,         hl.dsp.focus({ direction = dir }),       { description = "Foco: " .. dir })
    hl.bind(mainMod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }), { description = "Mover: " .. dir })
    hl.bind(mainMod .. " + ALT + " .. dir,   hl.dsp.window.swap({ direction = dir }), { description = "Intercambiar: " .. dir })
    hl.bind(mainMod .. " + CTRL + " .. dir,
        hl.dsp.window.resize({ x = step.x, y = step.y, relative = true }),
        { repeating = true, description = "Tamaño: " .. dir })
end

-- 4.3 Estados de la ventana (Super + V, arriba, la hace flotante)
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Pantalla completa" })
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" }), { description = "Maximizar (se ve la barra)" })
hl.bind(mainMod .. " + C",         hl.dsp.window.center(),         { description = "Centrar (solo flotantes)" })
hl.bind(mainMod .. " + P",         hl.dsp.window.pin(),            { description = "Fijar en todos los workspaces (solo flotantes)" })
hl.bind(mainMod .. " + J",         hl.dsp.layout("togglesplit"),   { description = "Cambiar división vertical/horizontal" })

-- 4.4 Alt + Tab: pasar por las ventanas del workspace y traer la elegida al frente
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end, { description = "Ventana siguiente" })

-- 4.5 Grupos: varias ventanas en un mismo hueco, como pestañas
hl.bind(mainMod .. " + T",   hl.dsp.group.toggle(), { description = "Crear/deshacer grupo" })
hl.bind(mainMod .. " + Tab", hl.dsp.group.next(),   { description = "Pestaña siguiente del grupo" })

-- 4.6 Cajón: workspace oculto que aparece por encima (música, notas...)
hl.bind(mainMod .. " + S",       hl.dsp.workspace.toggle_special("cajon"),             { description = "Mostrar/ocultar cajón" })
hl.bind(mainMod .. " + ALT + S", hl.dsp.window.move({ workspace = "special:cajon", follow = false }), { description = "Enviar ventana al cajón" })

-- 4.7 Workspaces con la rueda del ratón y con 3 dedos en el touchpad
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Workspace siguiente" })
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { description = "Workspace anterior" })
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- 5. Volumen (rueda del teclado y teclas multimedia)
-- locked: funciona también con la pantalla bloqueada; repeating: repite al mantener
-- -l 1 limita el volumen al 100 %
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 2%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
