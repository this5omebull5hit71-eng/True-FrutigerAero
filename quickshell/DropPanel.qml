import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// PANEL GOTA: cuelga de una cápsula de la barra como una gota a punto de caer, pero se
// queda pegada por un cuello. Es la hermana de BubbleMenu.qml (que sube desde abajo) y se
// usa igual que AquariumPanel.qml: lo que pongas dentro es el contenido. La usa MediaPanel.
PanelWindow {
    id: win

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    property var barWindow: null // la barra: un clic en ella no cuenta como "fuera"
    property bool animate: true  // false en modo gaming: aparece sin animación
    property bool shown: false
    property real centerX: screen ? screen.width / 2 : 0   // centro de la cápsula de la que cuelga
    property int panelWidth: 390   // tamaño del contenido
    property int panelHeight: 148
    default property alias content: body.data

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    // Para MouthGlow.qml, el resplandor con que la cápsula se funde con el cuello
    readonly property color water: "#cc04495e"
    readonly property real pour: Math.min(1, drop.fall / 60)
    readonly property real neck: drop.neck
    function icon(code) { return String.fromCodePoint(code); }

    // La ventana es más grande que la gota, para que quepan el rebote y el halo
    readonly property int pad: 20
    implicitWidth: drop.bodyW + pad * 2
    implicitHeight: drop.rest + 90

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore   // flota: no empuja las ventanas
    anchors { top: true; left: true }
    margins.top: 45                       // justo en la línea de abajo de la cápsula
    margins.left: Math.round(centerX - implicitWidth / 2)
    color: "transparent"
    // Zona que recibe clics (medidas fijas, en reposo); el resto los deja pasar
    mask: Region {
        x: win.pad; y: drop.restGap; width: drop.bodyW; height: drop.bodyH
        Region { x: win.pad + drop.bodyW / 2 - drop.neckHalf; y: 8; width: drop.neckHalf * 2; height: drop.restGap }
    }

    // Empieza a caer cuando la ventana ya tiene tamaño (si no, se perdería el principio)
    onHeightChanged: if (height > 100 && !shown && !closeTimer.running) shown = true
    function close() {
        if (!shown) return;
        shown = false;
        closeTimer.start();
    }
    Timer { id: closeTimer; interval: win.animate ? 230 : 1; onTriggered: win.finished() }

    HyprlandFocusGrab {
        active: win.shown
        windows: win.barWindow ? [win, win.barWindow] : [win]
        onCleared: win.close()
    }

    // ========================================================
    // LA FORMA. Todo sale de un solo número, "fall": lo que ha bajado la parte de abajo.
    //   fall < bodyH : la gota se hincha pegada a la cápsula
    //   fall > bodyH : ya no crece; lo que sobra estira el cuello ("gap")
    // El muelle se pasa de largo: ahí el cuello se afina, como si fuera a soltarse, y vuelve.
    // ========================================================
    Item {
        id: drop
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.close()

        // AJUSTES
        readonly property real bodyW: win.panelWidth + 24
        readonly property real bodyH: win.panelHeight + 20
        readonly property real restGap: 42     // largo del cuello en reposo
        readonly property real neckHalf: 46    // medio grosor del cuello en reposo
        readonly property real mouth: 98       // medio ancho máximo pegado a la cápsula (su parte recta)
        readonly property real corner: 56      // esquinas de abajo
        readonly property real shoulder: 66    // cuánto se redondean los hombros bajo el cuello
        readonly property real rest: bodyH + restGap

        property real fall: win.animate ? 0 : rest
        SpringAnimation {
            running: win.shown && win.animate
            target: drop; property: "fall"; to: drop.rest
            spring: 2.3; damping: 0.17; epsilon: 0.2
        }
        // Cerrar: la cápsula se la bebe, sin rebote
        NumberAnimation {
            running: closeTimer.running && win.animate
            target: drop; property: "fall"; to: 0
            duration: 220; easing.type: Easing.InOutCubic
        }

        function mix(a, b, t) { return a + (b - a) * t; }
        readonly property real base: 10                                  // cuello mínimo
        readonly property real gap: Math.max(Math.min(base, fall), fall - bodyH)  // largo del cuello ahora
        readonly property real q: Math.max(0, Math.min(1, (gap - base) / (restGap - base)))   // 0 = hinchándose, 1 = colgando
        readonly property real over: Math.max(0, gap - restGap)          // cuánto se ha pasado
        readonly property real grown: Math.min(1, fall / bodyH)
        // Al estirarse se estrecha un poco, como el agua
        readonly property real w: mix(64, bodyW, Math.pow(grown, 1.15)) - Math.min(26, over * 0.5)
        readonly property real neck: mix(Math.min(w / 2, mouth - 10), neckHalf, Math.sqrt(q)) - Math.min(neckHalf - 18, over * 0.6)
        readonly property real cx: width / 2
        readonly property real topY: gap               // donde empieza el cuerpo
        readonly property real botY: Math.max(gap + 1, fall)

        readonly property real foot: Math.min(mouth, neck + mix(10, 46, q))   // medio ancho de la boca
        readonly property real born: Math.min(1, fall / 14)
        // La línea va justo sobre la de la cápsula; el relleno, medio píxel antes, la tapa
        readonly property string path: outline(0.5)
        readonly property string fillPath: outline(0)
        function outline(y0) {
            const L = cx - w / 2, h = botY - topY;
            // Al nacer, casi todo es curva (gotita redonda); luego se queda en la esquina normal
            const rb = Math.min(mix(w / 2, corner, Math.pow(grown, 1.5)), w / 2, h * 0.75);
            const rs = Math.min(mix(30, shoulder, q), h - rb);
            const m = gap * 0.45, k = 0.448;
            // Mitad izquierda de arriba a abajo; la derecha es su espejo (2·cx - x)
            const pts = [
                [cx - foot, y0], [cx - neck - (foot - neck) * 0.4, y0], [cx - neck, gap * 0.12], [cx - neck, m],   // boca
                [cx - neck, mix(m, topY + 6, q)], [L, topY - 26 * q], [L, topY + rs],                                  // del cuello al hombro
                [L, botY - rb], [L, botY - rb * k], [L + rb * k, botY], [L + rb, botY]                                 // esquina de abajo
            ];
            const f = p => p[0].toFixed(1) + " " + p[1].toFixed(1);
            const r = pts.map(p => [2 * cx - p[0], p[1]]);
            return `M ${f(pts[0])} C ${f(pts[1])} ${f(pts[2])} ${f(pts[3])} C ${f(pts[4])} ${f(pts[5])} ${f(pts[6])} `
                 + `L ${f(pts[7])} C ${f(pts[8])} ${f(pts[9])} ${f(pts[10])} `
                 + `L ${f(r[10])} C ${f(r[9])} ${f(r[8])} ${f(r[7])} L ${f(r[6])} `
                 + `C ${f(r[5])} ${f(r[4])} ${f(r[3])} C ${f(r[2])} ${f(r[1])} ${f(r[0])}`;
        }

        component Edge: ShapePath {
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: drop.path }
        }
        Shape {
            anchors.fill: parent
            opacity: drop.born
            layer.enabled: true
            layer.effect: ShaderEffect {
                property real foot: drop.foot
                property real fade: Math.min(18, drop.foot - drop.neck)
                property size size: Qt.size(width, height)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/mouth.frag.qsb")
            }
            preferredRendererType: Shape.CurveRenderer   // bordes suaves sin gastar en antialias
            // Cristal: cian en la boca, que es donde está "el agua", y oscuro en el cuerpo
            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 0; x2: 0; y1: 0; y2: drop.botY
                    GradientStop { position: 0.0;  color: win.water }
                    GradientStop { position: 0.2;  color: "#bd03394d" }
                    GradientStop { position: 0.5;  color: "#a603101c" }
                    GradientStop { position: 0.75; color: "#a603101c" }
                    GradientStop { position: 1.0;  color: "#b3003a4d" }
                }
                PathSvg { path: drop.fillPath }
            }
            // Halo (dos trazos anchos y tenues) y borde neón
            Edge { strokeWidth: 7; strokeColor: "#1400f2fe" }
            Edge { strokeWidth: 3; strokeColor: "#4000f2fe" }
            Edge { strokeWidth: 1.2; strokeColor: "#d900f2fe" }
            // Brillo de burbuja en el hombro izquierdo
            ShapePath {
                fillColor: "transparent"
                strokeWidth: 2.5
                strokeColor: Qt.rgba(1, 1, 1, 0.5 * drop.q)
                capStyle: ShapePath.RoundCap
                startX: drop.cx - drop.w / 2 + 8; startY: drop.topY + 62
                PathQuad {
                    x: drop.cx - drop.w / 2 + 38; y: drop.topY + 19
                    controlX: drop.cx - drop.w / 2 + 10; controlY: drop.topY + 32
                }
            }
        }

        // La línea de la cápsula sigue un poco por encima de la boca y se apaga hacia el
        // centro. Hace falta copiarla: el blur borra la de verdad bajo la gota.
        Rectangle {
            id: rim
            readonly property color ink: "#b300f2fe"   // lo que iguala al borde de GlassCapsule
            readonly property color mid: Qt.rgba(ink.r, ink.g, ink.b, ink.a * (1 - drop.born))
            readonly property real run: Math.min(0.45, 28 / width)
            x: Math.round(drop.cx - drop.foot)
            width: 2 * (drop.cx - x); height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: rim.ink }
                GradientStop { position: rim.run; color: rim.mid }
                GradientStop { position: 1 - rim.run; color: rim.mid }
                GradientStop { position: 1.0; color: rim.ink }
            }
        }

        // CONTENIDO: viaja con la parte de abajo y aparece cuando ya cabe
        Item {
            id: body
            x: drop.cx - width / 2
            y: drop.botY - height - 2
            width: win.panelWidth
            height: win.panelHeight
            opacity: Math.max(0, Math.min(1, (drop.fall - drop.bodyH * 0.95) / (drop.bodyH * 0.2)))
            visible: opacity > 0
        }
    }
}
