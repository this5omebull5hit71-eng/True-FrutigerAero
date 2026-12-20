import QtQuick

// ESTALLIDO DE BURBUJA (pedido por el usuario para cerrar avisos en el historial):
// se pone encima de algo (anchors.fill) y, con `p` de 0 a 1, la burbuja se hincha un poco,
// revienta en un anillo que se abre y suelta gotitas que salen disparadas y caen.
// Todo sale de `p`: quien lo usa anima `p` una vez (`run()`) y escucha `done`.
Item {
    id: pop
    property real p: 0
    property color tint: "#00f2fe"
    property int drops: 14
    property bool circle: false   // true = lo que revienta es redondo (burbujas de apps)
    property int duration: 520
    signal done()
    function run() { anim.restart(); }
    NumberAnimation { id: anim; target: pop; property: "p"; from: 0; to: 1; duration: pop.duration; onFinished: pop.done() }

    // la burbuja se hincha hasta 0.25 y ahí revienta
    readonly property real swell: p < 0.25 ? Math.sin(p / 0.25 * Math.PI / 2) : 1
    readonly property real burst: Math.max(0, (p - 0.25) / 0.75)          // 0..1 tras reventar
    // lo que quien lo usa le aplica a lo de debajo
    readonly property real coverScale: 1 + 0.05 * swell + 0.06 * burst
    readonly property real coverOpacity: p < 0.25 ? 1 : Math.max(0, 1 - burst * 5)
    visible: p > 0 && p < 1

    // anillo que se abre desde el borde
    Rectangle {
        anchors.centerIn: parent
        width: parent.width * (1.02 + 0.22 * pop.burst); height: pop.circle ? width : parent.height * (1.05 + 0.6 * pop.burst)
        radius: Math.min(width, height) / (pop.circle ? 2 : 2.4)
        color: "transparent"
        border.width: Math.max(1, 3 * (1 - pop.burst))
        border.color: Qt.alpha(pop.tint, 0.85 * (1 - pop.burst))
        visible: pop.burst > 0
    }
    // destello al reventar
    Rectangle {
        anchors.centerIn: parent
        width: parent.width; height: parent.height
        radius: pop.circle ? width / 2 : 16
        color: Qt.alpha("#ffffff", 0.35 * Math.max(0, 1 - pop.burst * 4))
        visible: pop.burst > 0
    }
    // gotitas: nacen en el borde y salen hacia fuera, frenan y caen
    Repeater {
        model: pop.drops
        Rectangle {
            required property int index
            readonly property real ang: index / pop.drops * Math.PI * 2 + 0.3 * Math.sin(index * 7.1)
            readonly property real sp: 0.7 + 0.5 * ((index * 0.618) % 1)
            readonly property real bx: Math.cos(ang) * pop.width / 2
            readonly property real by: Math.sin(ang) * pop.height / 2
            readonly property real tt: pop.burst
            readonly property real fly: (1 - Math.pow(1 - tt, 2)) * 70 * sp
            width: (3 + 4 * ((index * 0.37) % 1)) * (1 - 0.5 * tt); height: width; radius: width / 2
            x: pop.width / 2 + bx + Math.cos(ang) * fly - width / 2
            y: pop.height / 2 + by + Math.sin(ang) * fly * 0.6 + 60 * tt * tt - height / 2
            color: Qt.alpha(pop.tint, 0.35)
            border.width: 1; border.color: Qt.alpha("#e8fdff", 0.9)
            opacity: 1 - tt
            visible: pop.burst > 0
        }
    }
}
