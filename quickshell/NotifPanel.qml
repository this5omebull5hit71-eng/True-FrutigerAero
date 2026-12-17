import QtQuick
import Quickshell
import Quickshell.Wayland

// HISTORIAL DE AVISOS (clic en la campana de la barra)
//   La campana suelta una gota (FallingDrop.qml), cae hasta el fondo del escritorio y del
//   golpe sube la burbuja (BubbleShape.qml, la misma de las apps) con los avisos.
PanelWindow {
    id: panel

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    property var store: null
    property date now: new Date()   // la pasa la barra: cambia cada minuto
    property real centerX: 0     // la campana
    property bool animate: true  // false en modo gaming: la burbuja aparece sin más
    property bool shown: false
    property bool landed: false  // la gota ya ha tocado el fondo

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    function icon(code) { return String.fromCodePoint(code); }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // Empieza cuando la ventana ya tiene tamaño (si no, se perdería el principio)
    onHeightChanged: if (height > 100 && !shown && !closeTimer.running) shown = true
    function close() {
        if (!shown) return;
        shown = false;
        closeTimer.start();
    }
    Timer { id: closeTimer; interval: panel.animate ? 230 : 1; onTriggered: panel.finished() }
    MouseArea { anchors.fill: parent; onClicked: panel.close() }   // clic fuera = cerrar

    function ago(n) {
        const t = store.times[n.id];
        if (!t) return "";
        const m = Math.floor((now - t) / 60000);
        if (m < 1) return "ahora";
        if (m < 60) return "hace " + m + " min";
        return Qt.formatDateTime(t, t.toDateString() === now.toDateString() ? "hh:mm" : "dd/MM hh:mm");
    }

    component Label: Text {
        color: "#e6faff"
        font.family: panel.fontFam
        font.pixelSize: 12
    }
    component PillButton: Rectangle {
        id: pill
        property int code
        property string label
        property bool on: false
        signal clicked()
        width: row.width + 20; height: 26; radius: 13
        color: on ? "#b300a0c0" : (area.containsMouse ? "#4000f2fe" : "#1a00f2fe")
        border.width: 1
        border.color: on ? "#ffffff" : (area.containsMouse ? "#bf00f2fe" : "#4000f2fe")
        scale: area.pressed ? 0.9 : 1
        Behavior on scale { enabled: panel.animate; Gotita {} }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 5
            Label { anchors.verticalCenter: parent.verticalCenter; text: panel.icon(pill.code); font.pixelSize: 14; color: "#ffffff" }
            Label { anchors.verticalCenter: parent.verticalCenter; text: pill.label; font.pixelSize: 11 }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    FallingDrop {
        anchors.fill: parent
        visible: panel.animate
        running: panel.shown && panel.animate
        fromX: panel.centerX
        toX: bubble.cx
        opacity: panel.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        onHit: panel.landed = true
    }

    BubbleShape {
        id: bubble
        anchors.fill: parent
        animate: panel.animate
        open: panel.shown && panel.landed
        closing: closeTimer.running
        bodyW: 426
        restGap: 76
        neckHalf: 50
        // Justo bajo la campana, sin salirse de la pantalla
        cx: Math.min(panel.centerX, width - bodyW / 2 - 14)
        // Alto según los avisos que haya al abrir
        Component.onCompleted: bodyH = panel.store.history.length === 0 ? 240 : Math.min(510, 124 + panel.store.history.length * 84)

        Item {
            x: bubble.cx - width / 2
            y: bubble.topY + 20
            width: bubble.bodyW - 46
            height: bubble.bodyH - 66   // sin llegar a donde la panza se estrecha
            opacity: bubble.reveal
            visible: opacity > 0
            focus: true
            Keys.onEscapePressed: panel.close()
            MouseArea { anchors.fill: parent }   // los clics dentro no cierran

            Label {
                id: title
                anchors { left: parent.left; leftMargin: 4; verticalCenter: buttons.verticalCenter }
                text: "Avisos"
                color: "#ffffff"
                font.bold: true
                font.pixelSize: 14
            }
            Row {
                id: buttons
                anchors.right: parent.right
                spacing: 6
                PillButton {
                    code: 0xF009B
                    label: "No molestar"
                    on: panel.store.dnd
                    onClicked: panel.store.dnd = !panel.store.dnd
                }
                PillButton {
                    code: 0xF0A7A
                    label: "Borrar todo"
                    visible: panel.store.history.length > 0
                    onClicked: panel.store.clear()
                }
            }

            ListView {
                id: list
                anchors { top: buttons.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: panel.store.history }
                delegate: NotifCard {
                    required property var modelData
                    width: list.width
                    notif: modelData
                    inPanel: true
                    animate: panel.animate
                    timeText: modelData ? panel.ago(modelData) : ""
                    onOpened: {
                        const n = modelData;
                        panel.close();
                        panel.store.open(n);
                    }
                    onRemoved: panel.store.remove(modelData)
                }
                // Al borrar uno, los de abajo suben con el muelle
                displaced: Transition { enabled: panel.animate; Gota { property: "y"; epsilon: 0.1 } }
            }

            Column {
                anchors.centerIn: list
                visible: list.count === 0
                spacing: 8
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: panel.icon(0xF009C); font.pixelSize: 46; color: panel.neon }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Nada nuevo"; color: "#8fd8e8" }
            }
        }
    }
}
