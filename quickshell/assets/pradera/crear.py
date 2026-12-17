#!/usr/bin/env python3
"""Dibuja las colinas de la pradera (menú de apagado, Meadow.qml).

Genera back.svg (colina del fondo) y front.svg (colina de delante, con
hierba y margaritas). Las matas y flores salen de una semilla fija: al
volver a ejecutarlo el dibujo es el mismo. Uso: python3 crear.py
"""
import math
import random
from pathlib import Path

W, H = 1366, 768
AQUI = Path(__file__).parent
rnd = random.Random(7)


def colina(y0, amp, fases):
    """Contorno suave de una colina: suma de senos, de izquierda a derecha."""
    pts = []
    for x in list(range(0, W, 12)) + [W]:   # hasta el borde derecho justo
        y = y0 + sum(a * math.sin(x / l + f) for a, l, f in fases) * amp
        pts.append((x, y))
    return pts


def camino(pts):
    d = f"M0 {H} L{pts[0][0]} {pts[0][1]:.1f} "
    d += " ".join(f"L{x} {y:.1f}" for x, y in pts[1:])
    return d + f" L{W} {H} Z"


def linea(pts):
    return "M" + " L".join(f"{x} {y:.1f}" for x, y in pts)


def altura(pts, x):
    i = min(int(x // 12), len(pts) - 2)
    (x0, y0), (x1, y1) = pts[i], pts[i + 1]
    return y0 + (y1 - y0) * (x - x0) / (x1 - x0)


# --- Colina del fondo: más clara y algo azulada por la distancia ---
fondo = colina(560, 1, [(34, 260, 0.4), (18, 120, 2.0)])
back = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#9be86a"/>
      <stop offset="0.25" stop-color="#55c447"/>
      <stop offset="1" stop-color="#2a8f3a"/>
    </linearGradient>
  </defs>
  <path d="{camino(fondo)}" fill="url(#g)"/>
  <path d="{linea(fondo)}" fill="none" stroke="#e8ffd0" stroke-width="3" opacity="0.7"/>
  <path d="{camino(fondo)}" fill="#bfeaff" opacity="0.22"/>
</svg>
'''
(AQUI / "back.svg").write_text(back)

# --- Colina de delante: verde lima brillante con reflejo, matas y margaritas ---
frente = colina(640, 1, [(46, 300, 2.6), (14, 90, 0.3)])
matas = []
for _ in range(150):
    x = rnd.uniform(-10, W + 10)
    base = altura(frente, min(max(x, 0), W)) + rnd.uniform(4, 130)
    if base > H + 10:
        continue
    lejos = (base - 600) / 170          # más abajo = más cerca = más grande y oscura
    for _ in range(rnd.randint(3, 5)):
        alto = rnd.uniform(14, 26) * (0.7 + lejos)
        inc = rnd.uniform(-0.5, 0.5)
        ancho = rnd.uniform(2.0, 3.4) * (0.7 + lejos * 0.6)
        tx, ty = x + inc * alto, base - alto
        cx, cy = x + inc * alto * 0.2, base - alto * 0.6
        verde = rnd.choice(["#2f9e22", "#3cb62a", "#258a1c", "#56cc33"])
        matas.append(
            f'<path d="M{x - ancho:.1f} {base:.1f} Q{cx:.1f} {cy:.1f} {tx:.1f} {ty:.1f} '
            f'Q{cx + ancho:.1f} {cy:.1f} {x + ancho:.1f} {base:.1f}Z" fill="{verde}"/>')
flores = []
for _ in range(26):
    x = rnd.uniform(20, W - 20)
    y = altura(frente, x) + rnd.uniform(30, 150)
    if y > H - 6:
        continue
    r = rnd.uniform(3.2, 5.5) * (0.7 + (y - 600) / 250)
    petalos = "".join(
        f'<ellipse cx="{x + math.cos(a) * r:.1f}" cy="{y + math.sin(a) * r * 0.6:.1f}" '
        f'rx="{r * 0.62:.1f}" ry="{r * 0.36:.1f}" transform="rotate({math.degrees(a):.0f} '
        f'{x + math.cos(a) * r:.1f} {y + math.sin(a) * r * 0.6:.1f})"/>'
        for a in [i * math.tau / 8 for i in range(8)])
    flores.append(f'<g fill="#ffffff">{petalos}</g>'
                  f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 0.4:.1f}" fill="#ffd02a"/>')

front = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
  <defs>
    <linearGradient id="g" x1="0" x2="0" gradientUnits="userSpaceOnUse" y1="590" y2="{H}">
      <stop offset="0" stop-color="#b8f53e"/>
      <stop offset="0.22" stop-color="#6fd92c"/>
      <stop offset="0.6" stop-color="#34ad22"/>
      <stop offset="1" stop-color="#1a7417"/>
    </linearGradient>
    <linearGradient id="brillo" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="#ffffff" stop-opacity="0"/>
      <stop offset="0.45" stop-color="#ffffff" stop-opacity="0.85"/>
      <stop offset="0.8" stop-color="#ffffff" stop-opacity="0.35"/>
      <stop offset="1" stop-color="#ffffff" stop-opacity="0"/>
    </linearGradient>
    <radialGradient id="reflejo" cx="900" cy="660" r="420" gradientUnits="userSpaceOnUse" gradientTransform="translate(0 660) scale(1 0.22) translate(0 -660)">
      <stop offset="0" stop-color="#f4ffd8" stop-opacity="0.45"/>
      <stop offset="1" stop-color="#f4ffd8" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <path d="{camino(frente)}" fill="url(#g)"/>
  <path d="{camino(frente)}" fill="url(#reflejo)"/>
  <path d="{linea(frente)}" fill="none" stroke="url(#brillo)" stroke-width="4"/>
  {"".join(matas)}
  {"".join(flores)}
</svg>
'''
(AQUI / "front.svg").write_text(front)
print("back.svg y front.svg listos")
