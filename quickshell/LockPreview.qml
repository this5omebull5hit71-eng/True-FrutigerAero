import QtQuick
import Quickshell
import Quickshell.Wayland

// VISTA PREVIA del fondo del bloqueo (LockScene.qml) en una ventana normal, sin bloquear
// nada: para probarlo y ajustarlo. Se abre y cierra con `quickshell ipc call bar lockpreview`;
// Esc la cierra, y Enter con cualquier contraseña (sin comprobarla).
PanelWindow {
    id: win
    signal finished()
    property bool animate: true
    property var player: null
    property real beat: 0
    property var vis: null
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-pradera"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "black"

    LockScene { id: scene; anchors.fill: parent; animate: win.animate; vis: win.vis; playing: !!win.player && win.player.isPlaying }
    // Delante: hora, clima, contraseña... En la vista previa cualquier contraseña "abre".
    LockFront {
        anchors.fill: parent
        scene: scene
        player: win.player
        beat: win.beat
        id: front
        onSubmitted: front.success()         // la vista previa no comprueba nada
        onOpened: win.finished()
        onCancelled: win.finished()
    }
}
