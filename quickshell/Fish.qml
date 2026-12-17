import QtQuick
import Quickshell

// UN PEZ del acuario. Baja con la cascada y luego nada de lado a lado; al llegar al final
// se da la vuelta (se estrecha un instante, como si girara). Todo sale de "t".
// Dibujos: assets/acuario/*.svg, mirando a la derecha.
Item {
    id: fish

    property string art: "payaso"
    property real t: 0               // reloj del acuario
    property real start: 1           // segundo en que cae al agua
    property real size: 50           // largo, en px
    property real ratio: 1.5         // ancho / alto del dibujo
    property real homeX; property real homeY     // centro de su paseo
    property real reach: 80; property real bob: 8 // cuánto se aleja, en horizontal y vertical
    property real speed: 0.4         // paseos: más alto = más rápido
    property real seed: 0            // para que no vayan todos iguales
    property real fromX; property real fromY     // donde cae la cascada

    function smooth(k) { k = Math.max(0, Math.min(1, k)); return k * k * (3 - 2 * k); }
    readonly property real into: smooth((t - start) / 1.1)    // 0 = en la cascada, 1 = paseando
    readonly property real a: t * speed + seed
    readonly property real px: homeX + reach * Math.sin(a) + reach * 0.16 * Math.sin(a * 2.3 + seed)
    readonly property real py: homeY + bob * Math.sin(a * 1.7 + seed * 2)
    readonly property real going: Math.cos(a) + 0.37 * Math.cos(a * 2.3 + seed)   // hacia dónde va
    readonly property real side: into < 0.8 ? mixSide(px < fromX ? -1 : 1) : facing
    readonly property real facing: Math.max(-1, Math.min(1, going * 5))
    function mixSide(s) { return s + (facing - s) * smooth((into - 0.4) / 0.4); }

    visible: t > start
    width: size; height: size / ratio
    x: fromX + (px - fromX) * into - width / 2
    y: fromY + (py - fromY) * into + 46 * Math.sin(Math.PI * into) * (1 - into) - height / 2
    scale: 0.4 + 0.6 * into
    rotation: 50 * (1 - into) * (side < 0 ? -1 : 1) + 5 * Math.cos(a * 1.7 + seed * 2) * side

    Image {
        id: pic
        visible: false
        source: "file://" + Quickshell.shellPath("assets/acuario/" + fish.art + ".svg")
        sourceSize.width: Math.round(fish.size * 2)   // al doble, para que salga nítido
        smooth: true; mipmap: true
    }
    ShaderEffect {
        anchors.fill: parent
        opacity: fish.smooth((fish.t - fish.start) / 0.25)
        property var source: pic
        property real phase: -fish.t * (5 + 9 * fish.speed + 9 * (1 - fish.into)) - fish.seed * 3
        property real amp: 0.10
        property real plant: 0
        fragmentShader: "file://" + Quickshell.shellPath("shaders/swim.frag.qsb")
        transform: Scale { origin.x: fish.width / 2; xScale: Math.abs(fish.side) < 0.12 ? (fish.side < 0 ? -0.12 : 0.12) : fish.side }
    }
}
