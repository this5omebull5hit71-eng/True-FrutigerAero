#!/usr/bin/env python3
"""Cursor "Gota de cristal" de True-Frutiger-Glass: cristal oscuro con borde neón.

Dibuja todos los cursores y los instala en ~/.local/share/icons/TrueFrutiger-Gota, en los
dos formatos: hyprcursor (Hyprland, vectorial) y Xcursor (las apps).

    python3 cursor/crear.py                                  # crear e instalar
    hyprctl setcursor TrueFrutiger-Gota 32                   # ver los cambios al momento

Necesita: rsvg-convert (librsvg), ffmpeg y hyprcursor-util (hyprcursor).
Los dibujos usan una cuadrícula de 32 x 32. Colores y formas, aquí abajo.
"""
import math, os, shutil, struct, subprocess, sys, tempfile

NOMBRE = "TrueFrutiger-Gota"
NEON = "#00f2fe"
ROJO = "#ff6b7a"                 # prohibido: el mismo rojo de los avisos urgentes
TAMANOS = [24, 32, 48, 64]       # para las apps (Hyprland escala solo)
CUADROS, RETARDO = 20, 50        # espera: 20 dibujos, 50 ms cada uno = 1 vuelta por segundo

# ============================ PIEZAS ============================
DEFS = """<defs>
<linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="3" x2="0" y2="28"><stop offset="0" stop-color="#0a2a3c"/><stop offset=".55" stop-color="#04506c"/><stop offset="1" stop-color="#00b4d8"/></linearGradient>
<linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".95"/><stop offset="1" stop-color="#fff" stop-opacity=".1"/></linearGradient>
</defs>"""

def svg(*partes):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32">{DEFS}{"".join(partes)}</svg>'

def cristal(d, brillo="", color=NEON):
    """Una forma: halo, cristal con borde neón y reflejo blanco."""
    return (f'<path d="{d}" fill="none" stroke="{color}" stroke-opacity=".28" stroke-width="4.2" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="url(#g)" fill-opacity=".92" stroke="{color}" stroke-width="1.7" stroke-linejoin="round"/>'
            + (f'<path d="{brillo}" fill="url(#w)" opacity=".5"/>' if brillo else ""))

def union(formas, extra=""):
    """Varias formas que se funden en una (las manos): un solo borde por fuera."""
    capa = lambda atr: "".join(f'<path d="{d}"{t} {atr}/>' for d, t in formas)
    return (f'<g stroke-linejoin="round">{capa(f"""fill="none" stroke="{NEON}" stroke-opacity=".12" stroke-width="5.6" """)}'
            f'{capa(f"""fill="{NEON}" stroke="{NEON}" stroke-width="3" """)}{capa("""fill="url(#g)" """)}</g>{extra}')

def pastilla(x, y, w, h, r=None):
    r = min(w, h) / 2 if r is None else r
    return (f"M{x+r} {y} H{x+w-r} A{r} {r} 0 0 1 {x+w} {y+r} V{y+h-r} A{r} {r} 0 0 1 {x+w-r} {y+h} "
            f"H{x+r} A{r} {r} 0 0 1 {x} {y+h-r} V{y+r} A{r} {r} 0 0 1 {x+r} {y} Z")

def girar(s, grados): return f'<g transform="rotate({grados} 16 16)">{s}</g>'

def trazo(d, color="#ffffff", ancho=1.9):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{ancho}" stroke-linecap="round" stroke-linejoin="round"/>'

def burbuja(cx, cy, r, giro=0):
    """Burbuja con un destello que da vueltas por dentro."""
    a, b = math.radians(giro), math.radians(giro + 95)
    R = r * .68
    p = lambda t: f"{cx + R*math.cos(t):.2f} {cy + R*math.sin(t):.2f}"
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{NEON}" stroke-opacity=".28" stroke-width="4"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#g)" fill-opacity=".92" stroke="{NEON}" stroke-width="1.6"/>'
            f'<ellipse cx="{cx-r*.3}" cy="{cy-r*.44}" rx="{r*.44}" ry="{r*.25}" transform="rotate(-30 {cx-r*.3} {cy-r*.44})" fill="#fff" opacity=".6"/>'
            + trazo(f"M{p(a)} A{R} {R} 0 0 1 {p(b)}", "#ffffff", r * .17))

def insignia(dibujo, color=NEON):
    """Circulito abajo a la derecha de la flecha (copiar, ayuda...)."""
    return (f'<circle cx="23.5" cy="23.5" r="6.2" fill="#03101c" stroke="{color}" stroke-width="1.5"/>' + dibujo)

# ============================ FORMAS ============================
FLECHA = ("M4.6 4.2 C10.5 6.2 19 10 25.2 13.2 C27 14.1 26.8 15.9 25 16.5 L18.3 18.6 L15.6 25 "
          "C14.8 26.8 13 26.8 12.3 25 C9.6 18.5 6.6 10.6 4.6 4.2 Z")
BRILLO = "M7.2 6.6 C12 8.4 17.5 10.9 22 13.2 C18 13.4 13.6 14.2 11.6 17.4 C9.9 13.8 8.3 9.9 7.2 6.6 Z"
DOBLE  = "M3 16 L9.4 10.4 V14.2 H22.6 V10.4 L29 16 L22.6 21.6 V17.8 H9.4 V21.6 Z"
DOBLE_B = "M5 15.6 L8.6 12.5 V15 H23.4 V12.5 L27 15.6 Z"
MANO   = ("M11 4.6 C12.6 4.6 13.4 5.8 13.4 7.2 V12.6 C18 12.9 24.4 13.9 24.4 18 V21.6 C24.4 25.6 21.6 28 17.6 28 H15.6 "
          "C13 28 11.4 26.8 10 24.8 L6.4 19.4 C5 17.2 7.2 15.6 8.6 17.2 V7.2 C8.6 5.8 9.4 4.6 11 4.6 Z")
TEXTO  = ("M11.6 5 C13.6 5 15.2 5.5 16 6.6 C16.8 5.5 18.4 5 20.4 5 V7.6 C18.4 7.6 17.4 8.4 17.4 10 V22 C17.4 23.6 18.4 24.4 20.4 24.4 V27 "
          "C18.4 27 16.8 26.5 16 25.4 C15.2 26.5 13.6 27 11.6 27 V24.4 C13.6 24.4 14.6 23.6 14.6 22 V10 C14.6 8.4 13.6 7.6 11.6 7.6 Z")
CUATRO = "M16 2.6 L20.6 8 H17.6 V14.4 H24 V11.4 L29.4 16 L24 20.6 V17.6 H17.6 V24 H20.6 L16 29.4 L11.4 24 H14.4 V17.6 H8 V20.6 L2.6 16 L8 11.4 V14.4 H14.4 V8 H11.4 Z"
CRUZ   = "M14.9 4 H17.1 V14.9 H28 V17.1 H17.1 V28 H14.9 V17.1 H4 V14.9 H14.9 Z"
LUPA   = "M13.5 4.5 A9 9 0 1 1 13.5 22.5 A9 9 0 1 1 13.5 4.5 Z"

flecha = cristal(FLECHA, BRILLO)
doble  = cristal(DOBLE, DOBLE_B)
# Barra en medio de la doble flecha: mover la división entre columnas o filas
divisor = doble + cristal(pastilla(14.9, 6, 2.2, 20))
def lupa(signo): return cristal("M19.4 21.6 L21.8 19.2 L28 25.4 C29.4 27 27.2 29.2 25.6 27.8 Z") + cristal(LUPA) + trazo(signo)
def mano(dedos, palma, pulgar):
    return union([(pastilla(x, y, 3.6, 12), "") for x, y in dedos] + [(pastilla(*palma), ""), (pastilla(*pulgar[0]), f' transform="rotate({pulgar[1]})"')])

# nombre: (punta en la cuadrícula de 32, [dibujos], otros nombres con que lo piden las apps)
C = (16, 16); P = (3.8, 3.4)
CURSORES = {
    "default":     (P, [svg(flecha)], "left_ptr arrow top_left_arrow left-arrow"),
    "pointer":     ((11, 4), [svg(cristal(MANO, "M10 7 C10 5.9 12 5.9 12 7 V14 L10 18 Z"))], "hand hand1 hand2 pointing_hand e29285e634086352946a0e7090d73106 9d800788f1b08800ae810202380a0822"),
    "text":        (C, [svg(cristal(TEXTO))], "xterm ibeam"),
    "vertical-text": (C, [svg(girar(cristal(TEXTO), 90))], ""),
    "wait":        (C, [svg(burbuja(16, 16, 10.5, i * 360 / CUADROS)) for i in range(CUADROS)], "watch"),
    "progress":    (P, [svg(flecha, burbuja(23.8, 23.8, 5.6, i * 360 / CUADROS)) for i in range(CUADROS)], "left_ptr_watch half-busy 00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd 3ecb610c1bf2410f44200f48c40d3599"),
    "help":        (P, [svg(flecha, insignia(trazo("M21.6 22 C21.6 19.4 25.6 19.6 25.4 22 C25.3 23.4 23.5 23.4 23.5 25", ancho=1.5) + '<circle cx="23.5" cy="27.2" r=".95" fill="#fff"/>'))], "question_arrow whats_this left_ptr_help d9ce0ab605698f320427677b458ad60b 5c6cd98b3f3ebcb1f9c7f1c204630408"),
    "context-menu": (P, [svg(flecha, insignia(trazo("M21 21.4 H26 M21 23.5 H26 M21 25.6 H26", ancho=1.2)))], ""),
    "copy":        (P, [svg(flecha, insignia(trazo("M23.5 20.6 V26.4 M20.6 23.5 H26.4")))], "dnd-copy 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 b66166c04f8c3109214a4fbd64a50fc8"),
    "alias":       (P, [svg(flecha, insignia(trazo("M21.2 25.8 L25.8 21.2 M22.4 21.2 H25.8 V24.6", ancho=1.6)))], "link dnd-link 3085a0e285430894940527032f8b26df 640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8"),
    "not-allowed": (C, [svg(f'<circle cx="16" cy="16" r="10" fill="none" stroke="{ROJO}" stroke-opacity=".28" stroke-width="6.5"/><circle cx="16" cy="16" r="10" fill="#03101c" fill-opacity=".7" stroke="{ROJO}" stroke-width="3"/>' + trazo("M9.4 9.4 L22.6 22.6", ROJO, 3))], "forbidden crossed_circle circle 03b6e0fcb3499374a867c041f52298f0"),
    "no-drop":     (P, [svg(flecha, insignia(trazo("M20.6 20.6 L26.4 26.4", ROJO, 1.8), ROJO))], "dnd-none dnd-no-drop"),
    "crosshair":   (C, [svg(cristal(CRUZ))], "cross tcross cell plus color-picker cross_reverse diamond_cross"),
    "move":        (C, [svg(cristal(CUATRO))], "all-scroll fleur size_all dnd-move 4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f"),
    "grab":        (C, [svg(mano([(8.2, 8), (12.2, 5.6), (16.2, 5.8), (20.2, 8.2)], (8.2, 14, 15.6, 12.6, 5), ((1.6, 16.4, 9.5, 3.6), "38 6 18")))], "openhand hand-open 5aca4d189052212118709018842178c0 fcf21c00b30f7e3f83fe0dfd12e71cff"),
    "grabbing":    (C, [svg(mano([(8.2, 11.6), (12.2, 10.4), (16.2, 10.6), (20.2, 12)], (8.2, 14, 15.6, 12.6, 5), ((4.8, 17, 8, 3.6), "10 9 18")))], "closedhand dnd-ask 208530c400c041818281048008011002"),
    "ew-resize":   (C, [svg(doble)], "sb_h_double_arrow h_double_arrow size_hor e-resize w-resize left_side right_side sb_left_arrow sb_right_arrow 028006030e0e7ebffc7f7070c0600140"),
    "ns-resize":   (C, [svg(girar(doble, 90))], "sb_v_double_arrow v_double_arrow double_arrow size_ver n-resize s-resize top_side bottom_side sb_up_arrow sb_down_arrow 00008160000006810000408080010102"),
    "nwse-resize": (C, [svg(girar(doble, 45))], "size_fdiag bd_double_arrow nw-resize se-resize top_left_corner bottom_right_corner ul_angle lr_angle c7088f0f3e6c8088236ef8e1e3e70000"),
    "nesw-resize": (C, [svg(girar(doble, -45))], "size_bdiag fd_double_arrow ne-resize sw-resize top_right_corner bottom_left_corner ur_angle ll_angle fcf1c3c7cd4491d801f1e1c78f100000"),
    "col-resize":  (C, [svg(divisor)], "split_h 14fef782d02440884392942c11205230"),
    "row-resize":  (C, [svg(girar(divisor, 90))], "split_v 2870a09082c103050810ffdffffe0204"),
    "zoom-in":     ((13.5, 13.5), [svg(lupa("M13.5 9.8 V17.2 M9.8 13.5 H17.2"))], "zoom_in"),
    "zoom-out":    ((13.5, 13.5), [svg(lupa("M9.8 13.5 H17.2"))], "zoom_out"),
    "up-arrow":    ((16, 4), [svg(cristal("M16 4 L23 12.4 H18.2 V27 H13.8 V12.4 H9 Z"))], "up_arrow center_ptr"),
}

# ============================ CREAR ============================
def pixeles(dibujo, n):
    """SVG -> píxeles BGRA con el color ya multiplicado por la transparencia (lo pide Xcursor)."""
    png = subprocess.run(["rsvg-convert", "-w", str(n), "-h", str(n)], input=dibujo.encode(), capture_output=True, check=True).stdout
    raw = bytearray(subprocess.run(["ffmpeg", "-v", "error", "-f", "png_pipe", "-i", "-", "-f", "rawvideo", "-pix_fmt", "bgra", "-"], input=png, capture_output=True, check=True).stdout)
    for i in range(0, len(raw), 4):
        a = raw[i + 3]
        for j in range(3): raw[i + j] = raw[i + j] * a // 255
    return bytes(raw)

def xcursor(punta, dibujos):
    imgs = []
    for n in TAMANOS:
        for d in dibujos:
            x, y = (min(n - 1, round(v * n / 32)) for v in punta)
            imgs.append((n, struct.pack("<9I", 36, 0xFFFD0002, n, 1, n, n, x, y, RETARDO if len(dibujos) > 1 else 0) + pixeles(d, n)))
    pos = 16 + 12 * len(imgs); indice = b""; datos = b""
    for n, b in imgs:
        indice += struct.pack("<3I", 0xFFFD0002, n, pos + len(datos)); datos += b
    return b"Xcur" + struct.pack("<3I", 16, 0x10000, len(imgs)) + indice + datos

def main(destino):
    with tempfile.TemporaryDirectory() as tmp:
        tema, fuente = f"{tmp}/tema", f"{tmp}/fuente"
        os.makedirs(f"{tema}/cursors"); os.makedirs(f"{fuente}/hyprcursors")
        manifiesto = f"name = {NOMBRE}\ndescription = Gota de cristal oscuro con borde neon\nversion = 1.0\ncursors_directory = hyprcursors\n"
        open(f"{fuente}/manifest.hl", "w").write(manifiesto)
        for nombre, (punta, dibujos, otros) in CURSORES.items():
            open(f"{tema}/cursors/{nombre}", "wb").write(xcursor(punta, dibujos))
            carpeta = f"{fuente}/hyprcursors/{nombre}"; os.makedirs(carpeta)
            meta = f"resize_algorithm = none\nhotspot_x = {punta[0]/32:.4f}\nhotspot_y = {punta[1]/32:.4f}\n"
            for i, d in enumerate(dibujos):
                open(f"{carpeta}/{i:02d}.svg", "w").write(d)
                meta += f"define_size = 0, {i:02d}.svg" + (f", {RETARDO}" if len(dibujos) > 1 else "") + "\n"
            for o in otros.split():
                meta += f"define_override = {o}\n"
                os.symlink(nombre, f"{tema}/cursors/{o}")
            open(f"{carpeta}/meta.hl", "w").write(meta)
        r = subprocess.run(["hyprcursor-util", "--create", fuente, "--output", tmp], capture_output=True, text=True)
        hecho = f"{tmp}/theme_{NOMBRE}"
        if not os.path.isdir(f"{hecho}/hyprcursors"): sys.exit("hyprcursor-util falló:\n" + r.stdout + r.stderr)
        shutil.copytree(f"{hecho}/hyprcursors", f"{tema}/hyprcursors"); shutil.copy(f"{hecho}/manifest.hl", tema)
        open(f"{tema}/index.theme", "w").write(f"[Icon Theme]\nName={NOMBRE}\nComment=Gota de cristal oscuro con borde neón\nInherits=Adwaita\n")
        if os.path.isdir(destino): shutil.rmtree(destino)
        shutil.copytree(tema, destino, symlinks=True)
    print(f"{len(CURSORES)} cursores en {destino}")

if __name__ == "__main__":
    main(os.path.expanduser(f"~/.local/share/icons/{NOMBRE}"))
