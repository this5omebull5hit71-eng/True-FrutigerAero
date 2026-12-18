import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// FEDE, EL ASISTENTE DE AVISOS (pedido por el usuario, como el meme "fede p dice: hola"):
// cada aviso que salta es una ventanita de mensajero de los 2000: barra de título clara,
// foto en un marco verde brillante y "Fede dice:" con el mensaje. Dibujo propio (sin logos).
//   - Foto: siempre Fede (la silueta del meme); el icono de la app va en chiquito en la esquina.
//   - Urgentes: marco rojo (como "Ocupado") y no caducan.
//   Clic = abrir. Aspa o clic derecho = borrar. La usa NotifPopups; el historial sigue con NotifCard.
Item {
    id: toast

    property var notif: null
    property bool animate: true
    property alias hovered: area.containsMouse
    signal opened()
    signal removed()

    readonly property string fontFam: "Cantarell"
    readonly property bool critical: notif !== null && notif.urgency === NotificationUrgency.Critical
    readonly property string appName: !notif ? "" : (notif.appName && notif.appName !== "notify-send" ? notif.appName : "")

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
    function clean(s) {
        return (s || "").replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|img|span)\b[^>]*>/gi, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim();
    }
    function icon(code) { return String.fromCodePoint(code); }

    implicitHeight: frame.height

    // Saludo de Fede al llegar (una vez): espera a que la ventanita termine de subir y dura 1,8 s.
    // En modo gaming, quieto.
    property real hi: toast.animate ? 0 : 1
    SequentialAnimation on hi {
        running: toast.animate
        PauseAnimation { duration: 380 }
        NumberAnimation { from: 0; to: 1; duration: 1800 }
    }

    // ---------- La ventanita ----------
    Rectangle {
        id: frame
        width: parent.width
        height: body.y + body.height + 12
        radius: 7
        border.width: 1
        border.color: "#8fa9c4"
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#fbfdff" }
            GradientStop { position: 0.45; color: "#f1f6fb" }
            GradientStop { position: 1.0; color: "#d7e5f2" }
        }
        // sombra suave por fuera
        Rectangle {
            z: -1
            anchors { fill: parent; margins: -3; topMargin: -1; bottomMargin: -5 }
            radius: parent.radius + 3
            color: "#38000a18"
        }
        // borde interior claro (cristal)
        Rectangle {
            anchors { fill: parent; margins: 1 }
            radius: parent.radius - 1
            color: "transparent"
            border.width: 1; border.color: "#c0ffffff"
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => { if (m.button === Qt.RightButton) toast.removed(); else toast.opened(); }
        }

        // ---------- Barra de título: icono de Fede, nombre y aspa ----------
        Item {
            id: titleBar
            x: 8; y: 5
            width: parent.width - 16; height: 22
            // muñequito de Fede (dibujo propio): cabeza y hombros en verde agua
            Item {
                id: buddy
                width: 16; height: 16
                anchors.verticalCenter: parent.verticalCenter
                Rectangle { x: 4.5; y: 1; width: 7; height: 7; radius: 3.5
                    gradient: Gradient { GradientStop { position: 0; color: "#b6f0a0" } GradientStop { position: 1; color: "#3fae38" } }
                    border.width: 1; border.color: "#2d7a2a" }
                Rectangle { x: 1.5; y: 8.5; width: 13; height: 7; radius: 3.5
                    gradient: Gradient { GradientStop { position: 0; color: "#8fd8ff" } GradientStop { position: 1; color: "#1f78c8" } }
                    border.width: 1; border.color: "#1a5a96" }
            }
            Text {
                anchors { left: buddy.right; leftMargin: 6; verticalCenter: parent.verticalCenter }
                text: "Fede Messenger"
                color: "#3c4f63"
                font.family: toast.fontFam; font.pixelSize: 12
            }
            Rectangle {
                id: closeBtn
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 18; height: 16; radius: 3
                color: closeArea.containsMouse ? "#e0574f" : "transparent"
                border.width: closeArea.containsMouse ? 1 : 0; border.color: "#a8362f"
                Text {
                    anchors.centerIn: parent
                    text: "✕"; font.pixelSize: 10; font.bold: true
                    color: closeArea.containsMouse ? "#ffffff" : "#5d7085"
                }
                MouseArea {
                    id: closeArea
                    anchors { fill: parent; margins: -4 }
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: toast.removed()
                }
            }
        }
        // línea bajo la barra
        Rectangle { x: 6; y: titleBar.y + titleBar.height + 2; width: parent.width - 12; height: 1; color: "#cfdbe7" }

        // ---------- Cuerpo: foto en el marco verde y el mensaje ----------
        Item {
            id: body
            x: 10; y: titleBar.y + titleBar.height + 9
            width: parent.width - 20
            height: Math.max(avatar.height, texts.implicitHeight)

            // marco brillante (verde = disponible; rojo = urgente)
            Rectangle {
                id: avatar
                width: 66; height: 66; radius: 9
                gradient: Gradient {
                    GradientStop { position: 0.0; color: toast.critical ? "#ffb3a8" : "#c8f5a8" }
                    GradientStop { position: 0.5; color: toast.critical ? "#e0453a" : "#56c23c" }
                    GradientStop { position: 1.0; color: toast.critical ? "#a8241c" : "#2f8f24" }
                }
                border.width: 1; border.color: toast.critical ? "#8a1d17" : "#287a1f"
                // brillo del marco
                Rectangle {
                    x: 3; y: 2; width: parent.width - 6; height: parent.height * 0.42; radius: 7
                    gradient: Gradient { GradientStop { position: 0; color: "#b0ffffff" } GradientStop { position: 1; color: "#00ffffff" } }
                }
                ClippingRectangle {
                    anchors { fill: parent; margins: 6 }
                    radius: 4
                    color: "#ffffff"
                    border.width: 1; border.color: "#7aa6c9"
                    // Fede, siempre (pedido por el usuario): la silueta del meme en 3D. Al llegar el
                    // aviso da dos saltitos y saluda moviendo la cabeza (`hi`, 0..1, una sola vez);
                    // luego se queda quieto y no gasta.
                    Item {
                        id: fede
                        anchors.fill: parent
                        readonly property real k: toast.hi
                        readonly property real fall: 1 - k
                        // dos saltos que se apagan; al tocar el suelo se aplasta un poco
                        readonly property real hop: Math.abs(Math.sin(k * Math.PI * 2)) * fall
                        readonly property real land: Math.pow(Math.max(0, Math.cos(k * Math.PI * 2)), 8) * fall * (k > 0.05 ? 1 : 0)
                        Image {
                            anchors.fill: parent
                            source: "assets/fede-cuerpo.svg"
                            sourceSize: Qt.size(108, 108)
                            transform: [
                                Scale { origin.x: fede.width / 2; origin.y: fede.height; yScale: 1 - 0.08 * fede.land; xScale: 1 + 0.05 * fede.land },
                                Translate { y: -9 * fede.hop }
                            ]
                        }
                        Image {
                            anchors.fill: parent
                            source: "assets/fede-cabeza.svg"
                            sourceSize: Qt.size(108, 108)
                            transform: [
                                Rotation { origin.x: fede.width * 0.5; origin.y: fede.height * 0.58; angle: 20 * Math.sin(fede.k * Math.PI * 5) * fede.fall },
                                Translate { y: -12 * fede.hop + 3 * fede.land }
                            ]
                        }
                    }
                }
                // el icono de la app (o la imagen del aviso), en chiquito en la esquina del marco
                Rectangle {
                    visible: img.status === Image.Ready
                    x: parent.width - width + 6; y: parent.height - height + 6
                    width: 28; height: 28; radius: 7
                    color: "#ffffff"
                    border.width: 1; border.color: "#8fa9c4"
                    ClippingRectangle {
                        anchors { fill: parent; margins: 3 }
                        radius: 4
                        color: "transparent"
                        Image {
                            id: img
                            anchors.fill: parent
                            source: toast.picture
                            sourceSize: Qt.size(48, 48)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                }
            }

            Column {
                id: texts
                anchors { left: avatar.right; leftMargin: 12; right: parent.right; top: parent.top; topMargin: 2 }
                spacing: 3
                Text {
                    width: parent.width
                    text: "Fede dice:"
                    color: "#1c2733"
                    font.family: toast.fontFam; font.pixelSize: 16
                }
                Text {
                    width: parent.width
                    text: toast.notif ? toast.clean(toast.notif.summary) : ""
                    color: "#101820"
                    font.family: toast.fontFam; font.pixelSize: 15; font.weight: Font.DemiBold
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: toast.notif ? toast.clean(toast.notif.body) : ""
                    color: "#3c4f63"
                    font.family: toast.fontFam; font.pixelSize: 13
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                }
                Text {
                    visible: toast.appName !== ""
                    text: "desde " + toast.appName
                    color: "#7a8ea3"
                    font.family: toast.fontFam; font.pixelSize: 11; font.italic: true
                    textFormat: Text.PlainText
                }
                // botones que ofrece la app (Responder, Marcar leído...), como enlaces del mensajero
                Row {
                    readonly property var list: toast.notif ? toast.notif.actions.filter(a => a.identifier !== "default" && a.text !== "").slice(0, 3) : []
                    visible: list.length > 0
                    topPadding: 3
                    spacing: 12
                    Repeater {
                        model: parent.list
                        Text {
                            id: act
                            required property var modelData
                            text: modelData.text
                            color: actArea.containsMouse ? "#0b4fa8" : "#1b6fd6"
                            font.family: toast.fontFam; font.pixelSize: 12; font.underline: true
                            textFormat: Text.PlainText
                            elide: Text.ElideRight; width: Math.min(implicitWidth, 100)
                            MouseArea {
                                id: actArea
                                anchors { fill: parent; margins: -3 }
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: act.modelData.invoke()
                            }
                        }
                    }
                }
            }
        }
    }
}
