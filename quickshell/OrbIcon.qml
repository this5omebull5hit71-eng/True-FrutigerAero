import QtQuick
import QtQuick.Shapes
import Quickshell

// ICONO EN BURBUJA (estilo A, elegido por el usuario): una burbujita de cristal con un
// dibujo propio dentro. Con el ratón encima, la burbuja tiembla como gelatina y el dibujo
// hace su gesto: el volumen suelta ondas, el sol gira, el WiFi se enciende por rayas, la
// campana suena y el círculo de apagado se dibuja. En reposo está quieto y no gasta.
// Alrededor, un aro que se llena con el nivel (volumen, brillo, señal) y, al pasar el
// ratón, el dato exacto en una pastillita debajo de la barra (opción 3 del usuario).
Item {
    id: orb

    property string kind: "vol"  // vol, bri, read, net, wired, bt, tray, bell, power
    property bool hover: false
    property bool animate: true  // false en modo gaming
    property real level: 1       // volumen o señal, de 0 a 1
    property bool off: false     // silencio, WiFi apagado, no molestar
    property real size: 30       // la burbuja; con aro, la pieza mide size + 8
    property bool ring: false    // aro de nivel alrededor
    property bool linked: false  // Bluetooth: hay un aparato conectado; bandeja: está abierta
    property string tip: ""      // texto que sale debajo al pasar el ratón

    implicitWidth: size + 8; implicitHeight: size + 8
    readonly property color ink: hover ? Paleta.c("#ffffff") : (off ? Paleta.c("#806fb4c8") : Paleta.c("#00f2fe"))

    // ---- Relojes: solo corren con el ratón encima ----
    property real p: 0           // gesto del dibujo, de 0 a 1, en bucle
    NumberAnimation on p {
        running: orb.hover && orb.animate
        from: 0; to: 1; duration: orb.kind === "bri" ? 2400 : 1000; loops: Animation.Infinite
        onRunningChanged: if (!running) orb.p = 0
    }
    property real j: 1           // temblor de la burbuja: 0 = empieza, 1 = quieta
    onHoverChanged: if (hover && animate) jelly.restart()
    NumberAnimation { id: jelly; target: orb; property: "j"; from: 0; to: 1; duration: 650 }
    readonly property real wob: 0.2 * Math.exp(-5 * j) * Math.sin(j * 19)

    // ---- El aro: se llena con el nivel y, cuando cambia, va hasta él con un muelle ----
    property real shown: level
    Behavior on shown { enabled: orb.animate; SpringAnimation { spring: 3; damping: 0.28; epsilon: 0.002 } }
    Shape {
        anchors.fill: parent
        visible: orb.ring
        preferredRendererType: Shape.CurveRenderer
        component Arc: ShapePath {
            property real part: 1
            fillColor: "transparent"
            strokeWidth: 2.4
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: orb.width / 2; centerY: orb.height / 2
                radiusX: orb.width / 2 - 1.6; radiusY: radiusX
                startAngle: -90; sweepAngle: 360 * Math.max(0.001, Math.min(1, part))
            }
        }
        Arc { strokeColor: Paleta.c("#cc0f4a60") }                                  // carril
        Arc { strokeColor: Paleta.c("#4000f2fe"); strokeWidth: 5; part: orb.shown } // halo
        Arc { strokeColor: orb.off ? Paleta.c("#806fb4c8") : (orb.hover ? Paleta.c("#bffcff") : Paleta.c("#00f2fe")); part: orb.shown }
    }

    // ---- La burbuja ----
    Rectangle {
        width: orb.size; height: orb.size
        anchors.centerIn: parent
        radius: width / 2
        transform: Scale { origin.x: width / 2; origin.y: height / 2; xScale: 1 + orb.wob; yScale: 1 - orb.wob }
        border.width: 1
        border.color: orb.hover ? Paleta.c("#e6bffcff") : Paleta.c("#a65fe8f8")
        gradient: Gradient {
            GradientStop { position: 0.0; color: Paleta.c("#cc03202e") }
            GradientStop { position: 0.6; color: Paleta.c("#cc04384c") }
            GradientStop { position: 1.0; color: orb.hover ? Paleta.c("#e60ab4d4") : Paleta.c("#cc0a90b0") }
        }
        // Brillo: un óvalo pequeño arriba a la izquierda
        Rectangle {
            x: parent.width * 0.28; y: parent.height * 0.1
            width: parent.width * 0.26; height: parent.height * 0.11
            radius: height / 2
            rotation: -18
            color: Paleta.c("#99ffffff")
        }
    }

    // ---- El dibujo (en una cuadrícula de 24) ----
    Shape {
        id: art
        width: 24; height: 24
        anchors.centerIn: parent
        scale: orb.size * 0.6 / 24
        preferredRendererType: Shape.CurveRenderer
        transform: Rotation {   // la campana se balancea desde arriba
            origin.x: 12; origin.y: 3
            angle: orb.kind === "bell" ? 22 * Math.exp(-4 * orb.p) * Math.sin(orb.p * 22) : 0
        }

        component Line: ShapePath {
            property string d
            property real lit: 1
            fillColor: "transparent"
            strokeColor: Qt.rgba(orb.ink.r, orb.ink.g, orb.ink.b, orb.ink.a * lit)
            strokeWidth: 2.4
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: d }
        }
        // Destello que recorre las ondas o las rayas, una tras otra
        function wave(i) { return orb.hover ? 0.35 + 0.65 * Math.max(0, Math.sin((orb.p - i * 0.18) * Math.PI * 2)) : 1; }

        // Volumen
        Line { d: orb.kind === "vol" ? "M4 9.5h3.5L12 5.5v13l-4.5-4H4z" : "" }
        Line { d: orb.kind === "vol" && !orb.off && orb.level > 0 ? "M15.5 9a4 4 0 0 1 0 6" : ""; lit: art.wave(0) }
        Line { d: orb.kind === "vol" && !orb.off && orb.level >= 0.5 ? "M18.5 6.5a7.5 7.5 0 0 1 0 11" : ""; lit: art.wave(1) }
        Line { d: orb.kind === "vol" && orb.off ? "M16 9.5l5 5M21 9.5l-5 5" : "" }
        // WiFi: las rayas que no llegan a la señal van apagadas
        Line { d: orb.kind === "net" ? "M12 19.5h.01" : ""; }
        Line { d: orb.kind === "net" ? "M8.5 16a5 5 0 0 1 7 0" : ""; lit: art.wave(0) * (orb.off ? 0.3 : 1) }
        Line { d: orb.kind === "net" ? "M5.3 12.8a9.5 9.5 0 0 1 13.4 0" : ""; lit: art.wave(1) * (orb.off || orb.level < 0.4 ? 0.3 : 1) }
        Line { d: orb.kind === "net" ? "M2.2 9.6a14 14 0 0 1 19.6 0" : ""; lit: art.wave(2) * (orb.off || orb.level < 0.7 ? 0.3 : 1) }
        Line { d: orb.kind === "net" && orb.off ? "M4 4l16 16" : "" }
        // Lectura: un libro abierto; con el ratón, los renglones se encienden por turnos
        Line { d: orb.kind === "read" ? "M12 7C9.5 5 6 4.6 3 5.2v12.6c3-.6 6.500-.2 9 1.700 2.500-1.900 6-2.300 9-1.700V5.200C18 4.600 14.500 5 12 7z M12 7v12.500" : "" }
        Line { d: orb.kind === "read" && (orb.hover || !orb.off) ? "M6 9.500h2.800M15.200 9.500h2.800" : ""; lit: art.wave(0) }
        Line { d: orb.kind === "read" && (orb.hover || !orb.off) ? "M6 13.500h2.800M15.200 13.500h2.800" : ""; lit: art.wave(1) }
        // Cable
        Line { d: orb.kind === "wired" ? "M6 8h12v9H6z M9 17v-3M12 17v-3M15 17v-3M10 8V5.5h4V8" : "" }
        // Bluetooth: la runa; a los lados, dos puntos con algo conectado (y pulsos con el ratón)
        Line { d: orb.kind === "bt" ? "M7 7.5l10 9L12 21V3l5 4.5-10 9" : "" }
        Line { d: orb.kind === "bt" && !orb.off && (orb.linked || orb.hover) ? "M3.5 12h.01M20.5 12h.01" : ""; lit: art.wave(0) }
        Line { d: orb.kind === "bt" && orb.off ? "M4 4l16 16" : "" }
        // Bandeja de apps: flecha hacia abajo; abierta, hacia arriba.
        Line { d: orb.kind === "tray" ? (orb.linked ? "M5.5 15l6.5-6.5 6.5 6.5" : "M5.5 9.5l6.5 6.5 6.5-6.5") : ""; lit: art.wave(0) }
        // Campana (en no molestar, tachada)
        Line { d: orb.kind === "bell" ? "M6.5 16v-5a5.5 5.5 0 0 1 11 0v5l1.8 1.8H4.7z M10 20.5a2 2 0 0 0 4 0" : "" }
        Line { d: orb.kind === "bell" && orb.off ? "M4 4l16 16" : "" }
        // Apagado: el círculo se vuelve a dibujar
        Line { d: orb.kind === "power" ? "M12 3.5v8" : "" }
        ShapePath {
            fillColor: "transparent"
            strokeColor: orb.kind === "power" ? orb.ink : "transparent"
            strokeWidth: 2.4
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: 12; centerY: 13; radiusX: 8; radiusY: 8
                startAngle: -60
                sweepAngle: 300 * (1 - Math.pow(1 - orb.j, 3))   // una vez, al llegar el ratón
            }
        }
        // Sol
        ShapePath {
            fillColor: "transparent"
            strokeColor: orb.kind === "bri" ? orb.ink : "transparent"
            strokeWidth: 2.4
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 3.8; radiusY: 3.8; startAngle: 0; sweepAngle: 360 }
        }
    }
    // Rayos del sol: giran con el ratón encima; más largos con más brillo
    Repeater {
        model: orb.kind === "bri" ? 8 : 0
        Rectangle {
            required property int index
            readonly property real k: orb.size * 0.6 / 24
            readonly property real len: (1.6 + 1.4 * orb.level) * k
            width: 2.2 * k; height: len; radius: width / 2
            color: orb.ink
            x: orb.width / 2 - width / 2; y: orb.height / 2 - 9.6 * k
            transform: Rotation { origin.x: 1.1 * k; origin.y: 9.6 * k; angle: index * 45 + orb.p * 90 }
        }
    }

    // ---- El dato, debajo de la barra, solo con el ratón encima ----
    LazyLoader {
        active: orb.hover && orb.tip !== ""
        PopupWindow {
            anchor.item: orb
            anchor.rect: Qt.rect(orb.width / 2 - width / 2, orb.height + 6, width, height)
            implicitWidth: pill.width + 16
            implicitHeight: pill.height + 14
            color: "transparent"
            mask: Region {}          // solo se mira: los clics pasan
            visible: true
            Rectangle {
                id: pill
                property real k: orb.animate ? 0 : 1      // 0 = escondida en la burbuja, 1 = fuera
                Component.onCompleted: k = 1
                Behavior on k { enabled: orb.animate; Gotita {} }
                x: 8; y: 4
                width: label.implicitWidth + 20; height: 22; radius: 11
                transformOrigin: Item.Top
                scale: 0.5 + 0.5 * k
                opacity: Math.min(1, k * 1.5)
                border.width: 1
                border.color: Paleta.c("#bf00f2fe")
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Paleta.c("#f2062a3a") }
                    GradientStop { position: 1.0; color: Paleta.c("#f20a5a74") }
                }
                Rectangle {   // halo
                    anchors { fill: parent; margins: -2 }
                    radius: 13; color: "transparent"
                    border.width: 1; border.color: Paleta.c("#3300f2fe")
                }
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: orb.tip
                    textFormat: Text.PlainText   // el nombre del WiFi viene de fuera
                    color: Paleta.c("#e6faff")
                    font.bold: true
                    font.pixelSize: 12
                    font.family: "JetBrainsMono Nerd Font"
                }
            }
        }
    }
}
