import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// PANEL ACUARIO (idea del usuario): la pastilla de la fecha y la cápsula se parten por abajo, cae una
// cascada y el agua llena una pecera con peces, burbujas y un arrecife. Lo que pongas
// dentro es el contenido: aparece a medida que sube el agua. Lo usa CalendarPanel.qml.
// Todo sale de un reloj ("t", en segundos). Solo gasta mientras está abierto.
PanelWindow {
    id: win

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    property var barWindow: null // la barra: un clic en ella no cuenta como "fuera"
    property bool animate: true  // false en modo gaming: aparece lleno y quieto
    property bool shown: false
    property real centerX: 0     // punto de la barra del que cae el agua
    property int panelWidth: 336 // tamaño de la pecera
    property int panelHeight: 420
    default property alias content: body.data

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    function icon(code) { return String.fromCodePoint(code); }

    // AJUSTES (segundos)
    property real tBreak: 0.16   // la cápsula cruje
    property real tFall: 0.36    // el agua llega al fondo
    property real tFill: 0.75    // se llena la pecera

    // Para MouthGlow.qml: el color del agua sube un poco por dentro de la cápsula
    readonly property color water: "#cc0590b0"
    readonly property real pour: split
    readonly property real neck: -14
    property real mouth: 41      // medio ancho de la rotura (lo pone shell.qml según la pastilla)
    readonly property real gap: mouth * split     // medio hueco en el borde de la pastilla (shell.qml)

    readonly property int pad: 14
    readonly property int above: 24     // la ventana tapa un poco la barra: ahí se dibujan las grietas
    property int pillUp: 5     // cuánto más arriba que la cápsula acaba la pastilla de la que cae (0 = es la cápsula)
    readonly property int drop: 34      // de la cápsula al borde de la pecera
    readonly property int air: 16       // del borde al agua
    implicitWidth: panelWidth + pad * 2
    implicitHeight: above + drop + panelHeight + 14

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore   // flota: no empuja las ventanas
    anchors { top: true; left: true }
    margins.top: 45 - above               // 45 = línea de abajo de la cápsula
    // Centrado bajo su punto de origen, sin salirse de la pantalla
    margins.left: Math.round(Math.max(10 - pad, Math.min(centerX - implicitWidth / 2,
                                      (screen ? screen.width : 0) - implicitWidth + pad - 10)))
    color: "transparent"
    mask: Region { x: win.pad; y: win.above + win.drop; width: win.panelWidth; height: win.panelHeight }

    // ---- El reloj ----
    property real t: animate ? 0 : 9
    FrameAnimation {
        running: win.animate && win.height > 100
        onTriggered: {
            if (!win.shown && !closing.running) win.shown = true;
            win.t += Math.min(frameTime, 0.04);
        }
    }
    Component.onCompleted: if (!animate) shown = true
    property real out: 0                  // 0 = abierto, 1 = vacío
    function close() {
        if (closing.running) return;
        shown = false;
        closing.start();
    }
    // Cerrar: la cápsula se cierra y la pecera se vacía, sin rebotes
    NumberAnimation {
        id: closing
        target: win; property: "out"; to: 1
        duration: win.animate ? 340 : 1; easing.type: Easing.InOutQuad
        onFinished: win.finished()
    }
    HyprlandFocusGrab {
        active: win.shown
        windows: win.barWindow ? [win, win.barWindow] : [win]
        onCleared: win.close()
    }

    function clamp01(k) { return Math.max(0, Math.min(1, k)); }
    function smooth(k) { k = clamp01(k); return k * k * (3 - 2 * k); }
    function mix(a, b, k) { return a + (b - a) * k; }

    readonly property real cx: centerX - margins.left
    readonly property real floorY: above + drop + panelHeight
    readonly property real restY: above + drop + air
    readonly property real split: smooth((t - tBreak) / 0.22) * (1 - smooth(out / 0.6))
    // Cae acelerando, como el agua de verdad
    readonly property real front: above + (floorY - above) * Math.pow(Math.max(0, t - tBreak) / tFall, 2)
    readonly property real fillT: t - tBreak - tFall
    readonly property real filled: 1 - Math.pow(1 - clamp01(fillT / tFill), 2)
    readonly property real level: mix(mix(floorY, restY, filled), floorY, out * out)
    readonly property real slosh: fillT < 0 ? 0 : 13 * Math.exp(-fillT * 1.9) * smooth(fillT / 0.2) + 14 * out * (1 - out)

    ShaderEffect {
        anchors.fill: parent
        property real t: win.t
        property size size: Qt.size(width, height)
        property vector4d tank: Qt.vector4d(win.pad, win.above + win.drop, win.panelWidth, win.panelHeight)
        property real lineY: win.above
        property real pillY: win.above - win.pillUp
        property real cx: win.cx
        property real mouth: win.mouth
        property real split: win.split
        property real front: win.front
        property real level: win.level
        property real slosh: win.slosh
        property real glass: win.smooth((win.t - win.tBreak) / 0.3) * (1 - win.out)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/aquarium.frag.qsb")
    }

    // ---- Bajo el agua: se va descubriendo a medida que sube ----
    Item {
        id: under
        x: win.pad; y: win.level + 2
        width: win.panelWidth; height: Math.max(0, win.floorY - 1 - y)
        clip: true
        Item {
            id: sea
            y: win.above + win.drop - under.y
            width: win.panelWidth; height: win.panelHeight
            readonly property real inX: win.cx - win.pad
            readonly property real inY: win.air + 16

            Image {
                id: weeds
                visible: false
                source: "file://" + Quickshell.shellPath("assets/acuario/algas.svg")
                sourceSize.width: 672
            }
            ShaderEffect {
                width: parent.width; height: width * 100 / 336
                anchors { bottom: parent.bottom; bottomMargin: 26 }
                property var source: weeds
                property real phase: win.t * 1.3
                property real amp: 0.02
                property real plant: 1
                fragmentShader: "file://" + Quickshell.shellPath("shaders/swim.frag.qsb")
            }

            component Swimmer: Fish { t: win.t; fromX: sea.inX; fromY: sea.inY }
            // Un banco de pececillos, que van juntos
            Repeater {
                model: 5
                Swimmer {
                    required property int index
                    art: "neon"; size: 17 + index % 3 * 2; ratio: 2
                    start: 1.15 + index * 0.07
                    homeX: 165 + [0, 20, 8, -18, 34][index]; homeY: 72 + [0, 7, 18, 12, 20][index]
                    reach: 92; bob: 7; speed: 0.42; seed: 1 + index * 0.07
                }
            }
            Swimmer { art: "cirujano"; size: 50; ratio: 120 / 84; start: 0.95; homeX: 178; homeY: 150; reach: 96; bob: 12; speed: 0.33; seed: 3.6 }
            Swimmer { art: "idolo"; size: 52; opacity: 0.88; ratio: 124 / 130; start: 1.05; homeX: 160; homeY: 226; reach: 88; bob: 14; speed: 0.26; seed: 0.4 }

            Image {
                width: parent.width; height: width * 114 / 336
                anchors.bottom: parent.bottom
                source: "file://" + Quickshell.shellPath("assets/acuario/arrecife.svg")
                sourceSize.width: 672
            }
            // Los payasos, delante, cerca de las anémonas
            Swimmer { art: "payaso"; size: 42; start: 0.9; homeX: 112; homeY: 322; reach: 58; bob: 7; speed: 0.5; seed: 2 }
            Swimmer { art: "payaso"; size: 31; start: 1.2; homeX: 150; homeY: 344; reach: 70; bob: 6; speed: 0.5; seed: 1.2 }

            Item {
                id: body
                anchors { fill: parent; topMargin: win.air }
                focus: true
                Keys.onEscapePressed: win.close()
            }
        }
    }

    // ---- El crujido: grietas de luz y esquirlas de cristal que caen ----
    Item {
        x: win.cx; y: win.above - win.pillUp
        visible: win.animate && win.t < 1.2
        Shape {
            preferredRendererType: Shape.CurveRenderer
            opacity: win.smooth(win.t / 0.05) * (1 - win.smooth((win.t - win.tBreak) / 0.25))
            transform: Scale { property real k: 0.35 + 0.65 * win.smooth(win.t / win.tBreak); xScale: k; yScale: k }
            component Crack: ShapePath {
                property string d
                strokeWidth: 1.3; strokeColor: "#f2e8ffff"; fillColor: "transparent"
                PathSvg { path: d }
            }
            Crack { d: "M0 0 L-7 -5 L-13 -3 L-22 -11 L-31 -8 M-13 -3 L-17 4 M-22 -11 L-24 -17" }
            Crack { d: "M0 0 L6 -7 L14 -4 L20 -12 L33 -9 M14 -4 L19 3 M20 -12 L19 -18" }
            Crack { d: "M0 0 L-2 -9 L3 -16" }
        }
        Repeater {
            // x de salida, velocidad a los lados, velocidad hacia arriba, giro, tamaño
            model: [[-24, -70, 60, 400, 8], [-15, -26, 95, -520, 6], [-6, -42, 30, 300, 9], [3, 12, 110, 620, 5], [10, 36, 50, -380, 8], [19, 64, 85, 460, 6], [27, 88, 40, -300, 7]]
            Shape {
                id: shard
                required property var modelData
                readonly property real s: Math.max(0, win.t - win.tBreak * 0.8)
                visible: s > 0
                preferredRendererType: Shape.CurveRenderer
                x: modelData[0] + modelData[1] * s
                y: -modelData[2] * s + 560 * s * s
                rotation: modelData[3] * s
                opacity: 1 - win.smooth((s - 0.45) / 0.4)
                scale: modelData[4] / 8
                ShapePath {
                    strokeWidth: 1; strokeColor: "#f2ffffff"; fillColor: "#8c5fe8ff"
                    PathSvg { path: "M-6 -4 L6 -2 L-1 6 Z" }
                }
            }
        }
    }
}
