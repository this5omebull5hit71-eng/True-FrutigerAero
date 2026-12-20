import QtQuick
import Quickshell

// PRADERA DEL HISTORIAL DE AVISOS (pedida por el usuario: menos agua y más pradera y ciudad).
//   La gota de la campana riega el suelo y de ahí brota una cúpula de cristal con la ciudad
//   de noche y las lomas dentro, clavada en una loma con margaritas. Fotos reales, las
//   mismas del bloqueo y de la pradera de apagar. El contenido (Fede, avisos) lo pone
//   NotifPanel.qml encima. Todo sale de `rise`: lo que ha subido la cúpula.
Item {
    id: meadow

    property bool open: false      // true = brota
    property bool closing: false   // true = se hunde
    property bool animate: true    // false en modo gaming: aparece quieta
    property real cx: width / 2
    property real bodyW: 426
    property real bodyH: 360

    property real rise: animate ? 0 : bodyH
    SpringAnimation {
        running: meadow.open && meadow.animate
        target: meadow; property: "rise"; to: meadow.bodyH
        spring: 2.3; damping: 0.2; epsilon: 0.2
    }
    NumberAnimation {
        running: meadow.closing && meadow.animate
        target: meadow; property: "rise"; to: 0
        duration: 220; easing.type: Easing.InOutCubic
    }
    readonly property real grown: Math.max(0, Math.min(1, rise / bodyH))
    readonly property real w: 150 + (bodyW - 150) * (1 - Math.pow(1 - grown, 2.4))   // brota estrecha y se abre
    readonly property real topY: height - Math.max(rise, 0.1)
    readonly property real reveal: Math.max(0, Math.min(1, (grown - 0.72) / 0.28))   // opacidad del contenido
    readonly property real ground: Math.min(1, grown * 2.2)                          // la loma sale antes

    // Reloj a 25 pasos por segundo: ventanas, luciérnagas y tallos
    property real t: animate ? 0 : 7
    FrameAnimation {
        property real late: 0
        running: meadow.animate && meadow.open
        onTriggered: { late += frameTime; if (late > 0.036) { meadow.t += late; late = 0; } }
    }

    // ---------- Paisaje: se pinta una vez, cuando han cargado las fotos ----------
    component Photo: Image { asynchronous: true; visible: false; onStatusChanged: if (status === Image.Ready) bake.scheduleUpdate() }
    Photo { id: cityPic; source: "assets/bloqueo/ciudad.jpg"; sourceSize.width: 1200 }
    Photo { id: grassPic; source: "assets/pradera/pradera.jpg"; sourceSize.width: 1800 }
    Photo { id: moonPic; source: "assets/pradera/luna.jpg"; sourceSize.width: 256 }
    ShaderEffect {
        id: still
        visible: false
        width: meadow.bodyW; height: meadow.bodyH + 90   // de sobra: al rebotar sube más
        property real part: 0
        property size size: Qt.size(width, height)
        property var city: cityPic
        property var grass: grassPic
        property var moon: moonPic
        fragmentShader: "file://" + Quickshell.shellPath("shaders/notifscene.frag.qsb")
    }
    ShaderEffectSource {
        id: bake
        sourceItem: still
        live: false; visible: false
        textureSize: Qt.size(still.width * 2, still.height * 2)   // al doble: así los bordes no salen dentados
        width: still.width; height: still.height
    }
    Connections { target: still; function onHeightChanged() { bake.scheduleUpdate(); } }

    ShaderEffect {
        id: dome
        visible: meadow.rise > 0.5
        property real pad: 18
        x: meadow.cx - width / 2
        y: meadow.topY - pad
        width: meadow.w + pad * 2
        height: meadow.height - y
        property real time: meadow.t
        property real radius: Math.min(44 + 60 * (1 - meadow.grown), Math.max(1, meadow.rise), meadow.w / 2)
        property size size: Qt.size(width, height)
        property size sceneSize: Qt.size(still.width, still.height)
        property var scene: bake
        fragmentShader: "file://" + Quickshell.shellPath("shaders/notifglass.frag.qsb")
    }

    // ---------- Loma de delante, con margaritas ----------
    Item {
        id: mound
        visible: meadow.rise > 0.5
        width: meadow.bodyW + 110; height: 74
        x: meadow.cx - width / 2
        y: meadow.height - height * meadow.ground
        ShaderEffect {
            anchors.fill: parent
            property real part: 1
            property size size: Qt.size(width, height)
            property var city: cityPic
            property var grass: grassPic
            property var moon: moonPic
            fragmentShader: "file://" + Quickshell.shellPath("shaders/notifscene.frag.qsb")
        }
        Repeater {
            model: [ { x: 92, b: 8, h: 34 }, { x: 122, b: 16, h: 23 }, { x: 70, b: 18, h: 18 }, { x: 428, b: 12, h: 30 }, { x: 456, b: 20, h: 20 }, { x: 396, b: 20, h: 17 } ]
            ShaderEffect {
                required property var modelData
                required property int index
                readonly property real near: modelData.h / 34
                width: modelData.h * 0.97; height: modelData.h
                x: modelData.x - width / 2
                y: mound.height - modelData.b - height
                scale: Math.max(0, Math.min(1, meadow.grown * 3 - 1.4 - index * 0.1))   // brotan después
                transformOrigin: Item.Bottom
                property var source: Image { source: "assets/bloqueo/margarita.png"; sourceSize: Qt.size(97, 100); asynchronous: true }
                property real time: meadow.t + index * 1.9
                property real wiggle: 0.05
                property real tail: 2
                property vector4d tint: Qt.vector4d(0.36 + 0.26 * near, 0.42 + 0.26 * near, 0.44 + 0.26 * near, 0.4)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
            }
        }
    }

    // ---------- Luciérnagas ----------
    Repeater {
        model: 9
        Image {
            required property int index
            readonly property real h1: (index * 0.6180339 + 0.05) % 1
            readonly property real h2: (index * 0.7548776 + 0.5) % 1
            source: "assets/pradera/firefly.svg"
            sourceSize: Qt.size(48, 48)
            width: 11 + 7 * h2; height: width
            x: meadow.cx + (h1 - 0.5) * (meadow.bodyW - 30) + 18 * Math.sin(meadow.t * (0.3 + 0.3 * h2) + index) - width / 2
            y: meadow.height - 34 - 66 * h2 + 9 * Math.sin(meadow.t * (0.5 + 0.2 * h1) + index * 2)
            opacity: meadow.reveal * Math.max(0, Math.sin(meadow.t * (0.7 + 0.5 * h2) + index * 1.3)) * 0.95
            visible: opacity > 0.01
        }
    }
}
