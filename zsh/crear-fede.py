#!/usr/bin/env python3
# FEDE EN PÍXELES para la bienvenida de la terminal. Es el mismo de los avisos (la silueta en 3D
# dentro del marco verde), dibujado en una cuadrícula y con pocos tonos. Escribe fede.ans: cada
# letra "▀" son dos píxeles, uno encima del otro.   python3 zsh/crear-fede.py
import math, os
W, N = 28, 26                            # ancho y alto en píxeles (alto par). Cada píxel mide 9 x 10: de ahí ALTO
ALTO = 10 / 9                            # (que quepa en media pantalla: al partirla, kitty dobla las líneas largas)
TONOS = ["#ffffff", "#dfe8f1", "#b7c5d3", "#8c9cad", "#64758a"]     # de la luz a la sombra
BORDE, AZUL = "#2c3b52", "#9cc9ff"       # contorno y luz fría de la derecha
FONDO = ["#ffffff", "#eaf4fc", "#d2e6f6", "#b4d4ec"]
px = [[None] * W for _ in range(N)]
bayer = [[0, 2], [3, 1]]
def tono(v, x, y, escala):               # v de 0 (luz) a 1 (sombra), con trama en las uniones
    v = v * len(escala) + (bayer[y % 2][x % 2] / 4 - .375) * .55
    return escala[max(0, min(len(escala) - 1, int(v)))]
def esquina(x, y, r, m=0):               # ¿dentro de un cuadrado de esquinas redondas?
    a = max(r + m - x, x - (W - 1 - r - m), 0); b = max(r + m - y, y - (N - 1 - r - m), 0)
    return m <= x < W - m and m <= y < N - m and math.hypot(a, b) < r + .6
CX, CY, R = 13.5, 9.1, 6.0              # cabeza
BY, BW, BH = 26.5, 10.6, 10.4            # cuerpo: centro por abajo, ancho y alto
cabeza = lambda x, y: math.hypot(x - CX, (y - CY) * ALTO) <= R
cuerpo = lambda x, y: math.hypot((x - CX) / BW, (y - BY) / BH) <= 1
for y in range(N):
    for x in range(W):
        if not esquina(x, y, 3): continue
        if not esquina(x, y, 2, 1): px[y][x] = "#1d5c16"; continue
        if not esquina(x, y, 1, 3):      # marco verde, con brillo arriba
            px[y][x] = "#c8f5a8" if y == 1 else "#8fe069" if y < N * .42 else "#56c23c" if y < N * .75 else "#2f8f24"; continue
        c = tono((y - 3) / (N - 6), x, y, FONDO)
        if cuerpo(x, y):
            v = math.hypot((x - CX + 4) / BW, (y - 16) / 12); c = tono(v * .82, x, y, TONOS)
            if not all(cuerpo(x + i, y + j) for i, j in ((1, 0), (-1, 0), (0, -1))): c = BORDE
            elif x > CX + 5 and not cuerpo(x + 2.2, y): c = AZUL
            elif math.hypot((x - CX) / 5, (y - 17.4) / 1.1) < 1 and c != BORDE: c = TONOS[4]     # sombra de la cabeza
        if cabeza(x, y):
            c = tono(math.hypot(x - CX + 2.4, y - CY + 2.6) / (R * 1.75), x, y, TONOS)
            if not all(cabeza(x + i, y + j) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))): c = BORDE
            elif x > CX + 2.5 and not cabeza(x + 2, y): c = AZUL
        px[y][x] = c
rgb = lambda c: ";".join(str(int(c[i:i+2], 16)) for i in (1, 3, 5))
out = []
for y in range(0, N, 2):
    s = ""
    for a, b in zip(px[y], px[y + 1]):
        s += "\033[0m " if not a and not b else f"\033[0;38;2;{rgb(b)}m▄" if not a else f"\033[0;38;2;{rgb(a)}m▀" if not b else f"\033[38;2;{rgb(a)};48;2;{rgb(b)}m▀"
    out.append(s + "\033[0m")
open(os.path.dirname(os.path.abspath(__file__)) + "/fede.ans", "w").write("\n".join(out) + "\n")
