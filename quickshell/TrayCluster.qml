import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray

// BANDEJA DE APPS (racimo, elegido por el usuario entre tres maquetas): las apps que siguen
// abiertas sin ventana (Steam, Discord...) cuelgan de su burbuja de la barra.
//   Clic izq. = abrir la app, clic der. = su menú (el dibujo del menú es nuestro), Esc o clic
//   fuera = cerrar. Si una app se cierra, su burbuja revienta.
// Solo existe abierto (LazyLoader en shell.qml): cerrado no gasta.
PanelWindow {
    id: win

    property var items: []       // SystemTrayItem, ya filtrados por shell.qml
    property real centerX: 0     // centro de la burbuja de la barra
    property var barWindow: null
    property bool animate: true
    property bool shown: false
    signal finished()

    // AJUSTES
    readonly property real r: 27           // radio de cada burbuja
    readonly property real stepX: 62       // separación en la fila
    readonly property real stepY: 53       // separación entre filas (en panal)
    readonly property real firstY: 100     // centro de la primera fila
    readonly property real sway: 2         // cuánto flotan (px)
    readonly property int menuW: 224

    readonly property real cx: menuW + 130 // centro del racimo dentro de la ventana
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins.left: Math.round(centerX - cx)
    implicitWidth: cx + 130
    implicitHeight: 470
    color: "transparent"
    mask: Region { x: 0; y: 50; width: win.width; height: win.height - 50 }   // la barra queda libre

    function close() { if (shown) { shown = false; menuOf = null; bye.start(); } }
    Component.onCompleted: shown = true
    Timer { id: bye; interval: win.animate ? 200 : 1; onTriggered: win.finished() }
    HyprlandFocusGrab {
        active: win.shown
        windows: win.barWindow ? [win, win.barWindow] : [win]
        onCleared: win.close()
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: if (win.menuOf) win.menuOf = null; else win.close()
        focus: true
        Keys.onEscapePressed: if (win.menuOf) win.menuOf = null; else win.close()
    }

    // Flotar: 30 pasos por segundo, solo abierto
    property real t: 0
    FrameAnimation {
        property real late: 0
        running: win.animate && win.shown
        onTriggered: { late += frameTime; if (late > 0.03) { win.t += late; late = 0; } }
    }

    // ---- Puestos: filas en panal (2 y 1 con tres; si no, 3, 2, 3, 2...) ----
    readonly property var spots: {
        const out = [], n = items.length;
        let left = n, row = 0;
        while (left > 0) {
            const k = Math.min(left, n <= 4 ? 2 : (row % 2 ? 2 : 3));
            for (let i = 0; i < k; i++) out.push({ x: cx + (i - (k - 1) / 2) * stepX, y: firstY + row * stepY });
            left -= k; row++;
        }
        return out;
    }
    readonly property real bottomY: spots.length ? spots[spots.length - 1].y + r : firstY

    // ---- Las que se van revientan donde estaban ----
    property var last: []        // [{ item, x, y }] de la vez anterior
    onSpotsChanged: {
        if (shown && animate)
            for (const o of last) if (!items.includes(o.item)) bursts.append({ bx: o.x, by: o.y });
        last = items.map((it, i) => ({ item: it, x: spots[i].x, y: spots[i].y }));
        if (menuOf && !items.includes(menuOf)) menuOf = null;
        if (items.length === 0) gone.start();
    }
    Timer { id: gone; interval: win.animate ? 560 : 1; onTriggered: if (win.items.length === 0) win.close() }
    ListModel { id: bursts }
    Repeater {
        model: bursts
        BubblePop {
            id: burst
            required property real bx
            required property real by
            required property int index
            x: bx - win.r; y: by - win.r; width: win.r * 2; height: width
            circle: true; drops: 10; duration: 480
            Component.onCompleted: run()
            onDone: Qt.callLater(() => { if (bursts.count) bursts.remove(0); })
        }
    }

    // ---- Hilo de burbujitas entre la barra y el racimo ----
    Repeater {
        model: [[-3, 53, 3], [4, 61, 4.5], [-1, 70, 2.5]]
        Rectangle {
            required property var modelData
            required property int index
            property real k: win.shown ? 1 : 0
            Behavior on k { enabled: win.animate; Gotita {} }
            width: modelData[2] * 2; height: width; radius: modelData[2]
            x: win.cx + modelData[0] - radius + Math.sin(win.t * 1.6 + index * 2)
            y: modelData[1] - radius
            scale: Math.max(0, k)
            color: "#660a90b0"
            border { width: 1; color: "#cc9ff7ff" }
        }
    }

    // ---- Las burbujas ----
    property var hovered: null
    // Un icono por nombre que no está en el tema saldría como un cuadro morado: se busca el de la
    // app instalada y, si tampoco, va su inicial
    function iconOf(it) {
        // mirar la lista hace que se repita la búsqueda cuando termina de cargar
        const app = DesktopEntries.applications.values.length ? DesktopEntries.heuristicLookup(it.id) : null;
        const own = app ? Quickshell.iconPath(app.icon, true) : "";
        // Pidiendo atención, muchas no mandan icono; el aviso ya lo da nuestro punto de luz
        if (it.status === Status.NeedsAttention && own) return own;
        const named = /^image:\/\/icon\/([^?]+)$/.exec(it.icon);
        return named ? (Quickshell.iconPath(named[1], true) || own) : it.icon;
    }
    function nameOf(it) { return it ? (it.title || it.tooltipTitle || it.id).replace(/<[^>]*>/g, "").trim() : ""; }
    Repeater {
        model: ScriptModel { values: win.items }
        Item {
            id: bub
            required property var modelData
            readonly property int seat: win.items.indexOf(modelData)
            readonly property var spot: win.spots[seat] ?? { x: win.cx, y: win.firstY }
            readonly property bool hot: area.containsMouse || win.menuOf === modelData
            property real px: spot.x
            property real py: spot.y
            Behavior on px { enabled: win.animate; Gota { epsilon: 0.1 } }
            Behavior on py { enabled: win.animate; Gota { epsilon: 0.1 } }
            property real life: 0          // 0 = dentro de la barra, 1 = en su sitio
            Component.onCompleted: if (win.animate) birth.start(); else life = 1
            Timer { id: birth; interval: 1 + Math.max(0, bub.seat) * 45; onTriggered: bub.life = 1 }
            SequentialAnimation on life { running: !win.shown && bub.life > 0 && win.animate; NumberAnimation { to: 0; duration: 180; easing.type: Easing.InOutCubic } }
            Behavior on life { enabled: win.animate && win.shown; Gotita { epsilon: 0.003 } }
            property real lift: hot ? 1.13 : 1
            Behavior on lift { enabled: win.animate; Gotita {} }
            readonly property real phase: seat * 1.9

            width: win.r * 2; height: width
            x: win.cx + (px - win.cx) * life - win.r + (win.animate ? win.sway * Math.sin(win.t * 0.9 + phase) : 0)
            y: 46 + (py - 46) * life - win.r + (win.animate ? win.sway * Math.sin(win.t * 1.3 + phase * 2) : 0)
            scale: Math.max(0, life) * lift
            z: hot ? 2 : 1

            Rectangle {                    // halo al señalarla
                anchors { fill: parent; margins: -3 }
                visible: bub.hot
                radius: width / 2; color: "transparent"
                border { width: 3; color: "#4d00f2fe" }
            }
            Rectangle {
                anchors { fill: parent; margins: 1 }
                radius: width / 2
                border { width: 1.5; color: bub.hot ? "#f2ffffff" : "#8c5fe8f8" }
                gradient: Gradient {
                    GradientStop { position: 0.0; color: bub.hot ? "#b3075a70" : "#a6031c2a" }
                    GradientStop { position: 0.55; color: bub.hot ? "#b3088ba8" : "#a6043a4e" }
                    GradientStop { position: 1.0; color: bub.hot ? "#e600c8e8" : "#bf0a86a6" }
                }
            }
            Image {
                id: pic
                anchors.centerIn: parent
                width: 26; height: 26
                source: win.iconOf(bub.modelData)
                sourceSize: Qt.size(52, 52)
                asynchronous: true; mipmap: true
                fillMode: Image.PreserveAspectFit
            }
            Text {                         // sin icono: su inicial
                anchors.centerIn: parent
                visible: pic.status === Image.Error || pic.status === Image.Null
                text: win.nameOf(bub.modelData).charAt(0).toUpperCase()
                textFormat: Text.PlainText
                color: "#00f2fe"
                font { family: "Cantarell"; pixelSize: 22; weight: Font.ExtraBold }
            }
            ShaderEffect {                 // cristal: borde irisado y brillos
                anchors.fill: parent
                property real time: win.t
                property real seed: bub.phase
                property real wobble: 0
                property real pop: 0
                fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
            }
            // Pide atención (p. ej. un mensaje): punto de luz
            Rectangle {
                visible: bub.modelData.status === Status.NeedsAttention
                x: parent.width - 13; y: 3; width: 9; height: 9; radius: 4.5
                color: "#b6f04a"; border { width: 1; color: "#ffffff" }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onContainsMouseChanged: { if (containsMouse) win.hovered = bub.modelData; else if (win.hovered === bub.modelData) win.hovered = null; }
                onClicked: (m) => {
                    const it = bub.modelData;
                    if (m.button === Qt.MiddleButton) it.secondaryActivate();
                    else if (it.hasMenu && (m.button === Qt.RightButton || it.onlyMenu)) win.openMenu(it, bub.spot.y);
                    else if (m.button === Qt.LeftButton) { it.activate(); win.close(); }
                }
                onWheel: (w) => bub.modelData.scroll(w.angleDelta.y, false)
            }
        }
    }

    // ---- Nombre de la señalada, bajo el racimo ----
    Rectangle {
        readonly property var of: win.hovered ?? win.menuOf
        property string text: ""
        onOfChanged: if (of) text = win.nameOf(of)
        visible: opacity > 0
        opacity: of && win.shown ? 1 : 0
        Behavior on opacity { enabled: win.animate; NumberAnimation { duration: 120 } }
        x: win.cx - width / 2; y: win.bottomY + 12
        width: name.width + 22; height: 24; radius: 12
        border { width: 1; color: "#bf00f2fe" }
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#f2062a3a" }
            GradientStop { position: 1.0; color: "#f20a5a74" }
        }
        Text {
            id: name
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 210)
            text: parent.text
            textFormat: Text.PlainText     // lo pone la app
            elide: Text.ElideRight
            color: "#e6faff"
            font { family: "Cantarell"; pixelSize: 13; weight: Font.Bold }
        }
    }

    // ============ EL MENÚ DE LA APP ============
    property var menuOf: null              // de qué app
    property var path: []                  // submenús abiertos, uno dentro de otro
    property real menuY: 0
    function openMenu(it, y) {
        if (menuOf === it) { menuOf = null; return; }
        path = []; menuY = y; menuOf = it;
    }
    // Uno por nivel: si se soltara el de arriba, sus submenús dejarían de existir
    QsMenuOpener { id: rootMenu; menu: win.menuOf ? win.menuOf.menu : null }
    Instantiator {
        id: levels
        model: win.path.length
        QsMenuOpener { required property int index; menu: win.path[index] ?? null }
    }
    readonly property var entries: path.length && levels.count === path.length ? levels.objectAt(path.length - 1).children : rootMenu.children
    Rectangle {
        id: card
        property real k: win.menuOf ? 1 : 0
        Behavior on k { enabled: win.animate; Gotita {} }
        visible: win.menuOf !== null && win.shown
        width: win.menuW; height: Math.min(340, list.height + 16)
        x: win.cx - 102 - width
        y: Math.max(62, Math.min(win.height - height - 12, win.menuY - 30))
        transformOrigin: Item.TopRight
        scale: 0.4 + 0.6 * k
        opacity: Math.min(1, k * 1.5)
        radius: 18
        border { width: 1; color: "#cc00f2fe" }
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#eb0a4a60" }
            GradientStop { position: 0.2; color: "#eb052a3a" }
            GradientStop { position: 1.0; color: "#eb03202e" }
        }
        Rectangle {                        // reflejo de arriba
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18; topMargin: 1 }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#00ffffff" }
                GradientStop { position: 0.5; color: "#ccffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // los huecos no cierran

        component Line: Rectangle {
            id: line
            property string text
            property string mark: ""       // a la izquierda: elegido
            property string more: ""       // a la derecha: submenú
            property bool on: true
            signal hit()
            width: list.width; height: 30; radius: 10
            color: zone.containsMouse && on ? "#4d00c8e8" : "transparent"
            Text {
                x: 10; anchors.verticalCenter: parent.verticalCenter
                text: line.mark; color: "#b6f04a"
                font { family: "JetBrainsMono Nerd Font"; pixelSize: 12; bold: true }
            }
            Text {
                x: line.mark ? 28 : 12; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - (line.more ? 26 : 10)
                text: line.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: line.on ? (zone.containsMouse ? "#ffffff" : "#e6faff") : "#66a9dbe6"
                font { family: "Cantarell"; pixelSize: 13; weight: Font.DemiBold }
            }
            Text {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                text: line.more; color: "#5df0ff"
                font { family: "Cantarell"; pixelSize: 15; bold: true }
            }
            MouseArea {
                id: zone
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: line.on ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (line.on) line.hit()
            }
        }
        Flickable {
            anchors { fill: parent; margins: 8 }
            contentHeight: list.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: list
                width: card.width - 16
                Line {
                    visible: win.path.length > 0
                    text: win.path.length ? win.path[win.path.length - 1].text : ""
                    mark: "‹"
                    onHit: win.path = win.path.slice(0, -1)
                }
                Repeater {
                    model: win.entries
                    Item {
                        id: row
                        required property var modelData
                        width: list.width; height: modelData.isSeparator ? 9 : 30
                        Rectangle {
                            visible: row.modelData.isSeparator
                            anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
                            height: 1; color: "#3300f2fe"
                        }
                        Line {
                            visible: !row.modelData.isSeparator
                            text: row.modelData.text
                            on: row.modelData.enabled
                            mark: row.modelData.checkState === Qt.Checked ? "✓" : ""
                            more: row.modelData.hasChildren ? "›" : ""
                            onHit: {
                                if (row.modelData.hasChildren) win.path = win.path.concat([row.modelData]);
                                else { row.modelData.triggered(); win.menuOf = null; }
                            }
                        }
                    }
                }
            }
        }
    }
}
