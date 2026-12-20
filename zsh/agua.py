#!/usr/bin/env python3
# BARRAS DE AGUA (elegido por el usuario entre tres maquetas): la música en la terminal, de azul
# a cian, con la punta de luz y su reflejo moviéndose en el agua de abajo. cava solo escucha y
# manda las alturas; aquí se dibujan (cava no sabe hacer el reflejo). La abre cava() en
# funciones.zsh. Salir: q, Esc o Ctrl+C. En silencio no llegan datos y no gasta.
import math, os, select, shutil, signal, struct, subprocess, sys, tempfile, termios, time, tty
FPS, ANCHO, HUECO = 30, 2, 1            # datos por segundo; letras por barra y entre barras
AGUA = 0.30                             # parte de la ventana que es agua
TONOS = [(0, (8, 74, 124)), (.35, (0, 150, 200)), (.7, (60, 222, 246)), (1, (150, 250, 255))]
def tono(k):
    for (a, x), (b, y) in zip(TONOS, TONOS[1:]):
        if k <= b: f = (k - a) / (b - a); return tuple(round(p + (q - p) * f) for p, q in zip(x, y))
    return TONOS[-1][1]
fg = lambda c: "\033[38;2;%d;%d;%dm" % c
flojo = lambda c, k: tuple(round(v * k) for v in c)

class Oido:                             # cava en modo datos: 2 bytes por barra
    def __init__(s, n):
        s.n, s.resto = n, b""
        s.f = tempfile.NamedTemporaryFile("w", suffix=".conf"); s.f.write(
            f"[general]\nbars={n}\nframerate={FPS}\nsleep_timer=2\n[input]\nmethod=pipewire\nsource={os.environ.get('CAVA_FUENTE', 'auto')}\n"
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

class Dibujo:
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

def main():
    cambio = [False]; signal.signal(signal.SIGWINCH, lambda *_: cambio.__setitem__(0, True))
    for x in (signal.SIGTERM, signal.SIGHUP): signal.signal(x, lambda *_: sys.exit(0))
    antes = termios.tcgetattr(0); d = Dibujo(); o = Oido(d.n)
    try:
        tty.setcbreak(0); sys.stdout.write("\033[?1049h\033[?25l\033[2J"); d.pinta([0] * d.n, 0)
        while True:
            listos = select.select([o.fd, 0], [], [], .25)[0]
            if cambio[0]:
                cambio[0] = False; n = d.n; d = Dibujo(); sys.stdout.write("\033[2J"); d.pinta([0] * d.n, 0)
                if d.n != n: o.fin(); o = Oido(d.n)
                continue
            if 0 in listos and (os.read(0, 64)[:1] in (b"q", b"Q", b"\x1b", b"")): return 0
            if o.fd in listos:
                v = o.lee()
                if v is False: return "cava se cerró: ¿hay sonido? Prueba con: command cava"
                if v: d.pinta(v, time.monotonic())
    except KeyboardInterrupt: return 0
    finally:
        o.fin(); termios.tcsetattr(0, termios.TCSADRAIN, antes); sys.stdout.write("\033[0m\033[?25h\033[?1049l"); sys.stdout.flush()
if __name__ == "__main__": sys.exit(main())
