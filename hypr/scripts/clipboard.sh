#!/usr/bin/env bash
# Historial del portapapeles (Super + Shift + V): lista en rofi lo copiado y lo vuelve a copiar.
# Lo guarda cliphist (Startup.lua lanza "wl-paste --watch cliphist store").
# Ojo: el historial queda en ~/.cache/cliphist, sin cifrar. La primera opción lo borra.

if ! command -v cliphist >/dev/null 2>&1; then
    notify-send -u normal "Portapapeles" "Falta cliphist: sudo pacman -S cliphist"
    exit 1
fi

WIPE="󰆴  Borrar todo el historial"
choice=$( { echo "$WIPE"; cliphist list; } | rofi -dmenu -i -p "󰅌 Copiado" -display-columns 1,2 -selected-row 1 )

case "$choice" in
    "")      exit 0 ;;
    "$WIPE") cliphist wipe && notify-send -u low "Portapapeles" "Historial borrado" ;;
    *)       printf '%s' "$choice" | cliphist decode | wl-copy ;;
esac
