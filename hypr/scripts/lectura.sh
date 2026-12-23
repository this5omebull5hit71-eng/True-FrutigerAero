#!/usr/bin/env bash
# Modo lectura (Super+N). Sin argumentos se alterna.
#   lectura.sh              encender o apagar
#   lectura.sh calor 3800   cambiar lo cálida que se ve la pantalla (2500 = muy cálida, 6000 = casi normal)
#   lectura.sh fondo        volver a pausar el fondo (lo usa gamemode.sh al salir)
#
# Al encender:
#   1. Pantalla  -> hyprsunset baja la luz azul de todo, poco a poco
#   2. Hyprland  -> borde ámbar y quieto (Theme.lua y Animations.lua miran si existe el archivo de estado)
#   3. Fondo     -> en pausa, se queda la imagen
#   4. Barra     -> colores cálidos (quickshell/Paleta.qml) y el número del workspace quieto
# El estado (con la temperatura dentro) vive en $XDG_RUNTIME_DIR: al reiniciar, modo normal.
# La temperatura elegida se recuerda en ~/.local/state/true-frutiger/lectura.

STATE="${XDG_RUNTIME_DIR:-/tmp}/hypr_lectura.state"
GAMING="${XDG_RUNTIME_DIR:-/tmp}/hypr_gamemode.state"
SAVED="${XDG_STATE_HOME:-$HOME/.local/state}/true-frutiger/lectura"
[ "${1:-}" = fondo ] || exec 9>"${XDG_RUNTIME_DIR:-/tmp}/hypr_lectura.lock"      # dos pulsaciones seguidas: una detrás de otra
[ "${1:-}" = fondo ] || flock -w 5 9 || exit 1

bar()  { quickshell ipc call bar reading "$1" "$2" >/dev/null 2>&1; }
wall() { busctl --user --timeout=2 call org.waywallen.waywallen.Daemon /org/waywallen/waywallen/Daemon org.waywallen.waywallen.Daemon1 "$1" >/dev/null 2>&1; }
temp() { hyprctl hyprsunset temperature "$1" >/dev/null 2>&1; }
glide() {   # de $1 a $2 en unos 0,7 s
    for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do temp $(( $1 + ($2 - $1) * i / 14 )); sleep 0.04; done
}
good() { [[ "$1" =~ ^[0-9]{4}$ ]] && [ "$1" -ge 2500 ] && [ "$1" -le 6000 ]; }

K=$(cat "$SAVED" 2>/dev/null); good "$K" || K=4200

case "${1:-}" in
calor)
    good "${2:-}" || exit 1
    mkdir -p "${SAVED%/*}"; echo "$2" > "$SAVED"
    [ -e "$STATE" ] && { echo "$2" > "$STATE"; temp "$2"; bar true "$2"; }
    exit 0 ;;
fondo)
    # Primero que pinte: pausado antes de su primera imagen, el fondo queda vacío
    wall Resume; sleep 2.5
    [ -e "$STATE" ] && wall Pause
    exit 0 ;;
esac

gone() { for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x hyprsunset >/dev/null || return; sleep 0.03; done; }   # que cierre del todo
start_sun() {   # hyprsunset en marcha a 6000 K, casi sin cambio todavía
    command -v hyprsunset >/dev/null || return 1
    pgrep -x hyprsunset >/dev/null && return 0
    setsid -f hyprsunset -t 6000 >/dev/null 2>&1 9>&-
    for i in 1 2 3 4 5 6 7 8 9 10; do temp 6000 && hyprctl hyprsunset temperature 2>/dev/null | grep -q '^[0-9]' && break; sleep 0.1; done
}

# Con la barra en marcha, el paso lo llevan las luciérnagas (quickshell/Fireflies.qml). Llaman a:
#   ya  = cambiar el modo (la pantalla está tapada por su foto)
#   luz = calentar la pantalla. Hyprland funde el cambio de color él solo, en medio segundo.
# Sin barra, o jugando, se hace aquí directamente.
step="${1:-}"
if [ -z "$step" ] && [ "$(quickshell ipc call bar fireflies "$K" 2>/dev/null)" = si ]; then exit 0; fi
go() { quickshell ipc call bar lightGo >/dev/null 2>&1; }

if [ "$step" = luz ]; then
    [ -e "$STATE" ] && pgrep -x hyprsunset >/dev/null && { temp "$K"; go; }
elif [ -e "$STATE" ]; then
    rm -f "$STATE"
    [ "$step" = ya ] && pkill -x hyprsunset && go
    bar false "$K"
    [ -e "$GAMING" ] || hyprctl reload >/dev/null 2>&1    # jugando no: devolvería los efectos
    wall Resume
    if [ "$step" != ya ] && pgrep -x hyprsunset >/dev/null; then glide "$K" 6000; pkill -x hyprsunset; fi
    gone
else
    echo "$K" > "$STATE"
    bar true "$K"
    [ -e "$GAMING" ] || hyprctl reload >/dev/null 2>&1
    wall Pause
    if start_sun; then
        [ "$step" = ya ] || glide 6000 "$K"
    else
        notify-send -i dialog-information "Modo lectura" "Falta hyprsunset para la pantalla cálida: sudo pacman -S hyprsunset"
    fi
fi
exit 0
