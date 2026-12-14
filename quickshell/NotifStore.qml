import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// CEREBRO DE LAS NOTIFICACIONES (sustituye a dunst)
//   Recibe los avisos de todas las apps y decide cuáles saltan en pantalla.
//   NotifPopups.qml dibuja los que saltan y NotifPanel.qml el historial.
//   El historial vive en memoria: se borra al cerrar sesión o reiniciar la barra.
Scope {
    id: store

    property bool gameMode: false   // jugando: nada salta, todo va al historial
    property bool dnd: false        // "no molestar": solo saltan los urgentes
    property bool panelOpen: false  // historial abierto: entran ahí directamente, sin saltar
    property int unread: 0          // lo que aún no has visto (puntito de la campana)

    readonly property int maxPopups: 4
    readonly property int maxHistory: 50

    // Historial, del más nuevo al más viejo
    readonly property var history: [...server.trackedNotifications.values].reverse()
    // Números (id) de los que están ahora en pantalla, y a qué hora llegó cada uno
    property var popupIds: []
    property var times: ({})
    readonly property var popups: history.filter(n => popupIds.includes(n.id))

    onPanelOpenChanged: if (panelOpen) { popupIds = []; unread = 0; }

    function show(n) {
        times[n.id] = new Date();
        timesChanged();
        if (panelOpen) return;
        unread++;
        if (gameMode || (dnd && n.urgency !== NotificationUrgency.Critical)) return;
        popupIds = popupIds.filter(i => i !== n.id).concat(n.id).slice(-maxPopups);
    }
    // Quita el aviso de la pantalla pero lo deja en el historial
    function hide(n) {
        if (!n) return;
        popupIds = popupIds.filter(i => i !== n.id);
        if (n.transient) n.expire();   // la app pidió que no se guardara
    }
    // Lo borra del todo
    function remove(n) { if (n) { hide(n); n.dismiss(); } }
    function clear() { [...server.trackedNotifications.values].forEach(n => n.dismiss()); popupIds = []; unread = 0; }
    // Clic en el aviso: la acción principal de la app (normalmente, abrir el mensaje)
    function open(n) {
        if (!n) return;
        const a = n.actions.find(a => a.identifier === "default");
        hide(n);
        if (a) a.invoke();
    }

    // Segundos en pantalla (0 = hasta que lo cierres). Manda lo que pida la app.
    function seconds(n) {
        if (n.urgency === NotificationUrgency.Critical) return 0;
        if (n.expireTimeout >= 0) return n.expireTimeout / 1000;   // viene en milisegundos
        return n.urgency === NotificationUrgency.Low ? 5 : 8;
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        // SEGURIDAD: el texto lo escriben otros (webs, mensajes). Sin formato, nadie
        // puede colar una imagen remota o un enlace disfrazado en un aviso.
        bodyMarkupSupported: false
        onNotification: (n) => {
            n.tracked = true;
            if (n.lastGeneration) return;   // ya estaba antes de recargar la barra
            store.show(n);
            const all = trackedNotifications.values;
            if (all.length > store.maxHistory) all[0].dismiss();
        }
    }

    // Si una app cambia un aviso que ya existe (p. ej. una descarga), vuelve a salir
    Instantiator {
        model: server.trackedNotifications
        delegate: Connections {
            required property var modelData
            target: modelData
            function onSummaryChanged() { store.show(modelData); }
            function onBodyChanged() { store.show(modelData); }
        }
    }
}
