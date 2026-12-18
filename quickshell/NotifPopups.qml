import QtQuick
import Quickshell
import Quickshell.Wayland

// AVISOS QUE SALTAN: Fede (FedeToast.qml), abajo a la derecha como el mensajero de los 2000;
// cada uno sube desde el borde de abajo. La ventana solo existe mientras hay alguno.
PanelWindow {
    id: win
    property var store: null
    property bool animate: true

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notif"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true; bottom: true }
    margins.top: 50
    implicitWidth: 350
    color: "transparent"
    mask: Region { x: list.x; y: list.y; width: list.width; height: list.height }   // fuera de las tarjetas, los clics pasan a la ventana de debajo

    Column {
        id: list
        x: 10; y: win.height - height - 14      // pegados abajo: el nuevo empuja a los demás hacia arriba
        width: win.width - 24
        spacing: 12
        // Al irse una tarjeta, las demás suben con el mismo muelle
        move: Transition { enabled: win.animate; Gota { property: "y"; epsilon: 0.1 } }

        Repeater {
            // ScriptModel compara listas: solo crea la tarjeta nueva y no rehace las demás
            model: ScriptModel { values: win.store.popups }

            FedeToast {
                id: card
                required property var modelData
                property string exit: ""     // "hide", "remove" u "open": qué hacer al acabar de irse
                width: list.width
                notif: modelData
                animate: win.animate
                onOpened: leave("open")
                onRemoved: leave("remove")
                function leave(how) {
                    if (exit !== "") return;
                    exit = how;
                    if (win.animate) outAnim.start(); else done();
                }
                function done() { win.store[exit](modelData); }

                // Sube desde el borde de abajo (como el aviso del mensajero) con el muelle Gota;
                // al irse, baja y se funde
                property real rise: win.animate ? 1 : 0          // 1 = abajo, fuera de la pantalla
                transform: Translate { y: card.rise * (card.height + 40) }
                opacity: win.animate ? 0 : 1
                Component.onCompleted: if (win.animate) inAnim.start()
                ParallelAnimation {
                    id: inAnim
                    Gota { target: card; property: "rise"; to: 0 }
                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: 220 }
                }
                SequentialAnimation {
                    id: outAnim
                    ScriptAction { script: inAnim.stop() }
                    ParallelAnimation {
                        NumberAnimation { target: card; property: "rise"; to: 1; duration: 200; easing.type: Easing.InOutCubic }
                        NumberAnimation { target: card; property: "opacity"; to: 0; duration: 200 }
                    }
                    ScriptAction { script: card.done() }
                }

                // Cuenta atrás; se para con el ratón encima y vuelve a empezar al salir
                Timer {
                    id: life
                    readonly property real secs: card.modelData ? win.store.seconds(card.modelData) : 0
                    interval: Math.max(1, secs) * 1000
                    running: secs > 0 && !card.hovered && card.exit === ""
                    onTriggered: card.leave("hide")
                }
                Connections {
                    target: card.modelData
                    function onBodyChanged() { if (life.running) life.restart(); }
                }
            }
        }
    }
}
