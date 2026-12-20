import QtQuick
import Quickshell
import Quickshell.Wayland

// CAVA EN EL ESCRITORIO (pedido por el usuario, como en el bloqueo): con música, las barras
// grandes de cristal sobre el fondo, detrás de las ventanas. Mismos datos que la barra
// (Visualizer.qml) y mismo shader que el bloqueo, sin otro cava. shell.qml solo lo tiene vivo
// con música y el escritorio a la vista (sin ventanas, o solo flotantes): si no, no gasta.
PanelWindow {
    id: win
    property var vis: null
    property bool on: true       // false = se funde y avisa con `finished`
    signal finished()

    // AJUSTES
    property real part: 0.28     // cuánto de la pantalla pueden subir (0.46 le pareció mucho)
    property real strength: 0.95 // opacidad

    WlrLayershell.layer: WlrLayer.Bottom          // encima del fondo, debajo de las ventanas
    WlrLayershell.namespace: "quickshell-cava"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; bottom: true }
    implicitHeight: Math.round((screen ? screen.height : 768) * part)
    color: "transparent"
    mask: Region {}                               // los clics pasan

    // El shader del bloqueo pide una máscara de cielo: aquí, todo es cielo
    Rectangle { id: white; width: 4; height: 4; color: "#ffffff" }
    ShaderEffectSource { id: allSky; sourceItem: white; hideSource: true; live: false; width: 1; height: 1; visible: false }

    ShaderEffect {
        id: fx
        readonly property var v: win.vis ? win.vis.bars : null
        readonly property vector4d none: Qt.vector4d(0, 0, 0, 0)
        anchors.fill: parent
        property real shown: 0
        Component.onCompleted: shown = Qt.binding(() => win.on ? 1 : 0)
        Behavior on shown { NumberAnimation { duration: win.on ? 700 : 260; onRunningChanged: if (!running && !win.on) win.finished() } }
        opacity: shown * win.strength
        property var sky: allSky
        property real count: win.vis ? win.vis.side : 14
        property size size: Qt.size(width, height)
        property real vfrac: 1
        property real maxH: height - 40
        property real neon: 1
        property real phase: v ? v.phase : 1
        property vector4d a0: v ? v.a0 : none
        property vector4d a1: v ? v.a1 : none
        property vector4d a2: v ? v.a2 : none
        property vector4d a3: v ? v.a3 : none
        property vector4d b0: v ? v.b0 : none
        property vector4d b1: v ? v.b1 : none
        property vector4d b2: v ? v.b2 : none
        property vector4d b3: v ? v.b3 : none
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockcava.frag.qsb")
    }
}
