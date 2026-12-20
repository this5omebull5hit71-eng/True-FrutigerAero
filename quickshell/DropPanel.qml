import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// PANEL GOTA: cuelga de una cápsula de la barra como una gota a punto de caer, pero se
// queda pegada por un cuello. Es la hermana de BubbleMenu.qml (que sube desde abajo) y se
// usa igual que AquariumPanel.qml: lo que pongas dentro es el contenido. La usa MediaPanel.
// Es de cristal y está llena de agua (pedido por el usuario). Sin música, flota tranquila; con
// cada golpe de grave (`kick`) el agua salta. Lo pinta shaders/dropglass.frag.
PanelWindow {
    id: win

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    property var barWindow: null // la barra: un clic en ella no cuenta como "fuera"
    property bool animate: true  // false en modo gaming: aparece sin animación
    property bool shown: false
    property real centerX: screen ? screen.width / 2 : 0   // centro de la cápsula de la que cuelga
    property int panelWidth: 390   // tamaño del contenido
    property int panelHeight: 148
    property int room: 0           // sitio extra por debajo (ahí nadan los peces al sonar música)
    property int roomMax: 0        // el mayor que puede llegar a pedir
    property real beat: 0          // nivel de la música: agita la superficie
    property real t: animate ? 0 : 6   // reloj del agua, a 30 pasos por segundo
    FrameAnimation {
        property real late: 0
        running: win.animate && win.shown
        onTriggered: { late += frameTime; if (late > 0.03) { win.t += late; win.step(late); late = 0; } }
    }
    // Golpe de grave: un muelle (`swell`, -1..1) que hincha el agua y dos anillos que corren
    // por la superficie desde el centro (edad y fuerza de cada uno)
    property real swell: 0
    property real swellV: 0
    property vector4d rings: Qt.vector4d(9, 0, 9, 0)
    function kick(s) {
        if (!animate || !shown) return;
        swellV += 13 * s;
        rings = Qt.vector4d(0, s, rings.x, rings.y);
    }
    function step(dt) {
        dt = Math.min(dt, 0.05);
        if (Math.abs(swell) + Math.abs(swellV) > 0.004) {
            swellV += (-190 * swell - 8 * swellV) * dt;
            swell = Math.max(-1.2, Math.min(1.2, swell + swellV * dt));
        } else if (swell !== 0) { swell = 0; swellV = 0; }
        if (rings.x < 9 || rings.z < 9) rings = Qt.vector4d(Math.min(9, rings.x + dt), rings.y, Math.min(9, rings.z + dt), rings.w);
    }
    default property alias content: body.data

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    // Para MouthGlow.qml, el resplandor con que la cápsula se funde con el cuello
    readonly property color water: "#cc04495e"
    readonly property real pour: Math.min(1, drop.fall / 60)
    readonly property real neck: drop.neck
    function icon(code) { return String.fromCodePoint(code); }

    // La ventana es más grande que la gota, para que quepan el rebote y el halo
    readonly property int pad: 20
    implicitWidth: drop.bodyW + pad * 2
    implicitHeight: drop.rest0 + roomMax + 90

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore   // flota: no empuja las ventanas
    anchors { top: true; left: true }
    margins.top: 45                       // justo en la línea de abajo de la cápsula
    margins.left: Math.round(centerX - implicitWidth / 2)
    color: "transparent"
    // Zona que recibe clics (medidas fijas, en reposo); el resto los deja pasar
    mask: Region {
        x: win.pad; y: drop.restGap; width: drop.bodyW; height: drop.body0 + win.room
        Region { x: win.pad + drop.bodyW / 2 - drop.neckHalf; y: 8; width: drop.neckHalf * 2; height: drop.restGap }
    }

    // Empieza a caer cuando la ventana ya tiene tamaño (si no, se perdería el principio)
    onHeightChanged: if (height > 100 && !shown && !closeTimer.running) shown = true
    function close() {
        if (!shown) return;
        shown = false;
        closeTimer.start();
    }
    Timer { id: closeTimer; interval: win.animate ? 230 : 1; onTriggered: win.finished() }

    HyprlandFocusGrab {
        active: win.shown
        windows: win.barWindow ? [win, win.barWindow] : [win]
        onCleared: win.close()
    }

    // ========================================================
    // LA FORMA. Todo sale de un solo número, "fall": lo que ha bajado la parte de abajo.
    //   fall < bodyH : la gota se hincha pegada a la cápsula
    //   fall > bodyH : ya no crece; lo que sobra estira el cuello ("gap")
    // El muelle se pasa de largo: ahí el cuello se afina, como si fuera a soltarse, y vuelve.
    // ========================================================
    Item {
        id: drop
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.close()

        // AJUSTES
        readonly property real bodyW: win.panelWidth + 24
        readonly property real body0: win.panelHeight + 20    // sin el sitio de los peces
        property real extra: win.room
        Behavior on extra { enabled: win.animate && body.opacity > 0.5; SpringAnimation { spring: 1.9; damping: 0.28; epsilon: 0.2 } }
        readonly property real bodyH: body0 + extra
        readonly property real restGap: 42     // largo del cuello en reposo
        readonly property real neckHalf: 46    // medio grosor del cuello en reposo
        readonly property real mouth: 98       // medio ancho máximo pegado a la cápsula (su parte recta)
        readonly property real corner: 56      // esquinas de abajo
        readonly property real shoulder: 66    // cuánto se redondean los hombros bajo el cuello
        readonly property real rest0: body0 + restGap

        property real drip: win.animate ? 0 : rest0            // lo que ha bajado (muelle)
        // Flota: sube y baja despacio, y la panza se hincha con cada golpe
        // (lo estira el shader: recalcular el contorno en cada paso gastaba mucho)
        readonly property real sway: win.animate ? 2.4 * Math.sin(win.t * 1.5) * body.opacity : 0
        readonly property real fall: drip + extra * Math.min(1, drip / rest0)
        SpringAnimation {
            running: win.shown && win.animate
            target: drop; property: "drip"; to: drop.rest0
            spring: 2.3; damping: 0.17; epsilon: 0.2
        }
        // Cerrar: la cápsula se la bebe, sin rebote
        NumberAnimation {
            running: closeTimer.running && win.animate
            target: drop; property: "drip"; to: 0
            duration: 220; easing.type: Easing.InOutCubic
        }

        function mix(a, b, t) { return a + (b - a) * t; }
        readonly property real base: 10                                  // cuello mínimo
        readonly property real gap: Math.max(Math.min(base, fall), fall - bodyH)  // largo del cuello ahora
        readonly property real q: Math.max(0, Math.min(1, (gap - base) / (restGap - base)))   // 0 = hinchándose, 1 = colgando
        readonly property real over: Math.max(0, gap - restGap)          // cuánto se ha pasado
        readonly property real grown: Math.min(1, fall / bodyH)
        // Al estirarse se estrecha un poco, como el agua
        readonly property real w: mix(64, bodyW, Math.pow(grown, 1.15)) - Math.min(26, over * 0.5)
        readonly property real neck: mix(Math.min(w / 2, mouth - 10), neckHalf, Math.sqrt(q)) - Math.min(neckHalf - 18, over * 0.6)
        readonly property real cx: width / 2
        readonly property real topY: gap               // donde empieza el cuerpo
        readonly property real botY: Math.max(gap + 1, fall)

        readonly property real foot: Math.min(mouth, neck + mix(10, 46, q))   // medio ancho de la boca
        readonly property real born: Math.min(1, fall / 14)
        // Mitad izquierda del contorno, de arriba a abajo (la derecha es su espejo)
        readonly property var half: {
            const L = cx - w / 2, h = botY - topY;
            // Al nacer, casi todo es curva (gotita redonda); luego se queda en la esquina normal
            const rb = Math.min(mix(w / 2, corner, Math.pow(grown, 1.5)), w / 2, h * 0.75);
            const rs = Math.min(mix(30, shoulder, q), h - rb);
            const m = gap * 0.45;
            return { rb: rb, pts: [
                [cx - foot, 0], [cx - neck - (foot - neck) * 0.4, 0], [cx - neck, gap * 0.12], [cx - neck, m],   // boca
                [cx - neck, mix(m, topY + 6, q)], [L, topY - 26 * q], [L, topY + rs]                              // del cuello al hombro
            ] };
        }
        ShaderEffect {
            id: glassy
            readonly property real under: 18                 // margen de abajo, para el resplandor
            visible: drop.fall > 0.5
            opacity: Math.min(1, drop.fall / 45)
            width: parent.width
            height: drop.botY + under
            property size size: Qt.size(width, height)
            property real time: win.t
            property real halfW: drop.w / 2
            property real top_: under
            property real rt: drop.half.rb
            property real wet: body.opacity
            property real bodyY: drop.topY
            property real surf: drop.mix(-6, drop.topY + 13, drop.q)
            property real neck: drop.neck
            property real foot: drop.foot
            property real swell: win.swell
            property real stretch: drop.sway + 4 * win.swell
            property vector4d rings: win.rings
            property real beat: win.beat
            Behavior on beat { enabled: win.animate; NumberAnimation { duration: 110 } }
            property vector4d mouthCol: Qt.vector4d(win.water.r, win.water.g, win.water.b, win.water.a)
            // 24 puntos del hombro a la boca, medidos desde el centro y desde abajo
            readonly property var dots: {
                const h = drop.half.pts, out = [];
                const at = (a, b, c, d, t) => [0, 1].map(i => {
                    const u = 1 - t;
                    return u * u * u * a[i] + 3 * u * u * t * b[i] + 3 * u * t * t * c[i] + t * t * t * d[i];
                });
                for (let i = 0; i <= 17; i++) out.push(at(h[6], h[5], h[4], h[3], Math.pow(i / 17, 1.25)));
                for (let i = 1; i <= 6; i++) out.push(at(h[3], h[2], h[1], h[0], i / 6));
                return out.map(p => [drop.cx - p[0], height - p[1]]);
            }
            function pack(k) {      // cada columna de la matriz lleva dos puntos
                const d = dots.slice(k, k + 8), m = [];
                for (let row = 0; row < 4; row++)
                    for (let col = 0; col < 4; col++) m.push(d[col * 2 + (row >> 1)][row & 1]);
                return Qt.matrix4x4(...m);
            }
            property matrix4x4 pa: pack(0)
            property matrix4x4 pb: pack(8)
            property matrix4x4 pc: pack(16)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/dropglass.frag.qsb")
        }

        // La línea de la cápsula sigue un poco por encima de la boca y se apaga hacia el
        // centro. Hace falta copiarla: el blur borra la de verdad bajo la gota.
        Rectangle {
            id: rim
            readonly property color ink: "#b300f2fe"   // lo que iguala al borde de GlassCapsule
            readonly property color mid: Qt.rgba(ink.r, ink.g, ink.b, ink.a * (1 - drop.born))
            readonly property real run: Math.min(0.45, 28 / width)
            x: Math.round(drop.cx - drop.foot)
            width: 2 * (drop.cx - x); height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: rim.ink }
                GradientStop { position: rim.run; color: rim.mid }
                GradientStop { position: 1 - rim.run; color: rim.mid }
                GradientStop { position: 1.0; color: rim.ink }
            }
        }

        // CONTENIDO: viaja con la parte de abajo y aparece cuando ya cabe
        Item {
            id: body
            x: drop.cx - width / 2
            y: drop.botY - drop.extra + drop.sway - height - 2
            width: win.panelWidth
            height: win.panelHeight
            opacity: Math.max(0, Math.min(1, (drop.drip - drop.body0 * 0.95) / (drop.body0 * 0.2)))
            visible: opacity > 0
        }
    }
}
