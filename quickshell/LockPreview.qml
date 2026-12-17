import QtQuick
import Quickshell
import Quickshell.Wayland

// VISTA PREVIA del fondo del bloqueo (LockScene.qml) en una ventana normal, sin bloquear
// nada: para probarlo y ajustarlo. Se abre y cierra con `quickshell ipc call bar lockpreview`;
// Esc o clic también la cierran.
PanelWindow {
    id: win
    signal finished()
    property bool animate: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-pradera"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "black"

    LockScene { anchors.fill: parent; animate: win.animate }
    MouseArea { anchors.fill: parent; onClicked: win.finished() }
    Item { focus: true; Keys.onEscapePressed: win.finished() }
}
