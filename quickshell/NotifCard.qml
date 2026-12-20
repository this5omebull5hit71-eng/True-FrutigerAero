import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// TARJETA DE UN AVISO: la usan los que saltan (NotifPopups) y el historial (NotifPanel)
//   Clic = abrir. Aspa o clic derecho = borrar.
Rectangle {
    id: card

    property var notif: null        // puede quedarse en null si la app retira el aviso
    property bool animate: true
    property bool inPanel: false    // dentro del historial: cristal más tenue y sin halo
    property string timeText: ""
    property alias hovered: area.containsMouse
    signal opened()
    signal removed()

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property bool critical: notif !== null && notif.urgency === NotificationUrgency.Critical
    // Cian para los que saltan y verde hierba en el historial (va sobre la pradera); los urgentes en rojo suave para que se distingan
    readonly property color accent: critical ? "#ff6b7a" : (inPanel ? "#a8e87a" : "#00f2fe")
    readonly property color soft: inPanel ? "#bcd9c4" : "#8fd8e8"   // textos pequeños
    function icon(code) { return String.fromCodePoint(code); }

    // Solo imágenes locales: nunca se descarga nada por culpa de un aviso
    function localImage(s) {
        return s && (s.startsWith("image://") || s.startsWith("file://") || s.startsWith("/")) ? s : "";
    }
    readonly property string picture: {
        if (!notif) return "";
        const img = localImage(notif.image);
        if (img) return img;
        const ic = notif.appIcon;
        return localImage(ic) || (ic && !ic.includes("/") ? Quickshell.iconPath(ic, true) : "");
    }
    // Algunas apps mandan etiquetas aunque se les diga que no: se quitan
    function clean(s) {
        return (s || "").replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|img|span)\b[^>]*>/gi, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim();
    }

    implicitHeight: Math.max(pic.height, texts.height) + 24
    radius: 18
    border.width: 1
    border.color: critical ? "#d9ff6b7a" : (inPanel ? (area.containsMouse ? "#ccd8ffc0" : "#4ddcefe6") : "#bf00f2fe")
    gradient: Gradient {
        GradientStop { position: 0.0; color: card.inPanel ? "#cc101f2a" : "#a603101c" }
        GradientStop { position: 0.6; color: card.inPanel ? "#c70b1820" : "#a603101c" }
        GradientStop { position: 1.0; color: card.critical ? "#cc501420" : (card.inPanel ? "#c7132a22" : "#b3004a60") }
    }

    component Halo: Rectangle {
        property real spread: 2
        visible: !card.inPanel
        anchors { fill: parent; margins: -spread }
        radius: parent.radius + spread
        color: "transparent"
        border.width: 1
    }
    Halo { spread: 1; border.color: Qt.alpha(card.accent, 0.35) }
    Halo { spread: 3; border.color: Qt.alpha(card.accent, 0.1) }

    component Label: Text {
        color: "#e6faff"
        font.family: card.fontFam
        font.pixelSize: 12
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    // Reflejo fino arriba, como en la barra
    Rectangle {
        visible: !card.inPanel
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 22; rightMargin: 22; topMargin: 1 }
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#00ffffff" }
            GradientStop { position: 0.5; color: "#ccffffff" }
            GradientStop { position: 1.0; color: "#00ffffff" }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => { if (m.button === Qt.RightButton) card.removed(); else card.opened(); }
    }

    // --- Imagen del aviso, icono de la app o una campana ---
    ClippingRectangle {
        id: pic
        x: 12; y: 12
        width: 44; height: 44
        radius: 12
        color: img.status === Image.Ready ? "transparent" : Qt.alpha(card.accent, 0.12)
        Label {
            anchors.centerIn: parent
            visible: img.status !== Image.Ready
            text: card.icon(card.critical ? 0xF0026 : 0xF009A)
            color: card.accent
            font.pixelSize: 24
        }
        Image {
            id: img
            anchors.fill: parent
            source: card.picture
            sourceSize: Qt.size(88, 88)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Column {
        id: texts
        anchors { left: pic.right; leftMargin: 12; right: parent.right; rightMargin: 14 }
        y: 12
        spacing: 3

        Item {
            width: parent.width; height: 16
            Label {
                anchors { left: parent.left; right: when.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                // en el historial habla Fede: "Fede dice · Discord"
                text: !card.notif ? "" : (card.inPanel ? "Fede dice · " : "") + (card.notif.appName && card.notif.appName !== "notify-send" ? card.notif.appName : "Sistema")
                font.pixelSize: 10
                color: card.soft
            }
            Label {
                id: when
                anchors { right: closeBtn.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: card.timeText
                font.pixelSize: 10
                color: card.soft
            }
            Rectangle {
                id: closeBtn
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 18; height: 18; radius: 9
                color: closeArea.containsMouse ? Qt.alpha(card.accent, 0.35) : "transparent"
                Label { anchors.centerIn: parent; text: card.icon(0xF0156); font.pixelSize: 13; color: closeArea.containsMouse ? "#ffffff" : card.soft }
                MouseArea {
                    id: closeArea
                    anchors { fill: parent; margins: -4 }
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.removed()
                }
            }
        }
        Label {
            width: parent.width
            text: card.notif ? card.clean(card.notif.summary) : ""
            color: "#ffffff"
            font.bold: true
            font.pixelSize: 13
            maximumLineCount: 2
            wrapMode: Text.Wrap
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: card.notif ? card.clean(card.notif.body) : ""
            maximumLineCount: card.inPanel ? 3 : 4
            wrapMode: Text.Wrap
        }

        // --- Botones que ofrece la app (Responder, Marcar leído...) ---
        Row {
            readonly property var list: card.notif ? card.notif.actions.filter(a => a.identifier !== "default" && a.text !== "").slice(0, 3) : []
            visible: list.length > 0
            topPadding: 5
            spacing: 6
            Repeater {
                model: parent.list
                Rectangle {
                    id: act
                    required property var modelData
                    width: Math.min(actText.implicitWidth + 20, 110)
                    height: 24; radius: 12
                    color: actArea.containsMouse ? Qt.alpha(card.accent, 0.35) : Qt.alpha(card.accent, 0.12)
                    border.width: 1
                    border.color: Qt.alpha(card.accent, 0.5)
                    scale: actArea.pressed ? 0.9 : 1
                    Behavior on scale { enabled: card.animate; Gotita {} }
                    Label { id: actText; anchors.centerIn: parent; width: Math.min(implicitWidth, 94); text: act.modelData.text; font.pixelSize: 11; color: "#ffffff" }
                    MouseArea {
                        id: actArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: act.modelData.invoke()
                    }
                }
            }
        }
    }
}
