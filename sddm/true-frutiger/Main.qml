// PANTALLA DE INICIO (SDDM): Darwin detrás de los cuatro mundos.
// Frutiger Aero está abierto; los demás, dormidos (con candado) hasta que exista su escritorio.
// Todo se mide en 1366x768 (`escena`) y se escala a la pantalla. Un solo reloj (`tick`) mueve todo.
// Diseño de partida: maquetas/entrada-gaster.html. Probar: sddm-greeter-qt6 --test-mode --theme <esta carpeta>
import QtQuick
import QtQml

Rectangle {
    id: root
    width: 1366; height: 768
    color: "black"

    // ---------- Quién entra ----------
    property string prueba: config.prueba ? String(config.prueba) : ""
    property var abiertos: String(config.abiertos === undefined || config.abiertos === "" ? "0" : config.abiertos).split(/[ ,]+/).map(Number)
    property int quien: Math.max(0, userModel.lastIndex)
    property int sesion: Math.max(0, sessionModel.lastIndex)
    property string usuario: gente.count > quien && gente.objectAt(quien) ? gente.objectAt(quien).nombre : userModel.lastUser
    property string nombreVisto: gente.count > quien && gente.objectAt(quien) && gente.objectAt(quien).real ? gente.objectAt(quien).real : usuario
    Instantiator {
        id: gente
        model: userModel
        delegate: QtObject { required property var model; property string nombre: model.name || ""; property string real: model.realName || "" }
    }

    // ---------- Estado ----------
    readonly property var baseX: [176, 420, 946, 1190]
    readonly property var luces: [[0.25, 0.9, 1], [0.25, 1, 0.5], [1, 0.5, 0.55], [1, 0.56, 0.25]]
    readonly property var frases: ["Frutiger Aero… agua y cristal. Buena vista.", "Hacker… ese mundo sigue dormido.", "Pixel art… todavía no despierta.", "Futuro… todavía no existe."]
    property int sel: 0
    property int modo: 3            // 0 teclas, 1 ratón, 3 nada elegido (espacio)
    property bool dentro: false     // escribiendo la contraseña
    property bool probando: false   // esperando la respuesta de SDDM
    property bool listo: false      // contraseña buena
    property real mx: 683
    property real my: 700
    property real t: 20
    property string frase: ""
    property real letrasDichas: 0
    property string aviso: ""

    function mu(x) { return { x: x, v: 0 } }
    property var sW: [mu(0), mu(0), mu(0), mu(0)]
    property var sD: mu(0)
    property var sF: mu(0.52)
    property var sGx: mu(0)
    property var sGy: mu(0)
    property var sMano: [[mu(447), mu(200)], [mu(919), mu(200)]]
    property var sAng: [mu(-2.9), mu(2.9)]
    property var sCie: [mu(0), mu(0)]
    property var sTam: [mu(0), mu(0)]
    property var golpe: [9, 9, 9, 9]    // segundos desde que tocaron un mundo dormido
    property int activa: -1
    property real parpadeo: 3
    property int turno: 0
    property real tembleque: 9

    function ent(a, b, x) { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x) }
    function mez(a, b, k) { return a + (b - a) * k }
    function lim(a, b, x) { return Math.max(a, Math.min(b, x)) }
    // muelle sin rebote; k = fuerza
    function paso(m, ob, k, dt) { for (let i = 0; i < 4; i++) { m.v += ((ob - m.x) * k - 2 * Math.sqrt(k) * m.v) * dt / 4; m.x += m.v * dt / 4 } }
    function abierto(i) { return abiertos.indexOf(i) >= 0 }

    function elige(d) { if (modo === 3) { modo = 0; return } modo = 0; sel = (sel + d + 4) % 4 }
    function entra() {
        if (dentro) return
        if (!abierto(sel)) { golpe[sel] = 0; clave.text = ""; return }
        dentro = true; aviso = ""
    }
    function fuera() { if (listo) return; dentro = false; probando = false; aviso = ""; clave.text = "" }
    function valida() {
        if (!clave.text.length || probando || listo) return
        probando = true; aviso = ""
        if (prueba) finge.start(); else sddm.login(usuario, clave.text, sesion)
    }
    function bien() { listo = true; probando = false; negro.opacity = 1; if (prueba) cierra.start() }
    function mal() { probando = false; clave.text = ""; tembleque = 0; aviso = "Esa no es. Prueba otra vez." }
    Timer { id: cierra; interval: 1600; onTriggered: root.Window.window.close() }
    Timer { id: finge; interval: 500; onTriggered: root.prueba === "permitir" ? root.bien() : root.mal() }
    Connections {
        target: sddm
        function onLoginSucceeded() { root.bien() }
        function onLoginFailed() { root.mal() }
    }

    // La contraseña. Siempre tiene el foco: si se empieza a escribir, se entra directo a Frutiger Aero
    TextInput {
        id: clave
        focus: true; opacity: 0; width: 1; height: 1
        echoMode: TextInput.NoEcho
        readOnly: root.probando || root.listo
        onTextChanged: if (root.despierta(), text.length && !root.dentro) { if (root.modo === 3 || !root.abierto(root.sel)) { root.sel = 0; root.modo = 0 } root.entra() }
        Keys.onPressed: e => {
            root.despierta()
            if (e.key === Qt.Key_Escape) { root.dentro ? root.fuera() : root.modo = 3; e.accepted = true }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                if (root.dentro) root.valida(); else if (root.modo === 3) root.elige(0); else root.entra()
                e.accepted = true
            } else if (!root.dentro && e.key === Qt.Key_Right) { root.elige(1); e.accepted = true }
            else if (!root.dentro && e.key === Qt.Key_Left) { root.elige(-1); e.accepted = true }
            else if (e.key === Qt.Key_Tab) e.accepted = true
        }
    }
    Timer { interval: 300; running: true; repeat: true; onTriggered: if (!clave.activeFocus) clave.forceActiveFocus() }

    Image { id: iPradera; source: "assets/pradera.jpg"; visible: false }
    Image { id: iLuna; source: "assets/luna.jpg"; sourceSize: Qt.size(120, 114); visible: false; mipmap: true }
    Image { id: iTierra; source: "assets/tierra.jpg"; visible: false }
    Image { id: iLogo; source: "assets/logo.png"; visible: false }
    Image { id: iLetras; source: "assets/letras.png"; visible: false; mipmap: true }

    Item {
        id: escena
        width: 1366; height: 768
        anchors.centerIn: parent
        scale: Math.max(root.width / 1366, root.height / 768)

        // ---------- Lo que se pinta aparte ----------
        // Cielo y lomas de la pradera: una sola vez
        ShaderEffect { id: pCielo; width: 1366; height: 768; property real part: 0; property var photo: iPradera; property var moon: iLuna; property var earth: iTierra; fragmentShader: "shaders/night.frag.qsb" }
        Capa { id: cCielo; sourceItem: pCielo }
        ShaderEffect { id: pSuelo; width: 1366; height: 768; property real part: 1; property var photo: iPradera; property var moon: iLuna; property var earth: iTierra; fragmentShader: "shaders/night.frag.qsb" }
        Capa { id: cSuelo; sourceItem: pSuelo }

        // Darwin, a 2/3 de tamaño
        Item {
            id: pDarwin; width: 1366; height: 768
            ShaderEffect {
                id: darwin
                property real cx: 683
                property real cy: 226
                property real t: 0
                property real op: 1
                property real tam: 192
                property real luz: 0
                property vector2d cen: Qt.vector2d(cx, cy)
                property vector4d gir: Qt.vector4d(0, 0, 0, 1)
                property vector4d w: Qt.vector4d(0, 0, 0, 0)
                property vector3d tono: Qt.vector3d(0.35, 0.85, 1)
                property vector4d reg: Qt.vector4d(x, y, width, height)
                x: cx - 386; y: 0; width: 772; height: 740
                fragmentShader: "shaders/darwin.frag.qsb"
            }
        }
        Capa { id: cDarwin; sourceItem: pDarwin; textureSize: Qt.size(900, 506) }

        // El mundo Frutiger: cielo + lomas y lago + burbujas
        ShaderEffect { id: pFru1; width: 1366; height: 768; property real t: 0; property real e: 0; property vector4d reg: Qt.vector4d(0, 0, 1366, 768); property var cie: cCielo; property var gas: cDarwin; fragmentShader: "shaders/fru1.frag.qsb" }
        Capa { id: cFru1; sourceItem: pFru1 }
        Item {
            id: pFondo; width: 1366; height: 768; clip: true
            ShaderEffect { width: 1366; height: 768; blending: false; property var source: cFru1 }
            ShaderEffect { id: suelo; width: 1366; height: 768; property var source: cSuelo }
            ShaderEffect { id: lago; y: 608; width: 1366; height: 160; property real time: 0; property real waterY: 0.792; property real moonX: 1130 / 1366; property var sky: cFru1; property var ground: cSuelo; property var photo: iPradera; fragmentShader: "shaders/lake.frag.qsb" }
        }
        Capa { id: cFondo; sourceItem: pFondo }
        ShaderEffect { id: pMundo; width: 1366; height: 768; property real t: 0; property real e: 0; property vector4d reg: Qt.vector4d(0, 0, 1366, 768); property var bg: cFondo; fragmentShader: "shaders/fru2.frag.qsb" }
        Capa { id: cMundo; sourceItem: pMundo }

        // Todo lo de detrás de los logos (los de cristal lo leen para verse transparentes)
        Item {
            id: pAtras; width: 1366; height: 768; clip: true
            ShaderEffect {
                id: mezcla; width: 1366; height: 768; blending: false
                property real t: root.t
                property real op: 1
                property vector4d w: Qt.vector4d(0, 0, 0, 0)
                property vector4d dor: Qt.vector4d(0, 0, 0, 0)
                property vector4d ax: Qt.vector4d(176, 420, 946, 1190)
                property vector4d ay: Qt.vector4d(453, 453, 453, 453)
                property vector4d reg: Qt.vector4d(0, 0, 1366, 768)
                property var gas: cDarwin
                property var m0: cMundo
                fragmentShader: "shaders/mezcla.frag.qsb"
            }
            Mano { id: mano0; lado: 1; letras: iLetras; t: root.t }
            Mano { id: mano1; lado: -1; letras: iLetras; t: root.t + 3 }
        }
        ShaderEffectSource { id: cAtras; width: 1366; height: 768; sourceItem: pAtras; hideSource: true; textureSize: Qt.size(1366, 768) }

        // ---------- Los cuatro logos ----------
        Repeater {
            id: logos
            model: ["lfru", "lhac", "lpix", "lfut"]
            Logo {
                required property string modelData
                required property int index
                cual: modelData; t: root.t; logo: iLogo; bg: cAtras; letras: iLetras
                dorm: root.abierto(index) ? 0 : 1
            }
        }

        // Candados de los mundos dormidos
        Repeater {
            id: candados
            model: 4
            Rectangle {
                required property int index
                property real giro: 0
                visible: !root.abierto(index) && opacity > 0.01
                width: 38; height: 38; radius: 19
                color: "#b3040d16"
                border.color: "#a0a8d8e8"; border.width: 1
                rotation: giro
                Rectangle { x: 8; y: 3; width: 22; height: 11; radius: 6; gradient: Gradient { GradientStop { position: 0; color: "#66ffffff" } GradientStop { position: 1; color: "#00ffffff" } } }
                Text { anchors.centerIn: parent; text: String.fromCodePoint(0xF033E); font.family: "JetBrainsMono Nerd Font Propo"; font.pixelSize: 18; color: "#dcf4fb" }
            }
        }

        // Nombres
        Repeater {
            id: nombres
            model: [["Frutiger Aero", "pradera, cristal y agua"], ["hacker", "dormido"], ["PIXEL ART", "dormido"], ["FUTURO", "dormido"]]
            Column {
                id: nom
                required property var modelData
                required property int index
                width: 260; spacing: 3
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: nom.modelData[0]
                    font.family: ["Cantarell", "JetBrainsMono Nerd Font", "DejaVu Sans Mono", "Cantarell"][nom.index]
                    font.pixelSize: [24, 24, 12, 25][nom.index]
                    font.weight: [Font.ExtraBold, Font.Bold, Font.Bold, Font.Light][nom.index]
                    font.letterSpacing: nom.index === 3 ? 5 : 0
                    antialiasing: nom.index !== 2
                    renderType: nom.index === 2 ? Text.NativeRendering : Text.QtRendering
                    height: nom.index === 2 ? 30 : implicitHeight
                    verticalAlignment: Text.AlignVCenter
                    scale: nom.index === 2 ? 2 : 1
                    layer.enabled: nom.index === 2; layer.smooth: false
                    color: ["#eafcff", "#6fe79b", "#ffe9c0", "#e8f0f8"][nom.index]
                    style: Text.Raised; styleColor: nom.index === 2 ? "#7a2f6b" : "#c0000a14"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.abierto(nom.index) ? "pradera, cristal y agua" : "dormido"
                    font.family: "Cantarell"; font.pixelSize: 14; color: "#c4dbe4"
                    style: Text.Raised; styleColor: "#c0000a14"
                }
            }
        }

        // Lo que dice Darwin
        Text {
            id: dice
            y: 684; width: 1366; horizontalAlignment: Text.AlignHCenter
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 20; font.weight: Font.DemiBold
            style: Text.Outline; styleColor: "#a0000810"
        }
        Text {
            id: ayuda
            y: 727; anchors.horizontalCenter: parent.horizontalCenter
            text: "Acerca el ratón o usa ← →  ·  Enter para entrar  ·  o escribe tu contraseña"
            font.family: "Cantarell"; font.pixelSize: 13; color: "#d0e6ee"; opacity: 0
            Rectangle { z: -1; anchors.fill: parent; anchors.margins: -6; anchors.leftMargin: -16; anchors.rightMargin: -16; radius: height / 2; color: "#70020c14" }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: m => {
                if (Math.hypot(m.x - root.mx, m.y - root.my) < 1.5) return
                root.mx = m.x; root.my = m.y
                if (!root.dentro) root.modo = 1
            }
            onExited: if (root.modo === 1) root.modo = 3
            onClicked: m => {
                if (root.dentro) return
                let b = 0
                for (let i = 1; i < 4; i++) if (Math.abs(m.x - root.baseX[i]) < Math.abs(m.x - root.baseX[b])) b = i
                if (Math.abs(m.x - root.baseX[b]) > 150) return
                root.sel = b; root.modo = root.abierto(b) ? 0 : 1; root.entra()
            }
        }

        // ---------- La contraseña, dentro de Frutiger Aero ----------
        Item {
            id: puerta
            anchors.fill: parent
            opacity: 0; visible: opacity > 0.01
            Item {
                id: hora
                property string txt: ""
                width: 1366; y: 24; height: 84
                Text { id: mHora; visible: false; text: hora.txt; font: fHora.font }
                Text { id: fHora; x: (1366 - mHora.implicitWidth) / 2; y: 3; text: hora.txt; font.family: "Cantarell"; font.pixelSize: 68; font.weight: Font.ExtraBold; color: "#90013048" }
                // letras de cristal: franjas de texto con un degradado y su corte de brillo
                Repeater {
                    model: 28
                    Item {
                        required property int index
                        x: fHora.x; y: index * 3; width: mHora.implicitWidth + 4; height: 3; clip: true
                        property real k: (index - 6) / 17
                        Text {
                            y: -parent.y; text: hora.txt; font: fHora.font
                            color: { const k = Math.max(0, Math.min(1, parent.k)); return k < 0.5 ? Qt.rgba(1 - 0.25 * k * 2, 1 - 0.04 * k * 2, 1, 1) : Qt.rgba(root.mez(0.37, 0.84, (k - 0.5) * 2), root.mez(0.85, 0.98, (k - 0.5) * 2), root.mez(0.96, 1, (k - 0.5) * 2), 1) }
                        }
                    }
                }
            }
            Text { id: fecha; y: 106; width: 1366; horizontalAlignment: Text.AlignHCenter; font.family: "Cantarell"; font.pixelSize: 18; font.weight: Font.DemiBold; color: "#e6fbff"; style: Text.Raised; styleColor: "#c0001828" }
            Text {
                y: 624; width: 1366; horizontalAlignment: Text.AlignHCenter
                text: root.nombreVisto + (gente.count > 1 ? "  ›" : "")
                font.family: "Cantarell"; font.pixelSize: 17; font.weight: Font.Bold; color: "#f2fdff"; style: Text.Raised; styleColor: "#c0001828"
                MouseArea { enabled: gente.count > 1 && root.dentro; anchors.horizontalCenter: parent.horizontalCenter; width: 260; height: parent.height; onClicked: { root.quien = (root.quien + 1) % gente.count; clave.text = "" } }
            }
            Rectangle {
                id: campo
                x: 683 - width / 2 + (root.tembleque < 0.6 ? 11 * Math.sin(root.tembleque * 42) * (1 - root.tembleque / 0.6) : 0)
                y: 660; width: 334; height: 46; radius: 23
                border.width: 1; border.color: root.aviso ? "#d0ff9a9a" : "#b0b8f6ff"
                gradient: Gradient {
                    GradientStop { position: 0; color: "#48ffffff" }
                    GradientStop { position: 0.48; color: "#2a7fe9ff" }
                    GradientStop { position: 0.52; color: "#78043249" }
                    GradientStop { position: 1; color: "#661fb6da" }
                }
                Text { anchors.centerIn: parent; visible: !clave.text.length; text: "Escribe tu contraseña"; font.family: "Cantarell"; font.pixelSize: 15; color: "#d8f6ff"; style: Text.Raised; styleColor: "#80001828" }
                Row {
                    anchors.centerIn: parent; spacing: 6
                    Repeater {
                        model: Math.min(clave.text.length, 13)
                        Rectangle {
                            width: 17; height: 17; radius: 9; border.width: 1; border.color: "#d9fdff"
                            gradient: Gradient { GradientStop { position: 0; color: "#f0ffffff" } GradientStop { position: 0.45; color: "#c08cf0ff" } GradientStop { position: 1; color: "#901597c0" } }
                            Rectangle { x: 4; y: 3; width: 5; height: 4; radius: 2; color: "white" }
                            NumberAnimation on scale { from: 0; to: 1; duration: 240; easing.type: Easing.OutBack }
                        }
                    }
                }
            }
            Text {
                y: 716; width: 1366; horizontalAlignment: Text.AlignHCenter
                text: root.aviso || (keyboard.capsLock ? "Tienes las mayúsculas puestas" : root.probando ? "Un momento…" : "Enter para entrar  ·  Esc para volver")
                font.family: "Cantarell"; font.pixelSize: 13; color: root.aviso ? "#ffc4c4" : "#d0e6ee"; style: Text.Raised; styleColor: "#c0001018"
            }
        }

        // Suspender, reiniciar, apagar
        Row {
            anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 18; spacing: 10
            Repeater {
                model: [[0xF04B2, "Suspender", sddm.canSuspend], [0xF0709, "Reiniciar", sddm.canReboot], [0xF0425, "Apagar", sddm.canPowerOff]]
                Rectangle {
                    id: bot
                    required property var modelData
                    required property int index
                    visible: modelData[2] || root.prueba !== ""
                    width: 34; height: 34; radius: 17
                    color: rat.containsMouse ? "#80126e8c" : "#59041420"
                    border.width: 1; border.color: rat.containsMouse ? "#e0b8f6ff" : "#7090d8ea"
                    Rectangle { x: 7; y: 3; width: 20; height: 10; radius: 5; gradient: Gradient { GradientStop { position: 0; color: "#60ffffff" } GradientStop { position: 1; color: "#00ffffff" } } }
                    Text { anchors.centerIn: parent; text: String.fromCodePoint(bot.modelData[0]); font.family: "JetBrainsMono Nerd Font Propo"; font.pixelSize: 16; color: "#e4f9ff" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.top; anchors.bottomMargin: 5; visible: rat.containsMouse; text: bot.modelData[1]; font.family: "Cantarell"; font.pixelSize: 12; color: "#e4f9ff"; style: Text.Outline; styleColor: "#a0000810" }
                    MouseArea { id: rat; anchors.fill: parent; hoverEnabled: true; onClicked: { if (root.prueba) return; if (bot.index === 0) sddm.suspend(); else if (bot.index === 1) sddm.reboot(); else sddm.powerOff() } }
                }
            }
        }
    }

    Rectangle { id: negro; anchors.fill: parent; color: "black"; opacity: 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } } }

    function reloj() {
        const d = new Date(), l = Qt.locale("es_ES"), f = d.toLocaleDateString(l, "dddd, d 'de' MMMM")
        hora.txt = d.toLocaleTimeString(l, "HH:mm"); fecha.text = f.charAt(0).toUpperCase() + f.slice(1)
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.reloj() }
    Component.onCompleted: { cCielo.scheduleUpdate(); cSuelo.scheduleUpdate(); clave.forceActiveFocus() }

    // ---------- El reloj ----------
    property int cuadros: 0
    // Si nadie la toca en `calmaTras` segundos, baja a 10 dibujos por segundo: encendida y sola no debe calentar
    property real calmaTras: 90
    property real quieta: 0
    readonly property bool enCalma: quieta > calmaTras
    function despierta() { quieta = 0 }
    onDentroChanged: despierta()
    onModoChanged: despierta()
    onMxChanged: despierta()
    onMyChanged: despierta()
    FrameAnimation { running: !root.enCalma; onTriggered: root.tick(Math.min(0.05, frameTime)) }
    Timer { running: root.enCalma; interval: 100; repeat: true; onTriggered: root.tick(0.05) }
    function tick(dt) {
        t += dt; cuadros++; quieta += dt
        if (cuadros === 4) negro.opacity = 0
        for (let i = 0; i < 4; i++) golpe[i] += dt
        if (tembleque < 1) tembleque += dt
        paso(sD, dentro ? 1 : 0, 20, dt)
        const D = lim(0, 1, sD.x)

        // cuánto se acerca cada mundo
        const ob = [0, 0, 0, 0]
        if (dentro || modo === 0) ob[sel] = 1
        else if (modo === 1) {
            let s = 0, b = 0
            for (let i = 0; i < 4; i++) { ob[i] = Math.exp(-Math.pow(Math.hypot(mx - baseX[i], (my - 420) * 0.62) / 172, 2)); s += ob[i] }
            for (let i = 0; i < 4; i++) { ob[i] = Math.min(1, ob[i] * 1.12) / Math.max(1, s); if (ob[i] > ob[b]) b = i }
            if (ob[b] > 0.25) sel = b
        }
        const w = []
        for (let i = 0; i < 4; i++) { paso(sW[i], ob[i], modo === 1 && !dentro ? 16 : 9, dt); w.push(lim(0, 1, sW[i].x)) }
        paso(sF, dentro ? (listo ? 1.06 : 0.30 + Math.min(12, clave.text.length) * 0.045) : 0.52, listo ? 10 : 22, dt)

        // logos: el abierto crece del todo; los dormidos, un poco
        const L = [], mw = w[0]
        for (let i = 0; i < 4; i++) {
            const g = abierto(i) ? 1 : 0.16, v = w[i]
            let x = baseX[i] + [34, -14, 14, -34][i] * v * g
            for (let j = 0; j < 4; j++) x += Math.sign(i - j) * w[j] * 58 * (abierto(j) ? 1 : 0.16)
            const k = i === sel ? D : 0, S = mez(168 + 246 * v * g, 500, k), base = mez(520 + 80 * v * g, 600, k)
            const go = golpe[i] < 0.6 ? 9 * Math.sin(golpe[i] * 40) * (1 - golpe[i] / 0.6) : 0
            const o = { x: mez(x, 683, k) + go, S: S, base: base, op: mez(1, i === sel ? 1 : 0, D) * mez(1, 0.72, mw * (1 - v)) }
            L.push(o)
            const q = logos.itemAt(i), c = candados.itemAt(i), n = nombres.itemAt(i)
            q.tam = S; q.cx = o.x; q.cy = base - 0.452 * S; q.op = o.op; q.viva = abierto(i) ? v : v * 0.55
            q.dorm = abierto(i) ? 0 : 1 - 0.30 * v; q.z = S / 1000
            q.fill = mez(0.14 + 0.40 * v, sF.x, i === sel ? D : 0)
            c.x = o.x - 19; c.y = base - S * 0.17 - 19; c.scale = 0.85 + 0.3 * v; c.opacity = (0.72 + 0.28 * v) * (1 - D); c.z = 1
            c.giro = golpe[i] < 0.6 ? 26 * Math.sin(golpe[i] * 34) * (1 - golpe[i] / 0.6) : 0
            n.x = o.x - 130; n.y = base + 22; n.opacity = (0.80 + 0.20 * v) * (1 - ent(0, 0.5, D)) * (abierto(i) ? 1 : 0.62 + 0.38 * v)
        }

        // ---- Darwin: mira al logo elegido, al ratón o pasea la mirada
        const m = Math.max(w[0], w[1], w[2], w[3]), sig = w[0] + w[1] + w[2] + w[3]
        let ox = 683 + Math.sin(t * 0.55) * 330, oy = 430 + 60 * Math.sin(t * 0.37)
        if (modo === 1) { ox = mx; oy = my }
        if (sig > 0.25) { let X = 0; for (let i = 0; i < 4; i++) X += w[i] * L[i].x; const k = Math.min(1, (sig - 0.25) * 2.5); ox = mez(ox, X / sig, k); oy = mez(oy, 440, k) }
        paso(sGx, lim(-0.64, 0.64, (ox - 683) / 900), 26, dt); paso(sGy, lim(-0.30, 0.34, (oy - 300) / 900), 26, dt)
        const c0 = [0.35, 0.85, 1], c = [], nn = Math.max(1, sig)
        for (let j = 0; j < 3; j++) { let a = c0[j] * Math.max(0, 1 - sig); for (let i = 0; i < 4; i++) a += w[i] * luces[i][j]; c.push(a / nn) }
        const tono = Qt.vector3d(c[0], c[1], c[2]), estilo = Qt.vector4d(w[0], 0, 0, 0)
        parpadeo -= dt; const par = parpadeo < 0.16 && parpadeo > 0 ? Math.abs(parpadeo - 0.08) / 0.08 : 1
        if (parpadeo < 0) parpadeo = 2.6 + Math.random() * 3.6
        const vis = 1 - ent(0, 0.7, D)

        // Darwin y el mundo se redibujan por turnos: es lo que más gasta
        const mundo = w[0] > 0.004; turno++
        const tocaD = !mundo || turno % 2 === 0 || cuadros < 5
        if (tocaD) {
            darwin.t = t; darwin.cx = 683 + 66 * w[0]; darwin.cy = 226 + 6 * Math.sin(t * 0.6) - 14 * w[0]
            darwin.gir = Qt.vector4d(-sGx.x, sGy.x, sGx.x * 0.10 + 0.03 * Math.sin(t * 0.7), Math.max(0.06, par))
            darwin.w = estilo; darwin.tono = tono; darwin.luz = Math.min(1, m); darwin.op = vis
            cDarwin.scheduleUpdate()
        }
        if (mundo && (!tocaD || cuadros < 5)) {
            const e = ent(0, 1, Math.min(1, w[0] * 1.04))
            pFru1.t = t; pFru1.e = e; suelo.y = (1 - ent(0, 0.75, e)) * 0.45 * 768
            lago.time = t; lago.opacity = ent(0.7, 0.95, e); pMundo.t = t; pMundo.e = e
            cFru1.scheduleUpdate(); cFondo.scheduleUpdate(); cMundo.scheduleUpdate()
        }
        mezcla.w = estilo; mezcla.dor = Qt.vector4d(0, w[1], w[2], w[3]); mezcla.op = 1 - D
        mezcla.ax = Qt.vector4d(L[0].x, L[1].x, L[2].x, L[3].x)
        mezcla.ay = Qt.vector4d(L[0].base - L[0].S * 0.4, L[1].base - L[1].S * 0.4, L[2].base - L[2].S * 0.4, L[3].base - L[3].S * 0.4)

        // ---- Manos: cuelgan desde arriba. La del lado del ratón lo sigue y se cierra sobre el logo abierto;
        // sobre uno dormido se queda encima, sin poder cogerlo
        const raton = modo === 1 && !dentro, hay = sig > 0.05 || raton
        let gX = 683, gY = 300, s3 = 1e-9, aB = 0
        for (let i = 0; i < 4; i++) s3 += w[i] * w[i] * w[i]
        if (sig > 0.02) { gX = 0; gY = 0; for (let i = 0; i < 4; i++) { const z = w[i] * w[i] * w[i] / s3; gX += z * L[i].x; gY += z * (L[i].base - L[i].S * 0.904); if (abierto(i)) aB += z } }
        const px = raton ? mx : gX, py = raton ? my : gY
        if (hay) { if (activa < 0) activa = px > 683 ? 1 : 0; else if (px > 743) activa = 1; else if (px < 623) activa = 0 } else activa = -1
        const G = ent(0.35, 0.85, m)
        for (let h = 0; h < 2; h++) {
            const sg = h ? 1 : -1
            let X = 683 + sg * 236 + (h ? 50 * w[0] : 0), Y = 268 + 9 * Math.sin(t * 0.9 + h * 2), A = sg * (Math.PI - 0.26 - 0.05 * Math.sin(t * 0.7 + h)), Z = 0.12 + 0.10 * Math.sin(t * 0.8 + h * 1.7), TT = 0
            if (activa === h) {
                const g = raton ? G : 1, S1 = 92 * (1 + 0.34 * G * aB)
                A = sg * (Math.PI - 0.34 * (1 - g) - 0.16)
                let Xm = px - Math.sin(A) * S1 * 0.8; const Ym = Math.max(70, py + Math.cos(A) * S1 * 0.8)
                if (sg * (Xm - 683) < 205) Xm = 683 + sg * 205
                let gol = 0; for (let i = 0; i < 4; i++) if (golpe[i] < 0.5) gol = Math.sin(golpe[i] * Math.PI * 2)
                const Xg = gX - sg * S1 * 0.10 + (raton ? lim(-60, 60, (mx - gX) * 0.2) : 0)
                const Yg = gY + S1 * mez(-0.62, 0.02, aB) - 60 * (1 - G) + (raton ? lim(-22, 22, (my - 430) * 0.1) : 0) - 26 * gol
                X = mez(Xm, Xg, g); Y = mez(Ym, Yg, g); Z = 0.10 + G * mez(0.18 + 0.10 * Math.sin(t * 3), 0.75, aB); TT = G * aB
            }
            const k = raton && activa === h ? 95 : 22, H = h ? mano1 : mano0
            paso(sMano[h][0], X, k, dt); paso(sMano[h][1], Y, k, dt); paso(sAng[h], A, raton ? 40 : 20, dt); paso(sCie[h], Z, 18, dt); paso(sTam[h], TT, 24, dt)
            H.cx = sMano[h][0].x; H.cy = sMano[h][1].x; H.tam = 92 * (1 + 0.34 * sTam[h].x); H.cierra = lim(0, 1, sCie[h].x)
            H.gir = Qt.vector4d((h ? -1 : 1) * 0.30, -0.22, -sAng[h].x, 0); H.w = estilo; H.tono = tono; H.op = vis
        }

        // ---- Lo que dice
        const F = sig > 0.5 ? frases[w.indexOf(m)] : "¿A qué mundo entramos hoy?"
        if (F !== frase) { frase = F; letrasDichas = 0 }
        letrasDichas = Math.min(99, letrasDichas + dt * 30)
        dice.text = frase.slice(0, Math.floor(letrasDichas))
        dice.color = Qt.rgba(0.55 + 0.45 * c[0], 0.55 + 0.45 * c[1], 0.55 + 0.45 * c[2], 1)
        dice.opacity = ayuda.opacity = 1 - ent(0, 0.6, D); puerta.opacity = ent(0.45, 1, D)
    }
}
