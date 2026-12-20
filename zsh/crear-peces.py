#!/usr/bin/env python3
# Pasa a píxeles de terminal los peces con diadema del reproductor (quickshell/assets/musica) y el
# arrecife del calendario, y escribe peces.json, que usa agua.py. Uso: python3 zsh/crear-peces.py
import json, os, subprocess
AQUI = os.path.dirname(os.path.abspath(__file__)); A = AQUI + "/../quickshell/assets/"
PECES = {"payaso-cian": 25, "payaso-lima": 21, "amarillo-rosa": 24, "amarillo-cian": 19, "rayas-lima": 23, "rayas-rosa": 18}   # ancho en letras
def crudo(png):
    w, h = map(int, subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=width,height", "-of", "csv=p=0:s=x", png], capture_output=True, text=True, check=True).stdout.strip().split("x"))
    return w, h, subprocess.run(["ffmpeg", "-loglevel", "error", "-i", png, "-f", "rawvideo", "-pix_fmt", "rgba", "-"], capture_output=True, check=True).stdout
def encoge(w, h, d, W, viveza=1.12):
    H = max(2, round(h * W / w * .9)); filas = []              # un píxel mide 9 x 10
    for y in range(H):
        f = []
        for x in range(W):
            s = [0, 0, 0, 0]; n = 0
            for j in range(y * h // H, max(y * h // H + 1, (y + 1) * h // H)):
                for i in range(x * w // W, max(x * w // W + 1, (x + 1) * w // W)):
                    k = (j * w + i) * 4; a = d[k + 3]; n += 1; s[3] += a
                    for c in range(3): s[c] += d[k + c] * a
            if s[3] < n * 255 * .45: f.append(None); continue
            p = [v / s[3] for v in s[:3]]; m = sum(p) / 3
            f.append("%02x%02x%02x" % tuple(max(0, min(255, round(m + (v - m) * viveza))) for v in p))
        filas.append(f)
    return filas
sale = {n: encoge(*crudo(A + f"musica/{n}.png"), W) for n, W in PECES.items()}
tmp = AQUI + "/.arrecife.png"
try: subprocess.run(["rsvg-convert", "-w", "672", A + "acuario/arrecife.svg", "-o", tmp], check=True); sale["arrecife"] = encoge(*crudo(tmp), 74)
finally: os.path.exists(tmp) and os.remove(tmp)
json.dump(sale, open(AQUI + "/peces.json", "w"), separators=(",", ":"))
print({n: (len(f[0]), len(f)) for n, f in sale.items()}, os.path.getsize(AQUI + "/peces.json") // 1024, "KB")
