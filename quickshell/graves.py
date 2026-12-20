#!/usr/bin/env python3
# OÍDO DE GRAVES: escucha lo que suena y escribe una línea por cada golpe de bombo ("pum"), con
# su fuerza de 0 a 1. Lo usa MediaPanel.qml para que el agua salte; solo corre con el reproductor
# abierto y sonando. No graba ni guarda nada.
# cava no vale para esto: suaviza los graves y se pierde más de la mitad de los golpes.
# Se pide el sonido a 2000 muestras por segundo: casi no gasta, y lo agudo ya viene quitado.
#   graves.py [dispositivo]   (por defecto, lo que sale por los altavoces)
#   graves.py -               (lee el sonido de la entrada, para probar: escribe el segundo y la fuerza)
import math, struct, subprocess, sys
RATE, STEP = 2000, 30                 # 15 ms por paso
CUT = 1 - math.exp(-2 * math.pi * 105 / RATE)   # filtro: se queda con lo de menos de ~105 Hz
MIN_GAP = 0.20                        # segundos mínimos entre golpes

def listen(read, hit):
    a = b = c = full = 0.0; slow = old = peak = 0.0; n = 0; last = -1.0; hist = [0.0] * 4
    while True:
        raw = read(STEP * 2)
        if len(raw) < STEP * 2: return
        top = 0.0
        for s in struct.unpack("<%dh" % STEP, raw):
            a += (s - a) * CUT; b += (a - b) * CUT; c += (b - c) * CUT   # tres pasadas: corta mejor
            top = max(top, abs(c)); full = max(full, abs(s))
        n += 1; now = n * STEP / RATE
        e = max(top / 32768, old * 0.80)                # sube al instante, baja en ~60 ms
        rise = e - min(hist)                            # cuánto ha subido en los últimos 60 ms
        peak = max(peak * 0.9985, e, 0.004)             # el golpe más fuerte reciente: se adapta al volumen
        # la última condición: que sea grave de verdad, no el resto de una voz o una guitarra
        if rise > 0.28 * peak and e > 1.25 * slow and e > 0.35 * peak and top > 0.14 * full and now - last > MIN_GAP:
            last = now
            hit(now, min(1.0, 0.35 + 0.65 * e / peak))
        full *= 0.985
        hist = hist[1:] + [e]; old = e; slow += (e - slow) * 0.045

if len(sys.argv) > 1 and sys.argv[1] == "-":
    listen(sys.stdin.buffer.read, lambda t, s: print(f"{t:.2f} {s:.2f}"))
else:
    dev = sys.argv[1] if len(sys.argv) > 1 else "@DEFAULT_MONITOR@"
    # setpriv: si este programa se cierra, el que escucha se cierra con él
    rec = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "parec", "-d", dev, "--rate=%d" % RATE, "--format=s16le",
                            "--channels=1", "--latency-msec=20", "--client-name=graves"], stdout=subprocess.PIPE)
    listen(rec.stdout.read, lambda t, s: print(f"{s:.2f}", flush=True))
