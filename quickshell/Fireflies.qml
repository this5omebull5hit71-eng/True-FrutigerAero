import QtQuick
import Quickshell
import Quickshell.Wayland

// PASO AL MODO LECTURA: LUCIÉRNAGAS (elegido por el usuario entre cuatro maquetas, maquetas/lectura.html).
// Al encender entran por los bordes, cada una calienta su trozo de pantalla y se juntan en el libro
// de la barra. Al apagar salen del libro, enfrían la pantalla y se van.
// La pantalla no se puede calentar por trozos (hyprsunset es para toda), así que se toma una foto,
// se pinta encima ya cambiada por zonas, y mientras tanto el modo cambia de verdad por debajo.
// Todo sale de un reloj (`t`, en segundos). Solo es dibujo: deja pasar los clics.
PanelWindow {
    id: win

    property bool entering: true
    property int kelvin: 4200
    property var caps: []           // cápsulas de la barra: [x, ancho, ...]
    property point book             // centro del libro en la barra
    property real barTop: 6
    property real barH: 40
    signal begin()                  // ya hay foto: cambiar el modo
    signal warmUp()                 // momento de calentar la pantalla de verdad
    signal arrive()                 // las primeras llegan al libro
    signal finished()
    function lightGo() { if (go < 0) go = t; }   // lo llama lectura.sh: la pantalla empieza a cambiar

    // AJUSTES (segundos)
    readonly property int count: 46         // máx. 46 (flyfield.frag)
    readonly property real tWarm: 1.05
    readonly property real tBook: 1.72
    readonly property real tEnd: entering ? 2.75 : 2.3
    readonly property real ramp: 0.5        // lo que tarda Hyprland en fundir el color (ctm_animation)

    property real t: 0
    property real go: -1
    readonly property real shift: go < 0 ? 0 : Math.min(1, (t - go) / ramp)      // cuánto ha cambiado ya la pantalla
    readonly property real tFade: Math.max(entering ? 1.55 : 1.45, go < 0 ? 0 : go + ramp)
    readonly property real frozen: !still.hasContent ? 0 : 1 - ease(tFade, tFade + 0.25, t)

    function ease(a, b, x) { const v = Math.max(0, Math.min(1, (x - a) / (b - a))); return v * v * (3 - 2 * v); }
    function fr(v) { return v - Math.floor(v); }
    // Color de la pantalla a esa temperatura: la misma cuenta que hace hyprsunset
    function ofKelvin(k) {
        return [1, Math.min(1, (99.4708 * Math.log(k / 100) - 161.1196) / 255), Math.min(1, (138.5177 * Math.log(k / 100 - 10) - 305.0448) / 255)];
    }
    readonly property var warm: ofKelvin(kelvin)
    readonly property var start: entering ? ofKelvin(6000) : warm
    readonly property var goal: entering ? warm : [1, 1, 1]
    function left(i) { return Math.min(1, warm[i] / (start[i] + (goal[i] - start[i]) * shift)); }

    // El recorrido de cada una: igual que en flyfield.frag
    function path(i) {
        const d0 = fr(i * 0.7320508), d1 = fr(i * 0.4142136), side = fr(i * 0.2360680) - 0.5;
        const a = fr(i * 0.381966 + 0.05), e = fr(i * 0.569840 + 0.4), W = width, H = height;
        const ex = a < 0.55 ? e * W : a < 0.78 ? -30 : W + 30, ey = a < 0.55 ? H + 30 : H * (0.3 + 0.7 * e);
        const mx = fr(i * 0.618034 + 0.31) * W, my = (0.12 + 0.80 * fr(i * 0.754878 + 0.17)) * H;
        const cx = (book.y - my) * 0.32 * side, cy = (mx - book.x) * 0.32 * side;
        let x, y, live, calm;
        if (entering) {
            const u = ease(0.3 * d0, 0.3 * d0 + 0.75, t);
            let k = ease(1.15 + 0.25 * d1, 1.65 + 0.25 * d1, t); k *= k;
            const s = Math.sin(Math.PI * k);
            x = k > 0 ? mx + (book.x - mx) * k + cx * s : ex + (mx - ex) * u;
            y = k > 0 ? my + (book.y - my) * k + cy * s : ey + (my - ey) * u;
            live = ease(0.3 * d0, 0.3 * d0 + 0.15, t) * (1 - ease(0.93, 1, k)); calm = u * (1 - k);
        } else {
            const u = ease(0.2 * d0, 0.2 * d0 + 0.7, t), k = ease(1.15 + 0.25 * d1, 1.95 + 0.25 * d1, t), s = Math.sin(Math.PI * u);
            x = book.x + (mx - book.x) * u + cx * s; y = book.y + (my - book.y) * u + cy * s;
            x += (ex - x) * k; y += (ey - y) * k;
            live = ease(0.2 * d0, 0.2 * d0 + 0.08, t) * (1 - ease(0.8, 1, k)); calm = u * (1 - k);
        }
        return Qt.vector3d(x + Math.sin(t * 5 + i * 2) * 14 * calm, y + Math.cos(t * 4.3 + i) * 14 * calm, live * (0.7 + 0.3 * Math.sin(t * 11 + i * 3)));
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-luciernagas"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}

    property bool running: false
    function run() { if (running) return; running = true; begin(); }
    Timer { interval: 400; running: true; onTriggered: win.run() }      // sin foto: solo las luciérnagas
    FrameAnimation {
        running: win.running
        onTriggered: win.t += Math.min(frameTime, 0.05)
    }
    readonly property bool warmNow: t >= tWarm
    onWarmNowChanged: if (warmNow && entering) warmUp()
    readonly property bool bookNow: t >= tBook
    onBookNowChanged: if (bookNow) arrive()
    readonly property bool over: t >= Math.max(tEnd, tFade + 0.3)
    onOverChanged: if (over) finished()

    ScreencopyView {
        id: still
        anchors.fill: parent
        captureSource: win.screen
        live: false
        visible: false
        onHasContentChanged: if (hasContent) win.run()
    }
    ShaderEffectSource { id: stillTex; sourceItem: still; width: 1; height: 1; opacity: 0; live: true }

    ShaderEffect {
        id: fieldPaint
        width: 172; height: 96
        visible: false
        property real t: win.t
        property real entering: win.entering ? 1 : 0
        property size size: Qt.size(win.width, win.height)
        property point book: win.book
        fragmentShader: "file://" + Quickshell.shellPath("shaders/flyfield.frag.qsb")
    }
    ShaderEffectSource { id: fieldTex; sourceItem: fieldPaint; textureSize: Qt.size(172, 96); smooth: true; width: 1; height: 1; opacity: 0 }

    ShaderEffect {
        anchors.fill: parent
        visible: win.running
        property var still: stillTex
        property var field: fieldTex
        property real entering: win.entering ? 1 : 0
        property real frozen: win.frozen
        property real ping: win.entering ? win.t - win.tBook - 0.08 : win.t
        property vector4d tint: Qt.vector4d(win.left(0), win.left(1), win.left(2), 1)
        property vector4d capA: Qt.vector4d(win.caps[0], win.caps[1], win.caps[2], win.caps[3])
        property vector4d capB: Qt.vector4d(win.caps[4], win.caps[5], win.caps[6], win.caps[7])
        property vector4d capC: Qt.vector4d(win.caps[8], win.caps[9], win.caps[10], win.caps[11])
        property size size: Qt.size(win.width, win.height)
        property point book: win.book
        property real barTop: win.barTop
        property real barH: win.barH
        fragmentShader: "file://" + Quickshell.shellPath("shaders/fireflies.frag.qsb")
    }

    Repeater {
        model: win.running ? win.count : 0
        Image {
            required property int index
            readonly property vector3d at: win.path(index)
            readonly property real dim: 20 + 16 * win.fr(index * 0.8541)     // unas más cerca que otras
            x: at.x - dim / 2; y: at.y - dim / 2
            width: dim; height: dim
            opacity: at.z
            visible: at.z > 0.01
            source: "assets/pradera/firefly-ambar.svg"
            sourceSize: Qt.size(48, 48)
        }
    }
}
