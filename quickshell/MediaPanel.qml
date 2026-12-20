import QtQuick
import Quickshell
import Quickshell.Widgets

// PANEL DEL REPRODUCTOR (clic en la cápsula central de la barra)
//   Carátula, título, progreso y botones. Habla con el reproductor por MPRIS, el
//   sistema estándar de Linux: sirve para Spotify, Firefox, mpv...
//   Todo es agua (pedido por el usuario): el chorro corre y la superficie late mientras suena;
//   en pausa se calma. Carátula y botones son burbujas y el progreso, un tubo de agua viva.
//   La ventana, la forma de gota y la animación están en DropPanel.qml.
DropPanel {
    id: media

    property var player: null
    readonly property bool playing: !!player && player.isPlaying
    panelWidth: 410
    panelHeight: 156
    flow: playing ? 1 : 0.12

    // ========================================================
    // PROGRESO
    // ========================================================
    // MPRIS no avisa de cada segundo: hay que preguntar. Solo con el panel abierto
    // y sonando; cerrado no existe nada de esto.
    readonly property real len: player && player.lengthSupported ? player.length : 0
    readonly property real pos: player && player.positionSupported ? Math.min(player.position, len) : 0
    Timer {
        interval: 1000; repeat: true
        running: media.shown && media.playing && media.len > 0
        onTriggered: media.player.positionChanged()
    }
    function mmss(s) {
        const t = Math.max(0, Math.floor(s));
        const h = Math.floor(t / 3600), m = Math.floor(t / 60) % 60, ss = String(t % 60).padStart(2, "0");
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + ss : m + ":" + ss;
    }

    // ========================================================
    // PIEZAS
    // ========================================================
    // Cristal de burbuja de jabón, encima de lo que sea
    component Soap: ShaderEffect {
        anchors.fill: parent
        property real time: media.t
        property real seed: 0
        property real wobble: 0.012
        property real pop: 0
        fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
    }
    component Label: Text {
        color: "#e6faff"
        font.family: media.fontFam
        font.pixelSize: 12
        elide: Text.ElideRight
        textFormat: Text.PlainText   // el título lo pone la web: nunca interpretarlo como HTML
    }

    // Botón burbuja: flota, se hincha con el ratón y al pulsar suelta un anillo
    component MediaButton: Item {
        id: btn
        property int code
        property bool main: false     // el de pausa: lleno de agua clara
        property bool usable: true    // false = el reproductor no lo permite
        property real seed: 0
        signal clicked()

        anchors.verticalCenter: parent.verticalCenter
        width: main ? 46 : 36
        height: width
        opacity: usable ? 1 : 0.45
        transform: Translate { y: btn.usable ? 1.6 * Math.sin(media.t * 1.6 + btn.seed * 9) : 0 }
        scale: area.pressed ? 0.85 : (area.containsMouse ? 1.12 : 1)
        Behavior on scale { enabled: media.animate; Gotita {} }

        Rectangle {
            anchors { fill: parent; margins: 1.5 }
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0.0;  color: btn.main ? "#e05fe6f5" : (area.containsMouse ? "#8c0a8fb0" : "#80063a50") }
                GradientStop { position: 0.55; color: btn.main ? "#e000a9cc" : (area.containsMouse ? "#8c0781a0" : "#80053246") }
                GradientStop { position: 1.0;  color: btn.main ? "#e0006f9a" : "#8c066a86" }
            }
        }
        Text {
            anchors.centerIn: parent
            text: media.icon(btn.code)
            color: "#ffffff"
            style: Text.Outline
            styleColor: "#40002a3c"
            font.family: media.fontFam
            font.pixelSize: btn.main ? 25 : 19
        }
        Soap { seed: btn.seed; wobble: area.containsMouse ? 0.05 : 0.015 }
        Rectangle {
            id: wave
            property real p: 1
            anchors.centerIn: parent
            width: btn.width * (1 + 0.7 * p); height: width; radius: width / 2
            visible: p < 1
            color: "transparent"
            border { width: 2 * (1 - p) + 0.5; color: Qt.rgba(0.6, 1, 1, 0.8 * (1 - p)) }
            NumberAnimation { id: waveAnim; target: wave; property: "p"; from: 0; to: 1; duration: 450; easing.type: Easing.OutQuad }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: btn.usable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { if (media.animate) waveAnim.restart(); btn.clicked(); }
        }
    }

    // ========================================================
    // DIBUJO
    // ========================================================
    // --- Carátula: un disco que gira dentro de una burbuja (o una nota si no hay) ---
    Item {
        id: cover
        anchors { left: parent.left; leftMargin: 14; bottom: parent.bottom; bottomMargin: 18 }
        width: 116; height: 116
        property real spin: 0
        property real last: 0
        Connections {
            target: media
            function onTChanged() {
                if (media.playing) cover.spin = (cover.spin + Math.min(0.2, media.t - cover.last) * 14) % 360;
                cover.last = media.t;
            }
        }
        transform: Translate { y: 2 * Math.sin(media.t * 1.1) }
        scale: 1 + 0.05 * media.beat
        ClippingRectangle {
            anchors { fill: parent; margins: 6 }
            radius: width / 2
            color: "#b3063a52"
            rotation: cover.spin
            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: media.icon(0xF0387)
                color: "#aef6ff"
                font.family: media.fontFam
                font.pixelSize: 46
            }
            Image {
                id: art
                anchors.fill: parent
                source: media.player ? media.player.trackArtUrl : ""
                sourceSize: Qt.size(232, 232)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Rectangle {   // agujerito del disco
                anchors.centerIn: parent
                visible: art.status === Image.Ready
                width: 12; height: 12; radius: 6
                color: "#d0041826"
                border { width: 1; color: "#90aef0ff" }
            }
        }
        Rectangle {   // canto del disco: tapa el borde al girar
            anchors { fill: parent; margins: 4.5 }
            radius: width / 2
            color: "transparent"
            border { width: 3; color: "#0b4a66" }
        }
        Soap { seed: 0.4; wobble: 0.01 + 0.03 * media.beat }
    }

    Item {
        anchors { left: cover.right; right: parent.right; top: cover.top; bottom: cover.bottom; leftMargin: 16; rightMargin: 20 }

        Label {
            id: titleText
            width: parent.width
            text: media.player ? (media.player.trackTitle || "Sin título") : "Sin reproducción"
            color: "#ffffff"
            font.bold: true
            font.pixelSize: 14
        }
        Label {
            id: artistText
            anchors { top: titleText.bottom; topMargin: 2 }
            width: parent.width
            text: media.player ? (media.player.trackArtist || media.player.identity) : "Abre algo que suene"
            color: "#a5e8f4"
        }

        // --- Progreso: clic para saltar a ese punto ---
        Item {
            id: progress
            anchors { left: parent.left; right: parent.right; top: artistText.bottom; topMargin: 6 }
            height: 15
            visible: media.len > 0
            // El agua del tubo se agita al saltar o al cambiar de canción
            property real slosh: 0
            property real before: 0
            readonly property real done_: media.len > 0 ? Math.max(0, Math.min(1, media.pos / media.len)) : 0
            onDone_Changed: {
                if (media.animate && Math.abs(done_ - before) * media.len > 3) sloshAnim.restart();
                before = done_;
            }
            NumberAnimation { id: sloshAnim; target: progress; property: "slosh"; from: 1; to: 0; duration: 1300; easing.type: Easing.OutQuad }
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: "#99000f1a"
                border { width: 1; color: "#80a8f4ff" }
                ShaderEffect {
                    anchors { fill: parent; margins: 2 }
                    property real time: media.t
                    property real level: progress.done_
                    Behavior on level { enabled: media.animate; Gota { } }
                    property real slosh: progress.slosh + 0.5 * media.beat
                    property real off: 0
                    property size size: Qt.size(width, height)
                    fragmentShader: "file://" + Quickshell.shellPath("shaders/watertube.frag.qsb")
                }
            }
            MouseArea {
                anchors.fill: parent
                enabled: media.player !== null && media.player.canSeek
                cursorShape: Qt.PointingHandCursor
                onClicked: (m) => media.player.position = media.len * m.x / width
            }
        }

        Label {
            anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 14 }
            visible: media.len > 0
            text: media.mmss(media.pos)
            font.pixelSize: 11
        }
        Label {
            anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 14 }
            visible: media.len > 0
            text: media.mmss(media.len)
            font.pixelSize: 11
        }

        // --- Botones ---
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            height: 46
            spacing: 11
            MediaButton {
                code: 0xF04AE
                seed: 0.15
                usable: media.player !== null && media.player.canGoPrevious
                onClicked: media.player.previous()
            }
            MediaButton {
                main: true
                seed: 0.45
                code: media.playing ? 0xF03E4 : 0xF040A
                usable: media.player !== null && media.player.canTogglePlaying
                onClicked: media.player.togglePlaying()
            }
            MediaButton {
                code: 0xF04AD
                seed: 0.7
                usable: media.player !== null && media.player.canGoNext
                onClicked: media.player.next()
            }
        }
    }
}
