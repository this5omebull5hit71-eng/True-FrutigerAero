#!/bin/sh
# Tras tocar un .frag o comun.glsl
cd "$(dirname "$0")" || exit 1
for f in ${@:-*.frag}; do /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o "$f.qsb" "$f" || echo "FALLA $f"; done
