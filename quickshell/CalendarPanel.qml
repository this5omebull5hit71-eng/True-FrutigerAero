import QtQuick

// CALENDARIO (clic en la fecha de la barra)
//   Flechas, rueda o ← → cambian de mes. Clic en el nombre del mes (o Inicio) = hoy.
//   La ventana, el marco y la animación están en GlassPanel.qml.
GlassPanel {
    id: cal

    property date today: new Date()      // la pasa la barra: cambia sola a medianoche
    property int offset: 0               // meses de distancia: 0 = este mes, -1 = el anterior
    readonly property var es: Qt.locale("es_ES")   // nombres en español aunque el sistema esté en inglés

    panelWidth: 318
    panelHeight: 356

    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    // Casillas vacías antes del día 1 (la semana empieza en lunes; getDay() da 0 = domingo)
    readonly property int lead: (first.getDay() + 6) % 7

    function cap(s) { return s.charAt(0).toUpperCase() + s.slice(1); }
    function go(n) {
        if (n === 0) return;
        offset += n;
        if (animate) { slide.x = n > 0 ? 24 : -24; slideAnim.restart(); }
    }

    component Label: Text {
        color: "#e6faff"
        font.family: cal.fontFam
        font.pixelSize: 12
    }
    component ArrowButton: Rectangle {
        id: arrow
        property int code
        signal clicked()
        anchors.verticalCenter: parent.verticalCenter
        width: 28; height: 28; radius: 14
        color: area.containsMouse ? "#4000f2fe" : "#1a00f2fe"
        border.width: 1
        border.color: area.containsMouse ? "#bf00f2fe" : "#4000f2fe"
        scale: area.pressed ? 0.85 : (area.containsMouse ? 1.1 : 1)
        Behavior on scale { enabled: cal.animate; Gotita {} }
        Label { anchors.centerIn: parent; text: cal.icon(arrow.code); font.pixelSize: 18; color: "#ffffff" }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: arrow.clicked()
        }
    }

    Item {
        anchors { fill: parent; margins: 16 }
        Component.onCompleted: forceActiveFocus()   // para que lleguen las teclas
        Keys.onLeftPressed: cal.go(-1)
        Keys.onRightPressed: cal.go(1)
        Keys.onPressed: (e) => { if (e.key === Qt.Key_Home) { cal.go(-cal.offset); e.accepted = true; } }

        // Rueda o dos dedos: 120 de giro = un mes
        MouseArea {
            anchors.fill: parent
            property real accum: 0
            onWheel: (w) => {
                accum -= w.angleDelta.y / 120;
                const n = Math.trunc(accum);
                if (n !== 0) { accum -= n; cal.go(n); }
            }
        }

        // --- Hoy, en grande ---
        Label {
            id: todayText
            anchors.horizontalCenter: parent.horizontalCenter
            text: cal.cap(cal.es.toString(cal.today, "dddd d 'de' MMMM"))
            color: cal.neon
            style: Text.Outline
            styleColor: "#4000f2fe"
            font.bold: true
            font.pixelSize: 14
        }

        // --- Mes que se está viendo ---
        Item {
            id: header
            anchors { top: todayText.bottom; topMargin: 10; left: parent.left; right: parent.right }
            height: 30
            ArrowButton { code: 0xF0141; anchors.left: parent.left; onClicked: cal.go(-1) }
            Label {
                anchors.centerIn: parent
                text: cal.cap(cal.es.toString(cal.first, "MMMM yyyy"))
                color: monthArea.containsMouse ? cal.neon : "#ffffff"
                font.bold: true
                font.pixelSize: 14
                MouseArea {
                    id: monthArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: cal.go(-cal.offset)
                }
            }
            ArrowButton { code: 0xF0142; anchors.right: parent.right; onClicked: cal.go(1) }
        }

        // --- Días de la semana ---
        Row {
            id: weekdays
            anchors { top: header.bottom; topMargin: 8; horizontalCenter: parent.horizontalCenter }
            Repeater {
                model: ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
                Label {
                    required property string modelData
                    required property int index
                    width: 40
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.pixelSize: 11
                    font.bold: true
                    color: index > 4 ? "#4fb8d0" : "#8fd8e8"
                }
            }
        }

        // --- Días del mes: 6 semanas, para que el panel no cambie de alto ---
        Grid {
            anchors { top: weekdays.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
            columns: 7
            transform: Translate { id: slide }
            Gotita { id: slideAnim; target: slide; property: "x"; to: 0; epsilon: 0.1 }
            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property date day: new Date(cal.first.getFullYear(), cal.first.getMonth(), 1 + index - cal.lead)
                    readonly property bool inMonth: day.getMonth() === cal.first.getMonth()
                    readonly property bool isToday: day.toDateString() === cal.today.toDateString()
                    width: 40; height: 34

                    // Hoy: el mismo gel cian que el workspace activo
                    Rectangle {
                        anchors.centerIn: parent
                        visible: cell.isToday
                        width: 30; height: 30; radius: 15
                        border.width: 1
                        border.color: "#ffffff"
                        gradient: Gradient {
                            GradientStop { position: 0.0;  color: "#9ff7ff" }
                            GradientStop { position: 0.55; color: "#00c8e8" }
                            GradientStop { position: 1.0;  color: "#0086b0" }
                        }
                        Rectangle {   // halo
                            anchors { fill: parent; margins: -2 }
                            radius: 17
                            color: "transparent"
                            border.width: 1
                            border.color: "#8000f2fe"
                        }
                    }
                    Label {
                        anchors.centerIn: parent
                        text: cell.day.getDate()
                        font.pixelSize: 13
                        font.bold: cell.inMonth
                        style: cell.isToday ? Text.Outline : Text.Normal
                        styleColor: "#80003a5c"
                        color: cell.isToday ? "#ffffff"
                             : !cell.inMonth ? "#40a0d8e8"
                             : cell.index % 7 > 4 ? "#6fc8dc" : "#e6faff"
                    }
                }
            }
        }

        Label {
            anchors { bottom: parent.bottom; bottomMargin: -4; horizontalCenter: parent.horizontalCenter }
            text: cal.offset === 0 ? "← →  o rueda: cambiar de mes" : "Clic en el mes: volver a hoy"
            font.pixelSize: 10
            color: "#8fd8e8"
        }
    }
}
