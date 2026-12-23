----------------------------------------------------------------------------------------
-- CURVAS Y ANIMACIONES
----------------------------------------------------------------------------------------

hl.config({
    animations = {
        enabled = true,
    },
})

-- Curvas Bézier y Springs
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
-- GOTA DE AGUA: muelles. Menos dampening = más rebote; más stiffness = más rápido.
hl.curve("gota",           { type = "spring", mass = 1, stiffness = 220, dampening = 21 })  -- rebote visible: abrir (las ventanas grandes rozan la barra un instante; con menos de 21, más)
hl.curve("gotaSuave",      { type = "spring", mass = 1, stiffness = 230, dampening = 21 })  -- rebote leve: mover, cambiar tamaño
hl.curve("ola",            { type = "spring", mass = 1, stiffness = 200, dampening = 24 })  -- casi sin rebote
hl.curve("choque",         { type = "spring", mass = 1, stiffness = 240, dampening = 17 })  -- workspaces: llega, se pasa un poco y vuelve (rebote de burbuja)

-- Animaciones
hl.animation({ leaf = "global",        enabled = true,  speed = 10,    bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
-- Giro del borde "luz viva" (Theme.lua). speed va en décimas de segundo: 60 = una vuelta cada 6 s.
-- style = "loop" gira sin parar; sin él, solo gira al cambiar de ventana.
-- En modo lectura (scripts/lectura.sh) se queda quieto.
local lectura = io.open(os.getenv("XDG_RUNTIME_DIR") .. "/hypr_lectura.state")
if lectura then lectura:close() end
hl.animation({ leaf = "borderangle",   enabled = not lectura,  speed = 60,   bezier = "linear",       style = "loop" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "gotaSuave" })
-- Abrir y cerrar = FUSIÓN: la forma (windowsIn/Out: nace de un punto y rebota) y la
-- transparencia (fadeIn/Out: se funde) van a la vez. popin 1% = desde un punto; 70% = casi su tamaño.
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "gota",         style = "popin 1%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 3,    bezier = "easeInOutCubic", style = "popin 1%" })  -- cerrar: sin rebote, para que no se sienta lento
hl.animation({ leaf = "windowsMove",   enabled = true,  speed = 4.79, spring = "gotaSuave" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 3.5,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 3,    bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
-- Capas (rofi, menú de apagado): mismo muelle que las ventanas. Por defecto solo se funden;
-- rofi además nace de un punto (WindowRules.lua, animation = "popin 1%"). Quickshell se anima solo.
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    spring = "gota",         style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 2,    bezier = "easeInOutCubic", style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 2,    bezier = "almostLinear" })
-- Workspaces: CHOQUE de burbuja (pedido por el usuario: "que la app activa choque como cuando
-- se abre", sin cambiarle el tamaño). Deslizan juntos (sin fundido: con slidefade se veía el
-- escritorio y la otra app un instante) y el nuevo llega con un rebote corto (muelle `choque`).
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 4,    spring = "choque",       style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 4,    spring = "choque",       style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 4,    spring = "choque",       style = "slide" })
-- Cajón (Super + S): cae desde arriba
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, spring = "gotaSuave",    style = "slidevert" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

-- El giro del borde se para al recargar la config (y al salir del modo gaming) y no vuelve
-- hasta cambiar de ventana. Re-enfocar la ventana activa lo arranca otra vez.
hl.on("config.reloaded", function()
    if lectura then return end
    hl.timer(function()
        local w = hl.get_active_window()
        if not w then return end
        local pos = hl.get_cursor_pos()  -- enfocar lleva el cursor al centro: se devuelve a su sitio
        hl.dispatch(hl.dsp.focus({ window = w }))
        if pos then hl.dispatch(hl.dsp.cursor.move({ x = pos.x, y = pos.y })) end
    end, { timeout = 300, type = "oneshot" })
end)
