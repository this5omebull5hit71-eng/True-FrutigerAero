import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

// BLOQUEO DE VERDAD con el fondo "ciudad y acuario de noche" (LockScene.qml) y lo de delante
// (LockFront.qml). Usa el protocolo de bloqueo de Wayland (WlSessionLock): mientras está
// bloqueado, Hyprland no enseña nada más. La contraseña la comprueba PAM con la misma
// configuración que hyprlock (/etc/pam.d/hyprlock → login), así que cuenta en faillock.
// Se abre con `quickshell ipc call bar lock`. Si Quickshell se cae bloqueado, Hyprland deja la
// pantalla bloqueada; con misc.allow_session_lock_restore (Theme.lua) basta volver a arrancar
// Quickshell (desde otra TTY: Ctrl+Alt+F3) y llamar otra vez a `lock`, o usar hyprlock.
Scope {
    id: root
    property bool animate: true
    property var player: null
    property real beat: 0
    property var vis: null              // Visualizer.qml (cava de fondo)
    signal done()

    property var fronts: []             // uno por pantalla

    // PRUEBA sin tocar la contraseña real ni faillock: QS_BLOQUEO_PRUEBA=permitir (acepta todo)
    // o =denegar (rechaza todo) usan pam-prueba/ en vez de /etc/pam.d, y el bloqueo se quita
    // solo a los 40 s por si algo falla.
    readonly property string testMode: Quickshell.env("QS_BLOQUEO_PRUEBA") ?? ""
    Timer { running: root.testMode !== ""; interval: 40000; onTriggered: lock.locked = false }

    PamContext {
        id: pam
        config: root.testMode !== "" ? root.testMode : "hyprlock"
        configDirectory: root.testMode !== "" ? Quickshell.shellPath("pam-prueba") : "/etc/pam.d"
        property string pending: ""
        onResponseRequiredChanged: {
            if (!responseRequired) return;
            respond(pending);
            pending = "";
        }
        onPamMessage: {
            // faillock y compañía avisan por aquí (p. ej. "cuenta bloqueada")
            if (messageIsError) root.fronts.forEach(f => f.messageFromPam(message));
        }
        onCompleted: result => {
            if (result === PamResult.Success) root.fronts.forEach(f => f.success());
            else root.fronts.forEach(f => f.fail(result === PamResult.MaxTries ? "Demasiados intentos" : "Contraseña incorrecta"));
        }
        onError: error => root.fronts.forEach(f => f.fail("Error de PAM: " + PamError.toString(error)))
    }

    function check(password) {
        if (pam.active) return;
        pam.pending = password;
        pam.start();
    }

    WlSessionLock {
        id: lock
        locked: true
        onLockedChanged: if (!locked) root.done()

        WlSessionLockSurface {
            color: "black"
            // Nace del negro (la pradera se va a negro antes de bloquear): espera dos fotogramas
            // a que el fondo quieto esté pintado y aparece en 0,8 s. En modo gaming, de golpe.
            Item {
                id: content
                anchors.fill: parent
                opacity: root.animate ? 0 : 1
                Timer { running: root.animate; interval: 60; onTriggered: content.opacity = 1 }
                Behavior on opacity { enabled: root.animate; NumberAnimation { duration: 800; easing.type: Easing.InOutQuad } }
                LockScene { id: scene; anchors.fill: parent; animate: root.animate; vis: root.vis; playing: !!root.player && root.player.isPlaying }
                LockFront {
                    id: front
                    anchors.fill: parent
                    scene: scene
                    player: root.player
                    beat: root.beat
                    Component.onCompleted: root.fronts = root.fronts.concat([front])
                    Component.onDestruction: root.fronts = root.fronts.filter(f => f !== front)
                    onSubmitted: password => root.check(password)
                    onOpened: lock.locked = false
                }
            }
        }
    }
}
