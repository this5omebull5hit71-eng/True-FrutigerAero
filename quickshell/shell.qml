import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Widgets

PanelWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Top
    // El blur lo pone Hyprland con hl.layer_rule (hypr/WindowRules.lua) usando este nombre
    WlrLayershell.namespace: "quickshell"

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 52
    color: "transparent"

    // Fuente única: JetBrains Mono + iconos Nerd Font
    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property string numFam: "Cantarell"   // números de los workspaces: letra redondeada
    function icon(code) { return String.fromCodePoint(code); }

    // MODO GAMING: lo activa hypr/scripts/gamemode.sh con
    //   quickshell ipc call bar gamemode true|false
    // Pausa cava y las animaciones para que la barra no gaste mientras juegas.
    property bool gameMode: false
    IpcHandler {
        function power(): void { root.openPowerMenu(); }   // abre o cierra el menú de apagar (no apaga nada)
        target: "bar"
        function gamemode(on: bool): void { root.gameMode = on; }
        // Modo lectura: lo llama hypr/scripts/lectura.sh (ver Paleta.qml)
        function reading(on: bool, kelvin: int): void { Paleta.warmth = kelvin; Paleta.reading = on; }
        // Las luciérnagas (Fireflies.qml). "si" = ellas llevan el cambio y llamarán al guion.
        function fireflies(kelvin: int): string { return root.startFireflies(kelvin); }
        function lightGo(): void { if (flyLoader.item) flyLoader.item.lightGo(); }
        // Abre o cierra el panel del reproductor: quickshell ipc call bar media
        function media(): void { root.toggleMedia(); }
        // Lo mismo con el calendario
        function calendar(): void { root.toggleCalendar(); }
        // Historial de avisos
        function notifs(): void { root.toggleNotifs(); }
        // Bandeja de apps
        function tray(): void { if (root.trayItems.length) root.togglePanel(trayLoader); }
        // Navegador, con la burbuja del mundo
        function browser(): void { root.openBrowser(); }
        // Vista previa del fondo del bloqueo (LockScene.qml), sin bloquear nada
        function lockpreview(): void { lockPreviewLoader.active = !lockPreviewLoader.active; }
        function lock(): void { lockLoader.active = true; }
        // Música (el reproductor que muestra la barra): las teclas multimedia de Keybinds.lua,
        // que también funcionan con la pantalla bloqueada
        function playPause(): void { if (root.player) root.player.togglePlaying(); }
        function next(): void { if (root.player) root.player.next(); }
        function previous(): void { if (root.player) root.player.previous(); }
    }

    // Flotación del workspace activo y rebote de colisión (se apagan en modo gaming)
    property bool ambientMotion: !root.gameMode

    // ========================================================
    // ESTILO "DARK AERO · SOLO CIAN" (variante C de las maquetas)
    // Colores en QML: #AARRGGBB (la transparencia va DELANTE, al revés que en CSS)
    // ========================================================
    readonly property color neon: Paleta.c("#00f2fe")

    // Halo de neón "falso": un anillo fino alrededor del padre.
    // Dos anillos (cerca y lejos, cada vez más transparentes) imitan el brillo
    // sin efectos de desenfoque, así casi no gasta GPU.
    component Halo: Rectangle {
        property real spread: 2
        anchors.fill: parent
        anchors.margins: -spread
        radius: parent.radius + spread
        color: "transparent"
        border.width: 1
        border.color: Paleta.c("#5900f2fe")
    }

    // CÁPSULA DE CRISTAL
    //  - fondo oscuro muy transparente (~30 %): lo que se ve es tu fondo con blur de Hyprland
    //  - brillo cian que sube desde abajo (canto iluminado)
    //  - borde neón + halo exterior
    //  - reflejo: una línea fina arriba, en vez del velo blanco grande
    component GlassCapsule: Rectangle {
        id: cap
        implicitHeight: 40
        // La onda del botón de encendido la empuja y la hunde un poco (ver "GOTA GRANDE")
        transform: Translate { x: root.slamX(cap); y: root.slamY(cap) }
        radius: height / 2
        gradient: Gradient {
            GradientStop { position: 0.0;  color: Paleta.c("#4d03101c") }
            GradientStop { position: 0.6;  color: Paleta.c("#4d03101c") }
            GradientStop { position: 1.0;  color: Paleta.c("#6600a0c8") }
        }
        border.width: 1
        border.color: Paleta.c("#bf00f2fe")

        Halo { spread: 1; border.color: Paleta.c("#5900f2fe") }
        Halo { spread: 3; border.color: Paleta.c("#1a00f2fe") }

        // Reflejo especular: línea blanca que se desvanece hacia los lados
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 16; topMargin: 1 }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Paleta.c("#00ffffff") }
                GradientStop { position: 0.5; color: Paleta.c("#ccffffff") }
                GradientStop { position: 1.0; color: Paleta.c("#00ffffff") }
            }
        }
    }

    // ========================================================
    // DATOS REALES (todo por eventos, sin sondeo ni procesos extra)
    // ========================================================

    // --- Reloj: SystemClock solo avisa cuando cambia el minuto ---
    SystemClock { id: sysClock; precision: SystemClock.Minutes }

    // --- Volumen (PipeWire) ---
    property PwNode sink: Pipewire.defaultAudioSink
    // Sin el tracker, las propiedades de audio del nodo no se rellenan
    PwObjectTracker { objects: [root.sink] }
    // ¿Hay alguna app con sonido abierto? Solo entonces corre cava: escuchando siempre, no dejaba
    // descansar la tarjeta de sonido. Al callar espera un poco, por si es un hueco entre canciones.
    readonly property bool soundNow: Pipewire.nodes.values.some(n => n.type === PwNodeType.AudioOutStream)
    property bool soundOn: false
    onSoundNowChanged: if (soundNow) { soundRest.stop(); soundOn = true; } else soundRest.restart()
    Timer { id: soundRest; interval: 4000; onTriggered: root.soundOn = false }
    property int volPct: sink && sink.audio ? Math.round(sink.audio.volume * 100) : -1
    property bool volMuted: sink && sink.audio ? sink.audio.muted : false
    property string volIcon: {
        if (volMuted || volPct === 0) return icon(0xF075F);   // altavoz tachado
        if (volPct < 34) return icon(0xF057F);                 // bajo
        if (volPct < 67) return icon(0xF0580);                 // medio
        return icon(0xF057E);                                  // alto
    }
    // Scroll sobre el altavoz. 120 de delta = 5 %, igual que el brillo. Tope: 100 %.
    property real volAccum: 0
    function scrollVolume(delta) {
        if (volPct < 0) return;
        volAccum += delta / 24;
        const step = Math.trunc(volAccum);
        if (step === 0) return;
        volAccum -= step;
        sink.audio.volume = Math.max(0, Math.min(100, volPct + step)) / 100;
    }
    property string volText: volPct < 0 ? "--" : (volMuted ? "Mute" : volPct + "%")

    // --- Brillo de pantalla (intel_backlight) ---
    // Se LEE vigilando el archivo del kernel (sin sondeo) y se CAMBIA con
    // brightnessctl, porque ese archivo solo lo puede escribir root.
    readonly property string briDir: "/sys/class/backlight/intel_backlight/"
    readonly property int briMin: 5        // % mínimo: evita dejar la pantalla en negro
    property int briPct: -1                // % que se muestra (-1 = sin datos)
    property int briSent: -1               // último % enviado a brightnessctl
    property real briAccum: 0              // scroll acumulado que aún no llega al 1 %

    FileView { id: briMaxFile; path: root.briDir + "max_brightness"; blockLoading: true }
    FileView {
        id: briFile
        path: root.briDir + "brightness"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readBrightness()
    }
    function readBrightness() {
        // Mientras haces scroll manda el valor local; si no, el número saltaría
        if (briProc.running) return;
        const max = parseInt(briMaxFile.text());
        const cur = parseInt(briFile.text());
        if (max > 0 && !isNaN(cur)) briPct = Math.round(cur * 100 / max);
    }

    // Un solo proceso a la vez: si sigues haciendo scroll, al terminar envía el último valor
    Process {
        id: briProc
        onExited: {
            if (root.briPct !== root.briSent) root.sendBrightness();
            else briFile.reload();
        }
    }
    function sendBrightness() {
        if (briProc.running) return;
        briSent = briPct;
        briProc.command = ["brightnessctl", "-q", "-d", "intel_backlight", "set", briPct + "%"];
        briProc.running = true;
    }
    // delta: 120 = una muesca de ratón = 5 %. El touchpad manda deltas pequeños y se suman.
    function scrollBrightness(delta) {
        if (briPct < 0) return;
        briAccum += delta / 24;
        const step = Math.trunc(briAccum);
        if (step === 0) return;
        briAccum -= step;
        const next = Math.max(briMin, Math.min(100, briPct + step));
        if (next === briPct) return;
        briPct = next;
        sendBrightness();
    }
    property string briIcon: icon(briPct < 34 ? 0xF00DE : (briPct < 67 ? 0xF00DF : 0xF00E0))

    // --- Indicador de volumen y brillo (Osd.qml): la gota que se llena ---
    // Salta con cualquier cambio. El valor anterior en -1 = la barra acaba de arrancar: no salta.
    property int oldVol: -1
    property int oldBri: -1
    property bool oldMuted: false
    property string osdKind: "vol"
    property int osdFrom: 0
    function showOsd(kind, from) {
        // Con el ratón sobre ese icono de la barra no hace falta: ya estás viendo el número
        if ((kind === "vol" ? volMouse : briMouse).containsMouse) return;
        if (osdLoader.active && osdKind === kind) { osdLoader.item.revive(); return; }
        osdLoader.active = false;      // pasa de volumen a brillo: gota nueva
        osdKind = kind; osdFrom = from;
        osdLoader.active = true;
    }
    onVolPctChanged: { if (oldVol >= 0 && volPct >= 0) showOsd("vol", oldMuted ? 0 : oldVol); oldVol = volPct; }
    onVolMutedChanged: { if (oldVol >= 0 && volPct >= 0) showOsd("vol", oldMuted ? 0 : volPct); oldMuted = volMuted; }
    onBriPctChanged: { if (oldBri >= 0 && briPct >= 0) showOsd("bri", oldBri); oldBri = briPct; }
    LazyLoader {
        id: osdLoader
        Osd {
            animate: root.ambientMotion
            glyph: root.osdKind === "vol" ? root.volIcon : root.briIcon
            value: root.osdKind === "vol" ? root.volPct : root.briPct
            off: root.osdKind === "vol" && root.volMuted
            world: root.osdKind === "bri"
            from: root.osdFrom
            onFinished: Qt.callLater(() => { if (!osdLoader.item || !osdLoader.item.shown) osdLoader.active = false; })
        }
    }

    // --- Menú de apagado: la pradera (Meadow.qml). wlogout/ queda de reserva, sin uso. ---
    // Solo existe mientras está abierto: cerrado no gasta nada.
    function openPowerMenu() {
        if (meadowLoader.active) { meadowLoader.item.close(); return; }   // otro clic lo cierra
        if (slamClock.running) return;            // ya viene de camino
        if (!ambientMotion) { launchPowerMenu(); return; }
        powerLaunched = false;
        slamClock.restart();
    }
    function launchPowerMenu() { meadowLoader.active = true; }
    // Bloqueo de verdad (Lock.qml): `quickshell ipc call bar lock`
    LazyLoader {
        id: lockLoader
        Lock {
            animate: root.ambientMotion
            player: root.player
            beat: cavaRow.level
            vis: cavaRow
            onDone: Qt.callLater(() => lockLoader.active = false)
        }
    }
    LazyLoader {
        id: lockPreviewLoader
        LockPreview {
            animate: root.ambientMotion
            player: root.player
            beat: cavaRow.level
            vis: cavaRow
            onFinished: Qt.callLater(() => lockPreviewLoader.active = false)
        }
    }
    LazyLoader {
        id: meadowLoader
        Meadow {
            animate: root.ambientMotion
            onFinished: Qt.callLater(() => meadowLoader.active = false)
        }
    }

    // ========================================================
    // GOTA GRANDE (botón de encendido, idea del usuario): una gota grande cae sobre el botón,
    // lo aplasta, salen anillos y la onda recorre la barra hacia la izquierda: cada cápsula
    // se aparta y vuelve con rebote, como los números de los workspaces. Luego sale la pradera (Meadow.qml).
    // Un solo reloj (slamMs); cada cápsula lee la misma curva más tarde según su distancia.
    // ========================================================
    property real slamMs: 9999
    property bool powerLaunched: false
    NumberAnimation { id: slamClock; target: root; property: "slamMs"; from: 0; to: 1700; duration: 1700 }
    onSlamMsChanged: if (!powerLaunched && slamMs >= slamOpen && slamMs < 9999) { powerLaunched = true; launchPowerMenu(); }
    // AJUSTES
    readonly property int slamOpen: 540      // ms hasta abrir la pradera (deja ver la onda)
    readonly property real slamSpeed: 0.24   // ms de retraso por px de distancia al botón
    readonly property real slamPush: 16      // px que se aparta la cápsula más cercana
    function slamHump(ms, peak) { const x = ms / peak; return x <= 0 ? 0 : x * x * Math.exp(2 * (1 - x)); }
    // Ida, vuelta pasándose un poco y un segundo rebote pequeño
    function slamBump(ms) { return slamHump(ms, 170) - 0.32 * slamHump(ms - 360, 150) + 0.1 * slamHump(ms - 620, 140); }
    function slamDist(item) { return Math.max(0, powerCapsule.mapToItem(null, 20, 0).x - item.mapToItem(null, item.width / 2, 0).x); }
    function slamX(item) {
        if (slamMs > 1700 || item === powerCapsule) return 0;
        const d = slamDist(item);
        return -(slamPush * Math.exp(-d / 900) + 3) * slamBump(slamMs - 60 - d * slamSpeed);
    }
    function slamY(item) {
        if (slamMs > 1700 || item === powerCapsule) return 0;
        return 2.5 * slamBump(slamMs - 40 - slamDist(item) * slamSpeed);
    }
    // El botón: se aplasta al recibir la gota y tiembla como gelatina
    readonly property real slamSquash: slamMs > 1700 ? 0 : 0.3 * Math.exp(-slamMs / 170) * Math.sin(slamMs / 1000 * 24) * Math.min(1, slamMs / 40)

    // --- Reproductor (MPRIS): el que esté sonando; si ninguno suena, el último que sonó ---
    // (sin recordarlo, al pausar una canción la barra saltaba a otro reproductor abierto)
    property var playingNow: Mpris.players.values.find(p => p.isPlaying) ?? null
    property var lastPlayer: null
    onPlayingNowChanged: if (playingNow) lastPlayer = playingNow
    property var player: {
        const ps = Mpris.players.values;
        return playingNow ?? (ps.includes(lastPlayer) ? lastPlayer : (ps[0] ?? null));
    }
    property string trackText: {
        if (!player) return icon(0xF0388) + "  Sin reproducción";
        const artist = player.trackArtist ? player.trackArtist + " - " : "";
        return icon(player.isPlaying ? 0xF040A : 0xF03E4) + "  " + artist + (player.trackTitle || "Sin título");
    }

    // --- Red (NetworkManager vía Quickshell.Networking) ---
    property var wifiDev: {
        const ds = Networking.devices.values;
        for (let i = 0; i < ds.length; i++)
            if (ds[i].type === DeviceType.Wifi) return ds[i];
        return null;
    }
    property bool wiredUp: {
        const ds = Networking.devices.values;
        for (let i = 0; i < ds.length; i++)
            if (ds[i].type === DeviceType.Wired && ds[i].connected) return true;
        return false;
    }
    property var wifiNet: {
        if (!wifiDev) return null;
        const ns = wifiDev.networks.values;
        for (let i = 0; i < ns.length; i++)
            if (ns[i].connected) return ns[i];
        return null;
    }
    property string netIcon: {
        if (wiredUp) return icon(0xF0200);                          // cable
        if (!Networking.wifiEnabled || !wifiNet) return icon(0xF092D); // WiFi apagado
        const s = wifiNet.signalStrength;                           // 0..1
        if (s < 0.25) return icon(0xF091F);
        if (s < 0.5)  return icon(0xF0922);
        if (s < 0.75) return icon(0xF0925);
        return icon(0xF0928);
    }
    property string netText: {
        if (wiredUp) return "Ethernet";
        if (!Networking.wifiEnabled) return "Off";
        return wifiNet ? wifiNet.name : "--";
    }

    // --- Workspaces: 1-5 siempre, y del 6 al 9 solo si existen ---
    property var wsIds: {
        const ids = [1, 2, 3, 4, 5];
        const ws = Hyprland.workspaces.values;
        for (let i = 0; i < ws.length; i++)
            if (ws[i].id > 5 && ws[i].id <= 9) ids.push(ws[i].id);
        return ids.sort((a, b) => a - b);
    }
    // Workspaces con al menos una ventana (para el puntito)
    property var wsOccupied: {
        const o = {};
        const ws = Hyprland.workspaces.values;
        for (let i = 0; i < ws.length; i++)
            if (ws[i].toplevels.values.length > 0) o[ws[i].id] = true;
        return o;
    }

    // Apps abiertas en cada workspace: { número: [nombre de la app, ...] }, sin repetir.
    property var wsApps: {
        const o = {};
        for (const ws of Hyprland.workspaces.values) {
            const ids = ws.toplevels.values.map(t => t.wayland ? t.wayland.appId : "");
            o[ws.id] = ids.filter((id, i) => id && ids.indexOf(id) === i);
        }
        return o;
    }

    // ========================================================
    // MENÚ DE ATAJOS (Super + H) — el dibujo está en KeysMenu.qml
    // Solo existe mientras está abierto: cerrado no gasta memoria ni CPU.
    // Hyprland lo llama con hl.dsp.global("quickshell:keys")
    // ========================================================
    GlobalShortcut {
        name: "keys"
        description: "Menú de atajos"
        onPressed: {
            if (keysLoader.active) keysLoader.item.close();
            else keysLoader.active = true;
        }
    }
    LazyLoader {
        id: keysLoader
        KeysMenu {
            animate: root.ambientMotion
            onFinished: Qt.callLater(() => keysLoader.active = false)
        }
    }

    // ========================================================
    // BURBUJA: buscador de apps (Super + D) y portapapeles (Super + Shift + V)
    // La forma está en BubbleMenu.qml; los datos, en AppMenu.qml y ClipMenu.qml.
    // ========================================================
    function toggleBubble(loader, other) {
        if (other.active) other.item.close();
        if (loader.active) loader.item.close();
        else loader.active = true;
    }
    GlobalShortcut {
        name: "apps"
        description: "Buscador de apps"
        onPressed: root.toggleBubble(appLoader, clipLoader)
    }
    GlobalShortcut {
        name: "clipboard"
        description: "Historial de lo copiado"
        onPressed: root.toggleBubble(clipLoader, appLoader)
    }
    LazyLoader {
        id: appLoader
        AppMenu { animate: root.ambientMotion; onFinished: Qt.callLater(() => appLoader.active = false) }
    }
    LazyLoader {
        id: clipLoader
        ClipMenu { animate: root.ambientMotion; onFinished: Qt.callLater(() => clipLoader.active = false) }
    }

    // ========================================================
    // CAPTURAS (Super + Shift + S / Impr Pant) — el dibujo está en ShotMenu.qml
    // ========================================================
    function startShot(whole) {
        if (shotLoader.active) {
            if (shotLoader.item.selecting) { shotLoader.item.cancel(); return; }
            shotLoader.active = false;   // quita la tarjeta anterior antes de la foto nueva
        }
        shotDelay.whole = whole;
        shotDelay.restart();
    }
    Timer {
        id: shotDelay
        property bool whole: false
        interval: 50
        onTriggered: shotLoader.active = true
    }
    GlobalShortcut {
        name: "shot"
        description: "Capturar una ventana o una zona"
        onPressed: root.startShot(false)
    }
    GlobalShortcut {
        name: "shotfull"
        description: "Capturar toda la pantalla"
        onPressed: root.startShot(true)
    }
    LazyLoader {
        id: shotLoader
        ShotMenu {
            animate: root.ambientMotion
            wholeScreen: shotDelay.whole
            onFinished: Qt.callLater(() => shotLoader.active = false)
        }
    }

    // ========================================================
    // PANEL DEL REPRODUCTOR — el dibujo está en MediaPanel.qml
    // Como el menú de atajos: cerrado no existe.
    // ========================================================
    // Un panel a la vez: abrir uno cierra los otros
    function togglePanel(loader) {
        for (const l of [mediaLoader, calLoader, notifLoader, trayLoader])
            if (l !== loader && l.active) l.item.close();
        if (loader.active) loader.item.close();
        else loader.active = true;
    }
    function toggleMedia() { togglePanel(mediaLoader); }
    function toggleCalendar() { togglePanel(calLoader); }
    function toggleNotifs() { togglePanel(notifLoader); }
    LazyLoader {
        id: mediaLoader
        MediaPanel {
            player: root.player
            beat: cavaRow.level
            barWindow: root
            animate: root.ambientMotion
            onFinished: Qt.callLater(() => mediaLoader.active = false)
        }
    }

    // CALENDARIO (clic en la fecha) — el dibujo está en CalendarPanel.qml
    LazyLoader {
        id: calLoader
        CalendarPanel {
            today: sysClock.date
            barWindow: root
            animate: root.ambientMotion
            centerX: clockPill.mapToItem(null, clockPill.width / 2, 0).x
            mouth: clockPill.width / 2 - clockPill.radius   // la cascada sale solo del tramo recto del borde
            pillUp: 0                                      // la hora es una cápsula entera: su línea es la de la barra
            onFinished: Qt.callLater(() => calLoader.active = false)
        }
    }

    // ========================================================
    // NOTIFICACIONES — NotifStore (datos), NotifPopups (los que saltan),
    // NotifPanel (historial) y NotifCard (la tarjeta)
    // ========================================================
    NotifStore { id: notifs; gameMode: root.gameMode; panelOpen: notifLoader.active }
    LazyLoader {
        active: notifs.popups.length > 0
        NotifPopups { store: notifs; animate: root.ambientMotion }
    }
    LazyLoader {
        id: notifLoader
        NotifPanel {
            store: notifs
            now: sysClock.date
            animate: root.ambientMotion
            centerX: bellMouse.mapToItem(null, bellMouse.width / 2, 0).x
            onFinished: Qt.callLater(() => notifLoader.active = false)
        }
    }

    // ========================================================
    // LUCIÉRNAGAS del modo lectura (Fireflies.qml): solo existen mientras dura el paso (~2,5 s)
    // ========================================================
    property bool flyBook: true       // el libro espera a que lleguen
    property bool flyAgain: false     // Super+N otra vez a mitad de camino: se cambia al acabar
    function readScript(step) { Quickshell.execDetached([Quickshell.env("HOME") + "/True-Frutiger-Glass/hypr/scripts/lectura.sh"].concat(step ? [step] : [])); }
    function startFireflies(kelvin) {
        if (!ambientMotion || lockLoader.active) return "no";
        if (flyLoader.active) { flyAgain = !flyAgain; return "si"; }
        flyLoader.entering = !Paleta.reading;
        flyLoader.kelvin = kelvin;
        flyLoader.active = true;
        return "si";
    }
    LazyLoader {
        id: flyLoader
        property bool entering: true
        property int kelvin: 4200
        Fireflies {
            screen: root.screen
            entering: flyLoader.entering
            kelvin: flyLoader.kelvin
            barTop: aiCapsule.mapToItem(null, 0, 0).y
            barH: aiCapsule.height
            // El libro va siempre pegado a la izquierda de la red: su sitio se sabe antes de que salga
            book: Qt.point(netMouse.mapToItem(null, 0, 0).x - 8 - 19, barTop + barH / 2)
            caps: {
                const out = [];
                for (const c of [aiCapsule, wsCapsule, clockPill, mediaCapsule, sysCapsule, powerCapsule]) out.push(c.mapToItem(null, 0, 0).x, c.width);
                return out;
            }
            onBegin: { if (entering) root.flyBook = false; root.readScript("ya"); }
            onWarmUp: root.readScript("luz")
            onArrive: root.flyBook = true
            onFinished: Qt.callLater(() => {
                root.flyBook = true;
                flyLoader.active = false;
                if (root.flyAgain) { root.flyAgain = false; root.readScript(""); }
            })
        }
    }

    // ========================================================
    // CAVA EN EL ESCRITORIO (DesktopCava.qml): con música y el escritorio a la vista, es decir,
    // sin ventanas en el workspace o solo flotantes. Tapado no se vería y gastaría igual.
    // ========================================================
    readonly property var deskWins: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.toplevels.values : []
    onDeskWinsChanged: Hyprland.refreshToplevels()      // para saber cuáles flotan
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name === "changefloatingmode") Hyprland.refreshToplevels(); }
    }
    readonly property bool deskCava: ambientMotion && !Paleta.reading && playingNow !== null && !lockLoader.active
        && deskWins.every(t => t.lastIpcObject && t.lastIpcObject.floating === true)
    onDeskCavaChanged: if (deskCava) deskCavaLoader.active = true
    LazyLoader {
        id: deskCavaLoader
        DesktopCava {
            vis: cavaRow
            on: root.deskCava
            onFinished: Qt.callLater(() => { if (!root.deskCava) deskCavaLoader.active = false; })
        }
    }

    // ========================================================
    // BANDEJA DE APPS (TrayCluster.qml): las que siguen abiertas sin ventana. Las que se declaran
    // ocultas ("Passive") no salen, ni la de blueman (solo existe con su ventana abierta), ni la
    // de waywallen (es el fondo animado: estaría siempre).
    // ========================================================
    readonly property var trayItems: SystemTray.items.values.filter(i => i.status !== Status.Passive && !/blueman|waywallen/i.test(i.id))
    LazyLoader {
        id: trayLoader
        TrayCluster {
            items: root.trayItems
            barWindow: root
            animate: root.ambientMotion
            centerX: trayMouse.mapToItem(null, 19, 0).x
            onFinished: Qt.callLater(() => trayLoader.active = false)
        }
    }

    // ========================================================
    // BLUETOOTH (Quickshell.Bluetooth, por eventos). En este portátil, bloqueado por rfkill el
    // adaptador desaparece: por eso encender quita el bloqueo y espera a que vuelva.
    // ========================================================
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btOn: btAdapter !== null && btAdapter.enabled
    readonly property var btDevice: btOn ? (Bluetooth.devices.values.find(d => d.connected) ?? null) : null
    readonly property string btText: btProc.running ? "Encendiendo..." : !btOn ? "Bluetooth apagado" : !btDevice ? "Sin conectar"
        : btDevice.name + (btDevice.batteryAvailable ? "  " + Math.round(btDevice.battery * 100) + "%" : "")
    function setBluetooth(on) {
        if (!on) { if (btAdapter) btAdapter.enabled = false; }
        else if (!btProc.running) btProc.running = true;
    }
    Process {
        id: btProc
        command: ["sh", "-c", "rfkill unblock bluetooth; for i in 1 2 3 4 5 6 7 8 9 10; do timeout 2 bluetoothctl power on 2>&1 | grep -q succeeded && exit; sleep 0.4; done"]
    }

    // ========================================================
    // APPS FLOTANTES QUE ABRE LA BARRA (btop, pavucontrol, nmtui)
    // Una sola ventana de cada una: si ya está delante, otro clic la cierra; si está
    // en otro workspace, la trae. Tamaño y foco: hypr/WindowRules.lua ("barra-...").
    // ========================================================
    // fromX = punto de la barra del que cae la gota (AppDrop.qml); sin él, se abre sin más
    function toggleApp(appId, command, fromX, lead) {
        const t = Hyprland.toplevels.values.find(t => t.wayland && t.wayland.appId === appId);
        const ws = Hyprland.focusedWorkspace;
        if (!t) launchApp(appId, command, fromX, lead);
        else if (!ws || (t.workspace && t.workspace.id === ws.id)) t.wayland.close();
        else Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + ws.id + ', window = "address:0x' + t.address + '" })');
    }
    property var appDrop: ({})   // { id, command, x } de la gota que va por el aire
    function launchApp(appId, command, fromX, lead) {
        if (appDropLoader.active && appDrop.id === appId) return;   // ya viene de camino
        if (!ambientMotion || fromX === undefined || appDropLoader.active) { Quickshell.execDetached(command); return; }
        appDrop = { id: appId, command: command, x: fromX, lead: lead || 0.25 };
        appDropLoader.active = true;
    }
    LazyLoader {
        id: appDropLoader
        AppDrop {
            appId: root.appDrop.id
            fromX: root.appDrop.x
            lead: root.appDrop.lead
            onLaunch: Quickshell.execDetached(root.appDrop.command)
            onFinished: Qt.callLater(() => appDropLoader.active = false)
        }
    }
    // NAVEGADOR (Super + B, Keybinds.lua): burbuja con un mundo (WebBubble.qml). Siempre abre una
    // ventana nueva, como antes. Pulsado dos veces seguidas, la segunda se ignora: ya viene.
    // Para probar con otro perfil: QS_NAVEGADOR="orden completa" quickshell
    readonly property var webCommand: Quickshell.env("QS_NAVEGADOR") ? ["sh", "-c", Quickshell.env("QS_NAVEGADOR")] : ["flatpak", "run", "app.zen_browser.zen"]
    function openBrowser() {
        if (webLoader.active) return;
        if (ambientMotion) webLoader.active = true;
        else Quickshell.execDetached(webCommand);
    }
    LazyLoader {
        id: webLoader
        WebBubble {
            appId: "app.zen_browser.zen"
            onLaunch: Quickshell.execDetached(root.webCommand)
            onFinished: Qt.callLater(() => webLoader.active = false)
        }
    }
    // Centro de una pieza de la barra, en px de pantalla
    function midX(item) { return item.mapToItem(null, item.width / 2, 0).x; }

    // Programa de terminal en una ventana de kitty con nombre propio (sin preguntar al cerrar)
    function toggleTerm(appId, command, fromX) {
        toggleApp(appId, ["kitty", "--class", appId, "-o", "confirm_os_window_close=0"].concat(command), fromX);
    }
    function openBtop(fromX) { toggleTerm("barra-btop", ["btop"], fromX); }
    function openAudio(fromX) { toggleApp("org.pulseaudio.pavucontrol", ["pavucontrol"], fromX); }
    // Bluetooth apagado: se enciende al abrir (sin él, la ventana sale vacía). blueman tarda
    // ~1,3 s en salir: la gota lo lanza al despegarse de la barra (último dato).
    function openBluetooth(fromX) {
        const open = Hyprland.toplevels.values.some(t => t.wayland && t.wayland.appId === "blueman-manager");
        if (!open && !btOn) setBluetooth(true);
        toggleApp("blueman-manager", ["blueman-manager"], fromX, 1.1);
    }
    // NEWT_COLORS: colores de nmtui (texto,fondo); de fábrica es azul y rojo
    function openNetwork(fromX) {
        toggleTerm("barra-nmtui", ["env", "NEWT_COLORS=root=white,default;window=white,default;border=cyan,default;shadow=black,default;title=brightcyan,default;button=black,cyan;actbutton=black,brightcyan;compactbutton=white,default;checkbox=white,default;actcheckbox=black,cyan;entry=white,default;disentry=gray,default;label=white,default;listbox=white,default;actlistbox=black,cyan;sellistbox=brightcyan,default;actsellistbox=black,brightcyan;textbox=white,default;acttextbox=black,cyan;helpline=cyan,default;roottext=cyan,default;emptyscale=black,default;fullscale=black,cyan", "nmtui"], fromX);
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        // ========================================================
        // IA PERSONAL (FUTURO) — de momento SOLO VISUAL, no hace nada
        // Dibujo: assets/darwin.svg (Darwin, con la cara de Gaster; el anterior, ai-mask.svg, está en git)
        //
        // TODO, cuando exista la IA:
        //   1. Clic: añadir aquí dentro un MouseArea que abra su panel/chat:
        //        MouseArea {
        //            anchors.fill: parent
        //            cursorShape: Qt.PointingHandCursor
        //            onClicked: { /* abrir el panel de la IA */ }
        //        }
        //   2. Estados: cambiar border.color o la opacidad según si está
        //      escuchando, pensando o en reposo.
        // ========================================================
        GlassCapsule {
            id: aiCapsule
            Layout.rightMargin: 6
            implicitWidth: 40   // igual que el alto = círculo

            Image {
                anchors.centerIn: parent
                width: 32; height: 32
                source: "assets/darwin.svg"
                sourceSize: Qt.size(64, 64)   // al doble, para que se vea nítida
                smooth: true
            }
        }

        // ========================================================
        // IZQUIERDA: WORKSPACES (COLISIÓN CARTOON + REBOTE)
        // ========================================================
        GlassCapsule {
            id: wsCapsule
            implicitWidth: wsRow.implicitWidth + 16

            Behavior on implicitWidth {
                Gota {}
            }

            // LOS ANILLOS: se abren desde la gota, como en un charco, con el mismo reloj que la onda.
            // Solo existen mientras dura.
            ClippingRectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: height / 2
                color: "transparent"
                visible: waveClock.running
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        readonly property real raw: Math.max(0, Math.min(1, (wsRow.waveMs - index * 150) / 850))
                        readonly property real t: 1 - Math.pow(1 - raw, 2.2)   // sale rápido y se va frenando
                        width: 58 + t * 200
                        height: 31 + t * 24
                        x: wsDrop.x + (wsDrop.width - width) / 2 - 1
                        anchors.verticalCenter: parent.verticalCenter
                        radius: height / 2
                        color: "transparent"
                        border { width: 1.5; color: Paleta.c("#9ff7ff") }
                        opacity: 0.6 * Math.min(1, raw * 6) * (1 - raw)   // aparece y se desvanece, sin cortes
                    }
                }
            }

            // LA GOTA: una sola pieza que viaja al workspace activo. Sus dos bordes van con muelles
            // distintos: el de delante tira y el de detrás se queda pegado, así se estira y se junta.
            // headL y headR son posiciones "en números" (2.5 = entre el tercero y el cuarto):
            // se traducen a píxeles con los botones reales, así no se despega de ellos.
            Rectangle {
                id: wsDrop
                readonly property int found: root.wsIds.indexOf(wsRow.activeWs)
                property int target: 0
                property int last: 0
                // -1 = el número aún no está en la lista: espera donde está
                onFoundChanged: if (found >= 0) target = found
                property bool toRight: true
                property real headL: 0
                property real headR: 0
                property bool ready: false   // al arrancar aparece en su sitio, sin viajar
                Component.onCompleted: { target = last = Math.max(0, found); headL = headR = target; ready = true; }
                onTargetChanged: {
                    toRight = target > last; last = target;
                    if (ready && root.ambientMotion) dropClock.running = true;
                    else { headL = headR = target; velL = velR = 0; }
                }
                // Muelle propio en vez de SpringAnimation: aquel avanza a pasos fijos de 16 ms y
                // frena en seco si cambias a mitad. Este usa el tiempo real y conserva la velocidad.
                //   k = fuerza (más = más rápido)   c = freno (más = menos rebote)
                property real velL: 0
                property real velR: 0
                readonly property var lead:  ({ k: 300, c: 19 })    // el borde que tira
                readonly property var trail: ({ k: 115, c: 12.5 })  // el que se queda pegado
                FrameAnimation {
                    id: dropClock
                    running: false
                    onTriggered: {
                        const d = wsDrop, t = d.target, a = d.toRight ? d.trail : d.lead, b = d.toRight ? d.lead : d.trail;
                        const n = 8, dt = Math.min(frameTime, 0.034) / n;
                        let l = d.headL, r = d.headR, vl = d.velL, vr = d.velR;
                        for (let i = 0; i < n; i++) {
                            vl += ((t - l) * a.k - vl * a.c) * dt; l += vl * dt;
                            vr += ((t - r) * b.k - vr * b.c) * dt; r += vr * dt;
                        }
                        if (Math.abs(t - l) + Math.abs(t - r) < 0.004 && Math.abs(vl) + Math.abs(vr) < 0.04) {
                            l = r = t; vl = vr = 0;
                            running = false;
                        }
                        d.velL = vl; d.velR = vr; d.headL = l; d.headR = r;
                    }
                }

                function edge(pos, right) {
                    const n = wsRep.count;
                    if (n === 0) return 0;
                    const i = Math.max(0, Math.min(n - 1, Math.floor(pos)));
                    const a = wsRep.itemAt(i), b = wsRep.itemAt(Math.min(n - 1, i + 1));
                    if (!a || !b) return 0;
                    const ea = a.x + (right ? a.width : 0), eb = b.x + (right ? b.width : 0);
                    // pasado el último número (por el rebote) apenas sobresale
                    return a === b || pos < 0 ? ea + (pos - i) * 10 : ea + (eb - ea) * (pos - i);
                }
                readonly property real l: edge(headL, false)
                readonly property real r: edge(headR, true)
                // Sin salirse de la cápsula mientras esta crece o encoge
                x: Math.max(5, Math.min(wsCapsule.width - width - 5, wsRow.x + (l + r - width) / 2))
                width: Math.max(42, r - l) + 16 * wsRow.bump(wsRow.waveMs)   // y se hincha con la onda
                // Al estirarse adelgaza y al aplastarse (el rebote) engorda, como gelatina
                height: 31 - Math.max(-4, Math.min(12, (r - l - 58) * (r - l > 58 ? 0.13 : 0.3)))
                anchors.verticalCenter: parent.verticalCenter
                radius: height / 2
                gradient: Gradient {
                    GradientStop { position: 0.0;  color: Paleta.c("#9ff7ff") }
                    GradientStop { position: 0.55; color: Paleta.c("#00c8e8") }
                    GradientStop { position: 1.0;  color: Paleta.c("#0086b0") }
                }
                border { width: 1; color: Paleta.c("#ffffff") }
                Halo { spread: 1; border.color: Paleta.c("#b300f2fe") }
                Halo { spread: 3; border.color: Paleta.c("#3300f2fe") }
                Rectangle {   // reflejo del gel
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: parent.height * 0.45
                    radius: height / 2
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Paleta.c("#c0ffffff") }
                        GradientStop { position: 1.0; color: Paleta.c("#10ffffff") }
                    }
                }
            }

            Row {
                id: wsRow
                anchors.centerIn: parent
                spacing: 3

                property int activeWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

                // LA ONDA: al llegar, la gota se hincha y empuja a los demás números hacia los lados.
                // Se aprietan unos contra otros, el último choca con el borde y todo vuelve.
                // Un solo reloj (waveMs) mueve todo: cada número lee la misma curva un poco más tarde.
                onActiveWsChanged: if (root.ambientMotion) waveTimer.restart()
                signal wave(int from)
                property real waveMs: 9999
                // Curva de ida y vuelta de una pieza: sube suave hasta 1 (a los 190 ms), baja suave
                // y se pasa un pelín al volver. Sin paradas ni esquinas: por eso no va a saltos.
                function hump(ms, peak) { const x = ms / peak; return x <= 0 ? 0 : x * x * Math.exp(2 * (1 - x)); }
                function bump(ms) { return hump(ms, 190) - 0.1 * hump(ms - 430, 130); }
                Timer {
                    id: waveTimer
                    interval: 130   // lo que tarda la gota en llegar
                    onTriggered: {
                        const i = root.wsIds.indexOf(wsRow.activeWs);
                        if (i < 0) return;
                        wsRow.wave(i);
                        waveClock.restart();
                    }
                }
                NumberAnimation { id: waveClock; target: wsRow; property: "waveMs"; from: 0; to: 1600; duration: 1600 }

                Repeater {
                    id: wsRep
                    // ScriptModel: si aparece o se va un número, no vuelve a crear los demás
                    model: ScriptModel { values: root.wsIds }

                    Rectangle {
                        id: wsBtn
                        required property int modelData
                        required property int index

                        // Empujón de la onda: cuánto se aparta este número cuando se aprietan todos
                        property real pushTo: 0
                        property real pushFrom: 0   // dónde estaba si otra onda lo pilla a medias
                        property int dist: 0        // a cuántos puestos está de la gota
                        readonly property int wall: 15      // lo que recorre el último hasta chocar
                        readonly property int squeeze: 9    // lo que se juntan entre ellos
                        readonly property real push: pushTo * wsRow.bump(wsRow.waveMs - Math.max(0, dist - 1) * 30)
                            + pushFrom * Math.exp(-wsRow.waveMs / 70)
                        transform: Translate { x: wsBtn.push }
                        Connections {
                            target: wsRow
                            function onWave(from) {
                                const side = Math.sign(wsBtn.index - from);
                                const behind = side > 0 ? wsRep.count - 1 - wsBtn.index : wsBtn.index;
                                wsBtn.pushFrom = wsBtn.push;
                                wsBtn.dist = Math.abs(wsBtn.index - from);
                                wsBtn.pushTo = side * (wsBtn.wall + behind * wsBtn.squeeze);
                            }
                        }

                        property bool isActive: wsRow.activeWs === modelData
                        property bool isHovered: wsMouse.containsMouse
                        property bool isOccupied: root.wsOccupied[modelData] === true

                        // Cercanía de la gota: 1 = justo encima, 0 = a un puesto o más. De aquí salen
                        // el ancho del hueco: se abre al llegar la gota y se cierra al irse.
                        readonly property real near: {
                            const d = Math.max(0, 1 - Math.abs(index - (wsDrop.headL + wsDrop.headR) / 2));
                            return d * d * (3 - 2 * d);
                        }
                        // Tamaño en escala, según los puestos que lo separan de la gota:
                        //   0 → 22 px   1 → 15   2 → 12   3 → 10   4 → 9
                        // sizeMin = el más lejano; sizeStep = cuánto queda en cada puesto (menos = cae antes)
                        readonly property real sizeMax: 22
                        readonly property real sizeMin: 8
                        readonly property real sizeStep: 0.5
                        readonly property real numSize: {
                            const d = index - (wsDrop.headL + wsDrop.headR) / 2;
                            const far = Math.sqrt(d * d + 0.06) - 0.245;   // distancia sin pico al pasar por 0
                            return sizeMin + (sizeMax - sizeMin) * Math.pow(sizeStep, far);
                        }
                        property real hoverGrow: isHovered && !isActive ? 1 : 0
                        Behavior on hoverGrow { enabled: root.ambientMotion; Gotita {} }

                        implicitWidth: 27 + 31 * near + 6 * hoverGrow
                        implicitHeight: 36
                        radius: 13

                        // Qué hay debajo del número: a 1 o 2 puestos de la gota, los iconos de sus
                        // apps; más lejos, un punto; bajo la gota, nada. Se funden al viajar ella.
                        readonly property real gap: Math.abs(index - (wsDrop.headL + wsDrop.headR) / 2)
                        readonly property var apps: root.wsApps[modelData] ?? []
                        property real filled: isOccupied ? 1 : 0
                        Behavior on filled { enabled: root.ambientMotion; NumberAnimation { duration: 220; easing.type: Easing.InOutCubic } }
                        readonly property real showIcons: filled * (1 - near) * Math.max(0, Math.min(1, 3 - gap))
                        readonly property real showDot: filled * (1 - near) * Math.max(0, Math.min(1, gap - 2))
                        readonly property real lift: 8 * showIcons + 3 * showDot   // el número sube para hacer sitio

                        // Flotación continua del número activo (se apaga en modo gaming): ±1,5 px en
                        // una onda seno. RENDIMIENTO: va a pasos de medio píxel con un Timer (~4 cambios
                        // por segundo) en vez de una animación a 60 fps; cada cambio redibuja la barra
                        // y su blur. Se ve igual y la barra pasa de ~17 % de CPU en reposo a casi nada.
                        property real floatY: 0
                        onIsActiveChanged: if (!isActive) floatY = 0
                        Timer {
                            interval: 100; repeat: true
                            running: root.ambientMotion && wsBtn.isActive && !Paleta.reading
                            onTriggered: {
                                const period = 2 * (1200 + wsBtn.modelData * 150);
                                const v = Math.round(3 * Math.sin(2 * Math.PI * Date.now() / period)) / 2;
                                if (v !== wsBtn.floatY) wsBtn.floatY = v;
                            }
                            onRunningChanged: if (!running) wsBtn.floatY = 0
                        }

                        // Hover = cristal tenue. El gel del activo es wsDrop, que va por debajo.
                        readonly property bool glow: isHovered && !isActive
                        gradient: Gradient {
                            GradientStop { position: 0.0;  color: wsBtn.glow ? Paleta.c("#3300f2fe") : "transparent" }
                            GradientStop { position: 0.55; color: wsBtn.glow ? Paleta.c("#2200b4d8") : "transparent" }
                            GradientStop { position: 1.0;  color: wsBtn.glow ? Paleta.c("#1a0077b6") : "transparent" }
                        }
                        border.color: wsBtn.glow ? Paleta.c("#8000f2fe") : "transparent"
                        border.width: 1

                        // Sombra del número activo
                        Text {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 1 + wsBtn.floatY - wsBtn.lift
                            text: wsBtn.modelData
                            color: Paleta.c("#66003a5c")
                            font.weight: Font.ExtraBold
                            font.pixelSize: wsBtn.sizeMax
                            font.family: root.numFam
                            opacity: wsBtn.isActive ? 1 : 0
                            visible: opacity > 0
                            Behavior on opacity { enabled: root.ambientMotion; NumberAnimation { duration: 200 } }
                            scale: textMain.scale
                        }

                        Text {
                            id: textMain
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: wsBtn.floatY - wsBtn.lift
                            text: wsBtn.modelData
                            color: wsBtn.isActive ? Paleta.c("#ffffff") : (wsBtn.isHovered ? Paleta.c("#e6faff") : (wsBtn.isOccupied ? Paleta.c("#d4f6ff") : Paleta.c("#6fb4c8")))
                            font.weight: Font.ExtraBold
                            font.pixelSize: wsBtn.sizeMax
                            font.family: root.numFam
                            scale: wsBtn.numSize / wsBtn.sizeMax + 0.16 * wsBtn.hoverGrow
                            Behavior on color { enabled: root.ambientMotion; ColorAnimation { duration: 200 } }
                        }

                        // Punto LED: hay algo abierto, pero está lejos
                        Rectangle {
                            visible: opacity > 0
                            opacity: wsBtn.showDot
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 8
                            width: 4; height: 4; radius: 2
                            color: Paleta.c("#bffcff")
                            Halo { spread: 1; border.color: Paleta.c("#9900f2fe") }
                        }

                        // Siluetas (AppGlyph): una app, una; dos, juntas; tres o más, tres ventanitas apiladas
                        Item {
                            visible: opacity > 0
                            opacity: wsBtn.showIcons
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 9
                            width: 28; height: 16
                            scale: Math.max(0.8, Math.min(1, wsBtn.numSize / 15)) * (0.4 + 0.6 * opacity)

                            Row {
                                visible: wsBtn.apps.length < 3
                                anchors.centerIn: parent
                                spacing: 1
                                Repeater {
                                    model: ScriptModel { values: wsBtn.apps.slice(0, 2) }
                                    AppGlyph {
                                        required property string modelData
                                        appId: modelData
                                        width: wsBtn.apps.length > 1 ? 13.5 : 16; height: width
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }
                            Item {
                                visible: wsBtn.apps.length > 2
                                anchors.centerIn: parent
                                width: 19; height: 14
                                MiniWindow { x: 8; y: 0; width: 11; height: 8; opacity: 0.55 }
                                MiniWindow { x: 4; y: 3; width: 11; height: 8; opacity: 0.8 }
                                MiniWindow { x: 0; y: 6; width: 11; height: 8 }
                            }
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: (m) => {
                                // Clic derecho en cualquier número: btop
                                if (m.button === Qt.RightButton) { root.openBtop(root.midX(wsBtn)); return; }
                                // Tu Hyprland usa config Lua: el dispatch va en formato hl.dsp.*
                                Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsBtn.modelData + " })");
                            }
                        }
                    }
                }
            }
        }

        // ========================================================
        // HORA: cápsula aparte, al lado de los workspaces (pedido por el usuario). Clic: calendario.
        // No es una GlassCapsule porque su borde se parte: de aquí sale la cascada.
        // ========================================================
        Rectangle {
            id: clockPill
            Layout.leftMargin: 6
            implicitHeight: 40
            implicitWidth: clockText.implicitWidth + 60
            transform: Translate { x: root.slamX(clockPill); y: root.slamY(clockPill) }
            radius: height / 2

            readonly property var pool: calLoader.item   // el acuario abierto, o null
            gradient: Gradient {        // el mismo cristal que GlassCapsule
                GradientStop { position: 0.0; color: clockMouse.containsMouse ? Paleta.c("#66064a62") : Paleta.c("#4d03101c") }
                GradientStop { position: 0.6; color: clockMouse.containsMouse ? Paleta.c("#66064a62") : Paleta.c("#4d03101c") }
                GradientStop { position: 1.0; color: Paleta.c("#6600a0c8") }
            }
            Rectangle {                 // reflejo de arriba
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 16; topMargin: 1 }
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Paleta.c("#00ffffff") }
                    GradientStop { position: 0.5; color: Paleta.c("#ccffffff") }
                    GradientStop { position: 1.0; color: Paleta.c("#00ffffff") }
                }
            }

            // Al abrir el calendario se llena de agua desde la rotura (shaders/pill.frag)
            ShaderEffect {
                anchors { fill: parent; margins: 1 }
                visible: clockPill.pool !== null
                property real t: clockPill.pool ? clockPill.pool.t : 0
                property real fill: clockPill.pool ? Math.min(1, clockPill.pool.pour * 1.25) : 0
                property size size: Qt.size(width, height)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/pill.frag.qsb")
            }
            // Borde y halos, aparte del fondo: con el calendario abierto se parten por abajo
            Item {
                id: pillEdge
                anchors { fill: parent; margins: -4 }
                layer.enabled: clockPill.pool !== null
                layer.effect: ShaderEffect {
                    property real gap: clockPill.pool ? clockPill.pool.gap : 0
                    property size size: Qt.size(width, height)
                    fragmentShader: "file://" + Quickshell.shellPath("shaders/gap.frag.qsb")
                }
                Rectangle {
                    anchors { fill: parent; margins: 4 }
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: clockMouse.containsMouse && !clockPill.pool ? Paleta.c("#ffffff") : Paleta.c("#bf00f2fe")
                    Halo { spread: 1; border.color: Paleta.c("#5900f2fe") }
                    Halo { spread: 3; border.color: Paleta.c("#1a00f2fe") }
                }
            }

            Text {
                id: clockText
                anchors.centerIn: parent
                text: Qt.formatDateTime(sysClock.date, "hh:mm")
                color: Paleta.c("#ffffff")
                style: Text.Outline
                styleColor: clockPill.pool ? Paleta.c("#b3003048") : Paleta.c("#5900f2fe")   // con agua detrás, contorno oscuro
                font.bold: true
                font.pixelSize: 16
                font.family: root.fontFam
            }

            MouseArea {
                id: clockMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleCalendar()
            }
        }

        // HUECO CENTRAL: empuja el estado del sistema a la derecha.
        // La cápsula del centro no va en esta fila (está al final del archivo).
        Item { Layout.fillWidth: true }

        // ========================================================
        // DERECHA: ESTADO DEL SISTEMA
        // ========================================================
        GlassCapsule {
            id: sysCapsule
            implicitWidth: sysRow.implicitWidth + 16

            Row {
                id: sysRow
                anchors.centerIn: parent
                spacing: 8

                // Bandeja de apps: solo sale si hay alguna. Clic = racimo (TrayCluster.qml)
                MouseArea {
                    id: trayMouse
                    readonly property int n: root.trayItems.length
                    property real grow: n > 0 ? 1 : 0
                    Behavior on grow { enabled: root.ambientMotion; Gotita {} }
                    visible: n > 0 || grow > 0.02
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 38 * Math.max(0, grow)
                    implicitHeight: 40
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (n > 0) root.togglePanel(trayLoader)
                    OrbIcon {
                        anchors.centerIn: parent
                        scale: Math.max(0, trayMouse.grow)
                        kind: "tray"
                        linked: trayLoader.active
                        hover: trayMouse.containsMouse
                        animate: root.ambientMotion
                        tip: trayLoader.active ? "" : trayMouse.n + (trayMouse.n === 1 ? " app de fondo" : " apps de fondo")
                        Rectangle {                       // cuántas hay
                            x: parent.width - width + 1; y: 0
                            width: Math.max(14, count.implicitWidth + 7); height: 14; radius: 7
                            color: "#b6f04a"
                            Text {
                                id: count
                                anchors.centerIn: parent
                                text: Math.max(1, trayMouse.n)
                                color: "#12300a"
                                font { family: root.numFam; pixelSize: 10; weight: Font.ExtraBold }
                            }
                        }
                    }
                }

                // Volumen: clic izq. = mezclador (pavucontrol), clic der. = silenciar, scroll = subir/bajar
                MouseArea {
                    id: volMouse
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: volRow.implicitWidth
                    implicitHeight: 40
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => {
                        if (m.button === Qt.LeftButton) root.openAudio(root.midX(volMouse));
                        else if (root.volPct >= 0) root.sink.audio.muted = !root.sink.audio.muted;
                    }
                    onWheel: (wheel) => root.scrollVolume(wheel.angleDelta.y)
                    onExited: root.volAccum = 0

                    Row {
                        id: volRow
                        anchors.centerIn: parent
                        spacing: 6
                        // Iconos en burbuja de cristal (OrbIcon.qml): se animan con el ratón encima
                        OrbIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            kind: "vol"
                            hover: volMouse.containsMouse
                            animate: root.ambientMotion
                            level: Math.max(0, root.volPct) / 100
                            off: root.volMuted || root.volPct === 0
                            ring: true
                            tip: root.volMuted ? "Silencio" : root.volText
                        }
                    }
                }

                // Brillo: scroll (rueda o dos dedos en el touchpad) para subir/bajar
                MouseArea {
                    id: briMouse
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.briPct >= 0
                    implicitWidth: briRow.implicitWidth
                    implicitHeight: 40
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onWheel: (wheel) => root.scrollBrightness(wheel.angleDelta.y)
                    onExited: root.briAccum = 0

                    Row {
                        id: briRow
                        anchors.centerIn: parent
                        spacing: 6
                        OrbIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            kind: "bri"
                            hover: briMouse.containsMouse
                            animate: root.ambientMotion
                            level: Math.max(0, root.briPct) / 100
                            ring: true
                            tip: root.briPct + "%"
                        }
                    }
                }

                // Modo lectura (Super+N): solo sale con el modo puesto, como la bandeja.
                // Scroll = más o menos cálida; clic = quitarlo.
                MouseArea {
                    id: readMouse
                    property real grow: Paleta.reading && root.flyBook ? 1 : 0
                    Behavior on grow { enabled: root.ambientMotion; Gotita {} }
                    visible: grow > 0.02 || Paleta.reading && root.flyBook
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 38 * Math.max(0, grow)
                    implicitHeight: 40
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    property real accum: 0
                    onClicked: if (Paleta.reading) Quickshell.execDetached([Quickshell.env("HOME") + "/True-Frutiger-Glass/hypr/scripts/lectura.sh"])
                    onExited: accum = 0
                    onWheel: (wheel) => {
                        if (!Paleta.reading) return;
                        accum += wheel.angleDelta.y / 120;
                        const step = Math.trunc(accum);
                        if (step === 0) return;
                        accum -= step;
                        // hacia arriba, más cálida; los pasos seguidos se juntan en uno (warmSend)
                        Paleta.warmth = Math.max(2500, Math.min(6000, Paleta.warmth - step * 200));
                        warmSend.restart();
                    }
                    Timer {
                        id: warmSend
                        interval: 120
                        onTriggered: Quickshell.execDetached([Quickshell.env("HOME") + "/True-Frutiger-Glass/hypr/scripts/lectura.sh", "calor", String(Paleta.warmth)])
                    }
                    OrbIcon {
                        anchors.centerIn: parent
                        scale: Math.max(0, readMouse.grow)
                        kind: "read"
                        hover: readMouse.containsMouse
                        animate: root.ambientMotion
                        level: (6000 - Paleta.warmth) / 3500
                        ring: true
                        tip: "Cálida " + Math.round((6000 - Paleta.warmth) / 35) + "%"
                    }
                }

                // Red: clic = nmtui (elegir WiFi)
                MouseArea {
                    id: netMouse
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: netRow.implicitWidth
                    implicitHeight: 40
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openNetwork(root.midX(netMouse))

                    Row {
                        id: netRow
                        anchors.centerIn: parent
                        spacing: 6
                        OrbIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            kind: root.wiredUp ? "wired" : "net"
                            hover: netMouse.containsMouse
                            animate: root.ambientMotion
                            level: root.wifiNet ? root.wifiNet.signalStrength : 0
                            off: !root.wiredUp && (!Networking.wifiEnabled || !root.wifiNet)
                            ring: !root.wiredUp
                            tip: root.wifiNet && !root.wiredUp ? root.netText + "  " + Math.round(root.wifiNet.signalStrength * 100) + "%" : root.netText
                        }
                    }
                }

                // Bluetooth: clic izq. = dispositivos (blueman), clic der. = encender o apagar
                MouseArea {
                    id: btMouse
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: btIcon.implicitWidth
                    implicitHeight: 40
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => {
                        if (m.button === Qt.LeftButton) root.openBluetooth(root.midX(btMouse));
                        else root.setBluetooth(!root.btOn);
                    }
                    OrbIcon {
                        id: btIcon
                        anchors.centerIn: parent
                        kind: "bt"
                        hover: btMouse.containsMouse
                        animate: root.ambientMotion
                        off: !root.btOn
                        linked: root.btDevice !== null
                        ring: linked                                  // aro = batería del aparato, si la dice
                        level: linked && root.btDevice.batteryAvailable ? root.btDevice.battery : 1
                        tip: root.btText
                    }
                }

                // Campana: clic izq. = historial de avisos, clic der. = no molestar
                MouseArea {
                    id: bellMouse
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: bellIcon.implicitWidth
                    implicitHeight: 40
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => {
                        if (m.button === Qt.RightButton) notifs.dnd = !notifs.dnd;
                        else root.toggleNotifs();
                    }
                    OrbIcon {
                        id: bellIcon
                        anchors.centerIn: parent
                        kind: "bell"
                        hover: bellMouse.containsMouse
                        animate: root.ambientMotion
                        off: notifs.dnd
                        tip: notifs.dnd ? "No molestar" : notifs.unread > 0 ? notifs.unread + (notifs.unread === 1 ? " aviso" : " avisos") : "Sin avisos"
                    }
                    // Puntito LED: hay avisos sin ver
                    Rectangle {
                        visible: notifs.unread > 0
                        x: parent.width - 9; y: 5
                        width: 6; height: 6; radius: 3
                        color: Paleta.c("#ffffff")
                        Halo { spread: 1; border.color: Paleta.c("#e600f2fe") }
                        Halo { spread: 2; border.color: Paleta.c("#6600f2fe") }
                    }
                }

                // Fecha: hojita de calendario (CalendarLeaf.qml). Clic: calendario
                MouseArea {
                    id: leafMouse
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: dateLeaf.implicitWidth
                    implicitHeight: 40
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleCalendar()
                    CalendarLeaf {
                        id: dateLeaf
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 1
                        date: sysClock.date
                        hover: leafMouse.containsMouse
                        animate: root.ambientMotion
                        quiet: calLoader.active
                    }
                }
            }
        }

        // ========================================================
        // EXTREMO DERECHO: BOTÓN DE ENCENDIDO (abre la pradera)
        // ========================================================
        GlassCapsule {
            id: powerCapsule
            Layout.leftMargin: 6
            implicitWidth: 40   // igual que el alto = círculo
            transform: Scale {  // la gota grande lo aplasta (ver "GOTA GRANDE")
                origin.x: 20; origin.y: 20
                xScale: 1 + root.slamSquash; yScale: 1 - root.slamSquash
            }

            // La gota que cae y los anillos que salen al chocar
            Item {
                anchors.centerIn: parent
                visible: root.slamMs < 1000
                z: 5
                // Gota: cae desde arriba de la pantalla y se deshace en el botón
                Rectangle {
                    readonly property real k: Math.min(1, root.slamMs / 70)
                    visible: k < 1
                    width: 14; height: 22 - 8 * k; radius: 7
                    x: -7; y: -46 + 40 * k * k
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Paleta.c("#9ff7ff") }
                        GradientStop { position: 1.0; color: Paleta.c("#00c8e8") }
                    }
                }
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        readonly property real k: Math.max(0, Math.min(1, (root.slamMs - 50 - index * 110) / 650))
                        visible: k > 0 && k < 1
                        readonly property real r: 22 + (70 + index * 20) * (1 - Math.pow(1 - k, 2.2))
                        width: 2 * r; height: Math.min(2 * r, 46 + 4 * index)   // la barra es baja: anillos aplastados
                        x: -r; y: -height / 2
                        radius: height / 2
                        color: "transparent"
                        border.width: 1.5 - index * 0.3
                        border.color: Qt.rgba(0.62, 0.97, 1, 0.9 * (1 - k))
                    }
                }
            }
            border.color: powerMouse.containsMouse ? Paleta.c("#ffffff") : Paleta.c("#bf00f2fe")

            OrbIcon {
                anchors.centerIn: parent
                kind: "power"
                size: 30
                tip: "Apagar"
                hover: powerMouse.containsMouse
                animate: root.ambientMotion
            }

            MouseArea {
                id: powerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openPowerMenu()
            }
        }
    }

    // ========================================================
    // CENTRO: REPRODUCTOR EXPANDIBLE Y CAVA REAL
    // ========================================================
    GlassCapsule {
        id: mediaCapsule
        // Anclada al centro de la PANTALLA. Dentro de la fila quedaba entre los dos
        // grupos, y se desviaba porque el de la derecha es más ancho.
        anchors.centerIn: parent
        property bool isExpanded: false

        implicitWidth: isExpanded
            ? cavaRow.width + 14 + trackLabel.width + 36
            : cavaRow.width + 40

        Behavior on implicitWidth {
            Gota {}
        }

        // Con el reproductor abierto, la cápsula se funde con el cuello de la gota
        MouthGlow {
            panel: mediaLoader.item
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
            width: 236; height: 26
        }

        // Recorte solo del contenido: la cápsula ya no recorta
        // (si no, también cortaría su propio halo)
        Item {
            anchors.fill: parent
            anchors.margins: 1
            clip: true

        Row {
            anchors.centerIn: parent
            spacing: 14

            // Barras de música: tamaño y número en Visualizer.qml
            Visualizer {
                id: cavaRow
                anchors.verticalCenter: parent.verticalCenter
                paused: root.gameMode || !root.soundOn   // sin sonido, cava ni existe
            }

            // Canción (aparece al expandir con clic derecho)
            Text {
                id: trackLabel
                anchors.verticalCenter: parent.verticalCenter
                visible: mediaCapsule.isExpanded || opacity > 0
                opacity: mediaCapsule.isExpanded ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.InOutQuad } }

                text: root.trackText
                // Títulos largos: se cortan con "…" para no desbordar la cápsula
                width: Math.min(implicitWidth, 172)   // más ancho choca con la hora si hay muchos workspaces
                elide: Text.ElideRight
                color: Paleta.c("#ffffff")
                font.bold: true
                font.pixelSize: 12
                font.family: root.fontFam
            }
        }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true

            Rectangle {
                anchors.fill: parent
                // Con la gota abierta no se aclara: marcaría el corte con el cuello
                color: parent.containsMouse && !mediaLoader.active ? Paleta.c("#14ffffff") : "transparent"
                Behavior on color { enabled: root.ambientMotion; ColorAnimation { duration: 150 } }
                radius: height / 2
            }

            // Clic izquierdo: panel con controles. Clic derecho: título dentro de la cápsula.
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => {
                if (m.button === Qt.RightButton) mediaCapsule.isExpanded = !mediaCapsule.isExpanded;
                else root.toggleMedia();
            }
        }
    }
}
