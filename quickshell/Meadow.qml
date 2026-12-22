import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// MENÚ DE APAGADO "PRADERA DE NOCHE" (idea del usuario: Frutiger Aero realista y de noche,
//   sustituye a wlogout). La escena la pinta shaders/night.frag una sola vez (cielo con
//   nubes, un planeta con anillos, la Tierra, ciudad, lago y colinas) y se guarda como foto:
//   después no gasta. Encima se mueven estrellas, luciérnagas, burbujas y una mariposa.
//   Cinco briznas de hierba con una gota de rocío colgando de la punta: cada gota es un
//   botón y dentro se ve la pradera del revés (shaders/dew.frag), como en una gota de verdad.
//   Al pulsar una, su cuello se estira y se rompe, cae temblando al lago, levanta una corona de
//   agua y un chorro (shaders/splash.frag) y abre ondas (lake.frag). Luego se hace la acción.
//   Teclas: L E U R S (como en wlogout), ← → y Enter, Esc o clic en el cielo para salir.
//   Todo sale de un reloj (t, en segundos). Iconos y adornos en assets/pradera.
//   Para probar sin apagar nada: QS_PRADERA_PRUEBA=1 quickshell (solo escribe la acción).
//   QS_PRADERA_RITMO=0.2 la pone a cámara lenta, para revisar la caída, y QS_PRADERA_PULSA=4 pulsa sola una gota (solo en prueba).
PanelWindow {
    id: menu

    signal finished()             // avisa a shell.qml de que ya puede destruirlo
    property bool animate: true   // false en modo gaming: aparece quieto y sin caída
    readonly property real pace: parseFloat(Quickshell.env("QS_PRADERA_RITMO")) || 1
    readonly property int autoPick: parseInt(Quickshell.env("QS_PRADERA_PULSA") || "-1")   // pruebas: pulsa sola esa gota (0-4)
    readonly property bool dryRun: Quickshell.env("QS_PRADERA_PRUEBA") === "1"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-pradera"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore   // cubre también la barra
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    readonly property var actions: [
        { name: "lock",     text: "Bloquear",      key: "l", cmd: "quickshell ipc call bar lock || pidof hyprlock || hyprlock" },
        { name: "logout",   text: "Cerrar sesión", key: "e", cmd: "loginctl terminate-user $USER" },
        { name: "suspend",  text: "Suspender",     key: "u", cmd: "systemctl suspend" },
        { name: "reboot",   text: "Reiniciar",     key: "r", cmd: "systemctl reboot" },
        { name: "shutdown", text: "Apagar",        key: "s", cmd: "systemctl poweroff" }
    ]

    // ========================================================
    // AJUSTES (medidas pensadas para 1366x768; se escalan a otra pantalla)
    // ========================================================
    readonly property real dropR: 56          // medio ancho de cada gota
    readonly property var tipX: [263, 473, 683, 893, 1103]   // punta de cada brizna
    readonly property var tipY: [420, 392, 378, 392, 420]   // bajas: el árbol de la foto queda a la vista
    readonly property real ground: 650        // donde cae la gota (en el lago)
    readonly property real gravity: 1500      // px/s²
    readonly property real tPinch: 0.34       // s que tarda en estirarse y romperse el cuello
    readonly property real sag: 46            // px que baja mientras se estira
    readonly property real farR: 0.64         // tamaño al llegar al lago (cae alejándose un poco)
    readonly property real tShow: 1.05        // s que se ve la salpicadura antes de hacer la acción
    readonly property real fadeTime: 0.32     // s que tarda en irse
    // Al bloquear, la pradera se funde a negro (más despacio) y el bloqueo nace de ese negro
    // (pedido por el usuario: antes había un corte). La pradera sigue en negro `lockHold` s,
    // hasta que el bloqueo la tapa, para que no asome el escritorio entre medias.
    readonly property real lockFade: 0.6
    readonly property real lockHold: 1.2

    readonly property real sx: width / 1366
    readonly property real sy: height / 768
    // Las colinas suben con rebote al abrir y se hunden al cerrar
    readonly property real groundShift: 230 * sy * (1 - backOut(0.12, 0.7, t)) + 260 * fade * fade

    // ========================================================
    // RELOJ
    // ========================================================
    property real t: animate ? 0 : 10     // segundos desde que se abrió
    property real fade: 0                 // 0..1 al cerrar
    property bool leaving: false
    property bool done: false
    property int sel: -1                  // gota bajo el ratón o elegida con flechas
    property int picked: -1               // gota que cae
    property real pickT: 0
    property bool ran: false
    property bool toLock: false           // se va a negro y luego bloquea
    property real holdT: 0

    FrameAnimation {
        running: menu.animate && !menu.done
        onTriggered: {
            menu.t += frameTime * menu.pace;
            if (menu.dryRun && menu.autoPick >= 0 && menu.picked < 0 && menu.t > 2) menu.pick(menu.autoPick);
            if (menu.picked >= 0 && !menu.ran && menu.hitT > menu.tShow)
                menu.run(menu.picked);
            if (menu.leaving) {
                menu.fade = Math.min(1, menu.fade + frameTime / (menu.toLock ? menu.lockFade : menu.fadeTime));
                if (menu.fade < 1) return;
                if (menu.toLock) {
                    if (menu.holdT === 0) menu.exec(menu.actions[menu.picked]);     // ya en negro: bloquea
                    menu.holdT += frameTime;
                    if (menu.holdT < menu.lockHold) return;
                }
                menu.done = true; menu.finished();
            }
        }
    }

    function clamp01(x) { return Math.max(0, Math.min(1, x)); }
    function smooth(a, b, x) { const u = clamp01((x - a) / (b - a)); return u * u * (3 - 2 * u); }
    // Sube y se pasa un poco (como un muelle corto)
    function backOut(a, b, x) { const u = clamp01((x - a) / (b - a)) - 1; return 1 + 2.7 * u * u * u + 1.7 * u * u; }
    // Gelatina: crece, se pasa y tiembla hasta quedarse
    function jelly(x) { return x <= 0 ? 0 : 1 - Math.exp(-5.5 * x) * Math.cos(11 * x); }

    // ---- La gota que cae ----
    // Tras romperse el cuello cae recta desde donde estaba la punta (la brizna se mece).
    readonly property real sincePick: picked >= 0 ? t - pickT : 0
    readonly property real freeT: sincePick - tPinch               // desde que se suelta
    readonly property real v0: 2 * sag / tPinch                    // velocidad que ya lleva
    readonly property point from: {
        if (picked < 0) return Qt.point(0, 0);
        const bx = tipX[picked] - 95, by = 768 + 20 / sy;
        const a = swayAt(picked, pickT + tPinch, 0) * Math.PI / 180;
        const x = 95, y = tipY[picked] + dropR * 1.05 + sag - by;
        return Qt.point(bx + x * Math.cos(a) - y * Math.sin(a), by + x * Math.sin(a) + y * Math.cos(a));
    }
    readonly property real dropH: ground - dropR * farR - from.y    // lo que cae hasta tocar el agua
    readonly property real tFall: (Math.sqrt(v0 * v0 + 2 * gravity * Math.max(dropH, 1)) - v0) / gravity
    readonly property real hitT: picked >= 0 && animate ? freeT - tFall : -1   // desde el choque

    // Inclinación de cada brizna: viento, ratón, el peso de la gota al estirarse y el latigazo al soltarla
    function swayAt(i, time, hv) {
        let a = (animate ? 1.3 * Math.sin(time * 1.05 + i * 1.7) : 0) + 2.5 * hv;
        if (picked === i) {
            const s = time - pickT, u = clamp01(s / tPinch);
            a += s < tPinch ? 2.6 * u * u : 2.6 * Math.exp(-3.2 * (s - tPinch)) * Math.cos(13 * (s - tPinch));
        }
        return a;
    }

    function pick(i) {
        if (i < 0 || picked >= 0 || leaving) return;
        picked = i; pickT = t;
        if (!animate) run(i);
    }
    function run(i) {
        if (ran) return;
        ran = true;
        const a = actions[i];
        if (a.name === "lock" && animate) toLock = true;      // bloquea al terminar el fundido
        else exec(a);
        close();
    }
    function exec(a) {
        if (dryRun) console.log("PRADERA ACCION " + a.name);
        else Quickshell.execDetached(["sh", "-c", a.cmd]);
    }
    function close() {
        if (leaving) return;
        leaving = true;
        if (!animate) { done = true; finished(); }
    }

    // ========================================================
    // ESCENA PINTADA UNA VEZ (night.frag): la foto real pasada a noche, en dos capas
    // (cielo y paisaje). Las capas se ven en pantalla y también las leen las gotas.
    // ========================================================
    Image { id: photoImg; source: "assets/pradera/pradera.jpg"; visible: false }
    Image { id: earthImg; source: "assets/pradera/tierra.jpg"; sourceSize: Qt.size(640, 640); visible: false }
    ShaderEffect {
        id: skyPaint
        width: menu.width; height: menu.height
        property real part: 0
        property var photo: photoImg
        property var earth: earthImg
        fragmentShader: "file://" + Quickshell.shellPath("shaders/night.frag.qsb")
    }
    ShaderEffect {
        id: groundPaint
        width: menu.width; height: menu.height
        property real part: 1
        property var photo: photoImg
        property var earth: earthImg
        fragmentShader: "file://" + Quickshell.shellPath("shaders/night.frag.qsb")
    }

    // ========================================================
    // ESCENA
    // ========================================================
    Item {
        id: scene
        anchors.fill: parent
        opacity: menu.toLock ? 1 : 1 - menu.fade * menu.fade

        // Clic en el cielo o la hierba = salir
        MouseArea { anchors.fill: parent; onClicked: menu.close() }

        ShaderEffectSource {
            id: skyTex
            anchors.fill: parent
            sourceItem: skyPaint
            hideSource: true
            live: false
            opacity: menu.smooth(0, 0.45, menu.t)
        }

        // Estrellas que titilan
        Repeater {
            model: 18
            Rectangle {
                required property int index
                readonly property real h1: (index * 0.6180339) % 1
                readonly property real h2: (index * 0.7548776 + 0.3) % 1
                width: (1.5 + 1.5 * ((index * 7) % 3) / 2) * menu.sx; height: width; radius: width / 2
                x: h1 * menu.width
                y: h2 * 330 * menu.sy
                color: "#e8f4ff"
                visible: Math.hypot(x - 1110 * menu.sx, y - 128 * menu.sy) > 135 * menu.sx
                opacity: menu.smooth(0.3, 0.9, menu.t) * (0.35 + 0.65 * (0.5 + 0.5 * Math.sin(menu.t * (1.3 + h1 * 2.5) + index * 2.1)))
            }
        }
        // Estrella fugaz, cada 7 s
        Item {
            readonly property real u: ((menu.t + 4) % 7) / 0.9
            visible: menu.animate && u < 1
            x: (420 + 380 * u) * menu.sx
            y: (40 + 150 * u) * menu.sy
            rotation: 21.5
            opacity: Math.sin(Math.PI * Math.min(u, 1))
            Rectangle {
                width: 140 * menu.sx; height: 2
                x: -width; y: -1
                radius: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#00bfe8ff" }
                    GradientStop { position: 1; color: "#ffffffff" }
                }
            }
            Rectangle { width: 4; height: 4; radius: 2; x: -2; y: -2; color: "#ffffff" }
        }
        // Burbujas que brillan y suben
        Repeater {
            model: [ { x: 150, s: 46, v: 30, o: 0 }, { x: 1250, s: 30, v: 40, o: 300 }, { x: 610, s: 22, v: 36, o: 520 }, { x: 990, s: 36, v: 26, o: 140 } ]
            Image {
                required property var modelData
                readonly property real span: menu.height + 120
                readonly property real h: (modelData.o + menu.t * modelData.v) % span
                source: "assets/pradera/bubble.svg"
                sourceSize: Qt.size(128, 128)
                width: modelData.s * menu.sx; height: width
                x: modelData.x * menu.sx + 18 * Math.sin(menu.t * 0.9 + modelData.o)
                y: menu.height - h
                opacity: menu.smooth(0.4, 1.0, menu.t) * menu.smooth(0, 120, h) * (1 - menu.smooth(span - 200, span - 60, h))
            }
        }

        // Pájaros en bandada (en V) que cruzan por delante del planeta
        Repeater {
            model: [ { dx: 0, dy: 0, s: 1.0 }, { dx: 30, dy: 13, s: 0.85 }, { dx: 30, dy: -12, s: 0.9 }, { dx: 60, dy: 25, s: 0.75 }, { dx: 62, dy: -23, s: 0.8 } ]
            Image {
                required property var modelData
                required property int index
                readonly property real lane: menu.width + 400 * menu.sx
                readonly property real head: menu.width + 120 * menu.sx - ((menu.t * 34 + 620) % (lane / menu.sx)) * menu.sx
                source: "assets/pradera/bird.svg"
                sourceSize: Qt.size(64, 32)
                width: 36 * modelData.s * menu.sx; height: width / 2
                x: head + modelData.dx * menu.sx
                y: (150 + modelData.dy + 18 * Math.sin(menu.t * 0.4)) * menu.sy + 2 * Math.sin(menu.t * 2 + index)
                opacity: menu.smooth(0.5, 1.2, menu.t)
                transform: Scale {
                    origin.x: width / 2; origin.y: height * 0.55
                    yScale: menu.animate ? Math.sin(menu.t * 6.5 + index * 0.9) : 1
                }
            }
        }

        // Colinas: suben desde abajo con rebote; al cerrar, se hunden
        ShaderEffectSource {
            id: groundTex
            anchors.fill: parent
            sourceItem: groundPaint
            hideSource: true
            live: false
            transform: Translate { y: menu.groundShift }
        }

        // Lo que va pegado a las colinas sube con ellas
        Item {
            anchors.fill: parent
            transform: Translate { y: menu.groundShift }

            // Lago animado: ondas que avanzan, reflejos y el camino de la luna (shaders/lake.frag)
            ShaderEffect {
                readonly property real shore: 0.792          // igual que WATER en night.frag
                y: parent.height * shore
                width: parent.width; height: parent.height * (1 - shore)
                property var sky: skyTex
                property var ground: groundTex
                property var photo: photoImg
                property real time: menu.t
                property real waterY: shore
                property real moonX: 1110 / 1366
                property real dropT: menu.hitT
                property point dropAt: Qt.point(menu.from.x, menu.ground)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/lake.frag.qsb")
            }

            // Televisor de tubo tirado en la loma, lejos, con la pantalla encendida (shaders/tv.frag)
            Image {
                source: "assets/pradera/glow.svg"
                width: 190 * menu.sx; height: 140 * menu.sx
                x: 1240 * menu.sx - width / 2; y: 318 * menu.sy - height / 2
                opacity: menu.smooth(1.0, 1.6, menu.t) * (menu.animate ? 0.85 + 0.15 * Math.sin(menu.t * 7) : 1)
            }
            ShaderEffect {
                width: 68 * menu.sx; height: 83 * menu.sx
                x: 1252 * menu.sx - width / 2; y: 322 * menu.sy - height / 2
                rotation: 7
                property var source: Image { source: "assets/pradera/tele.png"; visible: false }
                property real time: menu.t
                property real power: menu.smooth(1.0, 1.25, menu.t)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/tv.frag.qsb")
            }

            // Esferas de cristal flotando en el lago (dentro, la escena del revés)
            Repeater {
                model: [ { x: 366, y: 676, r: 40, p: 0 }, { x: 1246, y: 664, r: 30, p: 1.7 }, { x: 1326, y: 690, r: 20, p: 3.1 } ]
                Item {
                    required property var modelData
                    readonly property real rad: modelData.r * menu.sx
                    x: modelData.x * menu.sx - rad
                    // al pasarle por debajo las ondas de la gota, cabecea
                    readonly property real wave: menu.hitT - Math.hypot(modelData.x - menu.from.x, (modelData.y - menu.ground) / 0.26) / 165
                    readonly property real bob: menu.hitT > 0 && wave > 0 ? 7 * Math.exp(-2.2 * wave) * Math.sin(13 * wave) : 0
                    y: modelData.y * menu.sy - rad + 2.5 * Math.sin(menu.t * 1.2 + modelData.p) - bob * menu.sy
                    width: 2 * rad; height: 2 * rad
                    opacity: menu.smooth(0.9, 1.4, menu.t)
                    ShaderEffect {
                        anchors.fill: parent
                        property var sky: skyTex
                        property var ground: groundTex
                        property point center: Qt.point(modelData.x / 1366, modelData.y / 768)
                        property size radius: Qt.size(modelData.r / 1366 * 0.8, modelData.r / 768 * 0.8)
                        property real hover: 0
                        property real sphere: 1
                        property real len: 1
                        property real neck: 0
                        property real thin: 0
                        fragmentShader: "file://" + Quickshell.shellPath("shaders/dew.frag.qsb")
                    }
                }
            }
        }

        // Luciérnagas sobre la hierba
        Repeater {
            model: 10
            Image {
                required property int index
                readonly property real h1: (index * 0.6180339 + 0.1) % 1
                readonly property real h2: (index * 0.4142135 + 0.5) % 1
                source: "assets/pradera/firefly.svg"
                sourceSize: Qt.size(48, 48)
                width: (14 + 10 * h2) * menu.sx; height: width
                x: h1 * menu.width + 34 * Math.sin(menu.t * (0.35 + 0.3 * h2) + index) - width / 2
                y: (440 + 150 * h2) * menu.sy + 18 * Math.sin(menu.t * (0.5 + 0.4 * h1) + index * 1.7) - height / 2
                opacity: menu.smooth(0.9, 1.6, menu.t) * (0.25 + 0.75 * Math.pow(0.5 + 0.5 * Math.sin(menu.t * (1.1 + h1) + index * 3.3), 2))
            }
        }

        // Bandada de mariposas morpho azules (foto real)
        Repeater {
            model: [ { a: 0.9, b: 0.7, p: 0, s: 1.0 }, { a: 0.7, b: 1.1, p: 1.3, s: 0.8 }, { a: 1.2, b: 0.8, p: 2.6, s: 0.9 },
                     { a: 0.8, b: 1.3, p: 3.9, s: 0.7 }, { a: 1.1, b: 0.6, p: 5.2, s: 0.85 }, { a: 0.6, b: 0.9, p: 0.7, s: 0.65 } ]
            Item {
                id: fly
                required property var modelData
                required property int index
                readonly property real k: menu.t * 0.09 + 0.3
                x: (680 + 520 * Math.sin(k * 2.1) + 70 * Math.sin(menu.t * modelData.a + modelData.p)) * menu.sx
                y: (430 + 100 * Math.sin(k * 3.3 + 1) + 45 * Math.cos(menu.t * modelData.b + modelData.p) + 10 * Math.sin(menu.t * 3 + index)) * menu.sy
                rotation: 14 * Math.cos(menu.t * modelData.a + modelData.p)
                opacity: menu.smooth(1.4 + 0.1 * index, 2.0 + 0.1 * index, menu.t)
                readonly property real flap: menu.animate ? 0.2 + 0.8 * Math.abs(Math.sin(menu.t * 8.5 + index * 1.9)) : 0.8
                // Cada ala es media foto (mariposa.png); el cuerpo queda en x = 0
                readonly property real w: 46 * fly.modelData.s * menu.sx
                Repeater {
                    model: 2
                    Item {
                        required property int index
                        width: fly.w / 2; height: fly.w * 0.9
                        x: index === 0 ? 0 : -width; y: -height / 2
                        clip: true
                        transform: Scale { origin.x: index === 0 ? 0 : fly.w / 2; xScale: fly.flap }
                        Image {
                            source: "assets/pradera/mariposa.png"
                            width: fly.w; height: fly.w * 0.9
                            x: index === 0 ? -fly.w / 2 : 0
                            opacity: 0.92
                        }
                    }
                }
            }
        }

        // Briznas con su gota
        Repeater {
            model: menu.actions.length
            Item {
                id: dew
                required property int index
                readonly property var act: menu.actions[index]
                readonly property real tx: menu.tipX[index] * menu.sx
                readonly property real ty: menu.tipY[index] * menu.sy
                readonly property real bx: tx - 95 * menu.sx
                readonly property real by: menu.height + 20
                readonly property real rad: menu.dropR * menu.sx
                readonly property real grow: menu.backOut(0.45 + 0.07 * index, 0.9 + 0.07 * index, menu.t)
                readonly property real form: menu.animate ? menu.jelly(menu.t - 0.85 - 0.07 * index) : 1
                readonly property bool falling: menu.picked === index
                readonly property bool gone: falling && menu.freeT >= 0          // ya se soltó
                readonly property real pinch: falling ? menu.clamp01(menu.sincePick / menu.tPinch) : 0
                property real hv: menu.sel === index && !falling ? 1 : 0
                Behavior on hv { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                readonly property real sway: menu.swayAt(index, menu.t, hv)

                anchors.fill: parent
                transform: [
                    Scale { origin.x: dew.bx; origin.y: dew.by; yScale: dew.grow },
                    Rotation { origin.x: dew.bx; origin.y: dew.by; angle: dew.sway }
                ]

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 0
                        strokeColor: "transparent"
                        fillGradient: LinearGradient {
                            x1: dew.bx - 20; y1: 0; x2: dew.tx; y2: 0
                            GradientStop { position: 0; color: "#050f0d" }
                            GradientStop { position: 0.5; color: "#10261f" }
                            GradientStop { position: 1; color: "#2b4a40" }
                        }
                        startX: dew.bx - 9; startY: dew.by
                        PathCubic { control1X: dew.bx - 16; control1Y: dew.ty + 150; control2X: dew.tx - 50; control2Y: dew.ty - 98; x: dew.tx; y: dew.ty }
                        PathCubic { control1X: dew.tx - 36; control1Y: dew.ty - 80; control2X: dew.bx + 4; control2Y: dew.ty + 160; x: dew.bx + 9; y: dew.by }
                    }
                    // Luz de luna en el borde de la brizna
                    ShapePath {
                        strokeWidth: 1
                        strokeColor: "#5590c0cc"
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        startX: dew.bx - 3; startY: dew.by - 40
                        PathCubic { control1X: dew.bx - 10; control1Y: dew.ty + 150; control2X: dew.tx - 46; control2Y: dew.ty - 92; x: dew.tx - 4; y: dew.ty - 2 }
                    }
                }

                // La gota: cuelga de la punta (crece desde arriba). Al pulsarla pesa, y el cuello se estira
                Item {
                    id: drop
                    readonly property real body: 1.1 * dew.rad                   // medio alto del cuerpo
                    readonly property real len: 1 + dew.pinch * dew.pinch * menu.sag * menu.sy / body
                    visible: !dew.gone && dew.form > 0.01
                    width: 2 * dew.rad; height: body * (1 + len)
                    x: dew.tx - dew.rad
                    y: dew.ty - 0.05 * dew.rad
                    transformOrigin: Item.Top
                    scale: dew.form * (1 + 0.1 * dew.hv)

                    ShaderEffect {
                        anchors.fill: parent
                        property var sky: skyTex
                        property var ground: groundTex
                        property point center: Qt.point(dew.tx / menu.width, (drop.y + drop.body * drop.len) / menu.height)
                        property size radius: Qt.size(dew.rad / menu.width, 1.1 * dew.rad / menu.height)
                        property real hover: dew.hv
                        property real sphere: 0
                        property real len: drop.len
                        property real neck: menu.smooth(0, 0.8, dew.pinch)
                        property real thin: 1 - 0.85 * menu.smooth(0.35, 1, dew.pinch)
                        fragmentShader: "file://" + Quickshell.shellPath("shaders/dew.frag.qsb")
                    }
                    Image {
                        source: "assets/pradera/" + dew.act.name + ".svg"
                        width: dew.rad * (0.82 + 0.14 * dew.hv); height: width
                        sourceSize: Qt.size(96, 96)
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: drop.body * (drop.len + 0.1) - height / 2
                        opacity: 0.95
                    }
                }
                // Lo que queda en la punta al romperse el cuello: una perlita que tiembla
                ShaderEffect {
                    readonly property real j: 0.30 * Math.exp(-5 * menu.freeT) * Math.cos(30 * menu.freeT)
                    visible: dew.gone
                    width: 15 * menu.sx * (1 - j); height: 17 * menu.sx * (1 + j)
                    x: dew.tx - width / 2; y: dew.ty - 2
                    property var sky: skyTex
                    property var ground: groundTex
                    property point center: Qt.point(dew.tx / menu.width, dew.ty / menu.height)
                    property size radius: Qt.size(0.02, 0.035)
                    property real hover: 0
                    property real sphere: 0
                    property real len: 1
                    property real neck: 0
                    property real thin: 0
                    fragmentShader: "file://" + Quickshell.shellPath("shaders/dew.frag.qsb")
                }
            }
        }

        // La gota en el aire: recoge la cola, tiembla (alta y ancha por turnos) y entra en el lago.
        // Se corta en la línea del agua.
        Item {
            visible: menu.freeT >= 0 && menu.hitT < 0.09 && menu.animate && menu.picked >= 0
            width: menu.width; height: (menu.ground + 5) * menu.sy
            clip: true
            Item {
                id: free
                readonly property real f: Math.max(menu.freeT, 0)
                readonly property real size: 1 - (1 - menu.farR) * menu.smooth(0, menu.tFall, f)
                readonly property real wob: 0.13 * Math.exp(-3.5 * f) * Math.sin(24 * f)
                readonly property real tail: Math.exp(-f / 0.035)
                readonly property real rx: menu.dropR * menu.sx * size * (1 + wob)
                readonly property real ry: menu.dropR * menu.sx * size * (1.1 - 0.1 * menu.smooth(0, 0.12, f)) * (1 - wob)
                readonly property real len: 1 + tail * menu.sag / (1.1 * menu.dropR)
                width: 2 * rx; height: ry * (1 + len)
                x: menu.from.x * menu.sx - rx
                y: (menu.from.y + menu.v0 * f + 0.5 * menu.gravity * f * f) * menu.sy - ry * len
                ShaderEffect {
                    anchors.fill: parent
                    property var sky: skyTex
                    property var ground: groundTex
                    property point center: Qt.point(menu.from.x / 1366, (free.y + free.ry * free.len) / menu.height)
                    property size radius: Qt.size(free.rx / menu.width, free.ry / menu.height)
                    property real hover: 0
                    property real sphere: 0
                    property real len: free.len
                    property real neck: 1
                    property real thin: 0.15 * free.tail
                    fragmentShader: "file://" + Quickshell.shellPath("shaders/dew.frag.qsb")
                }
                // el dibujo se disuelve en el agua durante la caída
                Image {
                    source: menu.picked >= 0 ? "assets/pradera/" + menu.actions[menu.picked].name + ".svg" : ""
                    width: free.rx * 0.82; height: width
                    sourceSize: Qt.size(96, 96)
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: free.ry * (free.len + 0.1) - height / 2
                    opacity: 0.95 * (1 - menu.smooth(0.3, 1, free.f / menu.tFall))
                }
            }
        }

        // Salpicadura en 3D (shaders/splash.frag). Solo existe el segundo que dura.
        ShaderEffect {
            readonly property real w: 460
            readonly property real h: 230
            visible: menu.hitT > 0 && menu.hitT < 1.1
            x: (menu.from.x - w / 2) * menu.sx; y: (menu.ground - 180) * menu.sy
            width: w * menu.sx; height: h * menu.sy
            property var sky: skyTex
            property var ground: groundTex
            property real hitT: menu.hitT
            property size box: Qt.size(w, h)
            property point foot: Qt.point(w / 2, 180)
            property point at: Qt.point(menu.from.x, menu.ground)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/splash.frag.qsb")
        }

        // Etiquetas: pastillas brillantes tipo Aero, quietas bajo cada gota
        Repeater {
            model: menu.actions.length
            Item {
                required property int index
                readonly property var act: menu.actions[index]
                readonly property bool lit: menu.sel === index
                width: pill.width; height: pill.height
                x: menu.tipX[index] * menu.sx - width / 2
                y: (menu.tipY[index] + menu.dropR * 2.35 + 14) * menu.sy
                opacity: menu.picked === index ? 1 - menu.clamp01((menu.t - menu.pickT) / 0.12)
                       : menu.picked >= 0 ? 0.35 : menu.smooth(1.0 + 0.07 * index, 1.3 + 0.07 * index, menu.t)
                scale: lit ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                Rectangle {
                    id: pill
                    width: row.implicitWidth + 26; height: 28
                    radius: height / 2
                    // Cristal oscuro con brillo arriba, como las cápsulas de la barra
                    border.width: 1
                    border.color: lit ? "#00f2fe" : "#8058c8e8"
                    gradient: Gradient {
                        GradientStop { position: 0; color: lit ? "#e0245a80" : "#d0163a58" }
                        GradientStop { position: 0.5; color: lit ? "#e0103850" : "#d00a2640" }
                        GradientStop { position: 0.51; color: lit ? "#e0062638" : "#d0041828" }
                        GradientStop { position: 1; color: lit ? "#e00e3a54" : "#d00a2438" }
                    }
                    Row {
                        id: row
                        anchors.centerIn: parent
                        spacing: 8
                        Text {
                            text: act.text
                            color: "#e2f8ff"
                            font.family: "Cantarell"; font.pixelSize: 14; font.weight: Font.Bold
                        }
                        Rectangle {
                            width: 18; height: 18; radius: 5
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#3000f2fe"
                            Text {
                                anchors.centerIn: parent
                                text: act.key.toUpperCase()
                                color: "#7feaff"
                                font.family: "Cantarell"; font.pixelSize: 11; font.weight: Font.Bold
                            }
                        }
                    }
                }
            }
        }

        // Zonas de clic de las gotas (quietas, no se mecen)
        Repeater {
            model: menu.actions.length
            MouseArea {
                required property int index
                width: menu.dropR * 2.3 * menu.sx; height: menu.dropR * 3.1 * menu.sy
                x: menu.tipX[index] * menu.sx - width / 2
                y: (menu.tipY[index] - 6) * menu.sy
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: menu.sel = index
                onExited: if (menu.sel === index) menu.sel = -1
                onClicked: menu.pick(index)
            }
        }

        Text {
            anchors { right: parent.right; bottom: parent.bottom; margins: 18 }
            text: "Esc para volver"
            color: "#9fdcff"
            font.family: "Cantarell"; font.pixelSize: 13
            opacity: 0.85 * menu.smooth(1.2, 1.6, menu.t)
        }
    }

    // Teclado
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Escape) menu.close();
            else if (e.key === Qt.Key_Left) menu.sel = menu.sel <= 0 ? menu.actions.length - 1 : menu.sel - 1;
            else if (e.key === Qt.Key_Right) menu.sel = (menu.sel + 1) % menu.actions.length;
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) menu.pick(menu.sel);
            else {
                const k = e.text.toLowerCase();
                for (let i = 0; i < menu.actions.length; i++)
                    if (menu.actions[i].key === k) { menu.pick(i); break; }
            }
            e.accepted = true;
        }
    }

    // Velo negro del paso al bloqueo
    Rectangle {
        anchors.fill: parent
        color: "black"
        visible: menu.toLock
        opacity: menu.smooth(0, 1, menu.fade)
    }
}
