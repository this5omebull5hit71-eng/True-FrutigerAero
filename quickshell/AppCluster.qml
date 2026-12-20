import QtQuick
import Quickshell

// RACIMO DE BURBUJAS del buscador de apps (Super + D; elegido por el usuario entre cuatro).
//   Cada app es una burbuja, más grande cuanto más se usa: la primera, en el centro.
//   Al escribir, las que no coinciden revientan (BubblePop) y las demás se juntan.
//   No caben todas: van en páginas de `perPage` (rueda, Re/Av Pág o pasarse del borde).
// Lo usa BubbleMenu.qml en lugar de su lista: le pide count, move(), next(), turn() y choose().
Item {
    id: view

    required property var menu             // la burbuja grande (BubbleMenu): animate, shown, items...
    readonly property var items: menu.items
    readonly property int count: items.length

    // ============ AJUSTES ============
    readonly property int perPage: 15
    // Radios de la primera página, del más usado al que menos
    readonly property var sizes: [54, 45, 45, 39, 39, 35, 35, 32, 32, 29, 29, 27, 27, 25, 25]
    readonly property real flatSize: 33    // en las demás páginas, todas iguales
    readonly property real gap: 7          // hueco entre burbujas
    readonly property real sway: 2.5       // cuánto flotan (px)
    readonly property real big: 54         // radio con el que se dibujan; luego se escalan

    // ============ PÁGINAS Y ELEGIDA ============
    property int page: 0
    property int current: 0                // puesto dentro de la página
    readonly property int pages: Math.max(1, Math.ceil(count / perPage))
    readonly property var shownItems: items.slice(page * perPage, (page + 1) * perPage)
    readonly property var chosen: shownItems[current] ?? null
    property bool turning: false           // al pasar de página se encogen, no revientan
    onItemsChanged: { turning = false; page = 0; current = 0; }

    function turn(n) {
        const p = Math.max(0, Math.min(pages - 1, page + n));
        if (p === page) return false;
        turning = true; page = p; current = 0; turning = false;
        return true;
    }
    function next(n) {                     // Tab: una a una
        const i = current + n;
        if (i >= shownItems.length) { if (!turn(1)) { turn(-page); current = 0; } }
        else if (i < 0) { if (turn(-1)) current = shownItems.length - 1; }
        else current = i;
    }
    function move(dx, dy) {                // flechas: la más cercana hacia ese lado
        const here = spots[current];
        if (!here) return;
        let best = -1, cost = 1e9;
        for (let i = 0; i < spots.length; i++) {
            const x = spots[i].x - here.x, y = spots[i].y - here.y;
            const along = x * dx + y * dy, side = Math.abs(x * dy) + Math.abs(y * dx);
            if (i === current || along < 8 || side > along * 2.2) continue;
            if (along + side * 1.6 < cost) { cost = along + side * 1.6; best = i; }
        }
        if (best >= 0) current = best; else turn(dx + dy);
    }
    function choose() { if (chosen) menu.accepted(chosen); }

    // ============ DÓNDE VA CADA UNA ============
    readonly property real fieldH: height - 50     // abajo queda el nombre
    // Se colocan de una en una, pegadas a las que ya hay y lo más cerca posible del centro
    function pack(radii, W, H) {
        const out = [], m = 8;
        for (const r of radii) {
            let best = null, cost = 1e9;
            const test = (x, y) => {
                if (Math.abs(x) > W / 2 - r - m || Math.abs(y) > H / 2 - r - m) return;
                const c = Math.hypot(x / 1.45, y) + (x > 0 ? 0.01 : 0);
                if (c >= cost) return;
                for (const o of out) if (Math.hypot(x - o.x, y - o.y) < r + o.r + gap - 0.01) return;
                best = { x: x, y: y, r: r }; cost = c;
            };
            if (out.length === 0) test(0, 0);
            for (const o of out) {
                const d = r + o.r + gap;
                for (let k = 0; k < 72; k++) test(o.x + d * Math.cos(k * Math.PI / 36), o.y + d * Math.sin(k * Math.PI / 36));
            }
            if (!best) break;
            out.push(best);
        }
        return out;
    }
    readonly property var ranked: pack(sizes, width, fieldH)
    readonly property var flat: pack(sizes.map(() => flatSize), width, fieldH)
    // Las de esta página, con el grupo centrado aunque sean pocas
    readonly property var spots: {
        const s = (page === 0 ? ranked : flat).slice(0, shownItems.length);
        if (s.length === 0) return [];
        const mid = (k) => (Math.min(...s.map(o => o[k] - o.r)) + Math.max(...s.map(o => o[k] + o.r))) / 2;
        const cx = width / 2 - mid("x"), cy = fieldH / 2 - mid("y");
        return s.map(o => ({ x: o.x + cx, y: o.y + cy, r: o.r }));
    }
    readonly property var seats: {                 // id de la app -> su puesto
        const o = {};
        shownItems.forEach((it, i) => o[it.entry.id] = i);
        return o;
    }

    // Reloj del flotar: solo corre con el menú abierto, y a medio ritmo (30 por segundo):
    // se mueven tan poco que no se nota y gasta menos. Los muelles sí van a 60.
    property real t: 0
    FrameAnimation {
        property real late: 0
        running: view.menu.animate && view.menu.shown
        onTriggered: { late += frameTime; if (late > 0.03) { view.t += late; late = 0; } }
    }

    // Rueda y touchpad. La pausa evita que un gesto largo pase varias páginas
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real sum: 0
        onWheel: (e) => {
            if (rest.running) return;
            sum += e.angleDelta.y;
            if (Math.abs(sum) >= 120) { view.turn(sum < 0 ? 1 : -1); sum = 0; rest.start(); }
        }
    }
    Timer { id: rest; interval: 260 }

    // ============ LAS BURBUJAS ============
    // Están todas las apps; las que no tienen puesto no se pintan ni cargan su icono.
    Repeater {
        model: DesktopEntries.applications
        Item {
            id: bub
            required property var modelData
            readonly property int seat: view.seats[modelData.id] ?? -1
            readonly property var spot: view.spots[seat] ?? null
            readonly property bool here: spot !== null && view.menu.shown
            readonly property bool picked: here && seat === view.current
            readonly property bool anim: view.menu.animate

            property bool seen: false      // ya salió alguna vez: su icono se queda cargado
            property real px: view.width / 2
            property real py: view.fieldH / 2
            property real r: 30
            property real life: 0          // 0 = no está, 1 = entera

            // Al desaparecer se queda donde estaba; por eso px/py/r no son bindings
            // Si se ve, va resbalando hasta su sitio; si aún no ha salido, se coloca de golpe
            function settle() {
                if (!spot) return;
                slide.enabled = life > 0.01;
                px = spot.x; py = spot.y; r = spot.r;
                slide.enabled = true;
            }
            onSpotChanged: settle()
            onHereChanged: {
                if (here) {
                    seen = true; popper.active = false;
                    if (!anim) { settle(); life = 1; return; }
                    settle();
                    birth.interval = 1 + (view.menu.query === "" ? seat * 24 : 0);
                    birth.restart();
                } else if (view.menu.shown) {
                    birth.stop();
                    if (anim && !view.turning && life > 0.3) { popper.active = true; popper.item.run(); }
                    else life = 0;
                }
            }
            Timer { id: birth; onTriggered: bub.life = 1 }
            QtObject { id: slide; property bool enabled: true }
            Behavior on px { enabled: bub.anim && slide.enabled; Gota { epsilon: 0.1 } }
            Behavior on py { enabled: bub.anim && slide.enabled; Gota { epsilon: 0.1 } }
            Behavior on r { enabled: bub.anim && slide.enabled; Gota { epsilon: 0.05 } }
            Behavior on life { enabled: bub.anim && !bub.snap; Gotita { epsilon: 0.005 } }
            property real lift: picked ? 1.1 : 1
            Behavior on lift { enabled: bub.anim; Gotita { epsilon: 0.002 } }

            readonly property real phase: (modelData.name.length * 1.7 + r) % 6.28
            visible: life > 0.01
            z: picked ? 2 : 1
            width: view.big * 2; height: width
            x: px - width / 2 + (anim ? view.sway * Math.sin(view.t * 0.9 + phase) : 0)
            y: py - height / 2 + (anim ? view.sway * Math.sin(view.t * 1.3 + phase * 2) + (1 - Math.min(1, life)) * 40 : 0)
            scale: r / view.big * Math.max(0, life) * lift

            Item {
                anchors.fill: parent
                scale: popper.item?.coverScale ?? 1
                opacity: popper.item?.coverOpacity ?? 1

                // Elegida: anillo de luz
                Repeater {
                    model: bub.picked ? [["#f2ffffff", 0, 2.5], ["#8000f2fe", 3, 4], ["#3000f2fe", 7, 5]] : []
                    Rectangle {
                        required property var modelData
                        anchors { fill: parent; margins: -modelData[1] }
                        radius: width / 2
                        color: "transparent"
                        border { color: modelData[0]; width: modelData[2] }
                    }
                }
                Rectangle {                        // agua de dentro
                    anchors { fill: parent; margins: 1 }
                    radius: width / 2
                    border { width: 1.5; color: "#8c5fe8f8" }
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: bub.picked ? "#b3075a70" : "#99031c2a" }
                        GradientStop { position: 0.55; color: bub.picked ? "#b3088ba8" : "#99043a4e" }
                        GradientStop { position: 1.0; color: bub.picked ? "#e600c8e8" : "#b30a86a6" }
                    }
                }
                Image {
                    id: pic
                    anchors.centerIn: parent
                    width: parent.width * 0.56; height: width
                    source: bub.seen ? Quickshell.iconPath(bub.modelData.icon, true) : ""
                    sourceSize: Qt.size(128, 128)
                    asynchronous: true; mipmap: true
                    fillMode: Image.PreserveAspectFit
                }
                Text {
                    anchors.centerIn: parent
                    visible: pic.status !== Image.Ready && pic.status !== Image.Loading
                    text: view.menu.icon(0xF003B)
                    color: view.menu.neon
                    font { family: view.menu.fontFam; pixelSize: 46 }
                }
                ShaderEffect {                     // cristal: borde irisado y brillos
                    anchors.fill: parent
                    property real time: view.t
                    property real seed: bub.phase
                    property real wobble: 0
                    property real pop: 0
                    fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
                }
            }
            Loader {
                id: popper
                anchors.fill: parent
                active: false
                sourceComponent: BubblePop {
                    circle: true; drops: 8; duration: 420
                    onDone: bub.vanish()
                }
            }
            // Reventada: fuera de golpe (sin el muelle, que la enseñaría encogiéndose)
            property bool snap: false
            function vanish() { snap = true; life = 0; snap = false; Qt.callLater(() => { if (!here) popper.active = false; }); }

            MouseArea {
                anchors.fill: parent
                enabled: bub.here
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // Solo si el ratón se mueve: si no, la que cae bajo él robaría la marca al abrir
                property point last: Qt.point(-1, -1)
                onExited: last = Qt.point(-1, -1)
                onPositionChanged: (m) => {
                    const g = mapToItem(null, m.x, m.y);
                    if (last.x >= 0 && Math.hypot(g.x - last.x, g.y - last.y) > 1) view.current = bub.seat;
                    if (last.x < 0 || Math.hypot(g.x - last.x, g.y - last.y) > 1) last = g;
                }
                onClicked: { view.current = bub.seat; view.choose(); }
            }
        }
    }

    // ============ NOMBRE DE LA ELEGIDA Y PÁGINAS ============
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: view.fieldH + 2 }
        spacing: 2
        visible: view.chosen !== null
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, view.width - 60)
            text: view.chosen?.text ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: "#ffffff"
            font { family: "Cantarell"; pixelSize: 17; weight: Font.ExtraBold }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, view.width - 110)
            readonly property var e: view.chosen?.entry ?? null
            text: e ? (e.genericName || e.comment || "Aplicación") : ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: "#b8e6f2"
            font { family: "Cantarell"; pixelSize: 12 }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            topPadding: 3
            visible: view.pages > 1
            Repeater {
                model: view.pages
                Rectangle {
                    required property int index
                    width: index === view.page ? 16 : 6; height: 6; radius: 3
                    color: index === view.page ? "#00f2fe" : "#665fe8f8"
                    Behavior on width { enabled: view.menu.animate; Gotita { epsilon: 0.1 } }
                    MouseArea { anchors { fill: parent; margins: -4 }
                        onClicked: view.turn(parent.index - view.page)
                    }
                }
            }
        }
    }
}
