import QtQuick
import Quickshell
import Quickshell.Wayland

// HISTORIAL DE AVISOS (clic en la campana de la barra)
//   La campana suelta una gota (FallingDrop.qml), cae hasta el fondo del escritorio y del
//   golpe brota la pradera (NotifMeadow.qml): una cúpula de cristal con la ciudad de noche
//   y, encima, los avisos.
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

    // Fede saluda al abrirse la burbuja y al cambiar "no molestar" (pedido por el usuario:
    // Fede también en el historial). Una sola vez cada vez; quieto no gasta.
    property real hi: 1
    SequentialAnimation {
        id: greet
        PauseAnimation { duration: 250 }
        NumberAnimation { target: panel; property: "hi"; from: 0; to: 1; duration: 1800 }
    }
    function sayHi() { if (animate) greet.restart(); }
    onLandedChanged: if (landed) sayHi()
    Connections { target: panel.store; function onDndChanged() { panel.sayHi(); } }

    // "Borrar todo": cada aviso revienta (con un poco de retraso entre uno y otro) y al final se vacía
    property bool clearing: false
    function clearAll() {
        if (clearing || store.history.length === 0) return;
        if (!animate) { store.clear(); return; }
        clearing = true;
        clearTimer.interval = 1 + Math.min(store.history.length, 8) * 70 + 560;
        clearTimer.restart();
    }
    Timer { id: clearTimer; onTriggered: { panel.store.clear(); panel.clearing = false; } }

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
        color: on ? "#cc3f8f3a" : (area.containsMouse ? "#b3284a3a" : "#8c0b1a20")
        border.width: 1
        border.color: on ? "#d8ffc0" : (area.containsMouse ? "#bfd8ffc0" : "#59dcefe6")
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

    NotifMeadow {
        id: bubble
        anchors.fill: parent
        animate: panel.animate
        open: panel.shown && panel.landed
        closing: closeTimer.running
        bodyW: 426
        // Justo bajo la campana, sin salirse de la pantalla
        cx: Math.min(panel.centerX, width - bodyW / 2 - 14)
        // Alto según los avisos que haya al abrir
        Component.onCompleted: bodyH = panel.store.history.length === 0 ? 384 : Math.min(586, 212 + panel.store.history.length * 84)

        // Los clics en el paisaje tampoco cierran
        MouseArea { x: bubble.cx - width / 2; y: bubble.topY; width: bubble.w; height: bubble.rise }

        Item {
            x: bubble.cx - width / 2
            y: bubble.topY + 20
            width: bubble.bodyW - 46
            height: bubble.bodyH - 20 - (list.count === 0 ? 246 : 108)   // abajo queda el paisaje a la vista
            opacity: bubble.reveal
            visible: opacity > 0
            focus: true
            Keys.onEscapePressed: panel.close()
            MouseArea { anchors.fill: parent }   // los clics dentro no cierran

            // Fede, con su estado de mensajero: verde = disponible, rojo = no molestar
            Row {
                id: title
                anchors { left: parent.left; leftMargin: 6; verticalCenter: buttons.verticalCenter }
                spacing: 9
                FedeAvatar {
                    width: 44; height: 44
                    busy: panel.store.dnd
                    hi: panel.hi
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text {
                        text: "Fede"
                        color: "#ffffff"
                        font.family: "Cantarell"; font.weight: Font.Bold; font.pixelSize: 16
                    }
                    Row {
                        spacing: 5
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 8; height: 8; radius: 4
                            color: panel.store.dnd ? "#ff5a4e" : "#5fd94a"
                            border.width: 1; border.color: panel.store.dnd ? "#ffb3a8" : "#c8f5a8"
                        }
                        Text {
                            text: panel.store.dnd ? "No molestar" : "Disponible"
                            color: panel.store.dnd ? "#ffb3a8" : "#b6f0a0"
                            font.family: "Cantarell"; font.pixelSize: 11
                        }
                    }
                }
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
                    onClicked: panel.clearAll()
                }
            }

            ListView {
                id: list
                anchors { top: title.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: panel.store.history }
                // Al borrar, el aviso revienta como una burbuja (BubblePop) y luego se quita
                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    height: card.height
                    property bool popping: false
                    function burst() {
                        if (popping) return;
                        popping = true;
                        if (panel.animate) popFx.run(); else finish();
                    }
                    function finish() { if (!panel.clearing) panel.store.remove(modelData); }
                    // "Borrar todo": revientan uno tras otro, de arriba abajo
                    Timer { running: panel.clearing && !row.popping; interval: 1 + row.index * 70; onTriggered: row.burst() }
                    NotifCard {
                        id: card
                        width: parent.width
                        notif: row.modelData
                        inPanel: true
                        animate: panel.animate
                        timeText: row.modelData ? panel.ago(row.modelData) : ""
                        scale: row.popping ? popFx.coverScale : 1
                        opacity: row.popping ? popFx.coverOpacity : 1
                        onOpened: {
                            const n = row.modelData;
                            panel.close();
                            panel.store.open(n);
                        }
                        onRemoved: row.burst()
                    }
                    BubblePop {
                        id: popFx
                        anchors.fill: card
                        tint: card.accent
                        onDone: row.finish()
                    }
                }
                // Al borrar uno, los de abajo suben con el muelle
                displaced: Transition { enabled: panel.animate; Gota { property: "y"; epsilon: 0.1 } }
            }

            // A la izquierda, bajo Fede: a la derecha está el planeta
            Column {
                x: 12
                anchors.verticalCenter: list.verticalCenter
                visible: list.count === 0
                spacing: 8
                Text { text: "Fede dice:"; color: "#ffffff"; font.family: "Cantarell"; font.pixelSize: 15 }
                Text { text: "nada nuevo por aquí"; color: "#cfe9c4"; font.family: "Cantarell"; font.pixelSize: 13 }
            }
        }
    }
}
