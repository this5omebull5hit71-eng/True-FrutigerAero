#!/usr/bin/env python3
# LA MÚSICA EN LA TERMINAL. La abre cava() en funciones.zsh.
#   Pecera (elegida por el usuario): la música es la superficie del agua, con los graves en el
#   centro; nadan los peces con diadema del reproductor (peces.json, hecho por crear-peces.py).
#   Barras: de azul a cian, con su reflejo. Tecla b o espacio = cambiar; q, Esc o Ctrl+C = salir.
# cava solo escucha y manda las alturas; aquí se dibuja, y solo las letras que cambian.
import json, math, os, random, select, shutil, signal, struct, subprocess, sys, tempfile, termios, time, tty
ANCHO, HUECO = 2, 1                     # letras por barra y entre barras
AGUA = 0.30                             # parte de la ventana que es agua
TONOS = [(0, (8, 74, 124)), (.35, (0, 150, 200)), (.7, (60, 222, 246)), (1, (150, 250, 255))]
def tono(k):
    for (a, x), (b, y) in zip(TONOS, TONOS[1:]):
        if k <= b: f = (k - a) / (b - a); return tuple(round(p + (q - p) * f) for p, q in zip(x, y))
    return TONOS[-1][1]
fg = lambda c: "\033[38;2;%d;%d;%dm" % c
flojo = lambda c, k: tuple(round(v * k) for v in c)

class Oido:                             # cava en modo datos: 2 bytes por barra
    def __init__(s, n, fps):
        s.n, s.resto = n, b""
        s.f = tempfile.NamedTemporaryFile("w", suffix=".conf"); s.f.write(
            f"[general]\nbars={n}\nframerate={fps}\nsleep_timer=2\n[input]\nmethod=pipewire\nsource={os.environ.get('CAVA_FUENTE', 'auto')}\n"
            "[output]\nmethod=raw\nchannels=stereo\ndata_format=binary\nbit_format=16bit\n"); s.f.flush()
        s.p = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "cava", "-p", s.f.name], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
        s.fd = s.p.stdout.fileno()
    def lee(s):                         # la última tanda completa; None = aún no hay; False = cava se cerró
        b = os.read(s.fd, 65536)
        if not b: return False
        s.resto += b; t = s.n * 2; k = len(s.resto) // t
        if not k: return None
        d = s.resto[(k - 1) * t:k * t]; s.resto = s.resto[k * t:]
        return [v / 65535 for v in struct.unpack(f"<{s.n}H", d)]
    def fin(s): s.p.terminate(); s.p.wait(); s.f.close()

class Barras:
    QUIETO, FPS = None, 30              # en silencio no se mueve; dibujos por segundo
    def __init__(s):
        s.W, s.H = shutil.get_terminal_size()
        s.n = max(2, (s.W - 2 + HUECO) // (ANCHO + HUECO) // 2 * 2)
        s.izq = (s.W - s.n * (ANCHO + HUECO) + HUECO) // 2
        s.abajo = max(1, round(s.H * AGUA)); s.alto = max(1, s.H - s.abajo - 1)
        s.antes = [None] * s.H
        s.fondo = "\033[48;2;%d;%d;%dm" % flojo(tono(0), .75)
        s.col = [fg(tono(i / max(1, s.alto - 1))) for i in range(s.alto)]
        s.pun = [fg(tuple(round(v + (255 - v) * .6) for v in tono(i / max(1, s.alto - 1)))) for i in range(s.alto)]
        s.ref = [fg(flojo(tono(min(1, i / max(1, s.abajo) * .9)), .72 * (1 - i / s.abajo) ** 1.2 + .05)) for i in range(s.abajo)]
    def pinta(s, v, t):
        paso, sale = ANCHO + HUECO, []
        alt = [max(0, min(s.alto * 8, round(x * s.alto * 8))) for x in v]          # en octavos de letra
        filas = []
        for y in range(s.alto):
            i = s.alto - 1 - y; l, ult = [" " * s.izq], None
            for a in alt:
                q = a - i * 8
                if q <= 0: l.append(" " * paso); continue
                c = s.pun[i] if q <= 8 else s.col[i]
                if c != ult: l.append(c); ult = c
                l.append("▁▂▃▄▅▆▇█"[min(q, 8) - 1] * ANCHO + " " * HUECO)
            filas.append("".join(l).rstrip())
        # línea del agua: brilla bajo las barras altas
        l = [" " * s.izq]
        for a in alt:
            c = fg(tono(.25 + .75 * round(a / (s.alto * 8) * 6) / 6))
            l.append(f"{c}{s.fondo if a > 3 else ''}{'▔' * ANCHO}\033[49m{'▔' * HUECO}")   # el fondo es el principio del reflejo
        filas.append("".join(l))
        for i in range(s.abajo):                                                   # reflejo: más corto, apagado y con ondas
            des = round(math.sin(t * 2.2 + i * .75) * min(1.0, .2 + i * .16))                 # onda suave, más lejos de la orilla
            l = [" " * max(0, s.izq + des), s.ref[i]]
            for a in alt:
                q = a / 8 * AGUA / (1 - AGUA) * 1.1 - i - 1
                l.append(("▀" if 0 < q < .75 or (q > 0 and i > s.abajo * .55) else "█" if q > 0 else " ") * ANCHO + " " * HUECO)
            filas.append("".join(l).rstrip())
        for y, f in enumerate(filas[:s.H]):                                         # solo las líneas que cambian
            if f != s.antes[y]: sale.append(f"\033[{y + 1};1H\033[0m{f}\033[0m\033[K"); s.antes[y] = f
        if sale: sys.stdout.write("\033[?2026h" + "".join(sale) + "\033[?2026l"); sys.stdout.flush()

rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
class Pecera:
    QUIETO, FPS = .15, 20               # en silencio, los peces siguen nadando (cada 0,15 s); dibujos por segundo
    CALMA, SALTO = .43, .20             # alto del agua en reposo y cuánto puede subir (partes de la ventana)
    HONDO, CLARO, CRESTA = (3, 30, 52), (10, 122, 160), (176, 246, 255)
    NADAN = [("payaso-cian", 7, .30), ("rayas-rosa", -5.5, .12), ("amarillo-rosa", 6, .62), ("payaso-lima", -8, .55), ("rayas-lima", 5, .86), ("amarillo-cian", -6.5, .78)]
    def __init__(s):
        s.W, s.H = shutil.get_terminal_size(); W, H = s.W, s.H
        s.n = max(8, min(40, W // 4 * 2))
        s.base = H * s.CALMA; s.techo = int(H - s.base)        # primera fila que siempre es agua
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "peces.json")) as f: arte = json.load(f)
        mezcla = lambda k: tuple(round(a + (b - a) * k) for a, b in zip(s.HONDO, s.CLARO))
        s.agua = [mezcla(min(1, (H - y) / (H * (s.CALMA + s.SALTO))) ** 1.4) for y in range(H)]
        # fondo quieto: arrecife en las dos esquinas y arena
        s.suelo = {}; ar = arte.pop("arrecife")[:-3]; ah, aw = len(ar), len(ar[0]); arena = [f for f in ar[-1] if f] or ["c8b48a"]
        if H >= 16:
            for x in range(W):
                for y in range(ah):
                    m = x if x < min(aw // 2, W // 2) else x - (W - aw) if x >= max(W - aw // 2, W // 2) else None
                    c = ar[y][m] if m is not None and 0 <= m < aw else (arena[x % len(arena)] if y >= ah - 3 else None)
                    if c: s.suelo[(x, 2 * H - ah + y)] = rgb(c)
        s.peces = []
        cuantos = max(1, min(6, W // 24))
        for k, (n, v, h) in enumerate(s.NADAN[:cuantos]):
            a = [[rgb(c) if c else None for c in f] for f in arte[n]]
            if v < 0: a = [f[::-1] for f in a]
            s.peces.append(dict(a=a, w=len(a[0]), h=len(a), v=v, hondo=h, x=((k * 5 % 6 if cuantos == 6 else k) + random.random() * .4) * W / cuantos - 6, f=k * 1.7))
        s.burb = [[random.random() * W, random.random(), random.uniform(2.5, 6), random.choice("°°o·")] for _ in range(max(4, W // 11))]
        s.gotas = []; s.alt = [0.0] * W; s.graves = s.golpe = 0; s.t = None
        s.pant = {}; s.vieja = [H] * W; s.encima = set(); s.v = [0] * s.n
        s.todo = True; s.paso = 0; s.dtp = 0; s.cuerpos = {}
    def superficie(s, t):
        W, n, v = s.W, s.n, s.v
        # alisada en el espacio: agua, no barras
        for x in range(W):
            p = x / max(1, W - 1) * (n - 1); i = int(p); f = p - i; f = f * f * (3 - 2 * f)
            a = v[max(0, i - 1)] * .25 + v[i] * .75; b = v[min(n - 1, i + 1)] * .75 + v[min(n - 1, i + 2)] * .25
            s.alt[x] = a + (b - a) * f
        r = max(2, W // 45)                                        # media móvil, dos veces: olas y no picos
        for _ in range(2):
            q = [s.alt[0]] * (r + 1) + s.alt + [s.alt[-1]] * r; suma = sum(q[:2 * r + 1])
            for x in range(W): suma += q[x + 2 * r + 1] - q[x]; s.alt[x] = suma / (2 * r + 1)
        k = s.H * s.SALTO * 1.25
        return [s.base + k * min(1, a) + .22 * math.sin(x * .16 + t * 1.9) + .16 * math.sin(x * .07 - t * 1.3) for x, a in enumerate(s.alt)]
    def pinta(s, v, t):
        W, H = s.W, s.H
        dt = min(.15, t - s.t) if s.t else 0; s.t = t
        if v is not None: s.v = v
        else: s.v = [a * .8 for a in s.v]
        m = s.n // 2; g = sum(s.v[m - 3:m + 3]) / 6
        if g > s.graves + .16 and s.golpe < .5:                   # golpe de grave: salpica y los peces dan un brinco
            s.golpe = 1
            for _ in range(5): s.gotas.append([W / 2 + random.gauss(0, W * .12), None, random.gauss(0, 7), random.uniform(9, 17)])
        s.graves += (g - s.graves) * min(1, dt * 6); s.golpe = max(0, s.golpe - dt * 3)
        alto = s.superficie(t); filas = [H - a for a in alto]      # fila (con decimales) donde empieza el agua
        encima = {}                                                # (x, y) -> letra ya pintada
        # peces: dos píxeles por letra; la cola ondea. Un dibujo sí y otro no: es lo que más cuesta
        s.paso += 1; s.dtp += dt; toca = s.paso % 2 == 0 or v is None or not s.cuerpos
        pix = {}
        for p in s.peces if toca else ():
            p["x"] += p["v"] * (1 + 1.2 * s.golpe + g) * s.dtp; w, h = p["w"], p["h"]
            if p["v"] > 0 and p["x"] > W + 3: p["x"] = -w - random.uniform(2, 20)
            if p["v"] < 0 and p["x"] < -w - 3: p["x"] = W + random.uniform(2, 20)
            sitio = max(0, 2 * (H - s.techo) - h - 5); x0 = round(p["x"])
            y0 = 2 * s.techo + 2 + round(sitio * p["hondo"] + 1.2 * math.sin(t * 1.1 + p["f"]) - 2 * s.golpe)
            for i in range(w):
                X = x0 + i
                if not 0 <= X < W: continue
                cola = (i / w if p["v"] < 0 else 1 - i / w)
                dy = round(1.5 * max(0, cola - .55) / .45 * math.sin(t * (5 + 5 * g) + p["f"] - cola * 2))
                for j in range(h):
                    c = p["a"][j][i]
                    if c and 0 <= y0 + j + dy < 2 * H: pix[(X, y0 + j + dy)] = c
        if toca: s.dtp = 0; s.cuerpos = {}
        for (X, Y) in pix:
            y = Y // 2
            if (X, y) in s.cuerpos: continue
            a, b = (pix.get((X, 2 * y + d)) or s.suelo.get((X, 2 * y + d)) or s.agua[y] for d in (0, 1))
            s.cuerpos[(X, y)] = "\033[38;2;%d;%d;%d;48;2;%d;%d;%dm▀" % (*a, *b)
        encima.update(s.cuerpos)
        for b in s.burb:                                           # burbujas que suben hasta la superficie
            b[1] += b[2] * (1 + g * 1.5) * dt / H; x = int(b[0] + 1.3 * math.sin(t * 1.5 + b[0])) % W; y = int(H * (1 - b[1]))
            if y <= filas[x] + 1 or b[1] > 1: b[0], b[1] = random.random() * W, -random.random() * .3; continue
            if y < H and (x, y) not in encima and (x, 2 * y) not in s.suelo and (x, 2 * y + 1) not in s.suelo:
                encima[(x, y)] = "\033[38;2;170;238;250;48;2;%d;%d;%dm%s" % (*s.agua[y], b[3])
        vivas = []
        for q in s.gotas:                                          # gotas que saltan de la superficie
            x = int(q[0])
            if not 0 <= x < W: continue
            if q[1] is None: q[1] = filas[x] - 1
            q[0] += q[2] * dt; q[1] -= q[3] * dt; q[3] -= 34 * dt
            x, y = int(q[0]), int(q[1])
            if 0 <= x < W and y < filas[x]:
                vivas.append(q)
                if y >= 0: encima[(x, y)] = "\033[38;2;150;240;255;49m" + ("•" if q[3] > 0 else "·")
        s.gotas = vivas
        # qué letras pueden haber cambiado: alrededor de la superficie, y lo de encima de antes y de ahora
        nueva = [int(f * 8) for f in filas]; mira = set(encima) | s.encima
        for x in range(W):
            a, b = s.vieja[x], nueva[x]
            if a != b or s.todo: mira.update((x, y) for y in range(max(0, min(a, b) // 8 - 1) if not s.todo else 0, min(H, max(a, b) // 8 + 3) if not s.todo else H))
        s.todo = False; s.vieja = nueva; s.encima = set(encima); sale = []; ux = uy = -9; pant = s.pant
        for (y, x) in sorted((y, x) for x, y in mira):
            c = encima.get((x, y))
            if c is None:
                e = (y + 1) * 8 - nueva[x]                          # octavos de agua en esta letra
                if e <= 0: c = "\033[0m "
                elif e < 8: c = "\033[38;2;%d;%d;%d;49m%s" % (*s.CRESTA, "▁▂▃▄▅▆▇"[e - 1])
                elif e < 16:                                        # justo debajo de la cresta, aún clara
                    c = "\033[48;2;%d;%d;%dm " % tuple((a + 3 * b) // 4 for a, b in zip(s.CRESTA, s.CLARO))
                else:
                    a, b = s.suelo.get((x, 2 * y)), s.suelo.get((x, 2 * y + 1))
                    c = "\033[38;2;%d;%d;%d;48;2;%d;%d;%dm▀" % (*(a or s.agua[y]), *(b or s.agua[y])) if a or b else "\033[48;2;%d;%d;%dm " % s.agua[y]
            if pant.get((x, y)) == c: continue
            pant[(x, y)] = c
            if y != uy or x != ux + 1: sale.append(f"\033[{y + 1};{x + 1}H")
            sale.append(c); ux, uy = x, y
        if sale: sys.stdout.write("\033[?2026h" + "".join(sale) + "\033[0m\033[?2026l"); sys.stdout.flush()

def main():
    cambio = [False]; signal.signal(signal.SIGWINCH, lambda *_: cambio.__setitem__(0, True))
    for x in (signal.SIGTERM, signal.SIGHUP): signal.signal(x, lambda *_: sys.exit(0))
    modo = Pecera; antes = termios.tcgetattr(0); d = modo(); o = Oido(d.n, d.FPS)
    try:
        tty.setcbreak(0); sys.stdout.write("\033[?1049h\033[?25l\033[2J"); d.pinta([0] * d.n, time.monotonic())
        while True:
            listos = select.select([o.fd, 0], [], [], d.QUIETO or .25)[0]
            if 0 in listos:
                k = os.read(0, 64)[:1]
                if k in (b"q", b"Q", b"\x1b", b""): return 0
                if k in (b"b", b"B", b" "): modo = Barras if modo is Pecera else Pecera; cambio[0] = True
            if cambio[0]:
                cambio[0] = False; d = modo(); sys.stdout.write("\033[0m\033[2J"); d.pinta([0] * d.n, time.monotonic())
                o.fin(); o = Oido(d.n, d.FPS)
                continue
            if o.fd in listos:
                v = o.lee()
                if v is False: return "cava se cerró: ¿hay sonido? Prueba con: command cava"
                if v: d.pinta(v, time.monotonic())
            elif not listos and d.QUIETO: d.pinta(None, time.monotonic())
    except KeyboardInterrupt: return 0
    finally:
        o.fin(); termios.tcsetattr(0, termios.TCSADRAIN, antes); sys.stdout.write("\033[0m\033[?25h\033[?1049l"); sys.stdout.flush()
if __name__ == "__main__": sys.exit(main())
