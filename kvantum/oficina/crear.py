#!/usr/bin/env python3
# TEMA DE DOLPHIN "oficina Frutiger Aero de noche": toma el tema TrueFrutiger y le cambia la
# ventana (la oficina), los botones, la selección y los menús. Escribe ../TrueFrutigerOficina.
# Solo lo usa Dolphin (../kvantum.kvconfig, [Applications]); las demás apps siguen igual.
#   python3 crear.py            (la imagen, oficina.jpg, sale de oficina.cpp)
import base64, os, re, subprocess
AQUI = os.path.dirname(os.path.abspath(__file__)); BASE = f"{AQUI}/../TrueFrutiger/TrueFrutiger"; OUT = f"{AQUI}/../TrueFrutigerOficina"
ANCHO, ALTO = 1366, 768     # en ventanas más pequeñas el fondo se recorta; no se aplasta
LUZ = 0.62                  # cuánto se ve la oficina (1 = entera): los nombres tienen que leerse
PANEL = 150                 # ancho de la sombra de la izquierda, bajo el panel lateral
TRANSPARENCIA = 8

def piezas(nombre, r, arriba, medio, abajo, borde, x0, y0, brillo=0.0):
    """Un rectángulo de cristal partido en 9 (esquinas, lados y centro). Colores: (hex, opacidad)."""
    f = lambda c: f'fill="{c[0]}" fill-opacity="{c[1]}"'; b = f(borde); L = 24; out = []
    g = lambda i, x, y, c: out.append(f'<g id="{nombre}{i}" transform="translate({x0+x},{y0+y})">{c}</g>')
    gid = f"g-{nombre}"
    out.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{arriba[0]}" stop-opacity="{arriba[1]}"/><stop offset=".46" stop-color="{medio[0]}" stop-opacity="{medio[1]}"/><stop offset="1" stop-color="{abajo[0]}" stop-opacity="{abajo[1]}"/></linearGradient>')
    e = 1.2
    g("", 40, 40, f'<rect width="{L}" height="{L}" fill="url(#{gid})"/>')
    g("-top", 40, 0, f'<rect width="{L}" height="{r}" {f(arriba)}/><rect width="{L}" height="{e}" {b}/>' + (f'<rect y="{e+.8}" width="{L}" height="1" fill="#fff" fill-opacity="{brillo}"/>' if brillo else ""))
    g("-bottom", 40, 80, f'<rect width="{L}" height="{r}" {f(abajo)}/><rect y="{r-e}" width="{L}" height="{e}" {b}/>')
    for lado, x, bx in (("-left", 0, 0), ("-right", 80, r-e)): g(lado, x, 40, f'<rect width="{r}" height="{L}" fill="url(#{gid})"/><rect x="{bx}" width="{e}" height="{L}" {b}/>')
    q = r - e
    for i, x, y, giro, c in (("-topleft", 0, 0, 0, arriba), ("-topright", 80, 0, 90, arriba), ("-bottomright", 80, 80, 180, abajo), ("-bottomleft", 0, 80, 270, abajo)):
        g(i, x, y, f'<g transform="rotate({giro},{r/2},{r/2})"><path {f(c)} d="M0,{r} A{r},{r} 0 0 1 {r},0 L{r},{r} Z"/><path {b} d="M0,{r} A{r},{r} 0 0 1 {r},0 L{r},{e} A{q},{q} 0 0 0 {e},{r} Z"/></g>')
    return "\n".join(out)

# --- La imagen: más oscura, con sombra bajo el panel lateral y en el centro, donde van los archivos
jpg = f"{AQUI}/.fondo.jpg"
luz = f"{LUZ}*(1-0.45*exp(-pow(max(X-{PANEL}*0.6\\,0)/{PANEL}\\,2)))*(1-0.20*exp(-pow((X-560)/430\\,2)-pow((Y-420)/260\\,2)))"
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"{AQUI}/oficina.jpg", "-vf", f"format=gbrp,geq=r='r(X,Y)*{luz}':g='g(X,Y)*{luz}':b='b(X,Y)*{luz}'", "-q:v", "2", jpg], check=True)
img = base64.b64encode(open(jpg, "rb").read()).decode(); os.remove(jpg)
foto = lambda i, y: f'<image id="{i}" x="3000" y="{y}" width="{ANCHO}" height="{ALTO}" preserveAspectRatio="none" xlink:href="data:image/jpeg;base64,{img}"/>'

N, AZ, LI = "#04101f", "#1a8dff", "#9cf01c"
p = [foto("window-normal", 0)]
def juego(n, r, y, estados):
    for k, (e, v) in enumerate(estados.items()): p.append(piezas(f"{n}-{e}", r, *v, x0=5000 + k*140, y0=y))
bot = {"normal": (("#bfe8ff", .16), ("#2a7fc4", .10), (N, .30), ("#8fdcff", .30), ), "focused": (("#d6f4ff", .55), (AZ, .42), ("#0a4fd0", .50), ("#bff0ff", .95)),
       "pressed": (("#0a4fd0", .6), (AZ, .5), ("#58c8ff", .6), ("#e4ff9a", .95)), "toggled": (("#d6f4ff", .50), (AZ, .45), ("#0a4fd0", .6), (LI, .95))}
juego("obtn", 8, 0, bot)
juego("osel", 10, 140, {"normal": (("#fff", 0), ("#fff", 0), ("#fff", 0), ("#fff", 0)), "focused": (("#6fd0ff", .34), (AZ, .20), ("#0a4fd0", .20), ("#8fdcff", .60)),
       "pressed": (("#6fd0ff", .62), (AZ, .50), ("#0a56d8", .62), ("#d8ff80", .95)), "toggled": (("#6fd0ff", .58), (AZ, .46), ("#0a4fd0", .58), ("#bff0ff", .95))})
juego("omenu", 8, 280, {"focused": (("#d6f4ff", .50), (AZ, .45), ("#0a4fd0", .55), ("#bff0ff", .8)), "pressed": (("#d6f4ff", .5), (AZ, .5), ("#0a4fd0", .6), (LI, .9)), "toggled": (("#d6f4ff", .46), (AZ, .4), ("#0a4fd0", .5), ("#bff0ff", .8))})

svg = open(BASE + ".svg").read()
if "xmlns:xlink" not in svg: svg = re.sub(r"<svg\b", '<svg xmlns:xlink="http://www.w3.org/1999/xlink"', svg, count=1)
i = svg.rindex("</svg>"); svg = svg[:i] + "\n".join(p) + "\n</svg>\n"

cfg = open(BASE + ".kvconfig").read()
def pon(seccion, **claves):
    global cfg
    a = cfg.index(f"[{seccion}]"); m = re.search(r"\n\[", cfg[a+1:]); b = a + 1 + m.start() if m else len(cfg); s = cfg[a:b]
    for k, v in claves.items():
        k = k.replace("_", ".") if seccion != "%General" and not k.startswith("min_") else k
        s = re.sub(rf"(?m)^{re.escape(k)}=.*$", f"{k}={v}", s) if re.search(rf"(?m)^{re.escape(k)}=", s) else s.rstrip("\n") + f"\n{k}={v}\n"
    cfg = cfg[:a] + s + cfg[b:]
marco = lambda n: dict(frame_top=n, frame_bottom=n, frame_left=n, frame_right=n)
pon("%General", comment="Oficina Frutiger Aero de noche (Dolphin)", reduce_window_opacity=TRANSPARENCIA, scroll_width=9, reduce_menu_opacity=4)
pon("Window", min_width=ANCHO, min_height=ALTO)
pon("PanelButtonTool", frame_element="obtn", interior_element="obtn", **marco(8))
pon("ToolbarButton", inherits="PanelButtonCommand", frame="true", interior="true", frame_element="obtn", interior_element="obtn", text_bold="true", **marco(8))
pon("ItemView", frame_element="osel", interior_element="osel", **marco(8))
pon("MenuItem", frame_element="omenu", interior_element="omenu")
cfg += "\n[Dialog]\ninterior=true\ninterior.element=liso\n"     # los diálogos, sin la oficina detrás
os.makedirs(OUT, exist_ok=True)
open(f"{OUT}/TrueFrutigerOficina.svg", "w").write(svg); open(f"{OUT}/TrueFrutigerOficina.kvconfig", "w").write(cfg)
print(f"TrueFrutigerOficina: {len(svg)//1024} KB")
