import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// GOTA QUE ABRE UNA APP (btop, volumen, WiFi): se despega de la barra, cae, bota en el
// fondo, sube al centro hecha burbuja y se hincha hasta ser la ventana.
// Solo es dibujo: no toma el foco y deja pasar los clics.
// Todo sale del reloj de FallingDrop.qml ("t"); aquí se sigue desde el golpe ("s").
PanelWindow {
    id: win

    property string appId        // la ventana que se espera
    property real fromX: 0
    signal launch()              // momento de abrir la app
    signal finished()

    // AJUSTES (segundos)
    property real ground: 0.05   // lo que pasa aplastada en el suelo
    property real rise: 0.44     // del suelo al centro
    property real lead: 0.25     // lo que tarda la app en salir: se abre con esta antelación
    property real patience: 5    // si no sale, la burbuja se apaga

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}

    FallingDrop {
        id: drop
        anchors.fill: parent
        running: win.height > 100   // cuando la ventana ya tiene tamaño
        fromX: win.fromX
        tForm: 0.28
        tFall: 0.36
        power: 0.6
        bounces: true
        linger: win.patience + 1
    }
    readonly property real s: drop.s
    readonly property bool launchNow: s >= ground + rise - lead
    onLaunchNowChanged: if (launchNow) launch()

    // ---- La ventana de la app ----
    readonly property var app: launchNow ? Hyprland.toplevels.values.find(t => t.wayland && t.wayland.appId === appId) : undefined
    property real born: -1       // en qué momento apareció
    onAppChanged: if (app && born < 0) { born = s; Hyprland.refreshToplevels(); }
    readonly property var box: app && app.lastIpcObject ? app.lastIpcObject : null
    readonly property real boxW: box && box.size ? box.size[0] : 600
    readonly property real boxH: box && box.size ? box.size[1] : 450
    // Centro de la zona libre (bajo la barra de 52 px), que es donde Hyprland centra
    readonly property real midX: width / 2
    readonly property real midY: (height + 52) / 2
    // Cuánto ha crecido la ventana: el muelle "gota" de hypr/Animations.lua (220 / 21), con
    // su misma fórmula, para que el borde de la burbuja y el de la ventana vayan juntos
    readonly property real age: born < 0 ? 0 : s - born
    readonly property real grown: 1 - Math.exp(-10.5 * age) * (Math.cos(10.48 * age) + Math.sin(10.48 * age))
    readonly property bool over: age > 0.5 || s > patience
    onOverChanged: if (over) finished()

    // ---- La burbuja ----
    Item {
        id: bubble
        visible: win.s > 0 && !win.over
        readonly property real k: Math.max(0, Math.min(1, (win.s - win.ground) / win.rise))   // 0 = suelo, 1 = centro
        readonly property real r: drop.mix(drop.size, 34, drop.smooth(k))
        // Gelatina: se aplasta al tocar y vibra hasta calmarse
        readonly property real jelly: 1 - 0.4 * Math.exp(-win.s * 7) * Math.cos(win.s * 24)
        readonly property real wait: Math.max(0, win.s - win.ground - win.rise)               // esperando a la app
        readonly property real w: Math.max(2 * r, win.boxW * win.grown)
        readonly property real h: Math.max(2 * r, win.boxH * win.grown)
        readonly property real fade: (1 - drop.smooth((win.age - 0.1) / 0.36)) * (1 - drop.smooth((win.s - win.patience + 0.4) / 0.4))

        // Sube frenándose, como algo lanzado hacia arriba que llega justo
        readonly property real cx: drop.mix(win.fromX, win.midX, 1 - Math.pow(1 - k, 1.7))
        readonly property real cy: win.midY + (win.height - r * jelly - win.midY) * (1 - k) * (1 - k) + 5 * Math.sin(wait * 5)

        component Halo: Rectangle {
            property real spread: 2
            anchors { fill: parent; margins: -spread }
            radius: parent.radius + spread
            color: "transparent"
            border.width: 1
            border.color: "#5900f2fe"
        }
        Rectangle {
            id: skin
            x: bubble.cx - width / 2; y: bubble.cy - height / 2
            width: bubble.w; height: bubble.h
            radius: Math.max(14, Math.min(width, height) / 2 * (1 - drop.smooth(win.age / 0.3)))   // 14 = esquinas de las ventanas
            opacity: bubble.fade
            border.width: 1.6
            // Se deforma como un círculo de goma (ovalado), no como una pastilla
            transform: Scale {
                origin.x: skin.width / 2; origin.y: skin.height / 2
                xScale: win.born < 0 ? 1 / Math.sqrt(bubble.jelly) : 1
                yScale: win.born < 0 ? bubble.jelly : 1
            }
            border.color: "#e6bffcff"
            // De gota llena a burbuja de cristal; al abrirse la ventana, se vacía
            readonly property real fill: drop.mix(0.95, 0.5, bubble.k) * (1 - drop.smooth(win.age / 0.22))
            gradient: Gradient {
                GradientStop { position: 0.0;  color: Qt.rgba(0.0, 0.42, 0.56, skin.fill) }
                GradientStop { position: 0.55; color: Qt.rgba(0.0, 0.66, 0.82, skin.fill) }
                GradientStop { position: 1.0;  color: Qt.rgba(0.62, 0.97, 1.0, skin.fill) }
            }
            Halo { spread: 1; border.color: "#8000f2fe" }
            Halo { spread: 3; border.color: "#3300f2fe" }
            // Brillo
            Rectangle {
                x: parent.width * 0.2; y: parent.height * 0.2
                width: bubble.r * 0.34; height: bubble.r * 0.55; radius: width / 2
                rotation: 25
                opacity: 1 - drop.smooth(win.age / 0.15)
                color: "#d9ffffff"
            }
        }
    }
}
