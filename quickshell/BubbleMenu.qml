import QtQuick
import Quickshell
import Quickshell.Wayland

// MENÚ BURBUJA: sube desde el borde de abajo como una burbuja a punto de despegarse
// (se estira, se le forma un cuello...) pero se queda pegada. Es la base de
// AppMenu.qml (Super + D) y ClipMenu.qml (Super + Shift + V): aquí están la ventana,
// la forma, la búsqueda y la lista; ellos ponen los datos y qué pasa al elegir.
PanelWindow {
    id: menu

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    signal accepted(var item)    // Enter o clic en una fila
    property bool animate: true  // false en modo gaming: aparece sin animación
    property bool shown: false
    property var items: []       // filas: { text, icon (ruta) o glyph, warn }
    property int promptIcon: 0xF0349
    property string placeholder: "Escribe para buscar…"
    property string emptyText: "Nada por aquí"
    property alias query: input.text
    property int startIndex: 0   // fila marcada al abrir
    // Otra vista en lugar de la lista (AppCluster.qml). Debe tener count, move(), next(), turn() y choose()
    property Component customView: null
    property bool glass: false   // cristal irisado (ver BubbleShape.qml)
    readonly property var nav: custom.item ?? list

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    function icon(code) { return String.fromCodePoint(code); }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-bubble"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // Empieza a subir cuando la ventana ya tiene tamaño (si no, se perdería el principio)
    onHeightChanged: if (height > 100 && !shown && !closeTimer.running) shown = true
    function close() {
        if (!shown) return;
        shown = false;
        closeTimer.start();
    }
    Timer { id: closeTimer; interval: menu.animate ? 230 : 1; onTriggered: menu.finished() }

    MouseArea { anchors.fill: parent; onClicked: menu.close() }   // clic fuera = cerrar

    // La forma y el rebote están en BubbleShape.qml
    BubbleShape {
        id: bubble
        anchors.fill: parent
        open: menu.shown
        closing: closeTimer.running
        animate: menu.animate
        glass: menu.glass
        corner: menu.glass ? 96 : 58   // el cristal, más redondo
        belly: menu.glass ? 100 : 74
        time: menu.nav.t ?? 0

        // ====================================================
        // CONTENIDO: viaja con la parte de arriba y aparece cuando ya cabe
        // ====================================================
        Item {
            x: bubble.cx - width / 2
            y: bubble.topY + 20
            width: 474
            height: bubble.bodyH - 38
            opacity: bubble.reveal
            visible: opacity > 0

            MouseArea { anchors.fill: parent }   // los clics dentro no cierran

            // --- Búsqueda ---
            Rectangle {
                id: box
                width: parent.width - (menu.glass ? 76 : 0); height: 42; radius: 21
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#73000a12"
                border.width: 1
                border.color: menu.glass ? "#8c7fe9f8" : "#bf00f2fe"
                // Con el cristal irisado, la caja es una pastilla de vidrio: hundida, con brillo y luz abajo
                gradient: menu.glass ? pill : null
                Gradient {
                    id: pill
                    GradientStop { position: 0.0; color: "#b3000810" }
                    GradientStop { position: 0.6; color: "#80032a3a" }
                    GradientStop { position: 1.0; color: "#8c0a7a94" }
                }
                Rectangle {
                    visible: menu.glass
                    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 7; rightMargin: 7; topMargin: 3 }
                    height: 20; radius: 10
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#38dffaff" }
                        GradientStop { position: 0.85; color: "#00ffffff" }
                    }
                }
                Text {
                    id: prompt
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    text: menu.icon(menu.promptIcon)
                    color: menu.neon
                    font { family: menu.fontFam; pixelSize: 17 }
                }
                TextInput {
                    id: input
                    anchors { left: prompt.right; leftMargin: 12; right: totalText.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    focus: true
                    clip: true
                    color: "#ffffff"
                    selectionColor: "#8000a0c0"
                    font { family: menu.fontFam; pixelSize: 14 }
                    onTextChanged: list.currentIndex = 0
                    // En el racimo las flechas de lado eligen burbuja; en la lista mueven el cursor del texto
                    Keys.onLeftPressed: (e) => { if (menu.customView) menu.nav.move(-1, 0); else e.accepted = false; }
                    Keys.onRightPressed: (e) => { if (menu.customView) menu.nav.move(1, 0); else e.accepted = false; }
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_PageDown) menu.nav.turn(1);
                        else if (e.key === Qt.Key_PageUp) menu.nav.turn(-1);
                        else return;
                        e.accepted = true;
                    }
                    Keys.onEscapePressed: menu.close()
                    Keys.onUpPressed: menu.nav.move(0, -1)
                    Keys.onDownPressed: menu.nav.move(0, 1)
                    Keys.onTabPressed: menu.nav.next(1)
                    Keys.onBacktabPressed: menu.nav.next(-1)
                    Keys.onReturnPressed: menu.nav.choose()
                    Keys.onEnterPressed: menu.nav.choose()
                    Text {
                        visible: input.text === ""
                        text: menu.placeholder
                        color: "#73ffffff"
                        font: input.font
                    }
                }
                Text {
                    id: totalText
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    text: menu.nav.count
                    color: "#73ffffff"
                    font { family: menu.fontFam; pixelSize: 12 }
                }
            }

            // --- Filas ---
            ListView {
                id: list
                anchors { top: box.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                visible: !menu.customView
                boundsBehavior: Flickable.StopAtBounds
                model: menu.customView ? [] : menu.items
                // Al cambiar la lista (buscar), vuelve a la primera
                onModelChanged: currentIndex = input.text === "" ? Math.min(menu.startIndex, count - 1) : 0
                highlightFollowsCurrentItem: false
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)   // la lista sigue a la marca
                // La marca resbala de fila en fila con el muelle de las piezas pequeñas
                highlight: Rectangle {
                    width: list.width; height: 44; radius: 14
                    y: list.currentItem ? list.currentItem.y + 1 : 0
                    visible: list.count > 0
                    color: "#4000f2fe"
                    border.width: 1
                    border.color: "#bf00f2fe"
                    Behavior on y { enabled: menu.animate && menu.shown; Gotita { epsilon: 0.1 } }
                }
                function step(n) { if (count > 0) currentIndex = (currentIndex + n + count) % count; }
                function next(n) { step(n); }
                function move(dx, dy) { step(dy); }
                function turn(n) { currentIndex = Math.max(0, Math.min(count - 1, currentIndex + n * 7)); }
                function choose(i = currentIndex) { if (i >= 0 && i < count) menu.accepted(menu.items[i]); }

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width; height: 46
                    Item {
                        id: pic
                        x: 12; width: 26; height: 26
                        anchors.verticalCenter: parent.verticalCenter
                        Image {
                            id: img
                            anchors.fill: parent
                            source: row.modelData.icon || ""
                            sourceSize: Qt.size(52, 52)
                            asynchronous: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: img.status !== Image.Ready
                            text: menu.icon(row.modelData.glyph || 0xF003B)
                            color: row.modelData.warn ? "#ff6b7a" : menu.neon
                            font { family: menu.fontFam; pixelSize: 18 }
                        }
                    }
                    Text {
                        anchors { left: pic.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        text: row.modelData.text
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: row.modelData.warn ? "#ffb3bb" : (row.ListView.isCurrentItem ? "#ffffff" : "#e0f4fa")
                        font { family: menu.fontFam; pixelSize: 14; bold: row.ListView.isCurrentItem }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // Solo si el ratón se mueve: si no, la fila que cae bajo él robaría la marca al abrir
                        property point last: Qt.point(-1, -1)
                        onPositionChanged: (m) => {
                            const g = mapToItem(null, m.x, m.y);
                            if (last.x >= 0 && (Math.abs(g.x - last.x) > 1 || Math.abs(g.y - last.y) > 1)) list.currentIndex = row.index;
                            last = g;
                        }
                        onClicked: list.choose(row.index)
                    }
                }
            }
            Loader {
                id: custom
                anchors.fill: list
                sourceComponent: menu.customView
            }
            Text {
                anchors.centerIn: list
                visible: menu.nav.count === 0
                text: menu.emptyText
                color: "#8fd8e8"
                font { family: menu.fontFam; pixelSize: 13 }
            }
        }
    }
}
