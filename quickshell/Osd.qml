import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// INDICADOR DE VOLUMEN Y BRILLO
//   Dos escenas que suben desde el borde de abajo y se funden con la pantalla (idea del usuario:
//   en cápsula parecían una pegatina): brillo = un mundo que asoma (OsdWorld.qml); volumen = una
//   pradera que se llena de flores y animales (OsdMeadow.qml). El número va en una burbuja de
//   cristal que flota encima. Todo sale de `level` (el valor) y `rise` (la entrada).
//   shell.qml lo crea cuando cambia un valor; escondido no existe y no gasta nada.
//   Deja pasar los clics y no toma el teclado: nunca estorba a lo que usas.
PanelWindow {
    id: osd

    signal finished()             // avisa a shell.qml de que ya puede destruirlo
    property bool animate: true   // false en modo gaming: aparece sin animación
    property string glyph: ""
    property int value: 0         // 0-100
    property int from: 0          // valor anterior: la escena crece desde ahí hasta el nuevo
    property bool off: false      // silenciado: la pradera se duerme
    property bool world: false    // true = brillo, false = volumen

    readonly property int stay: 1400   // milisegundos en pantalla desde el último cambio
    readonly property string fontFam: "JetBrainsMono Nerd Font"
    property bool shown: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 330
    color: "transparent"
    mask: Region { }   // región vacía = los clics pasan a lo de debajo

    // Cada cambio de valor vuelve a empezar la cuenta
    function revive() { shown = true; stayTimer.restart(); goneTimer.stop(); if (animate) sloshAnim.restart(); }
    Component.onCompleted: { level = Qt.binding(() => osd.off ? 0 : Math.min(1, osd.value / 100)); revive(); }
    property real level: from / 100
    Behavior on level { enabled: osd.animate; SpringAnimation { spring: 2.6; damping: 0.36; epsilon: 0.001 } }
    property real rise: 0
    onShownChanged: {
        if (!animate) { rise = shown ? 1 : 0; return; }
        if (shown) { sink.stop(); emerge.restart(); } else { emerge.stop(); sink.restart(); }
    }
    SpringAnimation { id: emerge; target: osd; property: "rise"; to: 1; spring: 2.8; damping: 0.30; epsilon: 0.001 }
    NumberAnimation { id: sink; target: osd; property: "rise"; to: 0; duration: 260; easing.type: Easing.InCubic }
    // Reloj, a 30 pasos por segundo: solo corre mientras se ve (en modo gaming, quieto)
    property real t: animate ? 0 : 4
    FrameAnimation {
        property real late: 0
        running: osd.animate && osd.visible
        onTriggered: { late += frameTime; if (late > 0.03) { osd.t += late; late = 0; } }
    }
    // Cada cambio suelta una onda de luz desde el planeta
    property real slosh: 0
    NumberAnimation { id: sloshAnim; target: osd; property: "slosh"; from: 1; to: 0; duration: 1300; easing.type: Easing.OutQuad }
    Timer { id: stayTimer; interval: osd.stay; onTriggered: { osd.shown = false; goneTimer.start(); } }
    Timer { id: goneTimer; interval: osd.animate ? 280 : 1; onTriggered: osd.finished() }

    Loader {
        id: scene
        anchors.fill: parent
        active: osd.animate      // en modo gaming, solo la burbuja: no tapa el juego
        sourceComponent: osd.world ? worldScene : meadowScene
    }
    Component { id: worldScene; OsdWorld { t: osd.t; level: osd.level; rise: osd.rise; slosh: osd.slosh } }
    Component { id: meadowScene; OsdMeadow { t: osd.t; level: osd.level; rise: osd.rise; slosh: osd.slosh; off: osd.off } }

    // ---------- El porcentaje: burbuja de cristal que flota sobre la escena, con su aro ----------
    Item {
        id: bubble
        width: 74; height: 74
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - (scene.item ? scene.item.crest : 40) - height - 12 + 2.5 * Math.sin(osd.t * 2)
        opacity: Math.max(0, Math.min(1, osd.rise * 1.6 - 0.5))
        scale: 0.6 + 0.4 * osd.rise + 0.07 * osd.slosh * osd.slosh
        Rectangle {
            anchors { fill: parent; margins: 3 }
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#b3062030" }
                GradientStop { position: 1.0; color: "#c7064a5c" }
            }
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"; strokeColor: "#33dffcff"; strokeWidth: 3; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 37; centerY: 37; radiusX: 31; radiusY: 31; startAngle: -90; sweepAngle: 360 }
            }
            ShapePath {
                fillColor: "transparent"; strokeWidth: 3; capStyle: ShapePath.RoundCap
                strokeColor: osd.world ? "#8ff4ff" : "#b6f58a"
                PathAngleArc { centerX: 37; centerY: 37; radiusX: 31; radiusY: 31; startAngle: -90; sweepAngle: 360 * Math.max(0.001, Math.min(1, osd.level)) }
            }
        }
        ShaderEffect {
            anchors.fill: parent
            property real time: osd.t
            property real seed: 0.2
            property real wobble: 0.02 + 0.04 * osd.slosh
            property real pop: 0
            fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
        }
        Column {
            anchors.centerIn: parent
            spacing: -3
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: osd.glyph
                color: osd.off ? "#a9bac2" : (osd.world ? "#c8fbff" : "#dcffc4")
                font { pixelSize: 15; family: osd.fontFam }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: osd.off ? "Mute" : osd.value + "%"
                color: osd.off ? "#c4d2d8" : "#ffffff"
                font { pixelSize: osd.off ? 15 : 19; weight: Font.ExtraBold; family: "Cantarell" }
            }
        }
    }
}
