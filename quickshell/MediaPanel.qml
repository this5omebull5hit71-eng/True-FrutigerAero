import QtQuick
import Quickshell
import Quickshell.Widgets

// PANEL DEL REPRODUCTOR (clic en la cápsula central de la barra)
//   Carátula, título, progreso y botones. Habla con el reproductor por MPRIS, el
//   sistema estándar de Linux: sirve para Spotify, Firefox, mpv...
//   La ventana, la forma de gota y la animación están en DropPanel.qml.
DropPanel {
    id: media

    property var player: null

    // ========================================================
    // PROGRESO
    // ========================================================
    // MPRIS no avisa de cada segundo: hay que preguntar. Solo con el panel abierto
    // y sonando; cerrado no existe nada de esto.
    readonly property real len: player && player.lengthSupported ? player.length : 0
    readonly property real pos: player && player.positionSupported ? Math.min(player.position, len) : 0
    Timer {
        interval: 1000; repeat: true
        running: media.shown && media.player !== null && media.player.isPlaying && media.len > 0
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
        color: "#e6faff"
        font.family: media.fontFam
        font.pixelSize: 12
        elide: Text.ElideRight
        textFormat: Text.PlainText   // el título lo pone la web: nunca interpretarlo como HTML
    }

    // Botón redondo: crece al pasar el ratón y se hunde al pulsar
    component MediaButton: Rectangle {
        id: btn
        property int code
        property bool main: false     // el de pausa: gel cian, como el workspace activo
        property bool usable: true    // false = el reproductor no lo permite
        signal clicked()

        anchors.verticalCenter: parent.verticalCenter
        width: main ? 38 : 30
        height: width
        radius: width / 2
        opacity: usable ? 1 : 0.35
        border.width: 1
        border.color: main ? "#ffffff" : (area.containsMouse ? "#bf00f2fe" : "#4000f2fe")
        gradient: Gradient {
            GradientStop { position: 0.0;  color: btn.main ? "#9ff7ff" : (area.containsMouse ? "#4000f2fe" : "#1a00f2fe") }
            GradientStop { position: 0.55; color: btn.main ? "#00c8e8" : "#1a00b4d8" }
            GradientStop { position: 1.0;  color: btn.main ? "#0086b0" : "#330077b6" }
        }
        scale: area.pressed ? 0.85 : (area.containsMouse ? 1.1 : 1)
        Behavior on scale { enabled: media.animate; Gotita {} }

        Halo { visible: btn.main; spread: 1; border.color: "#b300f2fe" }
        Halo { visible: btn.main; spread: 3; border.color: "#3300f2fe" }

        Text {
            anchors.centerIn: parent
            text: media.icon(btn.code)
            color: "#ffffff"
            font.family: media.fontFam
            font.pixelSize: btn.main ? 22 : 18
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: btn.usable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    // ========================================================
    // DIBUJO
    // ========================================================
    // --- Carátula (o una nota musical si no hay) ---
    ClippingRectangle {
        id: cover
        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
        width: 116; height: 116
        radius: 16
        color: "#66003c5a"
        border.width: 1
        border.color: "#8000f2fe"
        Text {
            anchors.centerIn: parent
            visible: art.status !== Image.Ready
            text: media.icon(0xF0387)
            color: media.neon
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
    }

    Item {
        anchors { left: cover.right; right: parent.right; top: cover.top; bottom: cover.bottom; leftMargin: 16; rightMargin: 18 }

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
            color: "#8fd8e8"
        }

        // --- Progreso: clic para saltar a ese punto ---
        Item {
            id: progress
            anchors { left: parent.left; right: parent.right; top: artistText.bottom; topMargin: 6 }
            height: 12
            visible: media.len > 0
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 5; radius: 2.5
                color: "#33ffffff"
                Rectangle {
                    width: Math.max(5, parent.width * (media.len > 0 ? media.pos / media.len : 0))
                    height: parent.height; radius: 2.5
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#0077a8" }
                        GradientStop { position: 0.8; color: "#00f2fe" }
                        GradientStop { position: 1.0; color: "#ffffff" }
                    }
                    Halo { spread: 1; border.color: "#4000f2fe" }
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
            anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 12 }
            visible: media.len > 0
            text: media.mmss(media.pos)
            font.pixelSize: 11
        }
        Label {
            anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 12 }
            visible: media.len > 0
            text: media.mmss(media.len)
            font.pixelSize: 11
        }

        // --- Botones ---
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            height: 38
            spacing: 12
            MediaButton {
                code: 0xF04AE
                usable: media.player !== null && media.player.canGoPrevious
                onClicked: media.player.previous()
            }
            MediaButton {
                main: true
                code: media.player && media.player.isPlaying ? 0xF03E4 : 0xF040A
                usable: media.player !== null && media.player.canTogglePlaying
                onClicked: media.player.togglePlaying()
            }
            MediaButton {
                code: 0xF04AD
                usable: media.player !== null && media.player.canGoNext
                onClicked: media.player.next()
            }
        }
    }
}
