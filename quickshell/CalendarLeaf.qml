import QtQuick
import Quickshell

// HOJITA DE CALENDARIO (opción 2 del usuario): el mes arriba y el día debajo, de cristal.
// Con el ratón encima tiembla como las burbujas de los iconos y debajo sale la fecha entera.
// Cuando cambia el día, la hoja pasa como en un taco de calendario.
Item {
    id: leaf

    property date date: new Date()
    property bool hover: false
    property bool animate: true
    property bool quiet: false   // true con el calendario abierto: no hace falta la etiqueta
    readonly property var es: Qt.locale("es_ES")

    implicitWidth: 28; implicitHeight: 32

    // Lo que se ve; cambia a mitad del paso de hoja
    property date shown: date
    readonly property string month: es.toString(shown, "MMM").replace(".", "").toUpperCase()

    // ---- Paso de hoja: la vieja se levanta, la nueva baja ----
    property real flip: 0        // 0 = quieta, 1 = vuelta entera
    onDateChanged: {
        if (date.getDate() === shown.getDate() && date.getMonth() === shown.getMonth()) { shown = date; return; }
        if (!animate) { shown = date; return; }
        flipAnim.restart();
    }
    SequentialAnimation {
        id: flipAnim
        NumberAnimation { target: leaf; property: "flip"; from: 0; to: 0.5; duration: 220; easing.type: Easing.InCubic }
        ScriptAction { script: leaf.shown = leaf.date }
        NumberAnimation { target: leaf; property: "flip"; from: 0.5; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        ScriptAction { script: leaf.flip = 0 }
    }

    // ---- Temblor de gelatina al pasar el ratón ----
    property real j: 1
    onHoverChanged: if (hover && animate) jelly.restart()
    NumberAnimation { id: jelly; target: leaf; property: "j"; from: 0; to: 1; duration: 650 }
    readonly property real wob: 0.16 * Math.exp(-5 * j) * Math.sin(j * 19)

    Rectangle {
        id: page
        anchors.fill: parent
        radius: 7
        clip: true
        border.width: 1
        border.color: leaf.hover ? Paleta.c("#ffffff") : Paleta.c("#bf7ff6ff")
        transform: [
            Scale { origin.x: 14; origin.y: 32; xScale: 1 + leaf.wob; yScale: 1 - leaf.wob },
            Rotation {
                origin.y: 0
                axis { x: 1; y: 0; z: 0 }
                angle: leaf.flip < 0.5 ? -170 * leaf.flip : 85 - 85 * (leaf.flip - 0.5) * 2
            }
        ]
        gradient: Gradient {
            GradientStop { position: 0.0; color: Paleta.c("#f2f2feff") }
            GradientStop { position: 1.0; color: leaf.hover ? Paleta.c("#f2c8f8ff") : Paleta.c("#e6a8e8f4") }
        }
        // Cabecera con el mes (redonda arriba, recta abajo)
        Rectangle {
            width: parent.width; height: 11
            radius: 7
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 5; color: Paleta.c("#0090b4") }
            gradient: Gradient {
                GradientStop { position: 0.0; color: Paleta.c("#3ad8f0") }
                GradientStop { position: 1.0; color: Paleta.c("#0090b4") }
            }
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 0.5
                z: 1
                text: leaf.month
                color: Paleta.c("#ffffff")
                font.bold: true
                font.pixelSize: 8
                font.family: "JetBrainsMono Nerd Font"
            }
        }
        // Brillo de cristal
        Rectangle {
            x: 4; y: 13; width: 8; height: 3; radius: 1.5
            rotation: -15
            color: Paleta.c("#b3ffffff")
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
            text: leaf.shown.getDate()
            color: Paleta.c("#04384c")
            font.bold: true
            font.pixelSize: 15
            font.family: "JetBrainsMono Nerd Font"
        }
    }
    // Anillas del taco
    Repeater {
        model: [8, 18]
        Rectangle {
            required property int modelData
            x: modelData; y: -2; width: 3; height: 5; radius: 1.5
            color: Paleta.c("#d9e8fbff")
            border.width: 0.5; border.color: Paleta.c("#0090b4")
        }
    }

    // ---- La fecha entera, debajo de la barra, solo con el ratón encima (como OrbIcon) ----
    LazyLoader {
        active: leaf.hover && !leaf.quiet
        PopupWindow {
            anchor.item: leaf
            anchor.rect: Qt.rect(leaf.width / 2 - width / 2, leaf.height + 9, width, height)
            implicitWidth: pill.width + 16
            implicitHeight: pill.height + 14
            color: "transparent"
            mask: Region {}
            visible: true
            Rectangle {
                id: pill
                property real k: leaf.animate ? 0 : 1
                Component.onCompleted: k = 1
                Behavior on k { enabled: leaf.animate; Gotita {} }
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
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: { const s = leaf.es.toString(leaf.date, "dddd d 'de' MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); }
                    color: Paleta.c("#e6faff")
                    font.bold: true
                    font.pixelSize: 12
                    font.family: "JetBrainsMono Nerd Font"
                }
            }
        }
    }
}
