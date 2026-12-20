import QtQuick
import QtQuick.Shapes
import Quickshell

// LA FORMA DE BURBUJA que sube desde el borde de abajo y se queda pegada por un cuello.
// La usan BubbleMenu.qml (apps y portapapeles) y NotifPanel.qml (notificaciones): aquí
// están solo el dibujo y el rebote; el contenido lo ponen ellos.
// ========================================================
// LA FORMA. Todo sale de un solo número, "rise": lo que ha subido la parte de arriba.
//   rise < bodyH : cúpula pegada al borde que va creciendo
//   rise > bodyH : el cuerpo ya no crece; lo que sobra estira el cuello ("gap")
// El muelle se pasa de largo: ahí el cuello se afina, como si fuera a soltarse, y vuelve.
// ========================================================
Item {
    id: bubble

    property bool open: false      // true = sube
    property bool closing: false   // true = se hunde
    property bool animate: true
    property bool glass: false     // true = cristal irisado con agua (buscador de apps); false = cristal oscuro con línea neón
    property real time: 0          // reloj del agua; lo pone quien la usa

    // AJUSTES
    property real bodyW: 520
    property real bodyH: 462
    property real restGap: 92     // largo del cuello en reposo
    property real neckHalf: 58    // medio grosor del cuello en reposo
    property real corner: 58      // esquinas de arriba
    property real belly: 74       // cuánto se redondea la panza hacia el cuello

    property real rise: animate ? 0 : bodyH + restGap
    // Muelle propio, con más rebote que "Gota": aquí el rebote ES el efecto
    SpringAnimation {
        running: bubble.open && bubble.animate
        target: bubble; property: "rise"
        to: bubble.bodyH + bubble.restGap
        spring: 2.3; damping: 0.17; epsilon: 0.2
    }
    // Cerrar: se hunde en el borde, sin rebote
    NumberAnimation {
        running: bubble.closing && bubble.animate
        target: bubble; property: "rise"; to: 0
        duration: 220; easing.type: Easing.InOutCubic
    }

    function mix(a, b, t) { return a + (b - a) * t; }
    readonly property real base: 14                                  // falda pegada al borde
    readonly property real gap: Math.max(base, rise - bodyH)         // largo del cuello ahora
    readonly property real q: Math.min(1, (gap - base) / (restGap - base))   // 0 = cúpula, 1 = burbuja
    readonly property real over: Math.max(0, gap - restGap)          // cuánto se ha pasado
    readonly property real grown: Math.min(1, rise / bodyH)
    // Al estirarse se estrecha un poco, como el agua
    readonly property real w: mix(220, bodyW, 1 - Math.pow(1 - grown, 2)) - Math.min(28, over * 0.25)
    readonly property real neck: mix(w / 2, neckHalf, Math.sqrt(q)) - Math.min(neckHalf - 20, over * 0.42)
    property real cx: width / 2             // por dónde sale del borde
    readonly property real topY: height - Math.max(rise, 0.1)
    readonly property real botY: height - gap
    readonly property real reveal: Math.max(0, Math.min(1, (rise - bodyH * 0.7) / (bodyH * 0.3)))   // opacidad del contenido

    // Puntos de media silueta, de abajo a arriba (los usan el trazo y el cristal)
    readonly property var half: {
        const B = height + 2, L = cx - w / 2, h = Math.max(1, botY - topY);
        const rb = mix(1, belly, q);                              // dónde empieza a curvarse la panza
        const rt = Math.min(mix(w / 2, corner, Math.pow(grown, 3)), h);   // arriba: de cúpula a esquina
        const foot = neck + mix(34, 120, q), m = height - gap * 0.42, k = 0.552;
        // Mitad izquierda de abajo a arriba; la derecha es su espejo (2·cx - x)
        return [
            [cx - foot, B], [cx - neck - (foot - neck) * 0.45, B], [cx - neck, B - gap * 0.08], [cx - neck, m],   // falda
            [cx - neck, mix(m, botY - 8, q)], [L, botY + 34 * q], [L, botY - rb],                                  // del cuello a la panza
            [L, topY + rt],
            [L, topY + rt * (1 - k)], [L + rt * (1 - k), topY], [L + rt, topY]                                     // esquina de arriba
        ];
    }
    readonly property string path: {
        const pts = half;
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
        PathSvg { path: bubble.path }
    }
    // CRISTAL IRISADO: un solo shader pinta borde, reflejos y agua. Recibe la panza y el
    // cuello como 24 puntos (dos curvas) en tres matrices: ShaderEffect no admite listas.
    Loader {
        active: bubble.glass
        sourceComponent: ShaderEffect {
            id: glassy
            readonly property real pad: 24
            visible: bubble.rise > 0.5
            x: bubble.cx - width / 2
            y: bubble.topY - pad
            width: bubble.w + pad * 2
            height: bubble.height - y
            property size size: Qt.size(width, height)
            property real time: bubble.time
            property real halfW: bubble.w / 2
            property real top_: pad
            property real rt: bubble.half[7][1] - bubble.topY
            property real wet: bubble.reveal
            readonly property var dots: {
                const h = bubble.half, out = [];
                const at = (a, b, c, d, t) => [0, 1].map(i => {
                    const u = 1 - t;
                    return u * u * u * a[i] + 3 * u * u * t * b[i] + 3 * u * t * t * c[i] + t * t * t * d[i];
                });
                for (let i = 0; i <= 14; i++) out.push(at(h[6], h[5], h[4], h[3], i / 14));
                for (let i = 1; i <= 9; i++) out.push(at(h[3], h[2], h[1], h[0], i / 9));
                return out.map(p => [bubble.cx - p[0], p[1] - y]);
            }
            // Cada columna de la matriz lleva dos puntos
            function pack(k) {
                const d = dots.slice(k, k + 8), m = [];
                for (let r = 0; r < 4; r++) for (let c = 0; c < 4; c++) m.push(d[c * 2 + (r >> 1)][r & 1]);
                return Qt.matrix4x4(...m);
            }
            property matrix4x4 pa: pack(0)
            property matrix4x4 pb: pack(8)
            property matrix4x4 pc: pack(16)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/bubbleglass.frag.qsb")
        }
    }

    Shape {
        anchors.fill: parent
        visible: !bubble.glass && bubble.rise > 0.5    // en el fondo no asoma nada
        preferredRendererType: Shape.CurveRenderer   // bordes suaves sin gastar en antialias
        // Cristal: oscuro arriba, cian hacia el borde, que es donde está "el agua"
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; x2: 0; y1: bubble.topY; y2: bubble.height
                GradientStop { position: 0.0;  color: "#a603101c" }
                GradientStop { position: 0.55; color: "#a603101c" }
                GradientStop { position: 0.88; color: "#b3004a60" }
                GradientStop { position: 1.0;  color: "#cc0090b4" }
            }
            PathSvg { path: bubble.path }
        }
        // Halo (dos trazos anchos y tenues) y borde neón
        Edge { strokeWidth: 7; strokeColor: "#1400f2fe" }
        Edge { strokeWidth: 3; strokeColor: "#4000f2fe" }
        Edge { strokeWidth: 1.2; strokeColor: "#d900f2fe" }
        // Brillo de burbuja en la esquina de arriba a la izquierda
        ShapePath {
            fillColor: "transparent"
            strokeWidth: 2.5
            strokeColor: Qt.rgba(1, 1, 1, 0.5 * bubble.q)
            capStyle: ShapePath.RoundCap
            startX: bubble.cx - bubble.w / 2 + 8; startY: bubble.topY + 50
            PathQuad {
                x: bubble.cx - bubble.w / 2 + 50; y: bubble.topY + 8
                controlX: bubble.cx - bubble.w / 2 + 11; controlY: bubble.topY + 11
            }
        }
    }
}
