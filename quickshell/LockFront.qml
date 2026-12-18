import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// LO DE DELANTE DEL BLOQUEO, encima de LockScene (mosaico 5, elegido por el usuario:
// "la cascada es la música"):
//   - todo con fotos reales (lo pidió el usuario: el globo dibujado parecía un dibujo), en
//     assets/bloqueo: una pecera de cristal rota e inclinada (shaders/lockbowl.frag) con la
//     contraseña dentro, como burbujitas en su agua; de la rotura sale un chorro de agua
//     (shaders/lockstream.frag) que cae al agua con una corona de salpicadura. Con cada letra
//     baja una gota por el chorro. Con música el chorro late (beat, de cava); el título va
//     junto a él y los botones son burbujas de jabón que flotan en el agua;
//   - arriba la hora, la fecha y una frase del día; el clima real en una nube junto a la
//     luna (Open-Meteo); y en una burbuja, cuánto tiempo lleva el PC en uso.
// Medidas en px de una pantalla de 1366x768 (por sx/sy, como LockScene).
Item {
    id: front

    required property var scene               // el LockScene de detrás: su reloj t y la escala
    property var player: null                 // MPRIS (root.player en shell.qml)
    property real beat: 0                     // nivel de la música (0..1), de Visualizer
    signal submitted(string password)     // Enter: quien lo use comprueba la contraseña
    signal opened()                       // terminó la animación de abrir (tras success())
    signal cancelled()

    readonly property real t: scene.t
    readonly property real sx: scene.sx
    readonly property real sy: scene.sy
    readonly property string iconFam: "JetBrainsMono Nerd Font Propo"
    readonly property string textFam: "Cantarell"
    function icon(code) { return String.fromCodePoint(code); }

    // ============ AJUSTES ============
    // Clima: Bogotá, sacada de la zona horaria del sistema (America/Bogota). Para otra ciudad,
    // cambiar estas tres líneas. Solo se manda esto (las coordenadas) a api.open-meteo.com.
    property string city: "Bogotá"
    property real lat: 4.71
    property real lon: -74.07
    readonly property real cutY: 557                        // la superficie del agua (CUT en lockwater.frag)

    // ============ MÚSICA ============
    // El nivel llega a saltos (20 por segundo): se suaviza para que el chorro no tiemble
    readonly property bool playing: !!player && player.isPlaying
    property real beatS: playing && scene.animate ? Math.min(1, beat * 2.2) : 0
    Behavior on beatS { NumberAnimation { duration: 140 } }

    // ============ PECERA ROTA Y CHORRO (fotos reales) ============
    // La pecera va inclinada (tilt) y rota por el hombro derecho (lockbowl.frag); por ahí sale
    // el chorro (foto, lockstream.frag), que cae al agua con una corona de salpicadura.
    readonly property real bowlW: 250
    readonly property real bowlH: bowlW * 249 / 317
    readonly property real tilt: 12                          // grados
    readonly property real gx: 683 + shakeX
    readonly property real gy: 360 + 4 * Math.sin(t * 0.5)
    readonly property real lipX: gx + 101                    // la rotura de la derecha, ya inclinada
    readonly property real lipY: gy + 5
    // El chorro: en la foto sale en (0.14, 0.08) y llega en (0.77, 0.96)
    readonly property real streamH: (cutY + 4 - lipY) / 0.88
    readonly property real streamW: streamH * 555 / 500
    readonly property real streamX: lipX - 0.14 * streamW
    readonly property real streamY: lipY - 0.08 * streamH
    readonly property real landX: streamX + 0.77 * streamW
    // un punto del arco del chorro (u de 0 a 1), como en lockstream.frag (C y RAD)
    function arcX(u) { return streamX + (0.12 + 0.65 * Math.cos((u - 1) * Math.PI / 2)) * streamW; }
    function arcY(u) { return streamY + (0.96 + 0.88 * Math.sin((u - 1) * Math.PI / 2)) * streamH; }

    // Enter manda la contraseña (submitted) y espera: success() = el agua llena la pecera y el
    // chorro crece, y luego opened(); fail() = la pecera tiembla, se vacía el texto y sale un aviso.
    property bool busy: false
    property string notice: ""                // aviso bajo la pecera ("Contraseña incorrecta"...)
    property real flood: 0
    NumberAnimation on flood { id: floodAnim; running: false; from: 0; to: 1; duration: 900; easing.type: Easing.InCubic
        onFinished: front.opened() }
    function accept() {
        if (pw.text.length === 0 || busy) return;
        busy = true;
        notice = "";
        submitted(pw.text);
    }
    function success() {
        pw.text = "";
        if (scene.animate) floodAnim.start(); else opened();
    }
    function fail(msg) {
        busy = false;
        pw.text = "";
        notice = msg || "Contraseña incorrecta";
        noticeTimer.restart();
        shakeAt = Date.now();
        shakeAnim.restart();
    }
    // temblor de la pecera al fallar (se apaga en medio segundo)
    property double shakeAt: 0
    property real shake: 0
    NumberAnimation on shake { id: shakeAnim; running: false; from: 1; to: 0; duration: 550 }
    readonly property real shakeX: shake * 9 * Math.sin((1 - shake) * 40)
    Timer { id: noticeTimer; interval: 4000; onTriggered: front.notice = "" }
    // también se borra el aviso al volver a escribir
    function messageFromPam(m) { notice = m; noticeTimer.restart(); }

    // Luz que la pecera deja en la hierba (la luna a través del agua) y bruma donde cae el chorro
    ShaderEffect {
        width: 260 * front.sx; height: 46 * front.sy
        x: (front.gx - 10) * front.sx - width / 2
        y: (front.gy + front.bowlH / 2 + 34) * front.sy - height / 2
        property vector4d color: Qt.vector4d(0.35, 0.75, 1.0, 0.45 + 0.08 * Math.sin(front.t * 1.3) + 0.15 * front.beatS)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/softglow.frag.qsb")
    }
    ShaderEffect {
        width: 170 * front.sx; height: 70 * front.sy
        x: front.landX * front.sx - width / 2
        y: (front.cutY - 8) * front.sy - height / 2
        property vector4d color: Qt.vector4d(0.75, 0.92, 1.0, 0.4 + 0.08 * Math.sin(front.t * 2.3) + 0.2 * front.beatS + 0.25 * front.landKick)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/softglow.frag.qsb")
    }
    ShaderEffect {
        id: bowl
        width: front.bowlW * front.sx; height: front.bowlH * front.sy
        x: front.gx * front.sx - width / 2
        y: front.gy * front.sy - height / 2
        rotation: front.tilt
        property var source: Image { source: "assets/bloqueo/pecera.png" }
        property real time: front.t
        property real beat: front.beatS
        property real flood: front.flood
        property real tilt: front.tilt * Math.PI / 180
        property real level: 2
        property size size: Qt.size(width, height)
        property point center: Qt.point(front.gx * front.sx, front.gy * front.sy)
        property size screen: Qt.size(front.width, front.height)
        property var still: front.scene.baked
        property var water: Image { source: "assets/bloqueo/agua.jpg"; sourceSize: Qt.size(600, 450) }
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockbowl.frag.qsb")
    }
    // Trozos del cristal roto (recortes de la misma foto) flotando sobre la rotura, girando
    Repeater {
        model: [
            { r: Qt.rect(170, 6, 50, 40),  w: 40, dx: 38,  dy: -112, a: [0.05, 0.9], b: [0.6, 0.05], c: [0.95, 0.75], spin: 14, p: 0.0 },
            { r: Qt.rect(215, 20, 48, 45), w: 34, dx: 92,  dy: -86,  a: [0.1, 0.2],  b: [0.95, 0.45], c: [0.3, 0.95], spin: -20, p: 2.1 },
            { r: Qt.rect(255, 45, 40, 50), w: 26, dx: 128, dy: -52,  a: [0.5, 0.0],  b: [1.0, 0.9], c: [0.0, 0.7], spin: 26, p: 4.0 },
            { r: Qt.rect(190, 10, 30, 26), w: 18, dx: 66,  dy: -132, a: [0.0, 0.5],  b: [1.0, 0.0], c: [0.7, 1.0], spin: -32, p: 1.3 }
        ]
        ShaderEffect {
            required property var modelData
            readonly property real ang: modelData.spin * front.t * 0.35 + modelData.p * 40
            width: modelData.w * front.sx; height: width * modelData.r.height / modelData.r.width
            x: (front.gx + modelData.dx + 4 * Math.sin(front.t * 0.5 + modelData.p)) * front.sx - width / 2
            y: (front.gy + modelData.dy + 6 * Math.sin(front.t * 0.7 + modelData.p) - 30 * front.flood) * front.sy - height / 2
            rotation: ang
            opacity: 1 - front.flood
            property var source: Image { source: "assets/bloqueo/pecera.png"; sourceClipRect: modelData.r }
            property point a: Qt.point(modelData.a[0], modelData.a[1])
            property point b: Qt.point(modelData.b[0], modelData.b[1])
            property point c: Qt.point(modelData.c[0], modelData.c[1])
            property real shine: Math.pow(Math.abs(Math.sin(ang * Math.PI / 180)), 6)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/shard.frag.qsb")
        }
    }
    ShaderEffect {
        id: stream
        x: front.streamX * front.sx; y: front.streamY * front.sy
        width: front.streamW * front.sx; height: front.streamH * front.sy
        property var source: Image { source: "assets/bloqueo/chorro.png" }
        property real time: front.t
        property real beat: front.beatS
        property real flood: front.flood
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockstream.frag.qsb")
    }
    // Corona de salpicadura donde cae: late con el agua, la música y cada gota que llega
    ShaderEffect {
        id: crown
        readonly property real pulse: 0.82 + 0.12 * Math.abs(Math.sin(front.t * 3.1)) + 0.35 * front.beatS + 0.4 * front.landKick + 0.5 * front.flood
        width: 130 * front.sx; height: 79 * front.sy
        x: front.landX * front.sx - width / 2
        y: (front.cutY + 10) * front.sy - height
        transform: Scale { origin.x: 65 * front.sx; origin.y: 79 * front.sy; yScale: crown.pulse; xScale: 0.9 + 0.1 * crown.pulse }
        property var source: Image { source: "assets/bloqueo/salpicadura.png" }
        property vector4d tint: Qt.vector4d(0.62, 0.78, 0.95, 0.3)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
    }

    // Gotas que saltan de la rotura y de donde cae el chorro (burbujas de agua reales)
    Repeater {
        model: 14
        ShaderEffect {
            required property int index
            readonly property real h1: (index * 0.6180339 + 0.13) % 1
            readonly property real h2: (index * 0.7548776 + 0.41) % 1
            readonly property bool atLip: index < 6
            readonly property real life: 0.7 + 0.5 * h2
            readonly property real k: ((front.t + h1 * 3) % life) / life           // 0..1
            readonly property real tt: k * life
            readonly property real vx: atLip ? 25 + 55 * h1 : (h1 - 0.5) * 110
            readonly property real vy: atLip ? -20 - 50 * h2 : -70 - 90 * h2 - 60 * front.beatS
            visible: front.scene.animate
            width: (atLip ? 4 + 4 * h2 : 4 + 5 * h1) * front.sx; height: width
            x: ((atLip ? front.lipX + 4 : front.landX) + vx * tt) * front.sx - width / 2
            y: ((atLip ? front.lipY - 2 : front.cutY - 4) + vy * tt + 0.5 * 420 * tt * tt) * front.sy - height / 2
            opacity: (1 - k) * (atLip ? 0.9 : 0.8)
            property var source: bubbleImg
            property vector4d tint: Qt.vector4d(1.3, 1.4, 1.5, 0.5)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
        }
    }
    // Una segunda corona, más pequeña y a destiempo, para que la caída no se vea repetida
    ShaderEffect {
        id: crown2
        readonly property real pulse: 0.6 + 0.4 * Math.abs(Math.sin(front.t * 2.3 + 1.2)) + 0.3 * front.beatS
        width: 86 * front.sx; height: 52 * front.sy
        x: (front.landX + 14) * front.sx - width / 2
        y: (front.cutY + 8) * front.sy - height
        opacity: 0.75
        transform: Scale { origin.x: 43 * front.sx; origin.y: 52 * front.sy; yScale: crown2.pulse; xScale: -1 }
        property var source: Image { source: "assets/bloqueo/salpicadura.png" }
        property vector4d tint: Qt.vector4d(0.62, 0.78, 0.95, 0.3)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
    }

    // ============ CONTRASEÑA ============
    TextInput {
        id: pw
        focus: true
        opacity: 0
        width: 1; height: 1
        echoMode: TextInput.Password
        property int lastLen: 0
        onTextChanged: {
            if (text.length > 0) front.notice = "";
            if (text.length > lastLen && front.scene.animate) front.dropLetter();
            const born = front.charBorn.slice(0, text.length);
            while (born.length < text.length) born.push(front.t);
            front.charBorn = born;
            lastLen = text.length;
        }
        onAccepted: front.accept()
        Keys.onEscapePressed: { text = ""; front.cancelled(); }
        // Espacio con la contraseña vacía = pausar/seguir la música (con texto, es un espacio más)
        Keys.onSpacePressed: event => {
            if (text === "" && front.player) { front.player.togglePlaying(); event.accepted = true; }
            else event.accepted = false;
        }
        readOnly: front.busy
    }
    // Las letras: burbujas en el agua de la pecera (hasta 16, en dos filas). Pedidas más
    // visibles por el usuario: grandes, con halo cian, y cada una nace abajo y sube a su
    // sitio con un rebote; luego se mecen. Al borrar, la última se va.
    property var charBorn: []            // cuándo apareció cada letra (segundos de t)
    Repeater {
        model: Math.min(pw.text.length, 16)
        Item {
            id: ch
            required property int index
            readonly property int row: index < 8 ? 0 : 1
            readonly property int col: index % 8
            readonly property int inRow: row === 0 ? Math.min(pw.text.length, 8) : pw.text.length - 8
            readonly property real age: front.scene.animate ? Math.max(0, front.t - (front.charBorn[index] ?? -9)) : 9
            readonly property real grow: Math.min(1, age * 5) * (1 + 0.28 * Math.exp(-age * 5) * Math.sin(age * 22))
            readonly property real rise: 26 * Math.exp(-age * 9)
            readonly property real d: 20
            width: d * front.sx; height: width
            x: (front.gx - 6 + (col - (inRow - 1) / 2) * 24 + 1.5 * Math.sin(front.t * 1.7 + index * 1.3)) * front.sx - width / 2
            y: (front.gy + 32 + row * 26 + rise + 2.5 * Math.sin(front.t * 2 + index)) * front.sy - height / 2
            scale: grow
            // halo cian detrás
            ShaderEffect {
                anchors.centerIn: parent
                width: parent.width * 2.2; height: width
                property vector4d color: Qt.vector4d(0.45, 0.88, 1.0, 0.55 + 0.35 * Math.exp(-ch.age * 3))
                fragmentShader: "file://" + Quickshell.shellPath("shaders/softglow.frag.qsb")
            }
            // la burbuja (foto real), más clara que antes
            ShaderEffect {
                anchors.fill: parent
                property var source: bubbleImg
                property vector4d tint: Qt.vector4d(1.5, 1.65, 1.8, 0.45)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
            }
            // brillo blanco arriba a la izquierda
            Rectangle {
                x: parent.width * 0.22; y: parent.height * 0.18
                width: parent.width * 0.26; height: width * 0.7; radius: height / 2
                rotation: -35
                color: "#e8ffffff"
            }
        }
    }
    Image { id: bubbleImg; source: "assets/bloqueo/burbuja.png"; visible: false }
    // Aviso (contraseña incorrecta, cuenta bloqueada por faillock...) y "comprobando"
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: (front.gy - front.bowlH / 2 - 34) * front.sy
        visible: text !== ""
        text: front.notice !== "" ? front.notice : (front.busy && front.flood === 0 ? "Comprobando…" : "")
        textFormat: Text.PlainText
        color: front.notice !== "" ? "#ffd0d6" : "#bfefff"
        font.family: front.textFam; font.weight: Font.DemiBold; font.pixelSize: 15 * front.sx
        style: Text.Outline; styleColor: "#a003121f"
    }
    // Una gota (burbuja de agua) por letra, que baja por el chorro (8 a la vez como mucho)
    property var drops: [-99, -99, -99, -99, -99, -99, -99, -99]
    property int nextDrop: 0
    function dropLetter() {
        const d = drops.slice();
        d[nextDrop] = t;
        nextDrop = (nextDrop + 1) % 8;
        drops = d;
    }
    // golpe en la corona al llegar una gota
    readonly property real landKick: {
        let k = 0;
        for (let i = 0; i < 8; i++) {
            const a = t - drops[i] - 0.7;
            if (a > 0 && a < 0.5) k = Math.max(k, Math.exp(-a * 7));
        }
        return k;
    }
    Repeater {
        model: 8
        ShaderEffect {
            required property int index
            readonly property real age: front.t - front.drops[index]
            readonly property real u: Math.min(1, Math.pow(age / 0.7, 1.4))
            visible: age >= 0 && age < 0.7
            width: 12 * front.sx; height: width
            x: front.arcX(u) * front.sx - width / 2
            y: front.arcY(u) * front.sy - height / 2
            property var source: bubbleImg
            property vector4d tint: Qt.vector4d(1.2, 1.3, 1.4, 0.6)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
        }
    }

    // ============ REPRODUCTOR ============
    // La burbuja de la música, junto a la cascada (pedida más notoria por el usuario): una burbuja
    // de cristal grande con la carátula dentro, que gira como un disco mientras suena y late con
    // la música; alrededor, un aro con lo que lleva la canción. Al lado, una pastilla oscura con
    // el título, el artista y tres barritas que bailan con cava.
    readonly property real songLen: player && player.lengthSupported ? player.length : 0
    readonly property real songPos: player && player.positionSupported && songLen > 0 ? Math.min(player.position, songLen) : 0
    Timer { running: front.playing; interval: 1000; repeat: true; onTriggered: front.player.positionChanged() }
    property real spin: 0
    property real spinT: 0               // gira con el reloj de la escena (25 fps), no con uno propio
    onTChanged: {
        if (playing && scene.animate) spin = (spin + Math.max(0, Math.min(0.2, t - spinT)) * 14) % 360;
        spinT = t;
    }
    Item {
        id: music
        visible: !!front.player
        readonly property real r: 54
        readonly property real cx: front.landX + 96
        readonly property real cy: front.cutY - 112 + 4 * Math.sin(front.t * 0.7)
        readonly property real pulse: 1 + 0.05 * front.beatS
        x: cx * front.sx; y: cy * front.sy          // el centro de la burbuja
        // halo que late
        ShaderEffect {
            width: music.r * 3.4 * front.sx; height: width
            x: -width / 2; y: -height / 2
            property vector4d color: Qt.vector4d(0.4, 0.85, 1.0, front.playing ? 0.45 + 0.4 * front.beatS : 0.25)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/softglow.frag.qsb")
        }
        // la carátula, redonda, girando (late con scale: cambiar el tamaño en cada fotograma gasta)
        ClippingRectangle {
            width: 2 * (music.r - 7) * front.sx; height: width; radius: width / 2
            scale: music.pulse
            x: -width / 2; y: -height / 2
            color: "#cc06263c"
            rotation: front.spin
            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: front.icon(0xF0387); color: "#aef0ff"
                font.family: front.iconFam; font.pixelSize: 40 * front.sx
            }
            Image {
                id: art
                anchors.fill: parent
                source: front.player ? front.player.trackArtUrl : ""
                sourceSize: Qt.size(160, 160)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            // agujerito de disco en el centro
            Rectangle { anchors.centerIn: parent; width: 9 * front.sx; height: width; radius: width / 2; color: "#d0041826"; border.width: 1; border.color: "#90aef0ff" }
        }
        // el cristal de la burbuja (foto) encima
        ShaderEffect {
            width: 2 * music.r * front.sx; height: width
            x: -width / 2; y: -height / 2
            scale: music.pulse
            property var source: bubbleImg
            property vector4d tint: Qt.vector4d(1.0, 1.1, 1.2, 0.9)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
        }
        // aro de progreso: fondo tenue y lo que lleva la canción en cian
        Shape {
            id: ring
            readonly property real rr: (music.r + 6) * front.sx
            x: -rr; y: -rr; width: 2 * rr; height: 2 * rr
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "#4093e8ff"; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: ring.rr; centerY: ring.rr; radiusX: ring.rr - 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: "#f0aef6ff"; strokeWidth: 3.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: ring.rr; centerY: ring.rr; radiusX: ring.rr - 2; radiusY: radiusX; startAngle: -90
                    sweepAngle: front.songLen > 0 ? 360 * front.songPos / front.songLen : 0 }
            }
        }
        // la pastilla con el título
        Rectangle {
            id: tag
            x: (music.r + 16) * front.sx; y: -height / 2
            width: Math.min(tagCol.implicitWidth, 215 * front.sx) + 26 * front.sx
            height: tagCol.implicitHeight + 16 * front.sy
            radius: height / 2
            color: "#b803101f"
            border.width: 1; border.color: "#8093e8ff"
            Rectangle {                 // reflejo de arriba
                x: parent.radius * 0.6; y: 2; width: parent.width - parent.radius * 1.2; height: 1
                color: "#70ffffff"
            }
            Column {
                id: tagCol
                x: 13 * front.sx; anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Row {
                    spacing: 6 * front.sx
                    Repeater {
                        model: 3
                        Rectangle {
                            required property int index
                            anchors.bottom: parent.bottom
                            width: 3 * front.sx; radius: 1.5
                            height: (3 + (front.playing ? 9 * front.beatS * (0.55 + 0.45 * Math.abs(Math.sin(front.t * (5 + index * 2.3) + index))) : 0)) * front.sy
                            color: "#aef6ff"
                        }
                    }
                    Text {
                        text: front.playing ? "SONANDO" : "EN PAUSA"
                        color: "#93e8ff"; font.family: front.textFam; font.weight: Font.Bold
                        font.pixelSize: 10 * front.sx; font.letterSpacing: 1.5
                    }
                }
                Text {
                    width: Math.min(implicitWidth, 215 * front.sx)
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: front.player ? (front.player.trackTitle || "Sin título") : ""
                    color: "#f4fdff"; font.family: front.textFam; font.weight: Font.Bold; font.pixelSize: 17 * front.sx
                }
                Text {
                    width: Math.min(implicitWidth, 215 * front.sx)
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: front.player ? (front.player.trackArtist || "") : ""
                    color: "#a8e4f6"; font.family: front.textFam; font.italic: true; font.pixelSize: 13 * front.sx
                }
            }
        }
    }
    // Los botones: burbujas que flotan en el agua, bajo la esfera
    Repeater {
        model: [ { dx: -64, r: 19, ic: 0xF04AE, act: "prev" }, { dx: 0, r: 25, ic: -1, act: "play" }, { dx: 64, r: 19, ic: 0xF04AD, act: "next" } ]
        Item {
            id: btn
            required property var modelData
            required property int index
            visible: !!front.player
            readonly property real grow: hover.containsMouse ? 1.12 : 1
            width: 2 * modelData.r * grow * front.sx; height: width
            x: (front.gx + modelData.dx) * front.sx - width / 2
            y: (front.cutY + 4 + 3 * Math.sin(front.t * 1.1 + index * 1.7)) * front.sy - height / 2
            ShaderEffect {
                anchors.fill: parent
                property var source: bubbleImg
                property vector4d tint: Qt.vector4d(1.1, 1.2, 1.3, 0.7)
                fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
            }
            Text {
                anchors.centerIn: parent
                text: front.icon(btn.modelData.ic > 0 ? btn.modelData.ic : (front.playing ? 0xF03E4 : 0xF040A))
                color: "#f0fdff"; font.family: front.iconFam; font.pixelSize: btn.modelData.r * 0.95 * front.sx
                style: Text.Outline; styleColor: "#6003121f"
            }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const p = front.player;
                    if (!p) return;
                    if (btn.modelData.act === "prev") p.previous();
                    else if (btn.modelData.act === "next") p.next();
                    else p.togglePlaying();
                    pw.forceActiveFocus();
                }
            }
        }
    }

    // ============ HORA, FECHA Y FRASE ============
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // Frases propias, una por día
    readonly property var phrases: [
        "El agua siempre encuentra su camino.", "Respira. Todo fluye.", "Hoy también cuenta.",
        "Despacio también se llega.", "La calma es una burbuja que se cuida.", "Cada gota suma.",
        "Lo que pesa, el río lo lleva.", "Brilla bajito, pero brilla.", "Un paso, otro, y ya es camino.",
        "La noche también ilumina.", "Hazlo simple. Hazlo bien.", "Pausa. Luego, sigue.",
        "El mar empieza en una gota.", "Que el ruido no te quite el ritmo.", "Hoy, un poco mejor que ayer.",
        "Lo bonito tarda.", "Flota cuando no puedas nadar.", "Cuida lo que te cuida.",
        "Las olas vuelven siempre.", "Ligero como el cristal, firme como la roca."
    ]
    readonly property string phrase: {
        const d = clock.date, start = new Date(d.getFullYear(), 0, 1);
        return phrases[Math.floor((d - start) / 86400000) % phrases.length];
    }
    Item {
        id: topText
        anchors.horizontalCenter: parent.horizontalCenter
        y: 22 * front.sy
        width: col.width; height: col.height
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#e0020a18"; shadowBlur: 1; shadowHorizontalOffset: 0; shadowVerticalOffset: 3 }
        Column {
            id: col
            spacing: 2 * front.sy
            // La hora, de cristal Aero (pedido por el usuario: mejores letras): degradado de
            // blanco a cian en franjas finas, con el corte de brillo a media altura, luz que
            // rebota abajo, canto claro y un halo cian. Quieto: se pinta una vez por minuto.
            Item {
                id: clockGlass
                anchors.horizontalCenter: parent.horizontalCenter
                width: clockBase.implicitWidth; height: clockBase.implicitHeight
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#c038c8ff"; shadowBlur: 1; blurMax: 40; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                Text {
                    id: clockBase
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: "transparent"; font.family: front.textFam; font.weight: Font.Normal
                    font.pixelSize: 104 * front.sx; font.letterSpacing: 2 * front.sx
                }
                // el color de cada franja (y de 0 a 1 en el alto de las cifras)
                function glassAt(y) {
                    const mix = (a, b, k) => Qt.rgba(a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, 1);
                    if (y < 0.5) return mix([1, 1, 1], [0.86, 0.96, 1], y / 0.5);
                    if (y < 0.86) return mix([0.6, 0.88, 1], [0.27, 0.7, 0.94], (y - 0.5) / 0.36);
                    return mix([0.27, 0.7, 0.94], [0.62, 0.9, 1], (y - 0.86) / 0.14);
                }
                // las cifras ocupan más o menos del 22 % al 84 % del alto del texto
                Repeater {
                    model: 24
                    Item {
                        required property int index
                        readonly property real y0: index === 0 ? 0 : 0.22 + 0.62 * index / 24
                        readonly property real y1: index === 23 ? 1 : 0.22 + 0.62 * (index + 1) / 24
                        y: clockGlass.height * y0; width: clockGlass.width; height: Math.ceil(clockGlass.height * (y1 - y0))
                        clip: true
                        Text {
                            y: -parent.y
                            text: clockBase.text; font: clockBase.font
                            color: clockGlass.glassAt((index + 0.5) / 24)
                        }
                    }
                }
                // canto de cristal
                Text {
                    text: clockBase.text; font: clockBase.font
                    color: "transparent"
                    style: Text.Outline; styleColor: "#90ffffff"
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: { const s = Qt.locale("es_ES").toString(clock.date, "dddd, d 'de' MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); }
                color: "#d4f2fc"; font.family: front.textFam; font.weight: Font.DemiBold; font.letterSpacing: 1 * front.sx; font.pixelSize: 18 * front.sx
            }
            Item { width: 1; height: 6 * front.sy }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "“" + front.phrase + "”"
                color: "#9fdcf2"; font.family: front.textFam; font.italic: true; font.pixelSize: 15 * front.sx
            }
        }
    }

    // ============ CLIMA, EN UNA NUBE JUNTO A LA LUNA ============
    // Open-Meteo (sin cuenta). Lo último se guarda para verlo sin internet.
    property var weather: null
    FileView {
        id: weatherCache
        path: Quickshell.statePath("clima.json")
        printErrors: false               // la primera vez no existe
        onLoaded: { try { if (!front.weather) front.weather = JSON.parse(text()); } catch (e) {} }
    }
    Process {
        running: true
        command: ["curl", "-s", "--max-time", "8",
            "https://api.open-meteo.com/v1/forecast?latitude=" + front.lat + "&longitude=" + front.lon
            + "&current=temperature_2m,weather_code,is_day&timezone=auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const c = JSON.parse(text).current;
                    if (c === undefined) return;
                    front.weather = { temp: c.temperature_2m, code: c.weather_code, day: c.is_day };
                    weatherCache.setText(JSON.stringify(front.weather));
                } catch (e) {}
            }
        }
    }
    // [texto, icono de día, icono de noche] según el código WMO
    function weatherInfo(code) {
        if (code === 0) return ["Despejado", 0xE30D, 0xE32B];
        if (code <= 2) return [code === 1 ? "Casi despejado" : "Parcialmente nublado", 0xE302, 0xE37E];
        if (code === 3) return ["Nublado", 0xE312, 0xE312];
        if (code <= 48) return ["Niebla", 0xE303, 0xE346];
        if (code <= 57) return ["Llovizna", 0xE30B, 0xE328];
        if (code <= 67) return ["Lluvia", 0xE308, 0xE325];
        if (code <= 77) return ["Nieve", 0xE30A, 0xE327];
        if (code <= 82) return ["Chubascos", 0xE309, 0xE326];
        return ["Tormenta", 0xE30F, 0xE32A];
    }
    Item {
        id: cloud
        x: (120 + 5 * Math.sin(front.t * 0.25)) * front.sx
        y: (62 + 3 * Math.sin(front.t * 0.4 + 1)) * front.sy
        width: 215 * front.sx; height: 92 * front.sy
        // la nube: foto real, oscurecida por la noche y con su borde iluminado por la luna
        ShaderEffect {
            anchors.fill: parent
            anchors.margins: -18 * front.sx
            property var source: Image { source: "assets/bloqueo/nube.png" }
            property vector4d tint: Qt.vector4d(0.42, 0.5, 0.66, 0)
            fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
        }
        Row {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 6 * front.sy
            spacing: 10 * front.sx
            Text {
                anchors.verticalCenter: parent.verticalCenter
                readonly property var info: front.weather ? front.weatherInfo(front.weather.code) : null
                text: info ? front.icon(front.weather.day ? info[1] : info[2]) : front.icon(0xE312)
                color: "#bff3ff"; font.family: front.iconFam; font.pixelSize: 30 * front.sx
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: front.weather ? Math.round(front.weather.temp) + "°" : "—"
                    color: "#f4fdff"; font.family: front.textFam; font.weight: Font.Bold; font.pixelSize: 22 * front.sx
                }
                Text {
                    text: (front.weather ? front.weatherInfo(front.weather.code)[0] + " · " : "") + front.city
                    color: "#a8e4f6"; font.family: front.textFam; font.pixelSize: 12 * front.sx
                }
            }
        }
    }

    // ============ TIEMPO EN USO, EN UNA BURBUJA ============
    // Tiempo desde que se encendió el PC sin contar la suspensión (reloj monótono del sistema).
    property real upBase: -1
    property double upAt: 0
    property int upMin: 0
    Process {
        running: true
        command: ["python3", "-c", "import time; print(time.monotonic())"]
        stdout: StdioCollector { onStreamFinished: { front.upBase = parseFloat(text); front.upAt = Date.now(); front.tickUp(); } }
    }
    function tickUp() { if (upBase >= 0) upMin = Math.floor((upBase + (Date.now() - upAt) / 1000) / 60); }
    Timer { interval: 30000; repeat: true; running: front.upBase >= 0; onTriggered: front.tickUp() }
    // Pedido por el usuario más visible: burbuja grande en el cielo, a la derecha (como la
    // nube del clima a la izquierda), con las horas en grande.
    Item {
        width: 150 * front.sx; height: width
        x: (1192 + 6 * Math.sin(front.t * 0.3)) * front.sx - width / 2
        y: (122 + 5 * Math.sin(front.t * 0.5 + 2)) * front.sy - height / 2
        // fondo oscuro dentro, para que se lea sobre el cielo y la ciudad
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.86; height: width; radius: width / 2
            color: "#b003101f"
        }
        ShaderEffect {
            anchors.fill: parent
            property var source: bubbleImg
            property vector4d tint: Qt.vector4d(1.15, 1.25, 1.35, 0.85)
            opacity: 0.6
            fragmentShader: "file://" + Quickshell.shellPath("shaders/photoglass.frag.qsb")
        }
        Column {
            anchors.centerIn: parent
            spacing: 2 * front.sy
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#c038c8ff"; shadowBlur: 0.8; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.RichText
                text: "<span style='font-family:\"" + front.iconFam + "\"'>" + front.icon(0xF13AB) + "</span>&nbsp;&nbsp;En uso"
                color: "#bfefff"; font.family: front.textFam; font.weight: Font.DemiBold; font.pixelSize: Math.max(1, 13 * front.sx)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.RichText
                readonly property string unit: "<span style='font-size:" + Math.max(1, Math.round(17 * front.sx)) + "px; color:#9fe6ff; font-weight:600'>"
                text: front.upBase < 0 ? "—"
                    : Math.floor(front.upMin / 60) + unit + " h </span>" + (front.upMin % 60) + unit + " min</span>"
                color: "#f6fdff"; font.family: front.textFam; font.weight: Font.Bold; font.pixelSize: 36 * front.sx
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "desde que lo encendiste"
                color: "#9fd6ea"; font.family: front.textFam; font.pixelSize: 10 * front.sx
            }
        }
    }
}
