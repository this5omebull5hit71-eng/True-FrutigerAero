#!/usr/bin/env python3
# PEZ QUE COME BURBUJAS: cambia el dibujo de las barras de pacman, "[####----]", por un pez que
# nada y se come las burbujas. Solo eso: el programa corre tal cual en una terminal propia (pty);
# lo que se teclea le llega igual (contraseña, Y/n, Ctrl+C) y nada se guarda. Si algo falla al
# dibujar, el texto pasa sin tocar. Lo usan sudo() y yay() en funciones.zsh.
#   pez.py <orden...>
import errno, fcntl, os, pty, re, select, signal, sys, termios, time, tty
BARRA = re.compile(rb"\[(#{0,400})(-{0,400})\](\s{1,3}(\d{1,3})%)?")
A_MEDIAS = re.compile(rb"(\[[#-]*|\[[#-]+\]\s{0,3}\d{0,3})$")     # barra cortada entre dos lecturas
PECES = [(255, 154, 74), (255, 210, 122), (255, 125, 176), (182, 240, 74), (205, 176, 255)]
c = lambda r, g, b: f"\033[38;2;{r};{g};{b}m"
def color(linea):                        # el mismo pez para el mismo paquete
    n = re.sub(rb"\x1b\[[\d;?]*[A-Za-z]", b"", re.split(rb"[\r\n]", linea)[-1]).split()
    return PECES[sum(n[0]) % len(PECES)] if n else PECES[0]
def barra(hecho, falta, por, tono):
    ancho = len(hecho) + len(falta) + 2                          # mismo sitio que ocupaba, corchetes incluidos
    if ancho < 12: return None
    lleno = por == 100 or not falta
    n = ancho - 3 if lleno else round(len(hecho) / (ancho - 2) * (ancho - 3))
    ola, t, s = "~∼~˜", int(time.time() * 6), ""
    for i in range(n):                                           # estela: de azul hondo a cian junto al pez
        k = max(0, 1 - (n - i) / 26); s += c(int(12 + 81 * k), int(84 + 156 * k), int(112 + 143 * k)) + (ola[(i + t) % 4] if i < n - 1 else " ")   # hueco: "~>" es una ligadura
    s += c(*tono) + ("><>" if lleno or t % 2 else "><(")
    s += c(120, 214, 232) + "".join("°" if (i + n) % 3 == 0 else "·" if (i + n) % 6 == 4 else " " for i in range(ancho - 3 - n))
    return s + "\033[0m"
def pintar(datos, previo):
    def uno(m):
        s = barra(m[1], m[2], int(m[4]) if m[4] else -1, color((previo + datos[:m.start()])[-400:]))
        if s is None: return m[0]
        return s.encode() + ((b"\033[1;38;2;182;240;74m" + m[3] + b"\033[0m" if m[4] == b"100" else m[3]) if m[3] else b"")
    return BARRA.sub(uno, datos)
def todo(fd, b):
    while b: b = b[os.write(fd, b):]
def main(orden):
    def medida(*_):
        try: fcntl.ioctl(fd, termios.TIOCSWINSZ, fcntl.ioctl(1, termios.TIOCGWINSZ, b"\0" * 8))
        except OSError: pass
    talla = fcntl.ioctl(1, termios.TIOCGWINSZ, b"\0" * 8); antes = termios.tcgetattr(0)
    pid, fd = pty.fork()
    if pid == 0:
        fcntl.ioctl(0, termios.TIOCSWINSZ, talla)
        try: os.execvp(orden[0], orden)
        except OSError as e: print(f"{orden[0]}: {e.strerror}"); os._exit(127)
    signal.signal(signal.SIGWINCH, medida)
    entrada, cola, previo = [0], b"", b""
    try:
        tty.setraw(0)
        while True:
            listos = select.select([fd] + entrada, [], [], 0.05 if cola else None)[0]
            if fd in listos:
                try: b = os.read(fd, 65536)
                except OSError as e:
                    if e.errno == errno.EIO: b = b""
                    else: raise
                if not b: break
                cola += b
                m = A_MEDIAS.search(cola); corte = m.start() if m and len(cola) - m.start() < 900 else len(cola)
                ya, cola = cola[:corte], cola[corte:]
            elif not listos: ya, cola = cola, b""                  # no llega el resto: no era una barra
            else: ya = b""
            if ya:
                try: sale = pintar(ya, previo)
                except Exception: sale = ya
                previo = (previo + ya)[-400:]; todo(1, sale)
            if 0 in listos:
                t = os.read(0, 4096).replace(b"\x1a", b"")         # Ctrl+Z no: lo dejaría colgado a medias
                if t: todo(fd, t)
                else: entrada = []
        if cola: todo(1, cola)
    finally: termios.tcsetattr(0, termios.TCSADRAIN, antes)
    return os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1])
if __name__ == "__main__":
    if len(sys.argv) < 2: sys.exit("uso: pez.py <orden...>")
    if not (os.isatty(0) and os.isatty(1)): os.execvp(sys.argv[1], sys.argv[1:])
    r = main(sys.argv[1:]); sys.exit(r if r >= 0 else 128 - r)
