import QtQuick
import Quickshell

// SILUETA DE LUZ de una app: un solo color, para que se lea a 14 px.
// Los dibujos son letras de JetBrainsMono Nerd Font (códigos en nerdfonts.com/cheat-sheet).
// Orden: 1) la lista `known`  2) el tipo de app según su ficha .desktop  3) una ventanita.
Item {
    id: glyph
    required property string appId

    // [parte del nombre de la app, dibujo]. Gana la primera que coincide.
    // El nombre de una app abierta sale con: hyprctl clients | grep class
    readonly property var known: [
        [/btop|htop/, 0xF0430], [/nmtui/, 0xF05A9],
        [/kitty|foot|alacritty|xterm/, 0xF018D],
        [/claude/, 0xF0674],
        [/zen.browser|^zen$/, 0xF059F], [/firefox/, 0xF0239], [/chrom/, 0xF02AF],
        [/dolphin|nautilus|thunar/, 0xF024B],
        [/discord|vesktop/, 0xF066F], [/spotify/, 0xF04C7],
        [/steam_app|\.exe$/, 0xF0297], [/steam/, 0xF04D3],
        [/codium|code/, 0xF0A1E], [/vim/, 0xE62B],
        [/obsproject|^obs$/, 0xF0567], [/vlc/, 0xF057C], [/mpv/, 0xF040C],
        [/pavucontrol/, 0xF057E], [/blueman/, 0xF00AF],
        [/waywallen|wallpaper/, 0xF0E09], [/cpu-x/, 0xF061A],
        [/minecraft/, 0xF0373], [/terraria|tmodloader/, 0xF0531],
        [/calc/, 0xF04EB], [/impress/, 0xF0428], [/libreoffice|soffice/, 0xF0219]
    ]
    // Para las apps que instales después: su tipo
    readonly property var kinds: [
        ["Game", 0xF0297], ["WebBrowser", 0xF059F], ["TerminalEmulator", 0xF018D], ["FileManager", 0xF024B],
        ["Video", 0xF040C], ["Audio", 0xF075A], ["Graphics", 0xF02E9], ["Office", 0xF0219],
        ["TextEditor", 0xF03EB], ["Development", 0xF0169], ["Settings", 0xF0493], ["System", 0xF0493]
    ]
    readonly property int code: {
        const id = appId.toLowerCase();
        const k = known.find(p => p[0].test(id));
        if (k) return k[1];
        // Leer la lista hace que esto se repita cuando termina de cargar (al arrancar está vacía)
        const e = DesktopEntries.applications.values.length > 0 ? DesktopEntries.heuristicLookup(appId) : null;
        const cats = e ? Array.from(e.categories) : [];
        const t = kinds.find(p => cats.includes(p[0]));
        return t ? t[1] : 0;
    }

    // Degradado de luz en tres franjas: a este tamaño se funden, y no gasta un shader
    Repeater {
        model: glyph.code ? ["#e8feff", "#a0f0fb", "#52dff3"] : []
        Item {
            required property int index
            required property string modelData
            y: index * glyph.height / 3
            width: glyph.width; height: glyph.height / 3
            clip: true
            Text {
                y: -parent.y
                width: glyph.width; height: glyph.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: String.fromCodePoint(glyph.code)
                color: Paleta.c(parent.modelData)
                font.family: "JetBrainsMono Nerd Font Propo"   // Propo = cada dibujo con su ancho real: centrado
                font.pixelSize: glyph.height
                renderType: Text.CurveRendering   // bordes limpios: el normal deja un hilo naranja
            }
        }
    }
    MiniWindow { visible: !glyph.code; anchors.centerIn: parent; width: 12; height: 10 }
}
