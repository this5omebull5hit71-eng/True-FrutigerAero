#!/bin/bash
# Abre la pantalla de inicio en una ventana, sin tocar el sistema. Cualquier contraseña sirve y al entrar se cierra.
#   ./probar.sh            deja entrar        ./probar.sh denegar    rechaza la contraseña
set -e
aqui=$(cd "$(dirname "$0")" && pwd)
tema=$(mktemp -d); trap 'rm -rf "$tema"' EXIT
cp -r "$aqui/true-frutiger/." "$tema"
sed -i "s/^prueba=.*/prueba=${1:-permitir}/" "$tema/theme.conf"
QT_QPA_PLATFORM=wayland sddm-greeter-qt6 --test-mode --theme "$tema" </dev/null >/dev/null 2>&1 || true
