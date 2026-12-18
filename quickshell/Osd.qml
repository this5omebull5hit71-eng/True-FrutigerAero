import QtQuick
import Quickshell
import Quickshell.Wayland

// INDICADOR DE VOLUMEN Y BRILLO
//   Una gota de cristal que nace de un punto y se va sola. Dentro, un TUBO DE AGUA VIVA (elegido
//   por el usuario): el agua corre hasta el valor con oleaje y burbujas (shaders/osdwater.frag),
//   se agita al cambiar, tiene marcas cada 25 % y el número flota sobre el nivel.
//   shell.qml lo crea cuando cambia un valor; escondido no existe y no gasta nada.
//   Deja pasar los clics y no toma el teclado: nunca estorba a lo que usas.
PanelWindow {
    id: osd

    signal finished()             // avisa a shell.qml de que ya puede destruirlo
    property bool animate: true   // false en modo gaming: aparece sin animación
    property string glyph: ""
    property int value: 0         // 0-100
    property int from: 0          // valor anterior: el gel sale de ahí y corre hasta el nuevo
    property bool off: false      // silenciado: el gel se apaga

    readonly property int stay: 1400   // milisegundos en pantalla desde el último cambio
    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    property bool shown: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 70
    implicitWidth: 340
    implicitHeight: 90
    color: "transparent"
    mask: Region { }   // región vacía = los clics pasan a lo de debajo

    // Cada cambio de valor vuelve a empezar la cuenta
    function revive() { shown = true; stayTimer.restart(); goneTimer.stop(); if (animate) sloshAnim.restart(); }
    Component.onCompleted: { gel.level = Qt.binding(() => osd.value / 100); revive(); }
    // Reloj del agua: solo corre mientras se ve (en modo gaming, quieta)
    property real t: 0
    FrameAnimation { running: osd.animate && osd.visible; onTriggered: osd.t += frameTime }
    // Cada cambio agita el agua, que se calma sola
    property real slosh: 0
    NumberAnimation { id: sloshAnim; target: osd; property: "slosh"; from: 1; to: 0; duration: 1300; easing.type: Easing.OutQuad }
    Timer { id: stayTimer; interval: osd.stay; onTriggered: { osd.shown = false; goneTimer.start(); } }
    Timer { id: goneTimer; interval: osd.animate ? 200 : 1; onTriggered: osd.finished() }

    component Halo: Rectangle {
        property real spread: 2
        anchors.fill: parent
        anchors.margins: -spread
        radius: parent.radius + spread
        color: "transparent"
        border.width: 1
        border.color: "#5900f2fe"
    }

    Rectangle {
        id: drop
        anchors.centerIn: parent
        width: 280; height: 58; radius: 29
        scale: 0.01
        opacity: osd.shown ? 1 : 0
        Behavior on opacity { enabled: osd.animate; NumberAnimation { duration: 160 } }
        states: State { name: "on"; when: osd.shown; PropertyChanges { drop.scale: 1 } }
        transitions: [
            Transition { to: "on"; enabled: osd.animate; Gota { property: "scale" } },
            Transition { from: "on"; enabled: osd.animate; NumberAnimation { property: "scale"; duration: 180; easing.type: Easing.InOutCubic } }
        ]

        gradient: Gradient {
            GradientStop { position: 0.0; color: "#9903101c" }
            GradientStop { position: 0.6; color: "#9903101c" }
            GradientStop { position: 1.0; color: "#99006a8c" }
        }
        border { width: 1; color: "#bf00f2fe" }
        Halo { spread: 1 }
        Halo { spread: 3; border.color: "#1a00f2fe" }
        Rectangle {   // reflejo, como en las cápsulas de la barra
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 22; rightMargin: 22; topMargin: 1 }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#00ffffff" }
                GradientStop { position: 0.5; color: "#ccffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }

        Text {
            id: ico
            x: 20
            width: 24
            anchors.verticalCenter: parent.verticalCenter
            text: osd.glyph
            color: osd.off ? "#806fb4c8" : osd.neon
            style: Text.Outline
            styleColor: "#4000f2fe"
            font { pixelSize: 22; family: osd.fontFam }
        }

        // Tubo de agua viva
        Rectangle {
            id: tube
            x: 54
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 3
            width: 200; height: 20; radius: 10
            color: "#a0000a12"
            border { width: 1; color: "#6600f2fe" }
            // nivel (0..1): corre hasta el valor nuevo con un muelle
            Item {
                id: gel
                property real level: osd.from / 100
                Behavior on level { enabled: osd.animate; Gotita { } }
            }
            ShaderEffect {
                anchors { fill: parent; margins: 2 }
                visible: osd.value > 0
                property real time: osd.t
                property real level: Math.max(0, Math.min(1, gel.level))
                property real slosh: osd.slosh
                property real off: osd.off ? 1 : 0
                property size size: Qt.size(width, height)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/osdwater.frag.qsb")
            }
            // marcas cada 25 %
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    x: 2 + (tube.width - 4) * (index + 1) / 4
                    y: tube.height - 5
                    width: 1; height: 3
                    color: "#7093e8ff"
                }
            }
        }
        // El número flota sobre el nivel del agua
        Rectangle {
            id: valuePill
            readonly property real lx: tube.x + 2 + (tube.width - 4) * Math.max(0, Math.min(1, gel.level))
            width: valueText.implicitWidth + 14; height: 18; radius: 9
            x: Math.max(tube.x - 4, Math.min(tube.x + tube.width - width + 4, lx - width / 2))
            y: tube.y - height - 3 + (osd.animate ? -1.5 * Math.sin(osd.t * 3) : 0)
            gradient: Gradient {
                GradientStop { position: 0.0; color: osd.off ? "#8fa3ad" : "#9ff7ff" }
                GradientStop { position: 1.0; color: osd.off ? "#56707c" : "#00b4d8" }
            }
            border { width: 1; color: osd.off ? "#b0c4cc" : "#e0ffffff" }
            Text {
                id: valueText
                anchors.centerIn: parent
                text: osd.off ? "Mute" : osd.value
                color: "#03121c"
                font { pixelSize: 11; bold: true; family: osd.fontFam }
            }
            // puntita hacia el agua
            Rectangle {
                width: 6; height: 6; rotation: 45
                x: Math.max(4, Math.min(parent.width - 10, valuePill.lx - valuePill.x - 3))
                y: parent.height - 4
                color: osd.off ? "#56707c" : "#00b4d8"
            }
        }
    }
}
