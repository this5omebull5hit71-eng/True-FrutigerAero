import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets

// CAPTURAS DE PANTALLA (Super + Shift + S, o Impr Pant para la pantalla entera)
//   1. grim hace una foto de la pantalla y se enseña congelada: lo que se mueve no estorba.
//   2. Eliges: clic = esa ventana, arrastrar = una zona, Enter = todo, Esc o clic der. = salir.
//   3. Lo elegido se copia y vuela a una tarjeta, abajo a la derecha: guardar, enmarcar o cerrar.
//   Las fotos temporales van en XDG_RUNTIME_DIR (memoria RAM) y se borran al cerrar la tarjeta:
//   en el disco solo queda lo que guardes, en Imágenes/Capturas.
PanelWindow {
    id: shot

    signal finished()             // avisa a shell.qml de que ya puede destruirlo
    property bool animate: true   // false en modo gaming: todo aparece de golpe
    property bool wholeScreen: false   // Impr Pant: captura todo sin preguntar

    property string phase: "wait"      // wait → select → card → out
    readonly property bool selecting: phase === "select"
    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    function icon(code) { return String.fromCodePoint(code); }

    // Ajustes
    readonly property int cardSeconds: 7     // cuánto se queda la tarjeta (el ratón encima la para)
    readonly property int framePad: 56       // margen de "Enmarcar"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-shot"
    WlrLayershell.keyboardFocus: selecting ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: phase !== "wait"
    // Eligiendo, toda la pantalla recibe clics; después, solo la tarjeta
    mask: Region {
        x: shot.selecting ? 0 : card.x
        y: shot.selecting ? 0 : card.restY
        width: shot.selecting ? shot.width : card.width
        height: shot.selecting ? shot.height : card.height
    }

    // ========================================================
    // 1. FOTO Y LISTA DE VENTANAS
    // ========================================================
    readonly property string tmp: Quickshell.env("XDG_RUNTIME_DIR") + "/captura-" + Date.now()
    property var targets: []   // ventanas visibles, la de encima primero
    property real mx: 0
    property real my: 0

    Process {
        running: true
        command: ["sh", "-c",
            'umask 077; m=$(hyprctl monitors -j); o=$(hyprctl activeworkspace -j | sed -n \'s/.*"monitor": "\\(.*\\)",/\\1/p\'); ' +
            'grim -t ppm -o "$o" "$1.ppm" || exit 1; ' +
            'printf \'{"out":"%s","monitors":%s,"clients":%s,"cursor":%s}\' "$o" "$m" "$(hyprctl clients -j)" "$(hyprctl cursorpos -j)"',
            "sh", shot.tmp]
        stdout: StdioCollector { onStreamFinished: shot.begin(this.text) }
    }
    function begin(json) {
        let d;
        try { d = JSON.parse(json); } catch (e) { console.warn("ShotMenu: no se pudo hacer la foto"); finished(); return; }
        const mon = d.monitors.find(m => m.name === d.out);
        const scr = Quickshell.screens.find(s => s.name === d.out);
        if (scr) shot.screen = scr;
        const special = mon.specialWorkspace.id;
        const rank = c => (c.workspace.id === special ? 0 : 4) + (c.fullscreen ? 0 : (c.floating ? 1 : 2));
        targets = d.clients
            .filter(c => c.mapped && !c.hidden && c.monitor === mon.id
                && (c.pinned || c.workspace.id === mon.activeWorkspace.id || (special !== 0 && c.workspace.id === special)))
            .sort((a, b) => rank(a) - rank(b) || a.focusHistoryID - b.focusHistoryID)
            .map(c => clampRect(c.at[0] - mon.x, c.at[1] - mon.y, c.size[0], c.size[1], scr.width, scr.height));
        mx = d.cursor.x - mon.x; my = d.cursor.y - mon.y;
        frozen.source = "file://" + tmp + ".ppm";
        sel.jump(0, 0, scr.width, scr.height);
        phase = "select";
        if (wholeScreen) fullTimer.start();
        else { veil = 1; aim(); }
    }
    Timer { id: fullTimer; interval: 60; onTriggered: shot.take() }
    function clampRect(x, y, w, h, sw, sh) {
        const l = Math.max(0, x), t = Math.max(0, y);
        return { x: l, y: t, w: Math.min(sw, x + w) - l, h: Math.min(sh, y + h) - t };
    }

    // ========================================================
    // 2. ELEGIR
    // ========================================================
    property real veil: 0
    Behavior on veil { enabled: shot.animate; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    property bool dragging: false
    property real x0: 0
    property real y0: 0

    // El marco: en reposo persigue a la ventana con el muelle "gota"; al arrastrar va pegado al ratón
    QtObject {
        id: sel
        property bool springy: false
        property real x: 0
        property real y: 0
        property real w: 0
        property real h: 0
        // a dónde va (x, y, w, h son lo que se ve, con el rebote)
        property var to: ({ x: 0, y: 0, w: 0, h: 0 })
        Behavior on x { enabled: sel.springy; Gota { } }
        Behavior on y { enabled: sel.springy; Gota { } }
        Behavior on w { enabled: sel.springy; Gota { } }
        Behavior on h { enabled: sel.springy; Gota { } }
        function set(nx, ny, nw, nh) { to = { x: nx, y: ny, w: nw, h: nh }; x = nx; y = ny; w = nw; h = nh; }
        function jump(nx, ny, nw, nh) { springy = false; set(nx, ny, nw, nh); }
        function glide(r) { springy = shot.animate; set(r.x, r.y, r.w, r.h); }
    }
    function under() {
        return targets.find(t => mx >= t.x && mx < t.x + t.w && my >= t.y && my < t.y + t.h)
            ?? { x: 0, y: 0, w: shot.screen.width, h: shot.screen.height };
    }
    function aim() {
        const r = under();
        if (r.x !== sel.to.x || r.y !== sel.to.y || r.w !== sel.to.w || r.h !== sel.to.h) sel.glide(r);
    }
    function cancel() {
        if (!selecting) return;
        phase = "out"; veil = 0;
        frozen.opacity = 0;
        endTimer.interval = shot.animate ? 200 : 1; endTimer.start();
    }

    // ========================================================
    // 3. CAPTURAR
    // ========================================================
    property rect crop: Qt.rect(0, 0, 1, 1)
    property real fly: 0          // 0 = en su sitio, 1 = en la tarjeta
    property bool framed: false
    property bool saved: false
    property bool wantSave: false
    property string file: ""      // último PNG escrito
    property int shots: 0

    Behavior on fly { enabled: shot.animate; Gota { } }

    function take() {
        if (!selecting) return;
        const r = sel.to;
        crop = Qt.rect(Math.round(r.x), Math.round(r.y), Math.max(1, Math.round(r.w)), Math.max(1, Math.round(r.h)));
        phase = "card";
        dragging = false;
        if (animate) flash.restart();
        veil = 0;
        exportTimer.start();
        flyTimer.start();
    }
    // Un respiro para que se vea el destello antes de salir volando
    Timer { id: flyTimer; interval: shot.animate ? 130 : 1; onTriggered: { frozen.opacity = 0; shot.fly = 1; life.restart(); } }

    // Escribir el PNG para la barra unas décimas: se hace cuando la imagen ya ha aterrizado
    Timer { id: exportTimer; interval: shot.animate ? 600 : 1; onTriggered: shot.export_() }
    // Escribe el PNG a tamaño real y lo copia
    function export_() {
        const f = tmp + "-" + (++shots) + ".png";
        picture.grabToImage(res => {
            if (!res.saveToFile(f)) { console.warn("ShotMenu: no se pudo escribir la captura"); return; }
            shot.file = f;
            Quickshell.execDetached(["sh", "-c", 'wl-copy -t image/png < "$1"', "sh", f]);
            if (shot.wantSave) shot.save();
        }, Qt.size(Math.round(picture.width * shot.devicePixelRatio), Math.round(picture.height * shot.devicePixelRatio)));
    }
    function toggleFrame() {
        framed = !framed; saved = false;
        exportTimer.stop();
        life.restart(); frameTimer.restart();
    }
    Timer { id: frameTimer; interval: shot.animate ? 480 : 30; onTriggered: shot.export_() }
    function save() {
        if (saved) return;
        wantSave = file === "" || frameTimer.running;   // aún se está escribiendo: al terminar
        if (wantSave) return;
        saved = true;
        Quickshell.execDetached(["sh", "-c",
            'd="$(xdg-user-dir PICTURES)/Capturas"; mkdir -p "$d" && cp -n "$1" "$d/$2"', "sh", file,
            Qt.formatDateTime(new Date(), "yyyy-MM-dd HH.mm.ss") + ".png"]);
        savedTimer.start();
    }
    Timer { id: savedTimer; interval: 1300; onTriggered: if (shot.saved) shot.leave() }
    function leave() {
        if (phase !== "card") return;
        if (exportTimer.running) { exportTimer.stop(); export_(); }   // cerrar rápido no pierde la copia
        phase = "out";
        endTimer.interval = shot.animate ? 240 : 1; endTimer.start();
    }
    Timer { id: endTimer; onTriggered: shot.finished() }
    // Borra las temporales. El retraso deja terminar a wl-copy y a cp.
    Component.onDestruction: Quickshell.execDetached(["sh", "-c", 'sleep 2; rm -f -- "$1".ppm "$1"-*.png', "sh", tmp])

    // ========================================================
    // DIBUJO: pantalla congelada y marco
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
        color: "#ffffff"
        font.family: shot.fontFam
        font.pixelSize: 12
        textFormat: Text.PlainText
    }

    Image {
        id: frozen
        anchors.fill: parent
        asynchronous: false
        cache: false
        Behavior on opacity { enabled: shot.animate; NumberAnimation { duration: 200 } }
    }

    // Velo oscuro: cuatro piezas alrededor de la selección
    Item {
        anchors.fill: parent
        opacity: shot.veil
        visible: opacity > 0
        component Veil: Rectangle { color: "#a6020c16" }
        Veil { x: 0; y: 0; width: parent.width; height: Math.max(0, sel.y) }
        Veil { x: 0; y: sel.y + sel.h; width: parent.width; height: Math.max(0, parent.height - y) }
        Veil { x: 0; y: sel.y; width: Math.max(0, sel.x); height: sel.h }
        Veil { x: sel.x + sel.w; y: sel.y; width: Math.max(0, parent.width - x); height: sel.h }

        // Líneas guía hasta los bordes de la pantalla
        Rectangle { x: shot.mx; width: 1; height: parent.height; color: "#3300f2fe"; visible: !shot.dragging }
        Rectangle { y: shot.my; height: 1; width: parent.width; color: "#3300f2fe"; visible: !shot.dragging }

        // Marco neón con esquinas marcadas
        Rectangle {
            id: marco
            x: sel.x; y: sel.y; width: Math.max(0, sel.w); height: Math.max(0, sel.h)
            radius: 4
            color: "transparent"
            border { width: 1; color: shot.neon }
            Halo { spread: 1; border.color: "#8000f2fe" }
            Halo { spread: 2; border.color: "#4d00f2fe" }
            Halo { spread: 4; border.color: "#2600f2fe" }
            Repeater {
                model: 4
                Item {
                    id: corner
                    required property int index
                    readonly property real len: Math.min(22, marco.width / 3, marco.height / 3)
                    width: len; height: len
                    x: index % 2 ? marco.width - width + 2 : -2
                    y: index > 1 ? marco.height - height + 2 : -2
                    rotation: [0, 90, 270, 180][index]
                    Rectangle { width: corner.len; height: 4; radius: 2; color: "#d9fdff" }
                    Rectangle { width: 4; height: corner.len; radius: 2; color: "#d9fdff" }
                }
            }
        }

        // Medidas: encima del marco, o dentro si no cabe
        Rectangle {
            x: Math.max(8, Math.min(parent.width - width - 8, sel.x + sel.w / 2 - width / 2))
            y: sel.y > 44 ? sel.y - 38 : sel.y + 12
            width: sizeText.implicitWidth + 24; height: 26; radius: 13
            color: "#e603101c"
            border { width: 1; color: "#bf00f2fe" }
            Label { id: sizeText; anchors.centerIn: parent; font.bold: true; text: Math.round(sel.to.w) + " × " + Math.round(sel.to.h) }
        }
    }

    // Destello al capturar
    Rectangle {
        x: shot.crop.x; y: shot.crop.y; width: shot.crop.width; height: shot.crop.height
        color: "#d9fdff"
        opacity: 0
        visible: opacity > 0
        z: 5
        SequentialAnimation on opacity {
            id: flash
            running: false
            NumberAnimation { from: 0; to: 0.75; duration: 60 }
            NumberAnimation { to: 0; duration: 260; easing.type: Easing.OutCubic }
        }
    }

    // Lupa en forma de gota: píxeles ampliados mientras arrastras
    Item {
        id: lupa
        readonly property int zoom: 6
        width: 112; height: 112
        x: shot.mx + (shot.mx > shot.width - 150 ? -132 : 20)
        y: shot.my + (shot.my > shot.height - 150 ? -132 : 20)
        scale: shot.dragging ? 1 : 0
        visible: scale > 0.01 && shot.selecting
        Behavior on scale { enabled: shot.animate; Gotita { } }
        ClippingRectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#03101c"
            border { width: 2; color: shot.neon }
            Image {
                source: frozen.source
                cache: false
                smooth: false
                width: shot.width * lupa.zoom; height: shot.height * lupa.zoom
                x: lupa.width / 2 - shot.mx * lupa.zoom
                y: lupa.height / 2 - shot.my * lupa.zoom
            }
            Rectangle { anchors.centerIn: parent; width: parent.width; height: 1; color: "#8000f2fe" }
            Rectangle { anchors.centerIn: parent; height: parent.height; width: 1; color: "#8000f2fe" }
            // reflejo de gota
            Rectangle {
                x: 20; y: 12; width: 46; height: 22; radius: 11; rotation: -28
                gradient: Gradient {
                    GradientStop { position: 0; color: "#73ffffff" }
                    GradientStop { position: 1; color: "#00ffffff" }
                }
            }
        }
        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; Halo { spread: 1 } Halo { spread: 3; border.color: "#2600f2fe" } }
    }

    // Ayuda: sube desde abajo
    Rectangle {
        id: help
        readonly property bool up: shot.selecting && !shot.wholeScreen && shot.veil > 0 && !shot.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: up ? 24 : -60
        Behavior on anchors.bottomMargin { enabled: shot.animate; Gota { } }
        width: helpRow.implicitWidth + 40; height: 42; radius: 21
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#e603101c" }
            GradientStop { position: 0.6; color: "#e603101c" }
            GradientStop { position: 1.0; color: "#e6004a66" }
        }
        border { width: 1; color: "#bf00f2fe" }
        Halo { spread: 1 }
        Halo { spread: 3; border.color: "#1a00f2fe" }
        Row {
            id: helpRow
            anchors.centerIn: parent
            spacing: 22
            Repeater {
                model: [["Clic", "ventana"], ["Arrastrar", "zona"], ["Enter", "pantalla"], ["Esc", "salir"]]
                Row {
                    required property var modelData
                    spacing: 7
                    Label { text: parent.modelData[0]; color: shot.neon; font.bold: true }
                    Label { text: parent.modelData[1]; color: "#d9f6ff" }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: shot.selecting && !shot.wholeScreen   // oculto suelta también el cursor en cruz
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.CrossCursor
        function track(m) {
            shot.mx = Math.max(0, Math.min(shot.width, m.x));
            shot.my = Math.max(0, Math.min(shot.height, m.y));
        }
        onPressed: m => {
            if (m.button === Qt.RightButton) { shot.cancel(); return; }
            track(m); shot.x0 = shot.mx; shot.y0 = shot.my;
        }
        onPositionChanged: m => {
            track(m);
            if (!(m.buttons & Qt.LeftButton)) { shot.aim(); return; }
            // Menos de 6 px es un clic con el pulso movido, no una zona
            if (!shot.dragging && Math.abs(shot.mx - shot.x0) < 6 && Math.abs(shot.my - shot.y0) < 6) return;
            shot.dragging = true;
            sel.jump(Math.min(shot.mx, shot.x0), Math.min(shot.my, shot.y0), Math.abs(shot.mx - shot.x0), Math.abs(shot.my - shot.y0));
        }
        onReleased: m => {
            if (m.button !== Qt.LeftButton || !shot.selecting) return;
            if (!shot.dragging) shot.aim();
            shot.take();
        }
    }
    Item {
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) shot.cancel();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                shot.dragging = false;
                sel.jump(0, 0, shot.width, shot.height);
                shot.take();
            } else return;
            e.accepted = true;
        }
    }

    // ========================================================
    // TARJETA
    // ========================================================
    Rectangle {
        id: card
        readonly property int thumbMaxW: 256
        readonly property int thumbMaxH: 160
        readonly property real k: Math.min(thumbMaxW / picture.width, thumbMaxH / picture.height, 1)
        readonly property real thumbW: picture.width * k
        readonly property real thumbH: picture.height * k
        readonly property real restY: shot.height - height - 22
        readonly property bool here: shot.phase === "card" && shot.fly > 0

        width: thumbMaxW + 24
        height: Math.max(thumbH, 40) + 72
        x: shot.width - width - 22
        y: restY + (shot.phase === "out" ? height + 40 : 0)
        Behavior on y { enabled: shot.animate && shot.phase === "out"; NumberAnimation { duration: 220; easing.type: Easing.InOutCubic } }
        opacity: shot.phase === "out" ? 0 : Math.max(0, Math.min(1, shot.fly * 1.4 - 0.4))
        Behavior on opacity { enabled: shot.animate && shot.phase === "out"; NumberAnimation { duration: 220 } }
        visible: shot.crop.width > 1 || shot.fly > 0
        radius: 18
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#8003101c" }
            GradientStop { position: 0.6; color: "#8003101c" }
            GradientStop { position: 1.0; color: "#8c00688a" }
        }
        border { width: 1; color: "#bf00f2fe" }
        Halo { spread: 1 }
        Halo { spread: 3; border.color: "#1a00f2fe" }
        Rectangle {   // reflejo, como en las cápsulas de la barra
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 18; rightMargin: 18; topMargin: 1 }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#00ffffff" }
                GradientStop { position: 0.5; color: "#ccffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }
        HoverHandler { id: cardHover }

        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
            spacing: 8
            CardButton { glyph: shot.saved ? 0xF012C : 0xF0193; label: shot.saved ? "Guardada" : "Guardar"; on: shot.saved; onTapped: shot.save() }
            CardButton { glyph: 0xF0068; label: "Enmarcar"; on: shot.framed; onTapped: shot.toggleFrame() }
            CardButton { glyph: 0xF0156; onTapped: shot.leave() }
        }
        // Tiempo que queda
        Rectangle {
            id: timeLine
            anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter }
            height: 2; radius: 1; color: shot.neon; opacity: 0.8
            width: 0
            NumberAnimation on width {
                id: life
                running: false
                paused: running && cardHover.hovered
                from: 90; to: 0
                duration: shot.cardSeconds * 1000
                onFinished: shot.leave()
            }
        }
    }
    component CardButton: Rectangle {
        id: btn
        property int glyph
        property string label: ""
        property bool on: false
        signal tapped()
        width: btnRow.implicitWidth + 20; height: 30; radius: 15
        color: on ? "#5900f2fe" : (area.containsMouse ? "#4000f2fe" : "#1a00f2fe")
        border { width: 1; color: on || area.containsMouse ? shot.neon : "#5900f2fe" }
        scale: area.pressed ? 0.9 : (area.containsMouse ? 1.06 : 1)
        Behavior on scale { enabled: shot.animate; Gotita { } }
        Behavior on color { ColorAnimation { duration: 120 } }
        Row {
            id: btnRow
            anchors.centerIn: parent
            spacing: 6
            Label { text: shot.icon(btn.glyph); color: shot.neon; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
            Label { text: btn.label; visible: text !== ""; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.tapped() }
    }

    // La imagen: nace donde capturaste y vuela hasta su hueco en la tarjeta
    ClippingRectangle {
        id: flyer
        readonly property real tx: card.x + (card.width - card.thumbW) / 2
        readonly property real ty: card.y + 12 + (Math.max(card.thumbH, 40) - card.thumbH) / 2
        function mix(a, b) { return a + (b - a) * shot.fly; }
        visible: shot.phase === "card" || (shot.phase === "out" && shot.fly > 0)
        opacity: shot.phase === "out" ? card.opacity : 1
        x: mix(shot.crop.x, tx)
        y: mix(shot.crop.y, ty)
        width: Math.max(1, mix(shot.crop.width, card.thumbW))
        height: Math.max(1, mix(shot.crop.height, card.thumbH))
        radius: Math.max(0, 10 * Math.min(1, shot.fly))
        color: "transparent"

        // Lo que se guarda, siempre a tamaño real; aquí solo se ve encogido
        Item {
            id: picture
            property real deco: shot.framed ? 1 : 0   // 0 = tal cual, 1 = enmarcada
            Behavior on deco { enabled: shot.animate; NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
            readonly property real pad: Math.round(shot.framePad * deco)
            width: shot.crop.width + pad * 2
            height: shot.crop.height + pad * 2
            transformOrigin: Item.TopLeft
            scale: flyer.width / width
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true      // encogida sin dientes de sierra

            // Fondo de "Enmarcar": agua oscura, luz desde abajo y burbujas
            Rectangle {
                anchors.fill: parent
                visible: picture.deco > 0
                clip: true
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#041826" }
                    GradientStop { position: 0.55; color: "#04506c" }
                    GradientStop { position: 1.0; color: "#00b4d8" }
                }
                Rectangle {   // onda de luz
                    width: parent.width * 1.6; height: width
                    x: -parent.width * 0.5; y: parent.height * 0.62
                    radius: width / 2
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#5900f2fe" }
                        GradientStop { position: 0.25; color: "#0000f2fe" }
                    }
                }
                Repeater {   // burbujas: x, y (0-1) y diámetro
                    model: [[0.03, 0.10, 30], [0.965, 0.07, 44], [0.985, 0.55, 22], [0.015, 0.80, 46], [0.30, 0.975, 20], [0.72, 0.965, 34], [0.55, 0.03, 16]]
                    Rectangle {
                        required property var modelData
                        width: modelData[2]; height: width; radius: width / 2
                        x: modelData[0] * parent.width - width / 2
                        y: modelData[1] * parent.height - width / 2
                        border { width: 1; color: "#99d9fdff" }
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#80ffffff" }
                            GradientStop { position: 0.5; color: "#1a00f2fe" }
                            GradientStop { position: 1; color: "#5900f2fe" }
                        }
                    }
                }
            }
            Repeater {   // sombra suave bajo la captura
                model: picture.deco > 0 ? 12 : 0
                Rectangle {
                    required property int index
                    x: picture.pad - index * 2; y: picture.pad - index * 2 + 8
                    width: shot.crop.width + index * 4; height: shot.crop.height + index * 4
                    radius: 14 + index * 2
                    color: "#0f000810"
                }
            }
            ClippingRectangle {
                x: picture.pad; y: picture.pad
                width: shot.crop.width; height: shot.crop.height
                radius: 14 * picture.deco
                color: "transparent"
                Image { x: -shot.crop.x; y: -shot.crop.y; width: shot.width; height: shot.height; source: frozen.source; cache: false }
            }
            Rectangle {   // borde neón de la enmarcada
                x: picture.pad; y: picture.pad
                width: shot.crop.width; height: shot.crop.height
                visible: picture.deco > 0
                opacity: picture.deco
                radius: 14
                color: "transparent"
                border { width: 2; color: "#cc9ff8ff" }
                Halo { spread: 1 }
                Halo { spread: 3; border.color: "#3300f2fe" }
            }
        }
    }
    Rectangle {   // borde de la miniatura, por encima
        x: flyer.x; y: flyer.y; width: flyer.width; height: flyer.height
        radius: flyer.radius
        visible: flyer.visible
        opacity: flyer.opacity
        color: "transparent"
        border { width: 1; color: "#bf00f2fe" }
    }
}
