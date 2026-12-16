import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// MENÚ DE ATAJOS (Super + H)
//   Los datos salen de "hyprctl binds -j", o sea, de los atajos que Hyprland tiene
//   cargados de verdad. Para añadir uno basta con ponerle description en
//   hypr/Keybinds.lua: "Categoría: qué hace".
//   Se cierra con Esc, Super + H o clic fuera. Al escribir, filtra.
PanelWindow {
    id: menu

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    property bool animate: true  // false en modo gaming: aparece sin animación
    property bool shown: false   // true = abierto; al cambiar, se anima
    property bool intro: true    // solo la primera vez las tarjetas entran en cascada

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    function icon(code) { return String.fromCodePoint(code); }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-keys"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore   // cubre también la barra
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    function close() {
        if (!shown) return;
        shown = false;
        closeTimer.start();
    }
    Timer { id: closeTimer; interval: menu.animate ? 190 : 1; onTriggered: menu.finished() }
    Timer { id: introTimer; interval: 900; onTriggered: menu.intro = false }

    // ========================================================
    // DATOS
    // ========================================================

    // Orden e icono de cada categoría. Una que no esté aquí sale al final.
    readonly property var catInfo: [
        { name: "Aplicaciones",   icon: 0xF003B },
        { name: "Ventana",        icon: 0xF05AF },
        { name: "Mover y tamaño", icon: 0xF0041 },
        { name: "Sistema",        icon: 0xF0493 },
        { name: "Workspaces",     icon: 0xF0570 },
        { name: "Grupos y cajón", icon: 0xF0328 },
        { name: "Audio",          icon: 0xF057E },
        { name: "Pantalla",       icon: 0xF00E0 }
    ]
    // Gestos: Hyprland no los incluye en la lista de atajos, van a mano
    readonly property var extras: [
        { cat: "Workspaces",     text: "Siguiente / anterior", mods: [], keys: ["3 dedos ↔"] },
        { cat: "Mover y tamaño", text: "Cambiar tamaño",       mods: [], keys: ["Arrastrar borde"] }
    ]
    readonly property var keyNames: ({
        "Return": "Enter", "Print": "Impr Pant", "left": "←", "right": "→", "up": "↑", "down": "↓",
        "mouse:272": "Clic izq.", "mouse:273": "Clic der.",
        "mouse_down": "Rueda ↓", "mouse_up": "Rueda ↑",
        "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol −", "XF86AudioMute": "Mute",
        "XF86MonBrightnessUp": "Brillo +", "XF86MonBrightnessDown": "Brillo −"
    })

    property var entries: []     // una por línea del menú
    property string query: ""

    Process {
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                menu.entries = menu.parseBinds(this.text);
                menu.shown = true;
                introTimer.start();
            }
        }
    }

    function parseBinds(json) {
        let binds = [];
        try { binds = JSON.parse(json); } catch (e) { console.warn("KeysMenu: hyprctl no devolvió JSON"); }
        const seen = {}, out = [];
        for (const b of binds) {
            // modmask es una suma de bits: 64 Super, 4 Ctrl, 8 Alt, 1 Shift
            const mods = [];
            if (b.modmask & 64) mods.push("Super");
            if (b.modmask & 4)  mods.push("Ctrl");
            if (b.modmask & 8)  mods.push("Alt");
            if (b.modmask & 1)  mods.push("Shift");
            const key = keyNames[b.key] || b.key;
            const cut = b.description.indexOf(": ");
            const cat = cut > 0 ? b.description.slice(0, cut) : "Otros";
            const text = cut > 0 ? b.description.slice(cut + 2) : (b.description || "Sin descripción");
            // Mismos modificadores y descripción = una sola línea (1-9, flechas)
            const id = b.modmask + "|" + (b.description || b.key);
            if (seen[id]) { seen[id].keys.push(key); continue; }
            seen[id] = { cat: cat, text: text, mods: mods, keys: [key] };
            out.push(seen[id]);
        }
        for (const e of out) {
            if (e.keys.length < 3) continue;
            if (e.keys.every(k => /^[0-9]$/.test(k))) e.keys = [e.keys[0] + " – " + e.keys[e.keys.length - 1]];
            else if (e.keys.every(k => "←→↑↓".includes(k))) e.keys = ["← ↑ ↓ →"];
        }
        return out.concat(extras);
    }

    // Sin tildes ni mayúsculas, para que "tamano" encuentre "Tamaño"
    function plain(s) { return s.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase(); }

    // Tarjetas repartidas en 3 columnas: cada una va a la columna más corta
    readonly property int rowH: 27
    readonly property int cardExtra: 50   // título + márgenes de cada tarjeta
    property var columns: {
        const words = plain(query).split(/\s+/).filter(w => w);
        const groups = {};
        for (const e of entries) {
            const hay = plain([e.cat, e.text].concat(e.mods, e.keys).join(" "));
            if (!words.every(w => hay.includes(w))) continue;
            (groups[e.cat] = groups[e.cat] || []).push(e);
        }
        const known = catInfo.map(c => c.name);
        const names = known.concat(Object.keys(groups).filter(n => !known.includes(n)));
        const cols = [[], [], []], h = [0, 0, 0];
        let order = 0;
        for (const n of names) {
            if (!groups[n]) continue;
            const c = h.indexOf(Math.min(...h));
            const info = catInfo.find(i => i.name === n);
            cols[c].push({ name: n, icon: info ? info.icon : 0xF030C, rows: groups[n], order: order++ });
            h[c] += cardExtra + groups[n].length * rowH + 12;
        }
        return cols;
    }
    property bool empty: entries.length > 0 && columns.every(c => c.length === 0)

    // ========================================================
    // PIEZAS
    // ========================================================
    component Halo: Rectangle {
        property real spread: 2
        anchors.fill: parent
        anchors.margins: -spread
        radius: parent.radius + spread
        color: "transparent"
        border.width: 1
        border.color: "#5900f2fe"
    }

    component Label: Text {
        color: "#e6ffffff"
        font.family: menu.fontFam
        font.pixelSize: 12
    }

    // Tecla: los modificadores van en oscuro y la tecla final, en cian
    component KeyCap: Rectangle {
        property string label
        property bool main: false
        implicitWidth: Math.max(22, capText.implicitWidth + 12)
        implicitHeight: 20
        radius: 6
        border.width: 1
        border.color: main ? "#b300f2fe" : "#40ffffff"
        gradient: Gradient {
            GradientStop { position: 0.0; color: main ? "#4000f2fe" : "#26ffffff" }
            GradientStop { position: 1.0; color: main ? "#8000708c" : "#0dffffff" }
        }
        Label {
            id: capText
            anchors.centerIn: parent
            text: parent.label
            font.pixelSize: 11
            font.bold: parent.main
            color: parent.main ? "#ffffff" : "#ccffffff"
        }
    }

    // ========================================================
    // DIBUJO
    // ========================================================

    // Fondo oscurecido; un clic fuera del panel cierra el menú
    Rectangle {
        anchors.fill: parent
        color: "#8c00060c"
        opacity: menu.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: menu.animate ? 180 : 0 } }
        MouseArea { anchors.fill: parent; onClicked: menu.close() }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - 60, 1240)
        height: Math.min(parent.height - 40, 630)
        radius: 24
        border.width: 1
        border.color: "#bf00f2fe"
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#a603101c" }
            GradientStop { position: 0.7; color: "#a603101c" }
            GradientStop { position: 1.0; color: "#a6004a60" }
        }
        Halo { spread: 1 }
        Halo { spread: 3; border.color: "#1a00f2fe" }

        opacity: menu.shown ? 1 : 0
        // Abrir: muelle "Gota", como las ventanas. Cerrar: rápido y sin rebote.
        scale: menu.animate ? 0.7 : 1
        Gota { running: menu.animate && menu.shown; target: panel; property: "scale"; to: 1 }
        NumberAnimation { running: menu.animate && closeTimer.running; target: panel; property: "scale"; to: 0.7; duration: 180; easing.type: Easing.InOutCubic }
        Behavior on opacity { NumberAnimation { duration: menu.animate ? 170 : 0 } }

        MouseArea { anchors.fill: parent }   // los clics dentro no cierran

        // Reflejo fino arriba, como en la barra
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 40; rightMargin: 40; topMargin: 1 }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#00ffffff" }
                GradientStop { position: 0.5; color: "#ccffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }

        // --- Cabecera ---
        Row {
            id: title
            anchors { left: parent.left; leftMargin: 26; verticalCenter: search.verticalCenter }
            spacing: 12
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: menu.icon(0xF030C); color: menu.neon; font.pixelSize: 26
                style: Text.Outline; styleColor: "#4000f2fe"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Atajos de teclado"; color: "#ffffff"; font.pixelSize: 19; font.bold: true
            }
        }

        Rectangle {
            id: search
            anchors { right: parent.right; rightMargin: 24; top: parent.top; topMargin: 18 }
            width: 320; height: 36; radius: 18
            color: "#4d000a12"
            border.width: 1
            border.color: menu.query ? "#ff00f2fe" : "#8000f2fe"
            Halo { spread: 1; border.color: "#4000f2fe" }

            Label {
                id: searchIcon
                anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                text: menu.icon(0xF0349); color: menu.neon; font.pixelSize: 16
            }
            TextInput {
                id: input
                anchors { left: searchIcon.right; leftMargin: 10; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                focus: true
                clip: true
                color: "#ffffff"
                selectionColor: "#8000a0c8"
                font.family: menu.fontFam
                font.pixelSize: 13
                onTextChanged: { menu.intro = false; menu.query = text; }
                Keys.onEscapePressed: menu.close()
                Label { visible: !input.text; text: "Escribe para buscar…"; color: "#80ffffff"; font.pixelSize: 13 }
            }
        }

        // --- Tarjetas ---
        Flickable {
            id: flick
            anchors { left: parent.left; right: parent.right; top: search.bottom; bottom: footer.top
                      leftMargin: 24; rightMargin: 24; topMargin: 16; bottomMargin: 10 }
            contentHeight: cardsRow.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Row {
                id: cardsRow
                spacing: 14

                Repeater {
                    model: menu.columns

                    Column {
                        id: col
                        required property var modelData
                        width: (flick.width - 28) / 3
                        spacing: 12

                        Repeater {
                            model: col.modelData

                            Rectangle {
                                id: card
                                required property var modelData
                                width: col.width
                                height: cardCol.height + 20
                                radius: 14
                                color: "#33001824"
                                border.width: 1
                                border.color: "#4000f2fe"

                                // Entrada en cascada: cada tarjeta sale un poco después que la anterior
                                opacity: 1
                                transform: Translate { id: slide }
                                Component.onCompleted: {
                                    if (!menu.intro || !menu.animate) return;
                                    opacity = 0; slide.y = 22;
                                    enter.start();
                                }
                                SequentialAnimation {
                                    id: enter
                                    PauseAnimation { duration: 60 + card.modelData.order * 45 }
                                    ParallelAnimation {
                                        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 200 }
                                        NumberAnimation { target: slide; property: "y"; to: 0; duration: 300; easing.type: Easing.OutCubic }
                                    }
                                }

                                Column {
                                    id: cardCol
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }

                                    Row {
                                        height: 30
                                        leftPadding: 6
                                        spacing: 9
                                        Label { text: menu.icon(card.modelData.icon); color: menu.neon; font.pixelSize: 16 }
                                        Label { text: card.modelData.name; color: menu.neon; font.pixelSize: 13; font.bold: true }
                                    }

                                    Repeater {
                                        model: card.modelData.rows

                                        Rectangle {
                                            id: line
                                            required property var modelData
                                            width: cardCol.width
                                            height: menu.rowH
                                            radius: 8
                                            color: lineMouse.containsMouse ? "#3300f2fe" : "#0000f2fe"
                                            Behavior on color { ColorAnimation { duration: 120 } }
                                            MouseArea { id: lineMouse; anchors.fill: parent; hoverEnabled: true }

                                            Label {
                                                anchors { left: parent.left; leftMargin: 6; right: caps.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                                text: line.modelData.text
                                                elide: Text.ElideRight
                                                color: lineMouse.containsMouse ? "#ffffff" : "#e6ffffff"
                                            }
                                            Row {
                                                id: caps
                                                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                                                spacing: 4
                                                Repeater {
                                                    model: line.modelData.mods
                                                    KeyCap { required property string modelData; label: modelData }
                                                }
                                                Repeater {
                                                    model: line.modelData.keys
                                                    KeyCap { required property string modelData; label: modelData; main: true }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Label {
            anchors.centerIn: parent
            visible: menu.empty
            text: "Ningún atajo coincide con «" + menu.query + "»"
            color: "#b3ffffff"; font.pixelSize: 14
        }

        // --- Pie ---
        Row {
            id: footer
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 }
            spacing: 8
            KeyCap { label: "Esc"; main: true }
            Label { anchors.verticalCenter: parent.verticalCenter; text: "o clic fuera para cerrar"; color: "#99ffffff"; font.pixelSize: 11 }
        }
    }
}
