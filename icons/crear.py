#!/usr/bin/env python3
# ICONOS DE LA OFICINA: dibuja el tema "TrueFrutiger" (carpetas de archivo de cristal, hojas,
# cajas, portarretratos, discos...) y lo deja en icons/TrueFrutiger. Lo que no está aquí sale de
# breeze-dark. Uso: python3 crear.py
# Para una carpeta nueva: una línea en CARPETAS. Para un tipo de archivo: en tipo().
import os, shutil
AQUI = os.path.dirname(os.path.abspath(__file__)); OUT = f"{AQUI}/TrueFrutiger"; BREEZE = "/usr/share/icons/breeze-dark"
AZUL, LIMA = ("#8fdcff", "#1a8dff", "#0a4fd0"), ("#e4ff9a", "#9cf01c", "#4aa80a")

# Símbolos en una cuadrícula de 40 x 40, trazo blanco
S = {
 "bajar": "M20 6v20M11 18l9 9 9-9M8 34h24", "doc": "M9 8h22M9 16h22M9 24h22M9 32h13", "nota": "M15 31V9l17-4v21M15 31a5 4.5 0 1 1-10 0a5 4.5 0 1 1 10 0M32 26a5 4.5 0 1 1-10 0a5 4.5 0 1 1 10 0",
 "foto": "M5 33l10-14 7 9 5-6 8 11zM27 10a3 3 0 1 0 .1 0", "video": "M12 7l20 13-20 13z", "casa": "M5 20L20 7l15 13M10 17v16h20V17", "mesa": "M5 8h30v19H5zM14 34h12M20 27v7",
 "gente": "M20 7a6 6 0 1 0 .1 0M8 34q0-13 12-13t12 13z", "molde": "M7 7h26v26H7zM7 16h26M17 16v17", "codigo": "M14 11L5 20l9 9M26 11l9 9-9 9", "red": "M20 5a15 15 0 1 0 .1 0M5 20h30M20 5q-13 15 0 30M20 5q13 15 0 30",
 "nube": "M12 30a7 7 0 0 1 0-14 9 9 0 0 1 17-1 7.500 7.500 0 0 1 0 15z", "candado": "M9 18h22v16H9zM13 18v-5a7 7 0 0 1 14 0v5", "juego": "M11 13h18a8 8 0 0 1 0 16q-4 0-6-4h-6q-2 4-6 4a8 8 0 0 1 0-16zM12 18v6M9 21h6M28 20v2",
 "libro": "M20 11q-6-5-14-3v22q8-2 14 3 6-5 14-3V8q-8-2-14 3zM20 11v22", "estrella": "M20 5l4.600 10 11 1.200-8.200 7.300 2.400 10.800L20 28.800l-9.800 5.500 2.400-10.800-8.200-7.300 11-1.200z", "reloj": "M20 5a15 15 0 1 0 .1 0M20 11v10l7 4",
 "tabla": "M6 8h28v24H6zM6 16h28M6 24h28M16 8v24", "barras": "M6 33h28M11 33V21M20 33V9M29 33V16", "consola": "M6 10l9 8-9 8M19 29h15", "letra": "M8 33L20 7l12 26M13 23h14", "pdf": "M6 29c8-4 14-14 13-21-1-4-4 0-1 6 3 8 9 13 15 12 4-1 1-4-5-3-8 1-16 4-19 8-2 3-5 1-3-2z",
 "engrane": "M20 13a7 7 0 1 0 .1 0M20 4v6M20 30v6M4 20h6M30 20h6M9 9l4 4M27 27l4 4M31 9l-4 4M13 27l-4 4", "cubo": "M20 4l14 8v16l-14 8-14-8V12zM6 12l14 8 14-8M20 20v16", "duda": "M12 14a8 8 0 1 1 11 7q-3 1.500-3 5M20 33v.5", "llave": "M13 15a7 7 0 1 0 .1 0M19 24l14-14M28 15l5 5",
 "enlace": "M17 23l6-6M14 19l-4 4a6 6 0 0 0 8 8l4-4M26 21l4-4a6 6 0 0 0-8-8l-4 4",
}
def simbolo(n, x, y, esc, grosor=3.4, color="#fff", brillo="#7fe9ff"):
    d = S[n]; t = f'transform="translate({x} {y}) scale({esc})" fill="none" stroke-linecap="round" stroke-linejoin="round"'
    return f'<g {t}><path d="{d}" stroke="{brillo}" stroke-opacity=".28" stroke-width="{grosor*2.3:.1f}"/><path d="{d}" stroke="{color}" stroke-width="{grosor}"/></g>'
def grad(i, *paradas, x2=0, y2=1):
    return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">' + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in paradas) + "</linearGradient>"
def svg(defs, cuerpo): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>{defs}</defs>{cuerpo}</svg>\n'
def neon(d, c, g=4):     # tubo de luz: halo, color y centro claro
    return "".join(f'<path d="{d}" fill="none" stroke="{k}" stroke-opacity="{a}" stroke-width="{w}" stroke-linecap="round"/>' for k, a, w in ((c[1], .10, g*4.4), (c[1], .20, g*2.7), (c[1], 1, g), (c[0], .95, g*.42)))
SOMBRA = '<radialGradient id="so"><stop offset="0" stop-color="#000" stop-opacity=".5"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>'
def sombra(w=56): return f'<ellipse cx="64" cy="117" rx="{w}" ry="8" fill="url(#so)"/>'

def carpeta(sim=None, c=AZUL, abierta=False):
    verde = c is LIMA
    a, b, d = ("#8ff0a0", "#1f9c66", "#06372f") if verde else ("#8fe0ff", "#1c79d6", "#06235c")
    defs = SOMBRA + grad("at", (0, b, .95), (1, d, 1)) + grad("de", (0, a, .80), (.42, b, .72), (.43, d, .80), (1, b, .88)) + grad("lu", (0, "#fff", .85), (1, "#fff", .06)) + grad("pa", (0, "#fff", 1), (1, "#b9dcf2", 1))
    frente = "M10 49Q10 43 16 43H112Q118 43 118 49L115 106Q114.500 112 108 112H20Q13.500 112 13 106Z"
    s = sombra() + f'<path d="M14 26Q14 18 22 18H45Q50 18 53 22L57 27H106Q114 27 114 35V100H14Z" fill="url(#at)" stroke="{a}" stroke-width="1.500"/>'
    # hojas que asoman
    s += '<path d="M25 32L99 29L102 80H27Z" fill="#8fb9d6"/><path d="M22 36H105V90H22Z" fill="url(#pa)"/><path d="M31 41.500H80" stroke="#5b9cc6" stroke-width="2" stroke-linecap="round"/>'
    s += f'<path d="{frente}" fill="url(#de)" stroke="{a}" stroke-width="1.800"/>'
    s += '<path d="M13 49Q13 46 17 46H111Q115 46 115 49L114 68Q64 80 14 68Z" fill="url(#lu)" opacity=".62"/>'
    s += neon("M22 105H106", c, 3.6)
    if sim: s += simbolo(sim, 43, 58, 1.05)
    return svg(defs, s)

def hoja(sim, col, etiqueta=None):
    a, b, d = col
    defs = SOMBRA + grad("pa", (0, "#f4fcff", .98), (.5, "#b5dcf0", .96), (1, "#6aa6cb", .96)) + grad("ba", (0, a, 1), (.48, b, 1), (.5, d, 1), (1, b, 1)) + grad("do", (0, "#fff", 1), (1, "#7fb4d4", 1), x2=1)
    s = sombra(42) + '<path d="M24 16Q24 9 31 9H78L104 35V108Q104 115 97 115H31Q24 115 24 108Z" fill="url(#pa)" stroke="#e8fbff" stroke-width="1.500"/>'
    s += '<path d="M78 9L104 35H85Q78 35 78 28Z" fill="url(#do)" stroke="#8fc0dc" stroke-width="1"/>'
    s += '<path d="M34 24H66M34 34H62" stroke="#4d89b0" stroke-width="3.500" stroke-linecap="round" opacity=".7"/>'
    s += f'<rect x="16" y="46" width="96" height="54" rx="10" fill="url(#ba)" stroke="{a}" stroke-width="1.500"/><path d="M19 55Q19 49 26 49H102Q109 49 109 55V66Q64 76 19 66Z" fill="#fff" opacity=".30"/>'
    return svg(defs, s + simbolo(sim, 43.5, 52.5, 1.02, 3.8, brillo=a))

def caja(sim="cubo", col=AZUL):      # caja de archivo: comprimidos y paquetes
    a, b, d = col
    defs = SOMBRA + grad("cu", (0, b, .92), (.5, d, .95), (1, "#04142e", 1)) + grad("ta", (0, "#fff", .9), (.45, a, .9), (.5, b, .95), (1, d, 1)) + grad("et", (0, "#fff", 1), (1, "#b5d8ec", 1))
    s = sombra() + f'<path d="M17 44H111L107 106Q106.500 112 100 112H28Q21.500 112 21 106Z" fill="url(#cu)" stroke="{a}" stroke-width="1.500"/><path d="M20 48H108L107 66Q64 78 21 66Z" fill="#fff" opacity=".16"/>'
    s += f'<rect x="10" y="22" width="108" height="25" rx="7" fill="url(#ta)" stroke="{a}" stroke-width="1.500"/><rect x="50" y="51" width="28" height="7" rx="3.500" fill="#020b1a" stroke="{a}" stroke-width="1"/>'
    s += '<rect x="38" y="64" width="52" height="34" rx="5" fill="url(#et)"/>' + simbolo(sim, 48, 65, .80, 3.6, "#0a4a86", "#0a4a86")
    return svg(defs, s + neon("M30 106H98", col, 3))

def marco():       # portarretratos: imágenes
    defs = SOMBRA + grad("ma", (0, "#fff", .95), (.5, "#8ccbe6", .9), (1, "#2a6f9c", .95)) + grad("ci", (0, "#0b49c9", 1), (.65, "#58c8ff", 1), (1, "#d8f6ff", 1)) + grad("lo", (0, "#c6ff4a", 1), (1, "#2f9a12", 1)) + '<clipPath id="r"><rect x="20" y="28" width="88" height="66" rx="5"/></clipPath>'
    s = sombra() + '<rect x="10" y="18" width="108" height="88" rx="11" fill="url(#ma)" stroke="#e8fbff" stroke-width="1.500"/><rect x="20" y="28" width="88" height="66" rx="5" fill="url(#ci)"/><circle cx="86" cy="45" r="13" fill="#fff" opacity=".25"/><circle cx="86" cy="45" r="7.500" fill="#fff"/>'
    s += '<path d="M20 80Q44 58 70 74T108 70V89Q108 94 103 94H25Q20 94 20 89Z" fill="#1f8a2a"/><path d="M20 86Q52 68 108 88V89Q108 94 103 94H25Q20 94 20 89Z" fill="url(#lo)"/><path d="M34 48q2-7 9-5 5-7 12 0 8 0 6 7H37q-4 0-3-2z" fill="#fff" opacity=".9"/><path d="M20 33Q20 28 25 28H103Q108 28 108 33V46Q60 48 20 70Z" fill="#fff" opacity=".22"/>'
    return svg(defs, s)

def disco(sim="nota", lima=False):
    defs = SOMBRA + '<linearGradient id="ir" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8ff4ff"/><stop offset=".25" stop-color="#3b7bff"/><stop offset=".5" stop-color="#b66bff"/><stop offset=".75" stop-color="#ff8ad0"/><stop offset="1" stop-color="#a6ff5a"/></linearGradient><radialGradient id="ce"><stop offset="0" stop-color="#1c8fe0"/><stop offset="1" stop-color="#06265e"/></radialGradient>'
    s = sombra(46) + '<circle cx="64" cy="62" r="52" fill="url(#ir)" stroke="#eaffff" stroke-width="1.500"/><circle cx="64" cy="62" r="44" fill="none" stroke="#fff" stroke-opacity=".25"/><circle cx="64" cy="62" r="37" fill="none" stroke="#fff" stroke-opacity=".22"/>'
    s += '<path d="M64 62L30 22A52 52 0 0 1 58 10Z" fill="#fff" opacity=".55"/><path d="M64 62L98 102A52 52 0 0 1 70 114Z" fill="#fff" opacity=".4"/><circle cx="64" cy="62" r="28" fill="url(#ce)" stroke="#bff6ff" stroke-width="1.500"/><path d="M40 56A25 25 0 0 1 88 56Q64 66 40 56Z" fill="#fff" opacity=".25"/>'
    return svg(defs, s + simbolo(sim, 47, 45, .85, 3.8))

def tele():        # pantalla: vídeo
    defs = SOMBRA + grad("ma", (0, "#f2fdff", .95), (.5, "#7fbfdc", .92), (1, "#235f8a", .95)) + grad("pa", (0, "#2fb4ff", 1), (.5, "#0b46b8", 1), (1, "#041a52", 1)) 
    s = sombra(44) + '<path d="M50 98H78L84 111H44Z" fill="#4f93b8"/><rect x="36" y="108" width="56" height="7" rx="3.500" fill="#bfe6f7"/><rect x="8" y="20" width="112" height="80" rx="13" fill="url(#ma)" stroke="#eaffff" stroke-width="1.500"/><rect x="17" y="29" width="94" height="60" rx="7" fill="url(#pa)"/>'
    s += simbolo("video", 43, 38, 1.05, 4.2) + '<path d="M17 36Q17 29 24 29H104Q111 29 111 36V50Q64 64 17 50Z" fill="#fff" opacity=".25"/>'
    return svg(defs, s + neon("M44 94.500H84", AZUL, 2.4))

def esfera(sim, c=LIMA):     # programas
    a, b, d = c
    defs = SOMBRA + f'<radialGradient id="e" cx=".5" cy=".85" r=".85"><stop offset="0" stop-color="{a}"/><stop offset=".45" stop-color="{b}"/><stop offset="1" stop-color="{d}"/></radialGradient>' + grad("lu", (0, "#fff", .95), (1, "#fff", .05))
    return svg(defs, sombra(44) + f'<circle cx="64" cy="62" r="50" fill="url(#e)" stroke="{a}" stroke-width="2"/>' + simbolo(sim, 38, 38, 1.3, 3.6, brillo=a) + '<ellipse cx="64" cy="35" rx="36" ry="20" fill="url(#lu)" opacity=".7"/>')

def papelera(llena=False):
    defs = SOMBRA + grad("v", (0, "#c9f6ff", .45), (.5, "#2b8fd0", .42), (1, "#0a3f86", .72)) + grad("b", (0, "#fff", .75), (1, "#fff", .04), x2=0)
    s = sombra(40) + ('<path d="M34 34L52 14L66 30L84 12L96 36Z" fill="#e9f7ff" stroke="#8fc0dc" stroke-width="1.500"/><path d="M36 40h58l-6 62H42z" fill="#cfe9f7" opacity=".55"/>' if llena else "")
    s += '<path d="M28 34L37 106Q38 113 45 113H83Q90 113 91 106L100 34Z" fill="url(#v)" stroke="#a9f0ff" stroke-width="1.800"/><path d="M46 46L51 101M64 46V101M82 46L77 101" stroke="#d8fbff" stroke-opacity=".55" stroke-width="3" stroke-linecap="round"/><path d="M33 40H95L92 62Q64 74 36 62Z" fill="url(#b)" opacity=".6"/><ellipse cx="64" cy="34" rx="37" ry="8" fill="#0a3f86" fill-opacity=".45" stroke="#d8fbff" stroke-width="2.500"/>'
    return svg(defs, s + neon("M46 108H82", LIMA if llena else AZUL, 3))

CARPETAS = {  # nombre del icono: (símbolo, neón)
 "folder": (None, AZUL), "inode-directory": (None, AZUL), "stock_folder": (None, AZUL), "folder-open": (None, AZUL), "folder-download": ("bajar", AZUL), "folder-downloads": ("bajar", AZUL), "folder-documents": ("doc", LIMA), "folder-text": ("doc", LIMA), "folder-txt": ("doc", LIMA),
 "folder-music": ("nota", AZUL), "folder-sound": ("nota", AZUL), "folder-pictures": ("foto", LIMA), "folder-picture": ("foto", LIMA), "folder-image": ("foto", LIMA), "folder-images": ("foto", LIMA), "folder-videos": ("video", AZUL), "folder-video": ("video", AZUL), "user-home": ("casa", AZUL), "folder-home": ("casa", AZUL),
 "user-desktop": ("mesa", AZUL), "desktop": ("mesa", AZUL), "folder-desktop": ("mesa", AZUL), "folder-publicshare": ("gente", LIMA), "folder-public": ("gente", LIMA), "folder-templates": ("molde", LIMA), "folder-development": ("codigo", LIMA), "folder-script": ("codigo", LIMA), "folder-html": ("codigo", LIMA),
 "folder-remote": ("red", AZUL), "folder-network": ("red", AZUL), "network-workgroup": ("red", AZUL), "network-server": ("red", AZUL), "folder-cloud": ("nube", AZUL), "folder-locked": ("candado", AZUL), "folder-encrypted": ("candado", AZUL), "folder-games": ("juego", LIMA), "folder-book": ("libro", LIMA), "folder-bookmark": ("estrella", LIMA),
 "folder-favorites": ("estrella", LIMA), "favorites": ("estrella", LIMA), "folder-temp": ("reloj", AZUL), "folder-tar": ("cubo", AZUL), "folder-projects": ("codigo", LIMA), "folder-project": ("codigo", LIMA), "folder-activities": ("engrane", AZUL), "folder-build": ("engrane", AZUL), "folder-design": ("molde", LIMA), "folder-git": ("codigo", LIMA), "folder-github": ("codigo", LIMA),
}
CIAN, ROJO, VERDE, NARANJA, MORADO, GRIS = ("#b8f6ff", "#18a8d8", "#0a6ea8"), ("#ffc0c8", "#e8364f", "#a30f2c"), ("#d4ff9a", "#58b81e", "#2c7a10"), ("#ffe0a0", "#f08a1c", "#b4540a"), ("#e2ccff", "#8a55e8", "#5526ac"), ("#d8ecf6", "#5c8cab", "#34607e")
BASES = {"texto": hoja("doc", CIAN), "pdf": hoja("pdf", ROJO), "tabla": hoja("tabla", VERDE), "charla": hoja("barras", NARANJA), "escrito": hoja("doc", AZUL), "codigo": hoja("codigo", MORADO), "consola": hoja("consola", VERDE), "letra": hoja("letra", NARANJA), "web": hoja("red", CIAN), "duda": hoja("duda", GRIS), "llave": hoja("llave", NARANJA), "ajustes": hoja("engrane", GRIS), "enlace": hoja("enlace", CIAN), "libro": hoja("libro", MORADO),
 "caja": caja(), "paquete": caja("engrane", LIMA), "foto": marco(), "audio": disco(), "iso": disco("cubo"), "video": tele(), "programa": esfera("engrane"), "app": esfera("cubo", AZUL)}
def tipo(n):      # a qué dibujo le toca cada tipo de archivo
    t = lambda *p: any(x in n for x in p)
    if t("inode-directory", "folder"): return None
    if t("pdf", "postscript", "-dvi", "djvu"): return "pdf"
    if t("deb", "rpm", "flatpak", "snap", "android.package", "appimage", "alpm"): return "paquete"
    if t("cd-image", "iso9660", "efi.i", "disk-image", "raw-disk", "cue", "cdrdao", "optical"): return "iso"
    if t("zip", "compress", "tar", "rar", "archive", "package", "lha", "lzma", "bzip", "gzip", "7z", "-ace", "-arj", "-cpio", "zstd", "stuffit", "java-archive"): return "caja"
    if t("spreadsheet", "excel", "csv", "calc", "kspread", "gnumeric", "tab-separated"): return "tabla"
    if t("presentation", "powerpoint", "impress", "kpresenter"): return "charla"
    if t("epub", "mobipocket", "fictionbook", "comic", "-cbr", "-cbz"): return "libro"
    if t("msword", "wordprocessing", "opendocument.text", "rtf", "abiword", "kword", "writer", "office-document", "richtext"): return "escrito"
    if t("font"): return "letra"
    if t("pgp", "pem", "pkcs", "certificate", "keyring", "signature", "encrypted"): return "llave"
    if n.startswith("video") or t("matroska", "flash-video", "quicktime", "-mswinurl-video"): return "video"
    if n.startswith("audio") or t("-ogg", "playlist", "midi"): return "audio"
    if n.startswith("image") or t("krita", "gimp", "photoshop", "illustrator", "drawing", "graphics"): return "foto"
    if t("html", "xhtml", "-rss", "atom", "web-archive"): return "web"
    if t("shellscript", "x-script", "text-x-bat", "powershell"): return "consola"
    if t("desktop", "theme", "config", "systemd", "ini", "designer", "qrc"): return "ajustes"
    if t("executable", "ms-dos", "msdownload", "sharedlib", "x-object"): return "programa"
    if t("symlink", "url"): return "enlace"
    if t("octet", "unknown", "none", "inode"): return "duda"
    if n in ("text-plain", "text-x-generic", "text-x-log", "text-x-readme", "text-markdown", "text-x-markdown", "text-x-copying", "text-x-authors", "text-x-install", "text-x-changelog", "text-x-nfo", "text-x-tex", "text-x-bibtex"): return "texto"
    if n.startswith("text") or t("json", "xml", "javascript", "python", "perl", "ruby", "php", "sql", "yaml", "toml", "java"): return "codigo"
    return "duda" if n.startswith("application") or n == "unknown" else None

if __name__ == "__main__":
    shutil.rmtree(OUT, ignore_errors=True)
    for d in ("places/64", "places/22", "places/16", "mimetypes/64"): os.makedirs(f"{OUT}/{d}")
    def enlace(destino, ruta):
        if not os.path.lexists(ruta): os.symlink(destino, ruta)
    hechas = {}
    def lugar(n, txt):     # la primera vez se escribe; las iguales son enlaces
        if txt in hechas: enlace(hechas[txt], f"{OUT}/places/64/{n}.svg")
        else: hechas[txt] = f"{n}.svg"; open(f"{OUT}/places/64/{n}.svg", "w").write(txt)
        for s in ("16", "22"):   # en pequeño (panel lateral, menús), los trazos finos de Breeze
            if os.path.exists(f"{BREEZE}/places/{s}/{n}.svg"): enlace(f"{BREEZE}/places/{s}/{n}.svg", f"{OUT}/places/{s}/{n}.svg")
    for n, (sim, c) in CARPETAS.items(): lugar(n, carpeta(sim, c))
    for f in sorted(os.listdir(f"{BREEZE}/places/64")):   # las demás carpetas de Breeze, lisas
        if f.startswith("folder-") and f[:-4] not in CARPETAS: lugar(f[:-4], carpeta())
    lugar("user-trash", papelera()); lugar("user-trash-full", papelera(True))
    for b, txt in BASES.items(): open(f"{OUT}/mimetypes/64/oficina-{b}.svg", "w").write(txt)
    nombres = {f[:-4] for s in ("16", "22", "32", "64") for f in os.listdir(f"{BREEZE}/mimetypes/{s}") if f.endswith(".svg")}
    nombres |= {"package-x-generic", "text-x-generic", "text-x-script", "image-x-generic", "audio-x-generic", "video-x-generic", "font-x-generic", "x-office-document", "x-office-spreadsheet", "x-office-presentation", "application-x-executable", "application-octet-stream", "unknown", "application-x-zstd-compressed-tar", "application-zstd", "application-x-cd-image", "application-x-iso9660-image", "application-vnd.efi.iso", "application-vnd.efi.img"}
    for n in sorted(nombres):
        t = tipo(n)
        if t: enlace(f"oficina-{t}.svg", f"{OUT}/mimetypes/64/{n}.svg")
    dirs = [("places/64", 64, "Places", "Scalable", 24, 512), ("mimetypes/64", 64, "MimeTypes", "Scalable", 8, 512), ("places/22", 22, "Places", "Fixed", 0, 0), ("places/16", 16, "Places", "Fixed", 0, 0)]
    with open(f"{OUT}/index.theme", "w") as f:
        f.write("[Icon Theme]\nName=TrueFrutiger\nComment=Oficina Frutiger Aero; lo demas, de Breeze\nInherits=breeze-dark,hicolor\nDirectories=" + ",".join(d[0] for d in dirs) + "\n")
        for d, s, c, t, a, b in dirs: f.write(f"\n[{d}]\nSize={s}\nContext={c}\nType={t}\n" + (f"MinSize={a}\nMaxSize={b}\n" if b else ""))
    print(len(os.listdir(f"{OUT}/places/64")), "carpetas y lugares,", len(os.listdir(f"{OUT}/mimetypes/64")), "tipos de archivo")
