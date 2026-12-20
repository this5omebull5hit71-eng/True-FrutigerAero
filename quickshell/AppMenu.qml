import QtQuick
import Quickshell
import Quickshell.Io

// BUSCADOR DE APPS (Super + D). La burbuja está en BubbleMenu.qml.
//   Cada app es una burbuja (AppCluster.qml). Salen primero las que más abres. El conteo se guarda en ~/.local/state/quickshell;
//   la primera vez se copia el que ya tenía rofi.
BubbleMenu {
    id: apps
    promptIcon: 0xF003B
    emptyText: "Ninguna app se llama así"
    glass: true           // el contenedor, del mismo cristal que las burbujas
    customView: Component { AppCluster { menu: apps } }   // burbujas en vez de lista

    property var uses: ({})      // "firefox" -> veces abierta
    FileView {
        id: usesFile
        path: Quickshell.statePath("apps.json")
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: rofiFile
        path: Quickshell.env("HOME") + "/.cache/rofi3.druncache"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: {
        let u = null;
        try { u = JSON.parse(usesFile.text()); } catch (e) {}
        if (!u) {
            u = {};
            // rofi: una línea por app, "58 Terraria.desktop"
            for (const l of (rofiFile.text() || "").split("\n")) {
                const m = l.match(/^(\d+) (.+)\.desktop$/);
                if (m) u[m[2]] = parseInt(m[1]);
            }
        }
        uses = u;
    }

    // Sin tildes ni mayúsculas: "musica" encuentra "Música"
    function plain(s) { return (s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase(); }
    // Cuanto más bajo, mejor: empieza por / palabra que empieza por / contiene / palabra clave
    function rank(e, q) {
        const n = plain(e.name);
        if (n.startsWith(q)) return 0;
        if (n.includes(" " + q)) return 1;
        if (n.includes(q)) return 2;
        if (plain(e.genericName + " " + e.keywords.join(" ")).includes(q)) return 3;
        return -1;
    }
    items: {
        const q = plain(query.trim());
        return DesktopEntries.applications.values
            .map(e => ({ entry: e, text: e.name, icon: Quickshell.iconPath(e.icon, true), score: q === "" ? 0 : rank(e, q), used: uses[e.id] || 0 }))
            .filter(i => i.score >= 0)
            .sort((a, b) => a.score - b.score || b.used - a.used || a.text.localeCompare(b.text));
    }
    onAccepted: (item) => {
        const e = item.entry;
        const u = Object.assign({}, uses);
        u[e.id] = (u[e.id] || 0) + 1;
        usesFile.setText(JSON.stringify(u));
        // Los programas de terminal (btop, nvim...) necesitan una ventana de kitty
        if (e.runInTerminal) Quickshell.execDetached(["kitty"].concat(e.command));
        else e.execute();
        close();
    }
}
