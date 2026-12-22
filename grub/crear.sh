#!/bin/bash
# Rehace el tema de GRUB (grub/darwin) desde grub/fuente. Necesita chromium, ffmpeg, rsvg-convert y grub-mkfont.
set -e
cd "$(dirname "$0")"; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
nav() { timeout 40 chromium --headless=new --use-angle=gl-egl --ignore-gpu-blocklist --user-data-dir="$t/nav" --hide-scrollbars "$@" 2>/dev/null; }
nav --window-size=1366,768 --screenshot="$t/f.png" "file://$PWD/fuente/fondo.html" >/dev/null
ffmpeg -loglevel error -y -i "$t/f.png" -pix_fmt rgb24 darwin/fondo.png      # GRUB no lee PNG entrelazados ni de 16 bits
rsvg-convert fuente/punto.svg -o darwin/elegido_w.png
for n in 25 18; do
    nav --virtual-time-budget=4000 --dump-dom "file://$PWD/fuente/letras.html#$n" | sed -n '/STARTFONT/,/ENDFONT/p' | sed 's/.*STARTFONT/STARTFONT/; s/ENDFONT.*/ENDFONT/' > "$t/$n.bdf"
    grub-mkfont -s $n -n Darwin -o darwin/darwin-$n.pf2 "$t/$n.bdf"
done
ls -l darwin
