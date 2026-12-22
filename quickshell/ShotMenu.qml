import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets

// CAPTURAS DE PANTALLA (Super + Shift + S, o Impr Pant para la pantalla entera)
//   1. grim hace una foto de la pantalla y se enseña congelada: lo que se mueve no estorba.
//   2. Eliges: clic = esa ventana, arrastrar = una zona, Enter = todo, Esc o clic der. = salir.
//      El puntero es un lente de cámara (shaders/lens.frag).
//   3. Se cierra el obturador, salta el flash y sale una foto que se revela. Dos palomas se la
//      llevan a una lomita, abajo a la derecha: guardar (nace una flor), enmarcar o cerrar.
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
    // Eligiendo, toda la pantalla recibe clics; después, solo la foto y sus botones
    mask: Region {
        x: shot.selecting ? 0 : card.x
        y: shot.selecting ? 0 : card.y
        width: shot.selecting ? shot.width : (card.here ? card.width : 0)
        height: shot.selecting ? shot.height : (card.here ? card.height : 0)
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
    property bool framed: false
    property bool saved: false
    property bool wantSave: false
    property string file: ""      // último PNG escrito
    property int shots: 0

    function take() {
        if (!selecting) return;
        const r = sel.to;
        crop = Qt.rect(Math.round(r.x), Math.round(r.y), Math.max(1, Math.round(r.w)), Math.max(1, Math.round(r.h)));
        phase = "card";
        dragging = false;
        veil = 0;
        // Con animación, lo demás lo lleva el reloj (tt); sin ella, todo aparece ya puesto
        if (!animate) { frozen.opacity = 0; tt = 9; exportTimer.start(); }
        life.start();
    }
    Timer { id: exportTimer; interval: 1; onTriggered: shot.export_() }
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
        life.restart(); frameTimer.restart();
    }
    Timer { id: frameTimer; interval: shot.animate ? 480 : 30
        onTriggered: {
            if (shot.framed && meadow.status === Image.Loading) { restart(); return; }   // aún se abre la pradera
            shot.export_();
        }
    }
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
    Timer { id: savedTimer; interval: shot.animate ? 2450 : 1300; onTriggered: if (shot.saved) shot.leave() }
    function leave() {
        if (phase !== "card") return;
        if (exportTimer.running) { exportTimer.stop(); export_(); }   // cerrar rápido no pierde la copia
        phase = "out";
        if (animate) outAnim.start(); else outK = 1;
        endTimer.interval = shot.animate ? 280 : 1; endTimer.start();
    }
    NumberAnimation { id: outAnim; target: shot; property: "outK"; to: 1; duration: 260; easing.type: Easing.InCubic }
    Timer { id: endTimer; onTriggered: shot.finished() }
    // Borra las temporales. El retraso deja terminar a wl-copy y a cp.
    Component.onDestruction: Quickshell.execDetached(["sh", "-c", 'sleep 2; rm -f -- "$1".ppm "$1"-*.png', "sh", tmp])

    // ========================================================
    // EL RELOJ: todo lo que pasa tras disparar sale de "tt" (segundos desde el disparo) y todo lo
    // de guardar, de "ts". Fases de tt:
    //   0 ... tShut   se cierran las láminas       tShut  cerrado: se escribe el PNG (atasca unas
    //   tShut ... tLift  se abren, con el flash            décimas y aquí no se nota)
    //   tLift ... tFly   la foto se revela y se despega; bajan las palomas
    //   tFly ... tLand   se la llevan a la lomita
    // ========================================================
    readonly property real tShut: 0.20
    readonly property real tLift: 0.46
    readonly property real tFly: 0.80
    readonly property real tLand: 1.95
    property real clock: 0
    property real tt: 0
    property real ts: 0
    property real held: 0
    property real rest: 0
    property real outK: 0
    function smooth(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
    function ease(x) { x = Math.max(0, Math.min(1, x)); return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; }
    function mix(a, b, k) { return a + (b - a) * k; }
    function spring(t) { return t <= 0 ? 0 : 1 - Math.exp(-10.5 * t) * (Math.cos(10.48 * t) + Math.sin(10.48 * t)); }   // el muelle "gota"
    FrameAnimation {
        running: shot.animate && (shot.selecting || shot.phase === "card")
        onTriggered: {
            shot.rest += Math.min(frameTime, 0.05);
            // Ya posada solo aletean las mariposas: con 30 pasos por segundo basta
            if (shot.phase === "card" && shot.tt > shot.tLand + 1.1 && !shot.saved && shot.rest < 0.031) return;
            const dt = shot.rest; shot.rest = 0;
            shot.clock += dt;
            if (shot.phase !== "card") return;
            if (shot.saved) shot.ts += dt;
            if (shot.tt < shot.tShut && shot.tt + dt >= shot.tShut) { shot.tt = shot.tShut; shot.export_(); return; }
            // Cerrado hasta que la foto esté escrita (o medio segundo, por si falla)
            if (shot.tt === shot.tShut && shot.file === "" && shot.held < 0.5) { shot.held += dt; return; }
            shot.tt += dt;
            if (shot.tt >= shot.tLift) frozen.opacity = 0;
        }
    }

    // ========================================================
    // DIBUJO: pantalla congelada y marco de cámara
    // ========================================================
    component Label: Text {
        color: "#ffffff"
        font.family: "Cantarell"
        font.pixelSize: 13
        font.weight: Font.Bold
        textFormat: Text.PlainText
        style: Text.Outline; styleColor: "#9902222f"
    }
    // Gel Aero: el cristal azul de los botones de los 2000
    component Gel: Rectangle {
        radius: height / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#f2e6ffff" }
            GradientStop { position: 0.47; color: "#f238c8e8" }
            GradientStop { position: 0.53; color: "#f20098c6" }
            GradientStop { position: 1.0; color: "#f26ff2ff" }
        }
        border { width: 1; color: "#e6ffffff" }
    }
    component Flor: Image {
        property int tone: 0
        source: "assets/osd/flor-" + (tone % 4 * 2 + 1) + ".png"
        height: width; mipmap: true
        visible: width > 1 && opacity > 0.01
    }

    Image {
        id: frozen
        anchors.fill: parent
        asynchronous: false
        cache: false
        Behavior on opacity { enabled: shot.animate; NumberAnimation { duration: 260 } }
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

        // Marco: una línea fina y cuatro esquinas gruesas de cristal, como el visor de una cámara
        Item {
            id: marco
            x: sel.x; y: sel.y; width: Math.max(0, sel.w); height: Math.max(0, sel.h)
            Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: "#cc8ff6ff" } }
            Rectangle { anchors { fill: parent; margins: -2 } color: "transparent"; border { width: 2; color: "#4000f2fe" } }
            // La luz del enfoque, que recorre el borde
            Image {
                readonly property real around: 2 * (marco.width + marco.height)
                readonly property real d: (shot.clock * 520) % Math.max(1, around)
                readonly property real w: marco.width
                readonly property real h: marco.height
                visible: shot.animate && w > 40 && h > 40
                source: "assets/pradera/glow.svg"
                sourceSize: Qt.size(128, 128)
                width: 90; height: 90
                x: (d < w ? d : d < w + h ? w : d < 2 * w + h ? 2 * w + h - d : 0) - 45
                y: (d < w ? 0 : d < w + h ? d - w : d < 2 * w + h ? h : around - d) - 45
                Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: "#f2ffffff" }
                Rectangle { anchors.centerIn: parent; width: 20; height: 20; radius: 10; color: "#4dc8fbff" }
            }
            Repeater {
                model: 4
                Item {
                    id: corner
                    required property int index
                    readonly property real len: Math.min(34, marco.width / 3, marco.height / 3) * (shot.dragging ? 0.8 : 1)
                    width: len; height: len
                    x: index % 2 ? marco.width - width + 4 : -4
                    y: index > 1 ? marco.height - height + 4 : -4
                    rotation: [0, 90, 270, 180][index]
                    Repeater {   // de fuera a dentro: halo, borde oscuro, cristal y brillo
                        model: [ [3, "#3300f2fe"], [0, "#e6006f9c"], [-1.2, "#ff62e6fb"], [-2.8, "#f2f4ffff"] ]
                        Item {
                            required property var modelData
                            readonly property real o: modelData[0]
                            anchors.fill: parent
                            Rectangle { x: -parent.o; y: -parent.o; width: corner.len + 2 * parent.o; height: 8 + 2 * parent.o; radius: height / 2; color: modelData[1] }
                            Rectangle { x: -parent.o; y: -parent.o; height: corner.len + 2 * parent.o; width: 8 + 2 * parent.o; radius: width / 2; color: modelData[1] }
                        }
                    }
                }
            }
        }

        // Medidas: encima del marco, o dentro si no cabe
        Gel {
            x: Math.max(8, Math.min(parent.width - width - 8, sel.x + sel.w / 2 - width / 2))
            y: sel.y > 48 ? sel.y - 42 : sel.y + 14
            width: sizeText.implicitWidth + 28; height: 28
            Label { id: sizeText; anchors.centerIn: parent; font.pixelSize: 14; text: Math.round(sel.to.w) + " × " + Math.round(sel.to.h) }
        }
    }

    // EL LENTE: el puntero, y la lupa que sale al arrastrar. El mismo dibujo con otro aumento.
    component Lens: ShaderEffect {
        property real rad: 34
        property real zoom: 1
        property real ab: 0.72
        property real turn: 0
        property vector2d at: Qt.vector2d(shot.mx, shot.my)
        property vector2d screen: Qt.vector2d(shot.width, shot.height)
        property size size: Qt.size(width, height)
        property var src: frozen
        width: 2 * rad + 14; height: width
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lens.frag.qsb")
        // Cruz: marca el punto exacto; con borde oscuro para verse sobre cualquier fondo
        Repeater {
            model: 8
            Rectangle {
                required property int index
                readonly property bool dark: index < 4
                readonly property int side: index % 4
                readonly property real thick: dark ? 3 : 1
                readonly property real len: dark ? 11 : 9
                readonly property real off: dark ? 3 : 4
                width: side < 2 ? len : thick; height: side < 2 ? thick : len
                x: parent.width / 2 + (side === 0 ? off : side === 1 ? -off - len : -thick / 2)
                y: parent.height / 2 + (side === 2 ? off : side === 3 ? -off - len : -thick / 2)
                color: dark ? "#a602222f" : "#ffffff"
            }
        }
    }
    Lens {
        id: lente
        x: shot.mx - width / 2; y: shot.my - height / 2
        // Al pulsar se cierra un poco; el aro gira con lo que mide la selección, como al enfocar
        ab: shot.dragging ? 0.52 : 0.72
        Behavior on ab { enabled: shot.animate; Gotita { } }
        turn: (sel.w + sel.h) / 260
        rad: shot.dragging ? 26 : 34
        Behavior on rad { enabled: shot.animate; Gotita { } }
        scale: shot.selecting && !shot.wholeScreen && shot.veil > 0 ? 1 : 0
        Behavior on scale { enabled: shot.animate; Gotita { } }
        visible: scale > 0.01
        z: 6
    }
    Lens {
        rad: 60; zoom: 6; ab: 0.96
        turn: lente.turn
        x: shot.mx + (shot.mx > shot.width - 190 ? -width - 34 : 34)
        y: shot.my + (shot.my > shot.height - 190 ? -height - 34 : 34)
        scale: shot.dragging ? 1 : 0
        visible: scale > 0.01 && shot.selecting
        Behavior on scale { enabled: shot.animate; Gotita { } }
        z: 6
    }

    // Ayuda: sube desde abajo
    Rectangle {
        id: help
        readonly property bool up: shot.selecting && !shot.wholeScreen && shot.veil > 0 && !shot.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: up ? 24 : -70
        Behavior on anchors.bottomMargin { enabled: shot.animate; Gota { } }
        width: helpRow.implicitWidth + 24; height: 46; radius: 23
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#e6184a60" }
            GradientStop { position: 0.48; color: "#e6082838" }
            GradientStop { position: 0.52; color: "#e603161f" }
            GradientStop { position: 1.0; color: "#e600688a" }
        }
        border { width: 1; color: "#d99ff8ff" }
        Row {
            id: helpRow
            anchors.centerIn: parent
            spacing: 16
            Repeater {
                model: [["Clic", "ventana"], ["Arrastrar", "zona"], ["Enter", "pantalla"], ["Esc", "salir"]]
                Row {
                    required property var modelData
                    spacing: 8
                    Gel {
                        width: key.implicitWidth + 22; height: 28
                        Label { id: key; anchors.centerIn: parent; text: parent.parent.modelData[0] }
                    }
                    Label { text: parent.modelData[1]; color: "#e6fbff"; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: shot.selecting && !shot.wholeScreen   // oculto suelta también el puntero
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.BlankCursor                    // el puntero es el lente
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
    // LA LOMITA (abajo a la derecha)
    // ========================================================
    readonly property real hillX: width - 176
    readonly property real hillTop: height - 104
    readonly property real grown: animate ? spring(tt - tFly - 0.1) : 1        // la loma sube
    readonly property real gone: animate ? smooth((ts - 2.0) / 0.35) : 0      // tras guardar, se esconde
    readonly property real sunk: outK * 200 + gone * 160
    Item {
        id: hill
        visible: shot.phase !== "wait" && !shot.selecting && shot.tt > shot.tFly && shot.outK < 1
        x: shot.hillX - 190; y: shot.hillTop - 10 + 130 * (1 - shot.grown) + shot.sunk
        width: 380; height: 122
        z: 2
        // la estaca que sujeta la foto, clavada detrás del borde de hierba
        Rectangle {
            readonly property real up: shot.smooth((shot.tt - shot.tLand + 0.15) / 0.2) * (1 - shot.plant)
            x: 186; width: 8; y: 24 - 34 * up; height: 34 * up; radius: 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#b98a56" }
                GradientStop { position: 1; color: "#5c3a1c" }
            }
        }
        Image { anchors.fill: parent; source: "assets/captura/lomita.png"; mipmap: true }
        Repeater {   // florecitas de la loma: brotan al posarse la foto
            model: 11
            Flor {
                required property int index
                readonly property real u: index / 10 * 2 - 1
                tone: index + (index >> 2)
                width: (17 + (index * 5 % 7) * 1.7) * (shot.animate ? shot.spring(shot.tt - shot.tFly - 0.45 - 0.05 * index) : 1)
                x: 190 + u * 158 - width / 2
                y: 26 + 74 * Math.pow(Math.abs(u), 2.2) + (index % 3) * 9 - height / 2
                rotation: index * 40 + 7 * Math.sin(shot.clock * 1.6 + index)
            }
        }
    }

    // ========================================================
    // LA FOTO
    // ========================================================
    readonly property real flown: animate ? ease((tt - tFly) / (tLand - tFly)) : 1
    readonly property real lifted: animate ? smooth((tt - tLift) / 0.26) : 1
    readonly property real plant: animate ? ease(ts / 0.5) : (saved ? 1 : 0)   // guardar: se hunde en la loma
    readonly property real lip: 9                                              // borde blanco
    // Tamaño: suelta se encoge lo justo para que quepan las palomas; en la loma, 250 x 150
    readonly property real k0: Math.min(0.94, (width - 330) / picture.width, (height - 250) / picture.height)
    readonly property real k1: Math.min(250 / picture.width, 150 / picture.height, Math.max(1, 90 / picture.width))
    readonly property real photoK: mix(mix(1, k0, lifted), k1, flown)
    Item {
        id: photo
        visible: shot.phase === "card" || (shot.phase === "out" && shot.crop.width > 1)
        z: shot.plant > 0 ? 1 : 3   // al guardar pasa detrás de la hierba
        readonly property real w: picture.width * shot.photoK
        readonly property real h: picture.height * shot.photoK
        readonly property real ax: shot.crop.x + shot.crop.width / 2
        readonly property real ay: shot.crop.y + shot.crop.height / 2
        readonly property real sx: Math.max(picture.width * shot.k0 / 2 + 90, Math.min(shot.width - picture.width * shot.k0 / 2 - 90, ax))
        readonly property real sy: Math.max(picture.height * shot.k0 / 2 + 130, Math.min(shot.height - picture.height * shot.k0 / 2 - 40, ay))
        readonly property real ex: shot.hillX
        readonly property real ey: shot.hillTop - 14 - 2 * shot.lip - picture.height * shot.k1 / 2
        // Vuelo en arco: sube un poco y baja a la loma
        readonly property real k: shot.flown
        readonly property real topY: Math.max(picture.height * shot.photoK / 2 + 90, Math.min(sy, ey) - 90)
        x: k > 0 ? (1 - k) * (1 - k) * sx + 2 * k * (1 - k) * (sx + ex) / 2 + k * k * ex : shot.mix(ax, sx, shot.lifted)
        y: (k > 0 ? (1 - k) * (1 - k) * sy + 2 * k * (1 - k) * topY + k * k * ey : shot.mix(ay, sy, shot.lifted))
           + (picture.height * shot.k1 / 2 + 60) * shot.plant + shot.sunk
        rotation: shot.animate && k < 1 ? 6.5 * Math.sin((shot.tt - shot.tFly) * 6.5) * Math.sin(Math.PI * k) : 0
        scale: 1 - 0.75 * shot.plant
        opacity: (1 - shot.outK) * (shot.plant > 0.98 ? 0 : 1)

        // Papel blanco con sombra
        Repeater {
            model: 5
            Rectangle {
                required property int index
                x: papel.x - index * 2; y: papel.y - index * 2 + 5
                width: papel.width + index * 4; height: papel.height + index * 4; radius: 5 + index * 2
                color: "#14000a14"; visible: shot.lifted > 0
            }
        }
        Rectangle {
            id: papel
            readonly property real b: shot.lip * shot.lifted
            x: -photo.w / 2 - b; y: -photo.h / 2 - b
            width: photo.w + 2 * b; height: photo.h + 3 * b
            radius: 5
            visible: shot.lifted > 0
            gradient: Gradient {
                GradientStop { position: 0; color: "#ffffff" }
                GradientStop { position: 1; color: "#d6f2f8" }
            }
            // Tiempo que queda, en el borde de abajo
            Rectangle {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 }
                width: Math.min(110, papel.width - 24) * life.left; height: 4; radius: 2
                visible: life.running && !shot.saved
                color: "#00a8d8"
            }
        }
        ClippingRectangle {
            id: flyer
            x: -photo.w / 2; y: -photo.h / 2
            width: Math.max(1, photo.w); height: Math.max(1, photo.h)
            radius: 3 * shot.lifted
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

                // Fondo de "Enmarcar": la pradera, con luz y flores en dos esquinas
                Image {
                    id: meadow
                    anchors.fill: parent
                    visible: picture.deco > 0
                    source: shot.tt > shot.tLand || shot.framed ? "assets/pradera/pradera.jpg" : ""
                    sourceSize.width: 1700
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#59ffffff" }
                            GradientStop { position: 0.35; color: "#00ffffff" }
                            GradientStop { position: 1; color: "#33003a50" }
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
                Rectangle {   // canto de cristal de la enmarcada
                    x: picture.pad - 3; y: picture.pad - 3
                    width: shot.crop.width + 6; height: shot.crop.height + 6
                    visible: picture.deco > 0
                    opacity: picture.deco
                    radius: 17
                    color: "transparent"
                    border { width: 4; color: "#d9f2ffff" }
                }
                Repeater {   // flores: esquina de abajo a la izquierda y de arriba a la derecha
                    model: [ [0, 8, -6, 62], [0, 52, 8, 40], [0, 2, -50, 38], [0, 88, 14, 26], [1, -8, 4, 54], [1, -50, -8, 34], [1, 2, 46, 32] ]
                    Flor {
                        required property var modelData
                        required property int index
                        tone: index + 1
                        width: modelData[3] * picture.deco
                        x: (modelData[0] ? picture.width - picture.pad : picture.pad) + modelData[1] - width / 2
                        y: (modelData[0] ? picture.pad : picture.height - picture.pad) + modelData[2] - height / 2
                        rotation: index * 53
                    }
                }
            }
            // Se revela: sale blanca y aparece la imagen
            Rectangle { anchors.fill: parent; color: "#eefdff"; opacity: shot.animate && shot.tt >= shot.tLift ? 0.92 * (1 - shot.smooth((shot.tt - shot.tLift) / 0.85)) : 0; visible: opacity > 0 }
            Rectangle {   // brillo de papel fotográfico
                visible: shot.lifted > 0
                opacity: shot.lifted
                width: parent.width * 1.2; height: parent.height * 1.6
                x: -width * 0.62; y: -height * 0.3
                rotation: 24
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#00ffffff" }
                    GradientStop { position: 0.8; color: "#26ffffff" }
                    GradientStop { position: 1; color: "#00ffffff" }
                }
            }
        }
        Repeater {   // dos flores que la sujetan al posarse
            model: [ [-1, -1, 2, 34], [1, 1, 1, 28] ]
            Flor {
                required property var modelData
                required property int index
                tone: modelData[2]
                width: modelData[3] * (shot.animate ? shot.spring(shot.tt - shot.tLand - 0.05 - 0.12 * index) : 1)
                x: modelData[0] * (photo.w / 2 + 4) - width / 2; y: modelData[1] * (photo.h / 2 + 4) - height / 2
                rotation: 30 * index + 6 * Math.sin(shot.clock * 1.4 + index)
            }
        }
    }

    // Láminas y flash. Tapan la foto mientras se escribe.
    ShaderEffect {
        x: shot.crop.x; y: shot.crop.y; width: shot.crop.width; height: shot.crop.height
        visible: shot.animate && shot.phase === "card" && shot.tt < shot.tLift
        z: 5
        property real ab: shot.tt < shot.tShut ? 1 - shot.smooth(shot.tt / (shot.tShut - 0.02)) : Math.pow(shot.smooth((shot.tt - shot.tShut) / (shot.tLift - shot.tShut)), 1.3)
        property real glow: shot.tt < shot.tShut ? 0 : 1
        property size size: Qt.size(width, height)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/shutter.frag.qsb")
    }
    ShaderEffect {
        anchors.fill: parent
        readonly property real u: (shot.tt - shot.tShut) / 0.5
        visible: shot.animate && shot.phase === "card" && u > 0 && u < 1
        z: 6
        property real k: Math.pow(Math.sin(Math.PI * Math.pow(Math.max(0, Math.min(1, u)), 0.6)), 1.2)
        property vector2d at: Qt.vector2d(shot.crop.x + shot.crop.width / 2, shot.crop.y + shot.crop.height / 2)
        property size size: Qt.size(width, height)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/flare.frag.qsb")
    }

    // Dos palomas: bajan, cogen la foto por las esquinas de arriba, la dejan y se van
    Repeater {
        model: shot.animate ? 2 : 0
        Item {
            id: dove
            required property int index
            readonly property int side: index ? 1 : -1
            readonly property real come: shot.smooth((shot.tt - shot.tLift + 0.06) / (shot.tFly - shot.tLift))
            readonly property real leave: Math.max(0, shot.tt - shot.tLand - 0.02 - 0.12 * index)
            readonly property real big: shot.mix(138, 96, shot.flown)
            readonly property real a: photo.rotation / 57.3
            readonly property real px: side * photo.w * 0.44
            readonly property real py: -photo.h / 2 - big * 0.30
            visible: shot.tt > shot.tLift - 0.06 && leave < 1.3 && shot.phase === "card"
            z: 4
            // agarradas a la foto (siguen su vaivén); al llegar y al irse, un arco
            x: photo.x + px * Math.cos(a) - py * Math.sin(a) + side * (1 - come) * 260 + (index ? 170 : -430) * leave * (0.4 + leave)
            y: photo.y - shot.sunk + px * Math.sin(a) + py * Math.cos(a) - (1 - come) * 320 - 330 * leave * (0.35 + leave)
            opacity: Math.min(1, come * 3) * (1 - shot.smooth((leave - 0.8) / 0.4))
            Image {
                width: dove.big; height: width; x: -width / 2; y: -height / 2
                source: "assets/osd/paloma.png"; mipmap: true
                mirror: dove.index === 1
                transform: Scale { origin.y: dove.big * 0.55; yScale: 0.80 + 0.22 * Math.sin(shot.tt * 17 + dove.index * 2.2) }
            }
        }
    }
    // Pétalos que se sueltan por el camino
    Repeater {
        model: shot.animate ? 14 : 0
        Flor {
            required property int index
            readonly property real h1: (index * 0.6180339 + 0.2) % 1
            readonly property real h2: (index * 0.7548776 + 0.6) % 1
            readonly property real born: shot.tFly + 0.95 * index / 14
            readonly property real u: shot.tt - born
            property real bx: 0
            property real by: 0
            onUChanged: if (u >= 0 && bx === 0) { bx = photo.x + (h1 - 0.5) * photo.w; by = photo.y + photo.h * 0.4; }
            z: 1
            tone: index * 3 + (index >> 2)
            width: u > 0 && u < 1.5 ? 15 + 14 * h2 : 0
            x: bx + 26 * Math.sin(u * 3 + index) - 30 * u - width / 2
            y: by + 60 * u + 120 * u * u - height / 2
            rotation: index * 50 + 200 * u * (h1 > 0.5 ? 1 : -1)
            opacity: shot.smooth(u / 0.15) * (1 - shot.smooth((u - 0.9) / 0.5))
        }
    }
    // Dos mariposas por la loma
    Repeater {
        model: shot.animate ? 2 : 0
        Item {
            id: fly
            required property int index
            readonly property real a: shot.clock * 0.9 + index * 3.1
            visible: shot.tt > shot.tLand
            z: 4
            x: shot.hillX + 158 * Math.cos(a); y: shot.hillTop - 96 + 44 * Math.sin(a * 1.7) + shot.sunk
            rotation: 16 * Math.cos(a * 2)
            opacity: shot.smooth((shot.tt - shot.tLand) / 0.5) * (1 - shot.outK) * (1 - shot.gone)
            Repeater {
                model: 2
                Image {
                    required property int index
                    width: 15; height: 27; x: index === 0 ? 0 : -width; y: -height / 2
                    source: "assets/osd/mariposa.png"
                    sourceClipRect: Qt.rect(index === 0 ? 45 : 0, 0, 45, 82)
                    transform: Scale { origin.x: index === 0 ? 0 : 15; xScale: 0.25 + 0.75 * Math.abs(Math.sin(shot.clock * 9 + fly.index * 1.9)) }
                }
            }
        }
    }

    // ========================================================
    // GUARDAR: donde se plantó la foto nace una margarita con ella dentro
    // ========================================================
    Item {
        id: sprout
        readonly property real g: shot.saved ? (shot.animate ? shot.spring(shot.ts - 0.42) : 1) : 0
        visible: g > 0.01
        x: shot.hillX; y: shot.hillTop + 8 + shot.sunk
        opacity: 1 - shot.outK
        z: 1   // el tallo sale de detrás de la hierba
        Rectangle {
            width: 7; radius: 3; x: -3.5
            height: 92 * Math.max(0, sprout.g); y: -height + 10
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#8fdc4a" }
                GradientStop { position: 1; color: "#2a7d1c" }
            }
        }
        Repeater {   // dos hojas
            model: 2
            Image {
                required property int index
                source: "assets/captura/hoja.svg"
                sourceSize: Qt.size(96, 48)
                mipmap: true
                width: 46 * Math.max(0, sprout.g); height: width / 2
                x: index ? 0 : -width; y: -24 - 12 * index - height * 0.7
                mirror: index === 0
                transformOrigin: index ? Item.BottomLeft : Item.BottomRight
                rotation: (index ? -10 : 10) + 2 * Math.sin(shot.clock * 1.5 + index)
            }
        }
        Item {   // la margarita
            y: -92 * sprout.g - 24
            scale: Math.max(0, sprout.g)
            Flor { tone: 0; width: 150; x: -75; y: -77; rotation: -20 + (shot.animate ? 60 * Math.max(0, 1 - shot.ts) : 0); source: "assets/bloqueo/margarita.png"; sourceSize: Qt.size(300, 300) }
            ClippingRectangle {
                width: 66; height: 66; x: -33; y: -33; radius: 33
                color: "#ffd84a"
                border { width: 3; color: "#ffffff" }
                Image {
                    readonly property real z1: 66 / Math.min(shot.crop.width, shot.crop.height)
                    source: sprout.visible ? frozen.source : ""
                    cache: false; mipmap: true
                    width: shot.width * z1; height: shot.height * z1
                    x: 33 - (shot.crop.x + shot.crop.width / 2) * z1; y: 33 - (shot.crop.y + shot.crop.height / 2) * z1
                }
            }
        }
    }
    Gel {
        readonly property real g: shot.saved ? (shot.animate ? shot.spring(shot.ts - 0.75) : 1) : 0
        visible: g > 0.01
        z: 5
        width: doneText.implicitWidth + 32; height: 30
        x: shot.hillX - width / 2; y: shot.hillTop + 44 + shot.sunk
        scale: g
        opacity: 1 - shot.outK
        Label { id: doneText; anchors.centerIn: parent; text: "✓  Guardada en Capturas" }
    }

    // ========================================================
    // BOTONES: burbujas a la izquierda de la foto
    // ========================================================
    Item {
        id: card   // zona que recibe el ratón: la foto y los botones
        readonly property bool here: shot.phase === "card" && !shot.saved && shot.tt > shot.tLand - 0.35
        x: shot.hillX - 210; width: shot.width - x
        y: shot.hillTop - 200; height: shot.height - y
        z: 5
        HoverHandler { id: cardHover }
        BubbleButton { order: 0; glyph: 0xF0193; label: "Guardar"; y: 28; onTapped: shot.save() }
        BubbleButton { order: 1; glyph: 0xF024F; label: shot.framed ? "Quitar marco" : "Enmarcar"; on: shot.framed; y: 88; onTapped: shot.toggleFrame() }
        BubbleButton { order: 2; glyph: 0xF0156; label: "Cerrar"; y: 148; onTapped: shot.leave() }
    }
    component BubbleButton: Item {
        id: btn
        property int order: 0
        property int glyph
        property string label: ""
        property bool on: false
        signal tapped()
        width: 50; height: 50
        x: 2 * Math.sin(shot.clock * 1.6 + order * 2)
        readonly property real grown: card.here ? (shot.animate ? shot.spring(shot.tt - shot.tLand + 0.2 - 0.09 * order) : 1) : 0
        visible: grown > 0.01
        opacity: 1 - shot.outK
        scale: grown * (area.pressed ? 0.88 : area.containsMouse ? 1.14 : hoverless)
        readonly property real hoverless: 1
        Behavior on scale { enabled: shot.animate && shot.tt > shot.tLand + 1; Gotita { } }
        Rectangle { anchors { fill: parent; margins: 2 } radius: width / 2; color: btn.on ? "#d95fbe2a" : area.containsMouse ? "#cc12a4cc" : "#a6085a78" }
        ShaderEffect {
            anchors.fill: parent
            property real time: shot.clock
            property real seed: btn.order * 0.3
            property real wobble: 0.02
            property real pop: 0
            fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
        }
        Label { anchors.centerIn: parent; text: shot.icon(btn.glyph); font.family: shot.fontFam; font.pixelSize: 22 }
        Gel {
            visible: area.containsMouse
            anchors { right: parent.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            width: tip.implicitWidth + 24; height: 28
            Label { id: tip; anchors.centerIn: parent; text: btn.label }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.tapped() }
    }
    // Lo que se queda en pantalla; con el ratón encima, se para
    NumberAnimation {
        id: life
        property real left: 1
        target: life; property: "left"
        from: 1; to: 0
        duration: shot.cardSeconds * 1000
        paused: running && cardHover.hovered
        onFinished: if (!shot.saved) shot.leave()
    }
}
