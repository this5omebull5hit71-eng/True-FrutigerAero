----------------------------------------------------------------------------------------
-- TEMAS, COLORES Y APARIENCIA (LOOK AND FEEL - HYPRLAND)
----------------------------------------------------------------------------------------

-- BORDE "LUZ VIVA": un reflejo blanco que recorre el canto de la ventana activa.
-- El giro está en Animations.lua (borderangle). Máximo ~10 colores: con más salen colores basura.
local luzViva = {
    colors = { "rgba(ffffffff)", "rgba(00f2feff)", "rgba(00506aff)", "rgba(00506aff)", "rgba(00f2feff)" },
    angle  = 45,
}
local bordeApagado = "rgba(1c4a5a99)"  -- ventanas sin foco: azul apagado, quieto
local resplandor   = "rgba(00f2fe77)"
-- MODO LECTURA (scripts/lectura.sh, Super+N): si existe su archivo de estado, borde ámbar suave
local estado = io.open(os.getenv("XDG_RUNTIME_DIR") .. "/hypr_lectura.state")
if estado then
    estado:close()
    luzViva      = { colors = { "rgba(f0cf9add)", "rgba(b9803fdd)", "rgba(6a4520dd)" }, angle = 45 }
    bordeApagado = "rgba(4a382899)"
    resplandor   = "rgba(d9963a33)"
end

hl.config({
    -- Configuración general del gestor de ventanas y bordes
    general = {
        gaps_in  = 5,    -- Espacio interno entre ventanas vecinas (en píxeles)
        -- Espacio entre las ventanas y los bordes de la pantalla (en píxeles).
        -- Arriba menos: la barra ya deja su propio hueco.
        gaps_out = { top = 4, right = 10, bottom = 10, left = 10 },

        border_size = 3, -- Grosor del borde de las ventanas (en píxeles)

        col = {
            active_border   = luzViva,
            inactive_border = bordeApagado,
        },

        resize_on_border = true,  -- Permite cambiar el tamaño arrastrando el borde, sin tecla
        -- Imán: las ventanas flotantes se pegan a los bordes y entre ellas al arrastrarlas
        snap = {
            enabled      = true,
            window_gap   = 10,   -- Distancia (px) a otra ventana a partir de la que se pega
            monitor_gap  = 10,   -- Lo mismo con el borde de la pantalla
            respect_gaps = true, -- Deja los mismos huecos que las ventanas en mosaico
        },
        allow_tearing    = false, -- Desactiva el "tearing" de pantalla (evita fallos visuales)
        layout           = "dwindle", -- Algoritmo de organización (Dwindle organiza ventanas en espiral)
    },

    -- Decoraciones visuales: Sombras, redondeo y efecto de cristal (Blur)
    decoration = {
        rounding       = 14, -- Redondeo de las esquinas de las ventanas (en píxeles)
        rounding_power = 2,  -- Suavizado de la curva de las esquinas (2 es el estándar orgánico)

        active_opacity   = 1.0, -- Opacidad base de ventanas activas (1.0 = 100% visible)
        inactive_opacity = 1.0, -- Opacidad base de ventanas inactivas

        -- Resplandor neón alrededor de la ventana activa (como el halo de la barra)
        glow = {
            enabled        = true,
            range          = 14,                -- Alcance en píxeles
            render_power   = 3,                 -- Caída: más alto = se apaga antes
            color          = resplandor,
            color_inactive = "rgba(00000000)",  -- Sin foco, sin resplandor
        },

        -- GOTA DE AGUA: la ventana se deforma como gelatina al moverla o cambiarle el tamaño
        wobble = {
            enabled   = true,
            stiffness = 200,  -- Más alto = vuelve antes a su forma
            damping   = 12,   -- Más bajo = tiembla más tiempo
            intensity = 0.2,  -- Cuánto se deforma (0 a 2)
        },

        -- Configuración de las sombras bajo las ventanas
        shadow = {
            enabled      = true,       -- Activa las sombras de ventana
            range        = 4,          -- Alcance/difusión de la sombra en píxeles
            render_power = 3,          -- Intensidad y caída de la sombra (1 a 4)
            color        = 0xee1a1a1a, -- Color gris oscuro/negro semitransparente para la sombra
        },

        -- Motor de desenfoque de cristal (Frutiger Glass Blur)
        blur = {
            enabled           = true,  -- Activa el desenfoque traslúcido tras las ventanas
            size              = 1,     -- Radio/fuerza del desenfoque (6 o 8 dan un cristal esmerilado suave)
            passes            = 2,     -- Pasadas de procesado (2 evita el lavado/neblina blanca excesiva)
            new_optimizations = true,  -- Optimiza el uso de la GPU al calcular el blur
            ignore_opacity    = true,  -- CRUCIAL: Mantiene el blur visible sin importar la transparencia del tema
            vibrancy          = 0.0,   -- Ajustado en 0.0 elimina la sobreexposición de luz blanca saturada
            vibrancy_darkness = 0.9,   -- Mantiene el contraste oscuro para leer bien la terminal
            popups            = false, -- RENDIMIENTO: sin blur en menús contextuales/tooltips
            special           = false, -- RENDIMIENTO: sin blur extra en el workspace especial
        },
    },

    -- Grupos (Super + T): barra de pestañas en cian, como el resto del rice
    group = {
        col = {
            border_active   = luzViva,
            border_inactive = bordeApagado,
        },
        groupbar = {
            font_size  = 10,
            text_color = "rgba(ffffffff)",
            col = {
                active   = "rgba(00f2fecc)",
                inactive = "rgba(0a1a2299)",
            },
        },
    },

    -- Reglas para el layout de ventanas tipo Dwindle
    dwindle = {
        preserve_split = true, -- Mantiene la dirección del corte al cerrar o abrir ventanas
    },

    -- Reglas para el layout alternativo tipo Master
    master = {
        new_status = "master", -- Las ventanas nuevas se convierten en la principal
    },

    -- Comportamiento de desplazamiento y pantallas
    scrolling = {
        fullscreen_on_one_column = true, -- Mantiene pantalla completa limpia en disposiciones verticales
    },

    -- Opciones misceláneas del sistema
    misc = {
        force_default_wallpaper = -1,    -- Desactiva el fondo por defecto de Hyprland (-1 usa el sistema)
        disable_hyprland_logo   = false, -- Muestra/oculta el logo o mascota de Hyprland al inicio
	font_family             = "JetBrainsMono Nerd Font",
        allow_session_lock_restore = true, -- si Quickshell se cae con la pantalla bloqueada, se puede volver a bloquear con él (no queda la pantalla de error)
    },

    -- RENDIMIENTO: juegos/vídeo en pantalla completa se envían directo a la pantalla
    -- sin pasar por el compositor (2 = automático, solo cuando la app lo soporta)
    render = {
        direct_scanout = 2,
    },

    -- Configuración de periféricos de entrada (Teclado y Touchpad)
    input = {
        kb_layout  = "us", -- Distribución del teclado en inglés
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1, -- La ventana gana el foco al pasar el puntero sobre ella
        sensitivity  = 0, -- Sensibilidad base del ratón (0 = sin aceleración añadida)

        touchpad = {
            natural_scroll = false, -- Desplazamiento tradicional en touchpad (no inverso)
        },
    },
})

-- Ajuste de sensibilidad específico para hardware de puntero dedicado
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})
