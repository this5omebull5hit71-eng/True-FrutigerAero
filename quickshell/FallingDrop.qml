import QtQuick
import QtQuick.Shapes
import Quickshell

// GOTA QUE SE DESPEGA de la barra, cae hasta el borde de abajo y salpica.
// Todo sale de un solo reloj, "t" (segundos), para que no haya tirones entre fases:
//   0 ......... tForm : cuelga de la cápsula y el cuello se afina hasta romperse
//   tForm ..... tHit  : cae con gravedad (y detrás, una gotita suelta)
//   tHit ...... fin   : ondas y salpicaduras. Al tocar avisa con hit()
// La usan NotifPanel.qml (la campana) y AppDrop.qml (las apps de la barra).
Item {
    id: drop

    property bool running: false
    property real fromX: 0       // de dónde cuelga
    property real fromY: 45      // la línea de abajo de las cápsulas de la barra
    property real toX: fromX     // dónde cae
    signal hit()

    // AJUSTES
    property real size: 15       // radio de la gota
    property real reach: 46      // cuánto se estira antes de romperse
    property real tForm: 0.32    // segundos colgando
    property real tFall: 0.4    // segundos cayendo

    property real power: 1       // fuerza de la salpicadura
    property bool bounces: false // true = no se hunde: al tocar, la dibuja quien la usa
    property real linger: 0.9    // segundos que sigue el reloj tras el golpe

    readonly property real tHit: tForm + tFall
    property real t: 0
    NumberAnimation {
        target: drop; property: "t"
        from: 0; to: drop.tHit + drop.linger
        duration: to * 1000
        running: drop.running
    }
    readonly property bool touched: t >= tHit + 0.05   // un instante para que se vea el golpe
    onTouchedChanged: if (touched) hit()

    function smooth(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
    function mix(a, b, k) { return a + (b - a) * k; }

    // ---- Movimiento ----
    readonly property real u: Math.min(1, t / tForm)                 // 0-1 mientras cuelga
    readonly property real f: Math.max(0, t - tForm)                 // segundos desde que se suelta
    readonly property real r: size * smooth(u * 1.5)
    readonly property real y1: fromY + size + reach                  // altura a la que se rompe
    readonly property real v1: 3 * reach / tForm                     // sale con la velocidad que ya llevaba
    readonly property real g: 2 * (height - size - y1 - v1 * tFall) / (tFall * tFall)
    readonly property real cy: f > 0 ? y1 + v1 * f + g * f * f / 2
                                     : fromY - r + 2 * r * smooth(u * 1.4) + reach * u * u * u
    readonly property real cx: mix(fromX, toX, smooth(f / tFall))
    readonly property real snapY: fromY + (y1 - size - fromY) / 2    // punto donde se parte el cuello

    // Círculo con punta: los dos trozos de abajo, de la punta (n = medio grosor) a la bola
    function ball(tipY, n, rx, ry) {
        const a = 0.6, sx = rx * Math.cos(a), ty = cy - ry * Math.sin(a), e = Math.max(1, ty - tipY);
        const p = (x, y) => (cx + x).toFixed(1) + " " + y.toFixed(1);
        const c2x = sx - Math.sin(a) * e * 0.45, c2y = ty - Math.cos(a) * e * 0.45;
        return { left: `C ${p(-n, tipY + e * 0.5)} ${p(-Math.max(n * 0.6, c2x), c2y)} ${p(-sx, ty)} A ${rx.toFixed(1)} ${ry.toFixed(1)} 0 1 0 ${p(sx, ty)} `
                     + `C ${p(Math.max(n * 0.6, c2x), c2y)} ${p(n, tipY + e * 0.5)} ${p(n, tipY)}`, p: p };
    }
    readonly property real neck: r * 0.92 * Math.pow(1 - u, 0.7) + 0.4     // medio grosor del cuello
    readonly property real foot: neck + 5 + r * 0.9 * (1 - u * 0.4)         // medio ancho de la boca
    // Colgando: boca pegada a la cápsula + cuello + bola. Suelta: punta + bola.
    readonly property string path: {
        if (f > 0) {
            const k = Math.min(1, (v1 + g * f) / (v1 + g * tFall));  // 0-1: lo rápido que va
            const tail = mix(y1 - size - snapY, 34, smooth(f / 0.2));
            const rx = size * (1 - 0.16 * k), ry = size * (1 + 0.1 * k), b = ball(cy - ry - tail, 0.4, rx, ry);
            return `M ${b.p(-0.4, cy - ry - tail)} ${b.left} Z`;
        }
        if (r < 1) return "";
        const n = neck, m = foot, tip = mix(fromY, Math.max(fromY, cy - r), 0.5);
        const b = ball(tip, n, r, r), h = tip - fromY;
        return `M ${b.p(-m, fromY)} C ${b.p(-n - (m - n) * 0.35, fromY)} ${b.p(-n, fromY + h * 0.3)} ${b.p(-n, tip)} ${b.left} `
             + `C ${b.p(n, fromY + h * 0.3)} ${b.p(n + (m - n) * 0.35, fromY)} ${b.p(m, fromY)}`;
    }
    // Lo que queda del cuello vuelve a la cápsula
    readonly property string stub: {
        const h = f > 0 ? (snapY - fromY) * Math.exp(-f / 0.05) : 0;
        if (h < 0.6) return "";
        const m = 5 + size * 0.54, p = (x, y) => (fromX + x).toFixed(1) + " " + (fromY + y).toFixed(1);
        return `M ${p(-m, 0)} C ${p(-m * 0.35, 0)} ${p(-1, h * 0.4)} ${p(0, h)} C ${p(1, h * 0.4)} ${p(m * 0.35, 0)} ${p(m, 0)}`;
    }

    component Edge: ShapePath {
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
    }
    // Gel cian, como la pastilla del workspace: oscuro arriba, donde aún es de la cápsula
    component Gel: Shape {
        width: drop.width; height: drop.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; x2: 0
                y1: drop.f > 0 ? drop.cy - drop.size - 34 : drop.fromY; y2: drop.cy + drop.size
                GradientStop { position: 0.0;  color: "#cc04495e" }
                GradientStop { position: 0.45; color: "#e60086b0" }
                GradientStop { position: 0.8;  color: "#f000c8e8" }
                GradientStop { position: 1.0;  color: "#ff9ff7ff" }
            }
            PathSvg { path: drop.path }
        }
        Edge { strokeWidth: 7; strokeColor: "#1400f2fe"; PathSvg { path: drop.path } }
        Edge { strokeWidth: 3; strokeColor: "#4000f2fe"; PathSvg { path: drop.path } }
        Edge { strokeWidth: 1.2; strokeColor: "#d900f2fe"; PathSvg { path: drop.path } }
    }
    // Colgando: el contorno nace transparente junto a la cápsula (shaders/mouth.frag, el mismo
    // del reproductor), para que no se vea dónde empieza
    Item {
        id: hang
        x: Math.round(drop.fromX) - 60; y: drop.fromY
        width: 120; height: 130
        clip: true
        visible: drop.t > 0 && drop.f < 0.3
        layer.enabled: visible
        layer.effect: ShaderEffect {
            property real foot: drop.f > 0 ? 5 + drop.size * 0.54 : drop.foot
            property real fade: 8
            property size size: Qt.size(width, height)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/mouth.frag.qsb")
        }
        Gel { x: -hang.x; y: -hang.y; visible: drop.f === 0 }
        Shape {   // lo que queda del cuello
            x: -hang.x; y: -hang.y
            width: drop.width; height: drop.height
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: 1.2; strokeColor: "#d900f2fe"; fillColor: "#cc04495e"; PathSvg { path: drop.stub } }
        }
    }
    Gel { visible: drop.f > 0 && drop.cy < drop.height + 60 && !(drop.bounces && drop.s > 0) }
    // Brillo
    Rectangle {
        visible: drop.cy > drop.fromY + 8 && drop.cy < drop.height && !(drop.bounces && drop.s > 0)
        x: drop.cx - drop.r * 0.55; y: drop.cy - drop.r * 0.45
        width: drop.r * 0.34; height: drop.r * 0.55; radius: width / 2
        rotation: 25
        color: "#d9ffffff"
    }
    // Gotita suelta que deja el cuello al romperse: cae detrás
    Rectangle {
        visible: drop.f > 0 && y < drop.height
        width: 5; height: 7; radius: 2.5
        x: drop.cx - 2.5
        y: drop.snapY + drop.v1 * 0.35 * drop.f + drop.g * drop.f * drop.f / 2
        color: "#9ff7ff"
    }

    // ---- El golpe ----
    readonly property real s: Math.max(0, t - tHit)
    Repeater {
        model: 3   // ondas en la superficie: medias elipses que se abren y se apagan
        Shape {
            id: ring
            required property int index
            readonly property real k: Math.max(0, Math.min(1, (drop.s - index * 0.1) / 0.65))
            readonly property real w: 1 - Math.pow(1 - k, 2.2)
            visible: k > 0 && k < 1
            anchors.fill: parent
            opacity: (1 - k) * (0.9 - index * 0.2)
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"; strokeColor: "#bffcff"; strokeWidth: 2
                PathAngleArc {
                    centerX: drop.toX; centerY: drop.height
                    radiusX: 20 + ring.w * 300 * drop.power; radiusY: 6 + ring.w * 46 * drop.power
                    startAngle: 180; sweepAngle: 180
                }
            }
        }
    }
    Repeater {
        // Salpicaduras: [velocidad a los lados, hacia arriba, radio]
model: [[-760, 560, 3], [-620, 760, 4.5], [-500, 900, 3], [-900, 380, 2.5], [-400, 1040, 2.5], [380, 1060, 2.5], [520, 880, 3.5], [640, 740, 4.5], [780, 520, 3], [920, 360, 2.5]]
        Rectangle {
            required property var modelData
            x: drop.toX + modelData[0] * drop.s * drop.power - radius
            y: drop.height - modelData[1] * drop.s * drop.power + 1400 * drop.s * drop.s - radius
            width: modelData[2] * 2; height: width; radius: modelData[2]
            visible: drop.s > 0 && y < drop.height
            color: "#9ff7ff"
            border { width: 1; color: "#e6ffffff" }
        }
    }
}
