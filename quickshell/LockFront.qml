import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// LO DE DELANTE DEL BLOQUEO, encima de LockScene (mosaico 5, elegido por el usuario:
// "la cascada es la música"):
//   - una esfera de cristal rota (shaders/lockglobe.frag) con la contraseña dentro, como
//     burbujitas en su agua; de su borde roto sale una cascada (shaders/lockfall.frag) que
//     cae al agua. Con cada letra cae una gota por la cascada. Con música la cascada late
//     (beat, de cava); el título va junto a ella y los botones flotan en el agua;
//   - arriba la hora, la fecha y una frase del día; el clima real en una nube junto a la
//     luna (Open-Meteo); y en una burbuja, cuánto tiempo lleva el PC en uso.
// Medidas en px de una pantalla de 1366x768 (por sx/sy, como LockScene).
Item {
    id: front

    required property var scene               // el LockScene de detrás: su reloj t y la escala
    property var player: null                 // MPRIS (root.player en shell.qml)
    property real beat: 0                     // nivel de la música (0..1), de Visualizer
    signal submitted(string password)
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
    readonly property real globeR: 96                       // radio de la esfera
    readonly property real cutY: 557                        // la superficie del agua (CUT en lockwater.frag)

    // ============ MÚSICA ============
    // El nivel llega a saltos (20 por segundo): se suaviza para que la cascada no tiemble
    readonly property bool playing: !!player && player.isPlaying
    property real beatS: playing && scene.animate ? Math.min(1, beat * 2.2) : 0
    Behavior on beatS { NumberAnimation { duration: 140 } }

    // ============ ESFERA Y CASCADA ============
    readonly property real gx: 683
    readonly property real gy: 352 + 4 * Math.sin(t * 0.5)
    readonly property real lipX: gx + 0.96 * globeR
    readonly property real lipY: gy - 0.15 * globeR
    readonly property real reach: 70
    // un punto del camino de la cascada (τ de 0 a 1): igual que en lockfall.frag
    function fallX(tau) { return lipX + reach * tau; }
    function fallY(tau) { return lipY + (cutY - lipY) * (0.25 * tau + 0.75 * tau * tau); }

    // Al acertar (vista previa: con cualquier contraseña), el agua llena la esfera y la cascada crece
    property real flood: 0
    NumberAnimation on flood { id: floodAnim; running: false; from: 0; to: 1; duration: 900; easing.type: Easing.InCubic
        onFinished: front.submitted(pw.text) }
    function accept() {
        if (pw.text.length === 0 || floodAnim.running) return;
        if (scene.animate) floodAnim.start(); else submitted(pw.text);
    }

    ShaderEffect {
        width: 2 * front.globeR * 1.35 * front.sx; height: 2 * front.globeR * 1.35 * front.sy
        x: front.gx * front.sx - width / 2
        y: front.gy * front.sy - height / 2
        property real time: front.t
        property real beat: front.beatS
        property real flood: front.flood
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockglobe.frag.qsb")
    }
    // dos trozos del cristal roto, flotando sobre la esfera
    Repeater {
        model: [ { dx: -0.6, dy: -1.2, w: 20, h: 4, r: 25, p: 0 }, { dx: 0.3, dy: -1.0, w: 13, h: 3, r: -40, p: 2 }, { dx: -0.1, dy: -1.35, w: 9, h: 3, r: 70, p: 4 } ]
        Rectangle {
            required property var modelData
            width: modelData.w * front.sx; height: modelData.h * front.sy
            x: (front.gx + modelData.dx * front.globeR) * front.sx
            y: (front.gy + modelData.dy * front.globeR + 5 * Math.sin(front.t * 0.9 + modelData.p)) * front.sy
            rotation: modelData.r + 12 * Math.sin(front.t * 0.6 + modelData.p)
            radius: 1
            color: "#99c8f4ff"
            border.width: 1; border.color: "#ddf4ffff"
        }
    }

    ShaderEffect {
        readonly property real x0: front.lipX - 14
        readonly property real y0: front.lipY - 10
        x: x0 * front.sx; y: y0 * front.sy
        width: (front.reach + 62) * front.sx
        height: (front.cutY + 26 - y0) * front.sy
        property real time: front.t
        property real beat: front.beatS
        property real flood: front.flood
        property vector4d box: Qt.vector4d(x0, y0, front.reach + 62, front.cutY + 26 - y0)
        property point lip: Qt.point(front.lipX, front.lipY)
        property real base: front.cutY
        property real reach: front.reach
        fragmentShader: "file://" + Quickshell.shellPath("shaders/lockfall.frag.qsb")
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
            if (text.length > lastLen && front.scene.animate) front.dropLetter();
            lastLen = text.length;
        }
        onAccepted: front.accept()
        Keys.onEscapePressed: front.cancelled()
    }
    // Las letras: burbujitas en el agua de la esfera (hasta 16, en dos filas)
    Repeater {
        model: Math.min(pw.text.length, 16)
        Rectangle {
            required property int index
            readonly property int row: index < 8 ? 0 : 1
            readonly property int col: index % 8
            readonly property int inRow: row === 0 ? Math.min(pw.text.length, 8) : pw.text.length - 8
            width: 9 * front.sx; height: width; radius: width / 2
            x: (front.gx + (col - (inRow - 1) / 2) * 15) * front.sx - width / 2
            y: (front.gy + 0.25 * front.globeR + row * 17 + 2 * Math.sin(front.t * 2 + index)) * front.sy - height / 2
            color: "#55e8faff"
            border.width: 1.2; border.color: "#f0fdff"
            Rectangle { x: parent.width * 0.22; y: parent.height * 0.18; width: parent.width * 0.3; height: width; radius: width / 2; color: "#ffffff" }
        }
    }
    // Una gota por letra, que cae por la cascada y salpica (8 a la vez como mucho)
    property var drops: [-99, -99, -99, -99, -99, -99, -99, -99]
    property int nextDrop: 0
    function dropLetter() {
        const d = drops.slice();
        d[nextDrop] = t;
        nextDrop = (nextDrop + 1) % 8;
        drops = d;
    }
    Repeater {
        model: 8
        Item {
            required property int index
            readonly property real age: front.t - front.drops[index]
            readonly property real tau: age / 0.6
            visible: age >= 0 && age < 1.2
            Rectangle {      // la gota
                visible: parent.tau <= 1
                width: 8 * front.sx; height: 10 * front.sy; radius: width / 2
                x: front.fallX(parent.tau) * front.sx - width / 2
                y: front.fallY(parent.tau) * front.sy - height / 2
                color: "#88bff4ff"
                border.width: 1; border.color: "#ffffff"
            }
            Rectangle {      // el anillo al caer
                readonly property real u: Math.max(0, (parent.age - 0.6) / 0.6)
                visible: parent.tau > 1
                width: (14 + 70 * u) * front.sx; height: width * 0.22
                radius: height / 2
                x: front.fallX(1) * front.sx - width / 2
                y: front.cutY * front.sy - height / 2
                color: "transparent"
                border.width: 2; border.color: "#e8fbff"
                opacity: 1 - u
            }
        }
    }

    // ============ REPRODUCTOR ============
    // El título, junto a la cascada
    Row {
        visible: !!front.player
        spacing: 10 * front.sx
        x: (front.lipX + front.reach + 30) * front.sx
        y: (front.lipY + 40 + 3 * Math.sin(front.t * 0.7)) * front.sy
        ClippingRectangle {
            width: 46 * front.sx; height: width; radius: width / 2
            color: "#66003c5a"
            border.width: 2; border.color: "#b0aef0ff"
            anchors.verticalCenter: parent.verticalCenter
            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: front.icon(0xF0387); color: "#aef0ff"
                font.family: front.iconFam; font.pixelSize: 20 * front.sx
            }
            Image {
                id: art
                anchors.fill: parent
                source: front.player ? front.player.trackArtUrl : ""
                sourceSize: Qt.size(96, 96)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text {
                width: Math.min(implicitWidth, 260 * front.sx)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: front.player ? (front.player.trackTitle || "Sin título") : ""
                color: "#f4fdff"; font.family: front.textFam; font.weight: Font.Bold; font.pixelSize: 15 * front.sx
                style: Text.Outline; styleColor: "#5003121f"
            }
            Text {
                width: Math.min(implicitWidth, 260 * front.sx)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: front.player ? (front.player.trackArtist || "") : ""
                color: "#a8e4f6"; font.family: front.textFam; font.italic: true; font.pixelSize: 13 * front.sx
                style: Text.Outline; styleColor: "#5003121f"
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
                property real time: front.t
                property real seed: 0.2 + btn.index * 0.3
                property real wobble: 0.04
                property real pop: 0
                fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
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
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#d0020a18"; shadowBlur: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 2 }
        Column {
            id: col
            spacing: 2 * front.sy
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                color: "#f4fbff"; font.family: front.textFam; font.weight: Font.Light; font.pixelSize: 92 * front.sx
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: { const s = Qt.locale("es_ES").toString(clock.date, "dddd, d 'de' MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); }
                color: "#c4ecfa"; font.family: front.textFam; font.pixelSize: 18 * front.sx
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
        width: 230 * front.sx; height: 92 * front.sy
        // la nube: círculos que se juntan en una sola forma (capa), de cristal oscuro
        Item {
            anchors.fill: parent
            opacity: 0.8
            layer.enabled: true
            Repeater {
                model: [ [0, 40, 52, 52], [42, 14, 66, 66], [100, 4, 82, 82], [160, 24, 60, 60], [196, 46, 40, 40], [24, 44, 190, 44] ]
                Rectangle {
                    required property var modelData
                    x: modelData[0] * front.sx; y: modelData[1] * front.sy
                    width: modelData[2] * front.sx; height: modelData[3] * front.sy
                    radius: height / 2
                    color: "#1b3558"
                }
            }
        }
        // brillo de arriba
        Rectangle { x: 70 * front.sx; y: 12 * front.sy; width: 70 * front.sx; height: 3; radius: 1.5; color: "#7fdcf5ff" }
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
    Item {
        width: 96 * front.sx; height: width
        x: (1180 + 8 * Math.sin(front.t * 0.3)) * front.sx - width / 2
        y: (648 + 6 * Math.sin(front.t * 0.5 + 2)) * front.sy - height / 2
        ShaderEffect {
            anchors.fill: parent
            property real time: front.t
            property real seed: 0.9
            property real wobble: 0.03
            property real pop: 0
            fragmentShader: "file://" + Quickshell.shellPath("shaders/glassbubble.frag.qsb")
        }
        Column {
            anchors.centerIn: parent
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "en uso"
                color: "#a8e4f6"; font.family: front.textFam; font.pixelSize: 11 * front.sx
                style: Text.Outline; styleColor: "#6003121f"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: front.upBase < 0 ? "—" : Math.floor(front.upMin / 60) + " h " + (front.upMin % 60) + " min"
                color: "#f4fdff"; font.family: front.textFam; font.weight: Font.Bold; font.pixelSize: 15 * front.sx
                style: Text.Outline; styleColor: "#6003121f"
            }
        }
    }
}
