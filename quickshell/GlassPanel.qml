import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// PANEL DE CRISTAL que cae de la barra. Es la base de MediaPanel y CalendarPanel:
// aquí están la ventana, el marco, la animación "gota" y la forma de cerrarse
// (Esc, clic fuera u otro clic donde se abrió). Lo que pongas dentro es el contenido.
PanelWindow {
    id: win

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    property var barWindow: null // la barra: un clic en ella no cuenta como "fuera"
    property bool animate: true  // false en modo gaming: aparece sin animación
    property bool shown: false
    property real centerX: screen ? screen.width / 2 : 0   // punto de la barra del que cae
    property int panelWidth: 390
    property int panelHeight: 148
    default property alias content: panel.data

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    function icon(code) { return String.fromCodePoint(code); }

    // La ventana es más grande que el panel, para que quepan el rebote y el halo
    readonly property int pad: 25
    implicitWidth: panelWidth + pad * 2
    implicitHeight: panelHeight + 42

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore   // flota: no empuja las ventanas
    anchors { top: true; left: true }
    margins.top: 44
    // Centrado bajo su punto de origen, sin salirse de la pantalla
    margins.left: Math.round(Math.max(10 - pad, Math.min(centerX - implicitWidth / 2,
                                      (screen ? screen.width : 0) - implicitWidth + pad - 10)))
    color: "transparent"
    // Zona que recibe clics; el resto (transparente) los deja pasar. Con medidas fijas y no con
    // "item: panel": esa forma se queda con el tamaño del punto inicial y el panel no responde.
    mask: Region { x: win.pad; y: 12; width: win.panelWidth; height: win.panelHeight }

    Component.onCompleted: shown = true
    function close() {
        if (!shown) return;
        shown = false;
        closeTimer.start();
    }
    Timer { id: closeTimer; interval: win.animate ? 190 : 1; onTriggered: win.finished() }

    HyprlandFocusGrab {
        active: win.shown
        windows: win.barWindow ? [win, win.barWindow] : [win]
        onCleared: win.close()
    }

    component Halo: Rectangle {
        property real spread: 2
        anchors.fill: parent
        anchors.margins: -spread
        radius: parent.radius + spread
        color: "transparent"
        border.width: 1
        border.color: "#5900f2fe"
    }

    Rectangle {
        id: panel
        x: win.pad
        y: 12
        width: win.panelWidth
        height: win.panelHeight
        radius: 24
        border.width: 1
        border.color: "#bf00f2fe"
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#a603101c" }
            GradientStop { position: 0.6; color: "#a603101c" }
            GradientStop { position: 1.0; color: "#b3004a60" }
        }
        Halo { spread: 1 }
        Halo { spread: 3; border.color: "#1a00f2fe" }

        focus: true
        Keys.onEscapePressed: win.close()

        // Nace del sitio donde has hecho clic, se funde y rebota, como las ventanas
        property real grow: win.animate ? 0.05 : 1
        opacity: win.animate ? 0 : 1
        transform: Scale {
            origin.x: win.centerX - win.margins.left - win.pad
            xScale: panel.grow
            yScale: panel.grow
        }
        states: State {
            name: "open"; when: win.shown
            PropertyChanges { panel.grow: 1; panel.opacity: 1 }
        }
        transitions: [
            Transition { to: "open"; enabled: win.animate
                Gota { property: "grow" }
                NumberAnimation { property: "opacity"; duration: 200 }
            },
            // Cerrar: rápido y sin rebote
            Transition { from: "open"; enabled: win.animate
                NumberAnimation { property: "grow"; duration: 180; easing.type: Easing.InOutCubic }
                NumberAnimation { property: "opacity"; duration: 180 }
            }
        ]

        // Reflejo fino arriba, como en la barra
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 30; rightMargin: 30; topMargin: 1 }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#00ffffff" }
                GradientStop { position: 0.5; color: "#ccffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }
    }
}
