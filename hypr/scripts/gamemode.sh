#!/usr/bin/env bash
# Modo gaming (Super+G). Se alterna: la primera vez lo activa, la segunda lo desactiva.
#
# Al ACTIVAR:
#   1. Feral GameMode  -> CPU en modo "performance" (máxima frecuencia)
#   2. Hyprland        -> sin animaciones, blur, sombras, bordes redondeados ni huecos
#   3. Fondo animado   -> se cierra waywallen-layer-shell (waywallen apaga el renderer solo)
#   4. Barra           -> Quickshell pausa cava y la flotación del workspace
#   5. Notificaciones  -> dunst en pausa (se guardan y salen al terminar)
#   6. hypridle        -> en pausa, para que no se bloquee la pantalla jugando con mando
#
# No toca nada que use el juego: ni audio (PipeWire), ni red, ni Steam, ni la GPU.
# El estado vive en $XDG_RUNTIME_DIR, que se borra al reiniciar.

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr_gamemode.state"
WAYWALLEN_SOCKET="${XDG_RUNTIME_DIR}/waywallen/display.sock"

notify() {
    command -v notify-send >/dev/null 2>&1 && notify-send -u low -i "$3" "$1" "$2"
}

# Ojo: se usa "pgrep/pkill -x" con el nombre exacto del proceso (máx. 15 letras),
# nunca "-f", que buscaría el texto en cualquier comando y podría cerrar otros.

enable_gamemode() {
    notify "Modo Gaming" "ACTIVADO: rendimiento máximo." "input-gaming"
    : > "$STATE_FILE"

    # 1. Feral GameMode global: "gamemoded -r" pide el modo y se queda esperando;
    #    mientras viva, GameMode sigue activo. Guardamos su PID para soltarlo luego.
    if command -v gamemoded >/dev/null 2>&1; then
        gamemoded -r >/dev/null 2>&1 &
        echo "gamemode_pid=$!" >> "$STATE_FILE"
        disown
    fi

    # 2. Efectos de Hyprland (API Lua)
    hyprctl eval "hl.config({ animations = { enabled = false } })" >/dev/null 2>&1
    hyprctl eval "hl.config({ decoration = { blur = { enabled = false }, shadow = { enabled = false }, rounding = 0 } })" >/dev/null 2>&1
    hyprctl eval "hl.config({ general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })" >/dev/null 2>&1

    # 3. Fondo animado ("waywallen-layer" = nombre corto de waywallen-layer-shell)
    if pgrep -x waywallen-layer >/dev/null 2>&1; then
        pkill -x waywallen-layer
        echo "waywallen_stopped" >> "$STATE_FILE"
    fi

    # 4. Barra: pausa cava y animaciones por IPC
    quickshell ipc call bar gamemode true >/dev/null 2>&1

    # 5. Notificaciones
    command -v dunstctl >/dev/null 2>&1 && dunstctl set-paused true

    # 6. hypridle
    if pgrep -x hypridle >/dev/null 2>&1; then
        pkill -STOP -x hypridle
        echo "hypridle_stopped" >> "$STATE_FILE"
    fi
}

disable_gamemode() {
    # 1. Soltar GameMode (solo si el PID guardado sigue siendo gamemoded)
    pid=$(sed -n 's/^gamemode_pid=//p' "$STATE_FILE")
    if [ -n "$pid" ] && [ "$(cat /proc/"$pid"/comm 2>/dev/null)" = "gamemoded" ]; then
        kill "$pid"
    fi

    # 2. Hyprland: recargar la config devuelve todos los efectos
    hyprctl reload >/dev/null 2>&1

    # 3. Fondo animado (mismo comando que Startup.lua)
    if grep -q "waywallen_stopped" "$STATE_FILE"; then
        setsid -f waywallen-layer-shell --socket "$WAYWALLEN_SOCKET" >/dev/null 2>&1
    fi

    # 4. Barra
    quickshell ipc call bar gamemode false >/dev/null 2>&1

    # 5. Notificaciones
    command -v dunstctl >/dev/null 2>&1 && dunstctl set-paused false

    # 6. hypridle
    grep -q "hypridle_stopped" "$STATE_FILE" && pkill -CONT -x hypridle

    rm -f "$STATE_FILE"
    notify "Modo Gaming" "DESACTIVADO: entorno restaurado." "video-display"
}

if [ -f "$STATE_FILE" ]; then
    disable_gamemode
else
    enable_gamemode
fi
