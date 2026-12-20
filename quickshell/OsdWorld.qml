import QtQuick
import Quickshell

// BRILLO: el mundo que asoma (idea del usuario). Todo sale de `level` (0..1) y `rise` (entrada).
Item {
    id: world
    property real t: 0
    property real level: 0
    property real rise: 0
    property real slosh: 0
    property bool off: false
    readonly property real cap: (46 + 174 * level) * rise - 60 * (1 - rise)    // px que asoma
    readonly property real crest: cap                                          // dónde flota el número

    Image { id: earth; visible: false; source: "assets/osd/tierra.jpg"; mipmap: true }
    ShaderEffect {
        width: 940; height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter
        property real time: world.t
        property real level: world.level
        property real cap: world.cap
        property real radius: 232
        property real slosh: world.slosh
        property size size: Qt.size(width, height)
        property var earth: earth
        fragmentShader: "file://" + Quickshell.shellPath("shaders/osdworld.frag.qsb")
    }
    // Burbujas de cristal que suben junto al planeta: más cuanto más brillo
    Repeater {
        model: [ { x: -215, r: 15, at: 0.2, v: 0.16 }, { x: 240, r: 11, at: 0.35, v: 0.21 }, { x: -290, r: 9, at: 0.5, v: 0.19 }, { x: 305, r: 19, at: 0.62, v: 0.13 }, { x: -345, r: 13, at: 0.8, v: 0.15 } ]
        ShaderEffect {
            required property var modelData
            required property int index
            readonly property real u: (world.t * modelData.v + index * 0.37 + 0.2) % 1
            width: modelData.r * 2; height: width
            x: world.width / 2 + modelData.x + 8 * Math.sin(world.t * 1.2 + index * 2) - width / 2
            y: world.height - 20 - 190 * u
            opacity: world.rise * Math.max(0, Math.min(1, (world.level - modelData.at) / 0.08)) * Math.min(1, u * 8)
            visible: opacity > 0.01
            property real time: world.t
            property real seed: index * 0.37
            property real wobble: 0.05
            property real pop: Math.max(0, (u - 0.92) / 0.08)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
        }
    }
}
