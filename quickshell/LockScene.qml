import QtQuick
import Quickshell

// FONDO DEL BLOQUEO "CIUDAD Y ACUARIO DE NOCHE" (pedido por el usuario: su lámina Frutiger
//   Aero de referencia —ciudad, hierba con margaritas, agua cortada con peces y burbujas,
//   palomas y mariposas— pero con fotos reales y de noche, como la pradera).
//   - Lo quieto (ciudad, cielo, luna, hierba) lo pinta shaders/lockscene.frag una sola vez.
//   - El agua se mueve: shaders/lockwater.frag (superficie, corte, rayos, burbujas).
//   - Encima: peces, palomas, margarita, mariposas y esferas de cristal (fotos recortadas,
//     pasadas a noche con shaders/sprite.frag).
//   Va a 30 fotogramas por segundo (Timer), no a 60: el bloqueo puede estar horas abierto.
//   Fotos en assets/bloqueo (y la luna y la mariposa de assets/pradera).
Item {
    id: scene

    property bool animate: true          // false = quieto (modo gaming)
    property real t: 0                   // segundos
    readonly property real sx: width / 1366
    readonly property real sy: height / 768

    Timer {
        interval: 33; repeat: true
        running: scene.animate && scene.visible
        property double start: Date.now()
        onTriggered: scene.t = (Date.now() - start) / 1000
    }

    // ---------- Lo quieto, pintado una vez ----------
    Image { id: cityImg; source: "assets/bloqueo/ciudad.jpg"; visible: false }
    Image { id: moonImg; source: "assets/pradera/luna.jpg"; sourceSize: Qt.size(256, 243); visible: false }
    Image { id: grassImg; source: "assets/pradera/pradera.jpg"; visible: false }
    Image { id: waterImg; source: "assets/bloqueo/agua.jpg"; sourceSize: Qt.size(1600, 1200); visible: false }
    ShaderEffect {
        id: stillPaint
        width: scene.width; height: scene.height
        property var city: cityImg
        property var moon: moonImg
        property var grass: grassImg
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockscene.frag.qsb")
    }
    ShaderEffectSource {
        id: stillTex
        anchors.fill: parent
        sourceItem: stillPaint
        hideSource: true
        live: false
    }

    // ---------- Palomas que cruzan el cielo ----------
    Repeater {
        model: [ { y: 150, w: 64, v: 0.022, p: 0.1 }, { y: 205, w: 44, v: 0.018, p: 0.55 } ]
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
            property vector4d tint: Qt.vector4d(0.62, 0.7, 0.88, 0.6)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
        }
    }

    // ---------- El agua (se mueve) ----------
    ShaderEffect {
        readonly property real topPx: 500
        y: topPx * scene.sy
        width: scene.width; height: scene.height - y
        property var still: stillTex
        property var water: waterImg
        property real time: scene.t
        property real topY: topPx
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockwater.frag.qsb")
    }

    // ---------- Peces: van y vienen; al girar se estrechan (como al darse la vuelta) ----------
    Repeater {
        model: [
            { src: "pez-amarillo.png", w: 150, r: 85 / 170, right: false, cx: 380,  a: 300, y: 640, v: 0.16, p: 0.0, wig: 0.035 },
            { src: "pez-rayas.png",    w: 165, r: 120 / 200, right: false, cx: 900, a: 340, y: 700, v: 0.12, p: 2.0, wig: 0.03 },
            { src: "pez-payaso.png",   w: 125, r: 135 / 200, right: true, cx: 1050, a: 220, y: 610, v: 0.2, p: 4.0, wig: 0.04 }
        ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real ph: scene.t * modelData.v + modelData.p
            readonly property real dir: Math.cos(ph)               // > 0: va a la derecha
            width: modelData.w * scene.sx; height: width * modelData.r
            x: (modelData.cx + modelData.a * Math.sin(ph)) * scene.sx - width / 2
            y: (modelData.y + 12 * Math.sin(scene.t * 0.7 + index * 1.7)) * scene.sy - height / 2
            transform: Scale {
                origin.x: width / 2
                xScale: Math.max(-1, Math.min(1, dir * 5)) * (modelData.right ? 1 : -1)
            }
            property var source: Image { source: "assets/bloqueo/" + modelData.src }
            property real time: scene.t * (1 + index * 0.13)
            property real wiggle: modelData.wig
            property real tail: modelData.right ? 0 : 1
            property vector4d tint: Qt.vector4d(0.4, 0.56, 0.74, 1)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
        }
    }

    // ---------- Margaritas en la hierba, meciéndose ----------
    Repeater {
        model: [ { x: 1040, h: 92 }, { x: 1105, h: 70 }, { x: 1250, h: 104 }, { x: 70, h: 78 }, { x: 150, h: 58 } ]
        ShaderEffect {
            required property var modelData
            required property int index
            width: modelData.h * 0.97 * scene.sx; height: modelData.h * scene.sy
            x: modelData.x * scene.sx - width / 2
            y: 526 * scene.sy - height
            property var source: Image { source: "assets/bloqueo/margarita.png"; sourceSize: Qt.size(243, 250) }
            property real time: scene.t + index * 1.9
            property real wiggle: 0.04
            property real tail: 2
            property vector4d tint: Qt.vector4d(0.42, 0.5, 0.66, 0.5)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
        }
    }

    // ---------- Mariposas morpho (foto real) alrededor de las margaritas ----------
    Repeater {
        model: [ { cx: 1120, cy: 410, s: 1.0, p: 0 }, { cx: 160, cy: 430, s: 0.8, p: 2.4 } ]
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

    // ---------- Esferas de cristal: una flotando en el corte, otra bajo el agua, otra en el aire ----------
    Repeater {
        model: [ { x: 250, y: 548, r: 36, b: 4 }, { x: 1290, y: 680, r: 26, b: 10 }, { x: 470, y: 330, r: 20, b: 14 } ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real cy: modelData.y + modelData.b * Math.sin(scene.t * 0.6 + index * 2.1)
            width: 2 * modelData.r * scene.sx; height: width
            x: modelData.x * scene.sx - width / 2
            y: cy * scene.sy - height / 2
            property var sky: stillTex
            property var ground: stillTex
            property point center: Qt.point(modelData.x / 1366, cy / 768)
            property size radius: Qt.size(modelData.r / 1366, modelData.r / 768)
            property real hover: 0
            property real sphere: 1
            fragmentShader: "file://" + Quickshell.shellPath("shaders/dew.frag.qsb")
        }
    }
}
