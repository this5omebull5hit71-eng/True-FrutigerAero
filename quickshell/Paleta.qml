pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// PALETA CENTRAL. Los colores se escriben en su versión de siempre (noche, cian) y pasan por
// c("#AARRGGBB"), que devuelve el que toca según el modo. Al cambiar de modo todo se funde solo,
// porque `k` va de 0 a 1. Hoy hay dos modos: noche y lectura (hypr/scripts/lectura.sh, Super+N).
// Para el modo claro (2.0): otro modo aquí, y pasar por c() los colores de los paneles que falten.
Singleton {
    id: pal

    property bool reading: false          // modo lectura
    property int warmth: 4200             // temperatura de la pantalla en modo lectura (K)
    property real k: reading ? 1 : 0
    Behavior on k { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } }

    // Al arrancar la barra (o recargarla) con el modo ya puesto. El guion avisa de los cambios por IPC.
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr_lectura.state"
        printErrors: false
        onLoaded: { pal.reading = true; pal.warmth = parseInt(text()) || pal.warmth; }
    }

    function c(hex) {
        const a = Qt.color(hex);
        if (k <= 0) return a;
        const b = warm(a);
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a);
    }
    // Lectura: los cianes y azules pasan a ámbar suave; el blanco, a crema; lo oscuro, a marrón noche
    function warm(a) {
        const l = a.hslLightness, s = a.hslSaturation;
        if (s < 0.05 || l > 0.97) return Qt.rgba(a.r, a.g * 0.94, a.b * 0.82, a.a);
        return Qt.hsla(0.095 + 0.02 * l, s * 0.55, l * 0.95, a.a);
    }
}
