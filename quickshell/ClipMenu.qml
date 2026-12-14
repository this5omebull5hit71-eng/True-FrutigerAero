import QtQuick
import Quickshell
import Quickshell.Io

// HISTORIAL DEL PORTAPAPELES (Super + Shift + V). La burbuja está en BubbleMenu.qml.
//   Lo guarda cliphist (Startup.lua). Ojo: queda en ~/.cache/cliphist, sin cifrar.
BubbleMenu {
    id: clip
    promptIcon: 0xF014C
    placeholder: "Buscar en lo copiado…"
    emptyText: "Aún no has copiado nada"
    startIndex: 1                // la 0 es "Borrar todo": que un Enter rápido no la pise

    property var lines: []       // cada una: "número<tab>texto"
    property bool sure: false    // borrar pide un segundo Enter

    Process {
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector { onStreamFinished: clip.lines = this.text.split("\n").filter(l => l !== "") }
    }
    onQueryChanged: sure = false
    items: {
        const q = query.trim().toLowerCase();
        const rows = lines.map(l => ({ line: l, text: l.slice(l.indexOf("\t") + 1).trim(), glyph: 0xF014C }))
            .map(r => r.text.startsWith("[[ binary data") ? Object.assign(r, { glyph: 0xF02E9, text: "Imagen · " + r.text.replace(/\[\[ binary data |\]\]/g, "").trim() }) : r)
            .filter(r => q === "" || r.text.toLowerCase().includes(q));
        if (q === "" && lines.length > 0)
            rows.unshift({ wipe: true, warn: true, glyph: 0xF01B4, text: sure ? "¿Seguro? Pulsa otra vez para borrarlo todo" : "Borrar todo el historial" });
        return rows;
    }
    onAccepted: (item) => {
        if (item.wipe && !sure) { startIndex = 0; sure = true; return; }
        if (item.wipe) Quickshell.execDetached(["cliphist", "wipe"]);
        // El texto va como argumento ($1), nunca dentro del comando: así no se puede ejecutar
        else Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", item.line]);
        close();
    }
}
