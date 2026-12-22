import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// NAVEGADOR (Super + B, idea del usuario): una burbuja con un mundo dentro sale del borde de
// abajo, se despega, sube girando y se hincha hasta ser la ventana de Zen.
// Hermana de AppDrop.qml: solo es dibujo, no toma el foco y deja pasar los clics.
// Todo sale de un reloj ("t", segundos); el dibujo está en shaders/webbubble.frag.
PanelWindow {
    id: win

    property string appId
    signal launch()              // momento de abrir el navegador
    signal finished()

    // AJUSTES
    property real radius: 92     // tamaño de la burbuja
    property real gap: 104       // cuánto se estira el cuello antes de romperse
    property real tSnap: 0.50    // cuándo se despega
    property real tOpen: 1.95    // cuándo debería salir la ventana (ya en el centro y girando)
    property real leadCold: 1.2  // lo que tarda Zen en salir si estaba cerrado...
    property real leadWarm: 0.55 // ...y si ya había una ventana suya
    property real whirl: 11      // velocidad del giro fuerte (radianes por segundo)
    property real patience: 15   // si no sale, la burbuja se apaga

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}

    function smooth(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
    function mix(a, b, k) { return a + (b - a) * k; }

    property real t: 0
    property real spin: 0.75     // empieza enseñando América
    property real omega: 0
    FrameAnimation {
        running: win.height > 100 && !win.over
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            win.t += dt;
            // Despacio al salir, un giro fuerte arriba y, si Zen tarda, sigue dando vueltas
            const up = win.smooth((win.t - win.tSnap) / 0.45);
            const down = win.smooth((win.t - win.tOpen + 0.25) / 0.6);
            win.omega = win.mix(win.mix(0.8, win.whirl, up), 2.6, down);
            win.spin += win.omega * dt;
        }
    }

    // ---- La ventana de Zen: la primera que no estuviera ya ----
    function zen(t) { return t.wayland && t.wayland.appId === appId; }
    property var before: []
    property real lead: leadCold
    Component.onCompleted: {
        before = Hyprland.toplevels.values.filter(zen).map(t => t.address);
        lead = before.length ? leadWarm : leadCold;
    }
    readonly property bool launchNow: t > 0 && t >= tOpen - lead
    onLaunchNowChanged: if (launchNow) launch()
    readonly property var app: launchNow ? Hyprland.toplevels.values.find(t => zen(t) && !before.includes(t.address)) : undefined
    property real born: -1
    onAppChanged: if (app && born < 0) { born = t; Hyprland.refreshToplevels(); }
    readonly property var box: app && app.lastIpcObject && app.lastIpcObject.size ? app.lastIpcObject : null
    readonly property real boxW: box ? box.size[0] : width * 0.9
    readonly property real boxH: box ? box.size[1] : height * 0.85
    readonly property real boxX: box ? box.at[0] + boxW / 2 : midX
    readonly property real boxY: box ? box.at[1] + boxH / 2 : midY
    readonly property real midX: width / 2
    readonly property real midY: (height + 52) / 2       // centro de la zona libre, bajo la barra
    // El muelle "gota" de hypr/Animations.lua (220 / 21), como en AppDrop.qml
    readonly property real age: born < 0 ? 0 : t - born
    readonly property real grown: 1 - Math.exp(-10.5 * age) * (Math.cos(10.48 * age) + Math.sin(10.48 * age))
    readonly property bool over: age > 0.5 || t > patience
    onOverChanged: if (over) finished()

    // ---- El movimiento ----
    readonly property real f: Math.max(0, t - tSnap)                      // desde que se despega
    readonly property real hSnap: radius * 1.12 + gap                     // altura a la que se rompe
    readonly property real hMid: height - midY
    // Atada, el cuello la frena; suelta, sale disparada, se pasa un poco y se queda flotando
    readonly property real freed: 1 - Math.exp(-5.2 * f) * (Math.cos(5.6 * f) + 0.93 * Math.sin(5.6 * f))
    readonly property real up: f > 0 ? mix(hSnap, hMid, freed) + 6 * Math.sin((f - 0.6) * 3) * smooth((f - 0.6) / 0.6)
                                     : mix(-radius * 1.35, hSnap, 1 - Math.pow(1 - t / tSnap, 2.4))
    // Gelatina: se alarga con el tirón y al soltarse tiembla
    readonly property real stretch: 1 + (f > 0 ? 0.15 * Math.exp(-4.2 * f) * Math.cos(15 * f) : 0.15 * Math.pow(t / tSnap, 2))
    readonly property real bx: mix(midX, boxX, Math.min(1, grown))
    readonly property real by: mix(height - up, boxY, Math.min(1, grown))
    readonly property real fade: 1 - smooth((t - patience + 0.5) / 0.5)

    ShaderEffect {
        id: orb
        readonly property bool tied: win.f < 0.45           // mientras quede agua en el borde
        property real radius: win.radius * (1 + 1.5 * Math.max(0, win.grown))
        property real cy: win.height - win.by
        property real low: tied ? 0 : cy - radius * 1.2 - 36
        property size size: Qt.size(width, height)
        width: radius * 2.4 + (tied ? 180 : 72)
        height: Math.max(1, cy + radius * 1.2 + 36 - low)
        x: win.bx - width / 2
        y: win.height - low - height
        visible: win.t > 0 && open < 1
        opacity: win.fade
        property real time: win.t
        property real spin: win.spin
        property real blurx: win.omega / 6.283 / 60 * 0.6
        property real stretch: win.stretch
        property real neck: win.f > 0 ? -170 * win.f : win.mix(62, 0, Math.pow(win.t / win.tSnap, 1.3))
        property real grip: win.mix(0.87, 1.5, win.smooth(win.f / 0.36))
        property real open: win.smooth(win.age / 0.26)
        property var map: mapa
        fragmentShader: "file://" + Quickshell.shellPath("shaders/webbubble.frag.qsb")
    }
    // ---- Fauna y flores (pedido por el usuario: más Frutiger Aero, nada marino) ----
    // Fotos de assets/osd. Al abrirse la ventana salen volando hacia fuera (burst) y se apagan.
    readonly property real burst: 1 + 1.6 * Math.max(0, grown)
    readonly property real life: fade * (1 - smooth(age / 0.32))
    function rnd(i, k) { return (i * [0.6180339, 0.7548776, 0.5698403, 0.3247179][k] + 0.17 * k + 0.11) % 1; }
    component Flor: Image {
        property int tone: 0                                     // 0 blanca, 1 rosa, 2 lila, 3 amarilla
        source: "assets/osd/flor-" + (tone % 4 * 2 + 1) + ".png"
        height: width; mipmap: true
        visible: opacity > 0.01
    }

    // Flores que nacen en el mundo y giran con él: longitud, latitud, tamaño
    Repeater {
        model: [ [-74, 5, 25], [-60, -14, 19], [-100, 40, 23], [-84, 52, 17], [-64, -36, 17], [-3, 41, 20], [18, 8, 25], [24, -22, 20], [4, 22, 18], [40, 54, 22], [78, 24, 24], [104, 36, 19], [100, 60, 20], [134, -24, 25], [138, 36, 16], [-42, 70, 17] ]
        Flor {
            required property var modelData
            required property int index
            readonly property real la: modelData[1] / 57.296
            readonly property real lo: modelData[0] / 57.296 + win.spin
            readonly property real mx: Math.cos(la) * Math.sin(lo)
            // el mismo eje inclinado que en el shader (K = 0.36)
            readonly property real nx: mx * 0.9359 - Math.sin(la) * 0.3523
            readonly property real ny: mx * 0.3523 + Math.sin(la) * 0.9359
            readonly property real nz: Math.cos(la) * Math.cos(lo)
            readonly property real far: orb.radius * 0.74 * 1.05
            tone: index
            width: 1.25 * modelData[2] * (0.62 + 0.38 * Math.max(0, nz)) * orb.radius / win.radius
                   * win.smooth((win.t - 0.12 - index * 0.035) / 0.3)          // brotan una tras otra
            x: win.bx + nx * far / Math.sqrt(win.stretch) - width / 2
            y: win.by - ny * far * win.stretch - height / 2
            rotation: Math.atan2(nx, ny) * 57.3 * (1 - Math.max(0, nz)) + 8 * Math.sin(win.t * 4 + index)
            opacity: win.smooth((nz + 0.12) / 0.3) * (1 - orb.open) * win.fade
        }
    }

    // Flores que caen: las 24 primeras alrededor; el resto dentro de la burbuja, como en un globo de nieve
    Repeater {
        model: 36
        Flor {
            required property int index
            readonly property bool inside: index >= 24
            readonly property real h1: win.rnd(index, 0)
            readonly property real h2: win.rnd(index, 1)
            readonly property real h3: win.rnd(index, 2)
            readonly property real every: inside ? 1.0 + 0.5 * h3 : 1.7 + 0.8 * h3    // lo que dura una caída
            readonly property real u: ((win.t - 0.2) / every + (inside ? h2 : 0.6 * h2)) % 1
            readonly property real side: (h1 - 0.5) * 2
            readonly property real reach: orb.radius * 0.86 * Math.sqrt(1 - side * side * 0.6)    // hasta dónde cae dentro
            tone: Math.floor(((index * index * 0.3719 + index * 0.137) % 1) * 4)   // colores mezclados
            z: inside ? 0 : (h3 > 0.5 ? 1 : -1)
            width: inside ? 12 + 9 * h3 : 22 + 24 * h3 * h3 + 4 * h2
            x: win.bx - width / 2 + (inside ? side * orb.radius * 0.74 + 5 * Math.sin(u * 9 + index)
                                            : (side * 330 + (side < 0 ? -40 : 40) + 24 * Math.sin(u * 7 + index * 2)) * win.burst)
            y: (inside ? win.by - reach + 2 * reach * u : win.midY + (-300 + 560 * u) * win.burst) - height / 2
            rotation: index * 47 + (h2 > 0.5 ? 1 : -1) * 260 * u
            transform: Scale { origin.x: width / 2; origin.y: height / 2; yScale: 0.70 + 0.30 * Math.cos(win.t * (2 + 2 * h2) + index) }
            opacity: win.smooth((win.t - 0.15 - 0.3 * h3) / 0.25) * win.smooth(u / 0.14) * win.smooth((1 - u) / 0.18) * win.life
        }
    }

    // Palomas que le dan la vuelta al mundo: pasan por detrás (pequeñas) y por delante
    Repeater {
        model: [ { a: 0.4, w: 112, h: -34, r: 186 }, { a: 2.0, w: 84, h: 40, r: 226 }, { a: 3.6, w: 98, h: -86, r: 170 }, { a: 5.1, w: 74, h: 84, r: 256 } ]
        Item {
            required property var modelData
            required property int index
            readonly property real a: modelData.a + win.t * 1.9
            readonly property real near: Math.sin(a)                                    // 1 delante, -1 detrás
            readonly property real come: win.smooth((win.t - 0.35 - index * 0.1) / 0.7)   // llegan desde lejos
            z: near > 0 ? 2 : -2
            x: win.bx + Math.cos(a) * modelData.r * win.mix(2.6, 1, come) * win.burst
            y: win.by + (modelData.h + near * 34 - 150 * (1 - come)) * win.burst + 6 * Math.sin(win.t * 3 + index)
            scale: 0.78 + 0.22 * near
            opacity: come * win.life
            visible: opacity > 0.01
            Image {
                width: modelData.w; height: width; x: -width / 2; y: -height / 2
                source: "assets/osd/paloma.png"; mipmap: true
                mirror: near < 0
                rotation: 10 * Math.cos(a)
                transform: Scale { origin.y: modelData.w * 0.5; yScale: 0.78 + 0.22 * Math.sin(win.t * 13 + index * 2) }
            }
        }
    }

    // Mariposas: cada ala es media foto y se pliega
    Repeater {
        model: [ { x: -128, y: 62, w: 40 }, { x: 136, y: -52, w: 44 }, { x: 92, y: 104, w: 34 }, { x: -110, y: -92, w: 36 } ]
        Item {
            id: fly
            required property var modelData
            required property int index
            z: 2
            x: win.bx + (modelData.x + 22 * Math.sin(win.t * 1.7 + index * 1.4)) * win.burst
            y: win.by + (modelData.y + 14 * Math.sin(win.t * 2.6 + index * 2)) * win.burst
            rotation: 18 * Math.cos(win.t * 2 + index) + (modelData.x > 0 ? 16 : -16)
            opacity: win.smooth((win.t - 0.6 - index * 0.12) / 0.3) * win.life
            visible: opacity > 0.01
            Repeater {
                model: 2
                Image {
                    required property int index
                    width: fly.modelData.w / 2; height: fly.modelData.w * 0.9
                    x: index === 0 ? 0 : -width; y: -height / 2
                    source: "assets/osd/mariposa.png"
                    sourceClipRect: Qt.rect(index === 0 ? 45 : 0, 0, 45, 82)
                    transform: Scale { origin.x: index === 0 ? 0 : fly.modelData.w / 2; xScale: 0.25 + 0.75 * Math.abs(Math.sin(win.t * 9 + fly.index * 1.9)) }
                }
            }
        }
    }

    Image { id: mapa; visible: false; source: "assets/mundo/mapa.png"; mipmap: false }

    // Gotas que saltan del cuello al romperse y vuelven a caer
    Repeater {
        model: [ { x: 0, v: 40, r: 5 }, { x: -46, v: 190, r: 3.5 }, { x: 58, v: 150, r: 3 }, { x: 24, v: 260, r: 2.5 } ]
        Rectangle {
            required property var modelData
            readonly property real h: 52 + modelData.v * win.f - 700 * win.f * win.f
            visible: win.f > 0 && h > -8
            width: modelData.r * 2; height: width * 1.15; radius: modelData.r
            x: win.midX + modelData.x * win.f * 2.2 - modelData.r
            y: win.height - h - modelData.r
            color: "#d98ff6ff"
            border.width: 1; border.color: "#f0e8ffff"
        }
    }

    // Al abrirse: el borde de la burbuja crece con la ventana hasta ser su borde
    Rectangle {
        visible: win.born >= 0 && !win.over
        width: win.mix(2 * win.radius, win.boxW, win.grown); height: win.mix(2 * win.radius, win.boxH, win.grown)
        x: win.bx - width / 2; y: win.by - height / 2
        radius: Math.max(14, Math.min(width, height) / 2 * (1 - win.smooth(win.age / 0.3)))   // 14 = esquinas de las ventanas
        opacity: 1 - win.smooth((win.age - 0.12) / 0.34)
        readonly property real fill: 0.42 * (1 - win.smooth(win.age / 0.24))
        color: Qt.rgba(0.1, 0.75, 0.9, fill)
        border.width: 1.6; border.color: "#e6bffcff"
        Rectangle { anchors { fill: parent; margins: -2 } radius: parent.radius + 2; color: "transparent"; border.width: 2; border.color: "#5900f2fe" }
    }
}
