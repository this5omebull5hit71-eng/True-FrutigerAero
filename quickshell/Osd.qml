import QtQuick
import Quickshell
import Quickshell.Wayland

// INDICADOR DE VOLUMEN Y BRILLO
//   Una gota de cristal que nace de un punto, se llena de "gel" cian y se va sola.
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
    function revive() { shown = true; stayTimer.restart(); goneTimer.stop(); }
    Component.onCompleted: { gel.level = Qt.binding(() => osd.value / 100); revive(); }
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
        width: 280; height: 52; radius: 26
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

        // Tubo con gel
        Rectangle {
            id: tube
            x: 56
            anchors.verticalCenter: parent.verticalCenter
            width: 154; height: 16; radius: 8
            color: "#80000a12"
            border { width: 1; color: "#5900f2fe" }
            Rectangle {
                id: gel
                property real level: osd.from / 100
                Behavior on level { enabled: osd.animate; Gotita { } }
                x: 2; y: 2
                height: parent.height - 4
                // nunca más estrecho que alto: con poco volumen queda una gotita redonda
                width: Math.min(tube.width - 4, height + (tube.width - 4 - height) * Math.max(0, level))
                visible: osd.value > 0
                radius: height / 2
                opacity: osd.off ? 0.3 : 1
                Behavior on opacity { enabled: osd.animate; NumberAnimation { duration: 150 } }
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#9ff7ff" }
                    GradientStop { position: 0.55; color: "#00c8e8" }
                    GradientStop { position: 1.0; color: "#0086b0" }
                }
                Rectangle {   // brillo del gel
                    x: 3; y: 1
                    width: parent.width - 6; height: 4; radius: 2
                    color: "#80ffffff"
                }
            }
        }

        Text {
            anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
            text: osd.off ? "Mute" : osd.value
            color: "#ffffff"
            font { pixelSize: 15; bold: true; family: osd.fontFam }
        }
    }
}
