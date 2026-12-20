import QtQuick
import Quickshell

// FONDO DEL BLOQUEO "CIUDAD Y ACUARIO DE NOCHE" (pedido por el usuario: su lámina Frutiger
//   Aero de referencia —ciudad, hierba con margaritas, agua cortada con peces y burbujas,
//   palomas y mariposas— pero con fotos reales y de noche, como la pradera).
//   - Lo quieto (ciudad, cielo con vía láctea y luna, lomas con su árbol) lo pinta
//     shaders/lockscene.frag una sola vez.
//   - El agua se mueve: shaders/lockwater.frag (juncos, superficie, corte, rayos, algas,
//     rocas, plancton, burbujas).
//   - Encima: peces y un banco de pececitos, palomas, pájaros, mariposas, luciérnagas,
//     margaritas, estrellas que titilan, una estrella fugaz y esferas de cristal (fotos
//     recortadas, pasadas a noche con shaders/sprite.frag).
//   Va a 25 fotogramas por segundo (Timer), no a 60: el bloqueo puede estar horas abierto.
//   Fotos en assets/bloqueo (y la luna, la mariposa y la pradera de assets/pradera).
Item {
    id: scene

    property bool animate: true          // false = quieto (modo gaming)
    property real t: animate ? 0 : 12    // segundos
    readonly property real sx: width / 1366
    readonly property real sy: height / 768
    readonly property var baked: stillTex       // lo quieto ya pintado: la pecera lo refracta (LockFront)

    Timer {
        interval: 40; repeat: true
        running: scene.animate && scene.visible
        property double start: Date.now()
        onTriggered: scene.t = (Date.now() - start) / 1000
    }

    // ---------- Lo quieto, pintado una vez ----------
    Image { id: cityImg; source: "assets/bloqueo/ciudad.jpg"; visible: false }
    Image { id: moonImg; source: "assets/pradera/luna.jpg"; sourceSize: Qt.size(360, 342); visible: false }   // pequeña: sale suave, lejana
    Image { id: grassImg; source: "assets/pradera/pradera.jpg"; visible: false }
    Image { id: waterImg; source: "assets/bloqueo/agua.jpg"; sourceSize: Qt.size(1600, 1200); visible: false }
    ShaderEffect {
        id: stillPaint
        width: scene.width; height: scene.height
        property var city: cityImg
        property var moon: moonImg
        property var grass: grassImg
        property real part: 0
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockscene.frag.qsb")
    }
    ShaderEffectSource {
        id: stillTex
        anchors.fill: parent
        sourceItem: stillPaint
        hideSource: true
        live: false
    }

    // ---------- Cava de fondo (pedida por el usuario): con música, las barras de la barra
    // superior, grandes, en el cielo y detrás de la ciudad y las lomas. La máscara del cielo
    // sale del mismo shader (part 1) y se pinta una vez. Sin música se apaga y no gasta.
    property var vis: null              // Visualizer.qml de la barra
    property bool playing: false
    ShaderEffect {
        id: skyPaint
        width: scene.width / 2; height: scene.height / 2
        property var city: cityImg
        property var moon: moonImg
        property var grass: grassImg
        property real part: 1
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockscene.frag.qsb")
    }
    ShaderEffectSource { id: skyMask; sourceItem: skyPaint; hideSource: true; live: false; width: 1; height: 1; visible: false }
    ShaderEffect {
        readonly property var v: scene.vis ? scene.vis.bars : null
        width: scene.width; height: 420 * scene.sy
        visible: !!v && opacity > 0
        opacity: scene.playing ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 700 } }
        property var sky: skyMask
        property real count: scene.vis ? scene.vis.side : 14
        property size size: Qt.size(width, height)
        property real vfrac: height / scene.height
        property real maxH: 330 * scene.sy
        property real neon: 0
        property real phase: v ? v.phase : 1
        property vector4d a0: v ? v.a0 : Qt.vector4d(0, 0, 0, 0)
        property vector4d a1: v ? v.a1 : Qt.vector4d(0, 0, 0, 0)
        property vector4d a2: v ? v.a2 : Qt.vector4d(0, 0, 0, 0)
        property vector4d a3: v ? v.a3 : Qt.vector4d(0, 0, 0, 0)
        property vector4d b0: v ? v.b0 : Qt.vector4d(0, 0, 0, 0)
        property vector4d b1: v ? v.b1 : Qt.vector4d(0, 0, 0, 0)
        property vector4d b2: v ? v.b2 : Qt.vector4d(0, 0, 0, 0)
        property vector4d b3: v ? v.b3 : Qt.vector4d(0, 0, 0, 0)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockcava.frag.qsb")
    }

    // ---------- Cielo: estrellas que titilan y una estrella fugaz cada 9 s ----------
    Repeater {
        model: 16
        Item {
            required property int index
            readonly property real h1: (index * 0.6180339 + 0.11) % 1
            readonly property real h2: (index * 0.7548776 + 0.37) % 1
            readonly property real tw: 0.5 + 0.5 * Math.sin(scene.t * (1.1 + h1 * 2.3) + index * 2.1)
            x: (h1 < 0.5 ? h1 * 1100 : 760 + (h1 - 0.5) * 1200) * scene.sx
            y: (12 + h2 * 190) * scene.sy
            visible: Math.hypot(x / scene.sx - 405, y / scene.sy - 245) > 215     // no delante de la luna
            opacity: 0.25 + 0.75 * tw
            Rectangle { width: 2.4; height: 2.4; radius: 1.2; x: -1.2; y: -1.2; color: "#f2f7ff" }
            Rectangle { width: 9 * parent.tw; height: 1; x: -width / 2; y: -0.5; color: "#80d8e8ff" }
            Rectangle { width: 1; height: 9 * parent.tw; x: -0.5; y: -height / 2; color: "#80d8e8ff" }
        }
    }
    Item {
        readonly property real u: ((scene.t + 3) % 9) / 0.9
        visible: scene.animate && u < 1
        x: (950 + 330 * u) * scene.sx
        y: (30 + 110 * u) * scene.sy
        rotation: 18.4
        opacity: Math.sin(Math.PI * Math.min(u, 1))
        Rectangle {
            width: 130 * scene.sx; height: 2; x: -width; y: -1; radius: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#00bfe8ff" }
                GradientStop { position: 1; color: "#ffffffff" }
            }
        }
        Rectangle { width: 4; height: 4; radius: 2; x: -2; y: -2; color: "#ffffff" }
    }

    // ---------- Pájaros lejanos en V ----------
    Item {
        readonly property real u: (0.3 + scene.t * 0.012) % 1
        x: (1450 - 1700 * u) * scene.sx
        y: (250 - 60 * u + 6 * Math.sin(scene.t * 0.5)) * scene.sy
        Repeater {
            model: [ { dx: 0, dy: 0 }, { dx: 22, dy: -9 }, { dx: 22, dy: 9 }, { dx: 44, dy: -17 }, { dx: 44, dy: 18 } ]
            Image {
                required property var modelData
                required property int index
                source: "assets/pradera/bird.svg"
                width: 17 * scene.sx; height: width / 2
                x: modelData.dx * scene.sx; y: modelData.dy * scene.sy
                sourceSize: Qt.size(64, 32)
                transform: Scale { origin.y: height / 2; yScale: 0.35 + 0.65 * Math.abs(Math.sin(scene.t * 4 + index * 0.7)) }
            }
        }
    }

    // ---------- Palomas que cruzan el cielo ----------
    Repeater {
        model: [ { y: 150, w: 62, v: 0.022, p: 0.1 }, { y: 205, w: 44, v: 0.018, p: 0.55 }, { y: 120, w: 36, v: 0.015, p: 0.8 } ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real u: (modelData.p + scene.t * modelData.v) % 1      // 0..1 de izquierda a derecha
            width: modelData.w * scene.sx; height: width
            x: (-100 + 1566 * u) * scene.sx
            y: (modelData.y + 14 * Math.sin(scene.t * 0.8 + index * 2) - 40 * u) * scene.sy
            transform: Scale { origin.y: height / 2; yScale: 0.86 + 0.14 * Math.abs(Math.sin(scene.t * 3.2 + index)) }
            property var source: Image { source: "assets/bloqueo/paloma.png"; sourceSize: Qt.size(200, 200) }
            property real time: scene.t
            property real wiggle: 0
            property real tail: 0
            property vector4d tint: Qt.vector4d(0.6, 0.68, 0.86, 0.6)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
        }
    }

    // ---------- El agua (se mueve; empieza arriba para que quepan los juncos) ----------
    ShaderEffect {
        readonly property real topPx: 470
        y: topPx * scene.sy
        width: scene.width; height: scene.height - y
        property var still: stillTex
        property var water: waterImg
        property real time: scene.t
        property real topY: topPx
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockwater.frag.qsb")
    }

    // ---------- Banco de pececitos, al fondo, que se mueven juntos ----------
    Item {
        id: school
        readonly property real ph: scene.t * 0.09
        readonly property real dir: Math.cos(ph)
        x: (700 + 480 * Math.sin(ph)) * scene.sx
        y: (705 + 18 * Math.sin(scene.t * 0.4)) * scene.sy
        Repeater {
            model: 11
            ShaderEffect {
                required property int index
                readonly property real h1: (index * 0.618) % 1
                readonly property real h2: (index * 0.755 + 0.2) % 1
                width: (20 + 8 * h2) * scene.sx; height: width * 0.5
                x: ((h1 - 0.5) * 120 + 5 * Math.sin(scene.t * 1.3 + index)) * scene.sx
                y: ((h2 - 0.5) * 34 + 4 * Math.cos(scene.t * 1.1 + index * 2)) * scene.sy
                transform: Scale { origin.x: width / 2; xScale: -Math.max(-1, Math.min(1, school.dir * 5)) }
                property var source: Image { source: "assets/bloqueo/pez-amarillo.png"; sourceSize: Qt.size(64, 32) }
                property real time: scene.t * 1.6 + index
                property real wiggle: 0.05
                property real tail: 1
                property vector4d tint: Qt.vector4d(0.25, 0.38, 0.5, 1)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
            }
        }
    }

    // ---------- Peces: van y vienen; al girar se estrechan (como al darse la vuelta) ----------
    // Los más pequeños van más hondo y se ven más azules.
    Repeater {
        model: [
            { src: "pez-rayas.png",    w: 80,  r: 120 / 200, right: false, cx: 300,  a: 220, y: 690, v: 0.1,  p: 1.0, wig: 0.03,  far: 1 },
            { src: "pez-payaso.png",   w: 56,  r: 135 / 200, right: true,  cx: 560,  a: 160, y: 655, v: 0.17, p: 3.0, wig: 0.04,  far: 1 },
            { src: "pez-amarillo.png", w: 150, r: 85 / 170,  right: false, cx: 380,  a: 300, y: 625, v: 0.16, p: 0.0, wig: 0.035, far: 0 },
            { src: "pez-rayas.png",    w: 165, r: 120 / 200, right: false, cx: 900,  a: 340, y: 712, v: 0.12, p: 2.0, wig: 0.03,  far: 0 },
            { src: "pez-payaso.png",   w: 125, r: 135 / 200, right: true,  cx: 1050, a: 220, y: 625, v: 0.2,  p: 4.0, wig: 0.04,  far: 0 }
        ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real ph: scene.t * modelData.v + modelData.p
            readonly property real dir: Math.cos(ph)               // > 0: va a la derecha
            width: modelData.w * scene.sx; height: width * modelData.r
            x: (modelData.cx + modelData.a * Math.sin(ph)) * scene.sx - width / 2
            y: (modelData.y + 10 * Math.sin(scene.t * 0.7 + index * 1.7)) * scene.sy - height / 2
            transform: Scale {
                origin.x: width / 2
                xScale: Math.max(-1, Math.min(1, dir * 5)) * (modelData.right ? 1 : -1)
            }
            property var source: Image { source: "assets/bloqueo/" + modelData.src }
            property real time: scene.t * (1 + index * 0.13)
            property real wiggle: modelData.wig
            property real tail: modelData.right ? 0 : 1
            property vector4d tint: modelData.far ? Qt.vector4d(0.26, 0.4, 0.56, 1) : Qt.vector4d(0.4, 0.56, 0.74, 1)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
        }
    }

    // ---------- Margaritas en la orilla, meciéndose (las pequeñas, más lejos y más oscuras) ----------
    Repeater {
        model: [
            { x: 1000, h: 40, b: 522 }, { x: 1150, h: 34, b: 520 }, { x: 205, h: 36, b: 521 }, { x: 330, h: 30, b: 520 }, { x: 860, h: 28, b: 519 },
            { x: 1035, h: 92, b: 537 }, { x: 1100, h: 70, b: 537 }, { x: 1180, h: 60, b: 537 }, { x: 1250, h: 104, b: 538 },
            { x: 60, h: 80, b: 537 }, { x: 135, h: 60, b: 537 }, { x: 445, h: 52, b: 536 }
        ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real fade: Math.min(1, modelData.h / 90)
            width: modelData.h * 0.97 * scene.sx; height: modelData.h * scene.sy
            x: modelData.x * scene.sx - width / 2
            y: modelData.b * scene.sy - height
            property var source: Image { source: "assets/bloqueo/margarita.png"; sourceSize: Qt.size(243, 250) }
            property real time: scene.t + index * 1.9
            property real wiggle: 0.04
            property real tail: 2
            property vector4d tint: Qt.vector4d(0.22 + 0.2 * fade, 0.28 + 0.22 * fade, 0.42 + 0.24 * fade, 0.5)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
        }
    }

    // ---------- Luciérnagas sobre la hierba ----------
    Repeater {
        model: 14
        Image {
            required property int index
            readonly property real h1: (index * 0.6180339 + 0.05) % 1
            readonly property real h2: (index * 0.7548776 + 0.5) % 1
            source: "assets/pradera/firefly.svg"
            sourceSize: Qt.size(48, 48)
            width: (12 + 6 * h2) * scene.sx; height: width
            x: (h1 * 1366 + 26 * Math.sin(scene.t * (0.3 + 0.3 * h2) + index)) * scene.sx - width / 2
            y: (440 + 80 * h2 + 14 * Math.sin(scene.t * (0.5 + 0.2 * h1) + index * 2)) * scene.sy - height / 2
            opacity: Math.max(0, Math.sin(scene.t * (0.7 + 0.5 * h2) + index * 1.3)) * 0.9
        }
    }

    // ---------- Mariposas morpho (foto real) alrededor de las margaritas ----------
    Repeater {
        model: [ { cx: 1120, cy: 430, s: 1.0, p: 0 }, { cx: 1180, cy: 400, s: 0.75, p: 1.4 }, { cx: 140, cy: 445, s: 0.85, p: 2.4 }, { cx: 400, cy: 420, s: 0.65, p: 4.1 } ]
        Item {
            id: fly
            required property var modelData
            required property int index
            x: (modelData.cx + 90 * Math.sin(scene.t * 0.35 + modelData.p) + 30 * Math.sin(scene.t * 1.3 + modelData.p)) * scene.sx
            y: (modelData.cy + 40 * Math.sin(scene.t * 0.5 + modelData.p * 2) + 8 * Math.sin(scene.t * 3 + index)) * scene.sy
            rotation: 14 * Math.cos(scene.t * 1.3 + modelData.p)
            readonly property real flap: scene.animate ? 0.2 + 0.8 * Math.abs(Math.sin(scene.t * 8.5 + index * 1.9)) : 0.8
            readonly property real w: 44 * modelData.s * scene.sx
            Repeater {
                model: 2
                Item {
                    required property int index
                    width: fly.w / 2; height: fly.w * 0.9
                    x: index === 0 ? 0 : -width; y: -height / 2
                    clip: true
                    transform: Scale { origin.x: index === 0 ? 0 : fly.w / 2; xScale: fly.flap }
                    Image {
                        source: "assets/pradera/mariposa.png"
                        width: fly.w; height: fly.w * 0.9
                        x: index === 0 ? -fly.w / 2 : 0
                        opacity: 0.9
                    }
                }
            }
        }
    }

    // ---------- Burbujas grandes de cristal (shaders/glassbubble.frag) ----------
    // Quietas: una flotando en el corte y dos en el aire, que suben y bajan despacio
    Repeater {
        model: [ { x: 250, y: 553, r: 34, b: 4 }, { x: 470, y: 320, r: 22, b: 14 }, { x: 940, y: 150, r: 15, b: 10 } ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real cy: modelData.y + modelData.b * Math.sin(scene.t * 0.6 + index * 2.1)
            width: 2 * modelData.r * scene.sx; height: width
            x: (modelData.x + 6 * Math.sin(scene.t * 0.4 + index)) * scene.sx - width / 2
            y: cy * scene.sy - height / 2
            property real time: scene.t
            property real seed: index * 0.37
            property real wobble: 0.03
            property real pop: 0
            fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
        }
    }
    // Bajo el agua: suben haciendo eses, se hinchan un poco y revientan al llegar arriba
    Repeater {
        model: [ { x: 160, r: 14, v: 34, o: 0 }, { x: 610, r: 20, v: 30, o: 90 }, { x: 760, r: 10, v: 40, o: 40 },
                 { x: 1010, r: 17, v: 32, o: 150 }, { x: 1230, r: 12, v: 38, o: 60 }, { x: 1320, r: 22, v: 28, o: 120 } ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real surf: 560                    // la superficie (CUT en lockwater.frag)
            readonly property real span: 768 + 40 - surf + 30   // +30: el tiempo de reventar
            readonly property real h: (modelData.o + scene.t * modelData.v) % span
            readonly property real cy: 768 + 40 - h
            readonly property real popping: Math.max(0, Math.min(1, (surf + modelData.r - cy) / 22))
            readonly property real rad: modelData.r * (1 + 0.25 * (1 - (cy - surf) / (768 - surf + 40)))   // crecen al subir
            visible: popping < 1
            width: 2 * rad * scene.sx; height: width
            x: (modelData.x + 2.2 * modelData.r * Math.sin(scene.t * 1.7 + index * 2)) * scene.sx - width / 2
            y: Math.max(cy, surf + modelData.r * 0.6) * scene.sy - height / 2
            property real time: scene.t
            property real seed: 0.5 + index * 0.21
            property real wobble: 0.07
            property real pop: popping
            fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
        }
    }
}
