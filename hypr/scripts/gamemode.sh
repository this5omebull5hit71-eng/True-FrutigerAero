#!/usr/bin/env bash

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr_gamemode.state"

notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -u low -i "$3" "$1" "$2"
    fi
}

enable_gamemode() {
    notify "Modo Gaming" "ACTIVADO: Desactivando efectos y wallpaper..." "input-gaming"

    # 1. Apagar efectos gráficos en Hyprland (API Lua)
    hyprctl eval "hl.config({ animations = { enabled = false } })" >/dev/null 2>&1
    hyprctl eval "hl.config({ decoration = { blur = { enabled = false }, shadow = { enabled = false }, rounding = 0 } })" >/dev/null 2>&1
    hyprctl eval "hl.config({ general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })" >/dev/null 2>&1

    # 2. Detener el backend de renderizado de Waywallen
    if pgrep -f "waywallen-layer-shell" >/dev/null 2>&1; then
        pkill -f waywallen-layer-shell >/dev/null 2>&1 || true
        echo "waywallen_stopped" > "$STATE_FILE"
    else
        touch "$STATE_FILE"
    fi

    # 3. Pausar notificaciones
    if command -v dunstctl >/dev/null 2>&1; then dunstctl set-paused true; fi
    if command -v makoctl >/dev/null 2>&1; then makoctl mode -a do-not-disturb; fi
    if command -v swaync-client >/dev/null 2>&1; then swaync-client -d -sw; fi

    # 4. Detener hypridle
    if pgrep -x "hypridle" >/dev/null 2>&1; then
        killall -STOP hypridle 2>/dev/null || true
        echo "hypridle_stopped" >> "$STATE_FILE"
    fi
}

disable_gamemode() {
    # 1. Reanudar notificaciones
    if command -v dunstctl >/dev/null 2>&1; then dunstctl set-paused false; fi
    if command -v makoctl >/dev/null 2>&1; then makoctl mode -r do-not-disturb; fi
    if command -v swaync-client >/dev/null 2>&1; then swaync-client -df -sw; fi

    # 2. Recargar configuración de Hyprland
    hyprctl reload >/dev/null 2>&1

    # 3. Restaurar el backend de Waywallen si fue detenido
    if [ -f "$STATE_FILE" ] && grep -q "waywallen_stopped" "$STATE_FILE" 2>/dev/null; then
        (waywallen-layer-shell >/dev/null 2>&1 &)
    fi

    # 4. Reanudar hypridle
    if [ -f "$STATE_FILE" ] && grep -q "hypridle_stopped" "$STATE_FILE" 2>/dev/null; then
        killall -CONT hypridle 2>/dev/null || true
    fi

    rm -f "$STATE_FILE"
    notify "Modo Gaming" "DESACTIVADO: Entorno restaurado." "video-display"
}

if [ -f "$STATE_FILE" ]; then
    disable_gamemode
else
    enable_gamemode
fi
