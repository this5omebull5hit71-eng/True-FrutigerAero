#!/usr/bin/env python3
# Peces con diadema (auriculares) para el reproductor (MediaPanel.qml). Dibuja la diadema, la
# pone sobre las fotos de assets/bloqueo y los deja a todos mirando a la derecha.
# Necesita rsvg-convert y ffmpeg. Uso: python3 crear.py
import os, subprocess, tempfile
AQUI = os.path.dirname(os.path.abspath(__file__)); FOTOS = os.path.join(AQUI, "../bloqueo")
# foto, alto (a 400 px de ancho), altavoz (x, y), lo alto de la cabeza (x, y), radio, ¿mira a la izquierda?
PECES = {
    "amarillo": (200, (152, 122), (170, 44), 31, True),
    "payaso":   (270, (292, 96), (262, 14), 33, False),
    "rayas":    (240, (104, 138), (122, 64), 27, True),
}
COLORES = {"cian": ("#d8ffff", "#19d3f3", "#045f86"), "rosa": ("#ffe3f5", "#ff4fae", "#8a1257"), "lima": ("#f6ffd8", "#9be82e", "#3c7a08")}
MEZCLA = [("amarillo", "rosa"), ("payaso", "cian"), ("rayas", "lima"), ("amarillo", "cian"), ("rayas", "rosa"), ("payaso", "lima")]
for pez, color in MEZCLA:
    corte = 16 if pez == "amarillo" else 0                    # en esa foto asoma otro pez por arriba
    alto, (x, y), (tx, ty), r, izq = PECES[pez]; claro, medio, oscuro = COLORES[color]
    dx, dy = tx - x, ty - y; lado = 1 if izq else -1          # la cinta se curva hacia la cola
    cinta = f"M {x} {y} C {x + dx*.1 + lado*10} {y + dy*.45} {tx + lado*8} {ty + 12} {tx} {ty}"
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="400" height="{alto}" viewBox="0 0 400 {alto}">
<defs><radialGradient id="g" cx=".36" cy=".28" r=".85"><stop offset="0" stop-color="{claro}"/><stop offset=".45" stop-color="{medio}"/><stop offset="1" stop-color="{oscuro}"/></radialGradient>
<linearGradient id="b" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="{claro}"/><stop offset=".5" stop-color="{medio}"/><stop offset="1" stop-color="{oscuro}"/></linearGradient></defs>
<g fill="none" stroke-linecap="round"><path d="{cinta}" stroke="#03202e" stroke-width="28" opacity=".6"/><path d="{cinta}" stroke="url(#b)" stroke-width="22"/><path d="{cinta}" stroke="#fff" stroke-width="5" opacity=".55" transform="translate({-lado*3} 0)"/></g>
<circle cx="{x}" cy="{y}" r="{r+5}" fill="#0a1a24"/><circle cx="{x}" cy="{y}" r="{r+1}" fill="#24424f"/><circle cx="{x}" cy="{y}" r="{r-3}" fill="url(#g)"/>
<circle cx="{x}" cy="{y}" r="{r*.42}" fill="none" stroke="#fff" stroke-width="3" opacity=".45"/>
<ellipse cx="{x-r*.25}" cy="{y-r*.45}" rx="{r*.42}" ry="{r*.22}" fill="#fff" opacity=".8"/></svg>'''
    with tempfile.TemporaryDirectory() as d:
        open(d + "/d.svg", "w").write(svg)
        subprocess.run(["rsvg-convert", d + "/d.svg", "-o", d + "/d.png"], check=True)
        # 24 px de aire arriba, para que la cinta no se corte
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"{FOTOS}/pez-{pez}.png", "-i", d + "/d.png", "-filter_complex",
            f"[0]scale=400:{alto}:flags=lanczos,format=rgba,crop=400:{alto-corte}:0:{corte},pad=400:{alto+24}:0:{24+corte}:color=black@0[a];[1]format=rgba,pad=400:{alto+24}:0:24:color=black@0[b];[a][b]overlay=format=auto{',hflip' if izq else ''},scale=200:-1:flags=area",
            "-frames:v", "1", f"{AQUI}/{pez}-{color}.png"], check=True)
