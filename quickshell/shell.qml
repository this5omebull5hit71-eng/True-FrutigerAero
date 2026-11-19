import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Networking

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
    function icon(code) { return String.fromCodePoint(code); }

    // MODO GAMING: lo activa hypr/scripts/gamemode.sh con
    //   quickshell ipc call bar gamemode true|false
    // Pausa cava y las animaciones para que la barra no gaste mientras juegas.
    property bool gameMode: false
    IpcHandler {
        target: "bar"
        function gamemode(on: bool): void { root.gameMode = on; }
    }

    // Flotación del workspace activo y rebote de colisión (se apagan en modo gaming)
    property bool ambientMotion: !root.gameMode

    // ========================================================
    // CÁPSULA DE CRISTAL (estilo Frutiger Aero / liquid glass)
    //  - fondo semitransparente: Hyprland lo desenfoca detrás (blur)
    //  - reflejo blanco en la mitad superior (el "gel" típico de Aero)
    //  - borde fino blanco-aqua
    // ========================================================
    component GlassCapsule: Rectangle {
        implicitHeight: 40
        radius: height / 2
        clip: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#3d0d2233" }
            GradientStop { position: 1.0; color: "#5c0088b0" }
        }
        border.width: 1
        border.color: "#66c8f6ff"

        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
            height: parent.height * 0.46
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#59ffffff" }
                GradientStop { position: 1.0; color: "#06ffffff" }
            }
        }
    }

    // Barra de cava: degradado blanco -> aqua, como luz dentro del cristal.
    // Altura máx. 6 + 16*1.6 ≈ 32 px, cabe en la cápsula de 40 (antes se salía).
    component CavaBar: Rectangle {
        property int val: 0
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 6 + (val * 1.6)
        radius: 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#f2ffffff" }
            GradientStop { position: 0.4; color: "#7fefff" }
            GradientStop { position: 1.0; color: "#00a8d8" }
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
    property int volPct: sink && sink.audio ? Math.round(sink.audio.volume * 100) : -1
    property bool volMuted: sink && sink.audio ? sink.audio.muted : false
    property string volIcon: {
        if (volMuted || volPct === 0) return icon(0xF075F);   // altavoz tachado
        if (volPct < 34) return icon(0xF057F);                 // bajo
        if (volPct < 67) return icon(0xF0580);                 // medio
        return icon(0xF057E);                                  // alto
    }
    property string volText: volPct < 0 ? "--" : (volMuted ? "Mute" : volPct + "%")

    // --- Reproductor (MPRIS): el que esté sonando, o el primero ---
    property var player: {
        const ps = Mpris.players.values;
        for (let i = 0; i < ps.length; i++)
            if (ps[i].isPlaying) return ps[i];
        return ps.length > 0 ? ps[0] : null;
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

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        // ========================================================
        // IZQUIERDA: WORKSPACES (COLISIÓN CARTOON + REBOTE)
        // ========================================================
        GlassCapsule {
            id: wsCapsule
            implicitWidth: wsRow.implicitWidth + 16

            Behavior on implicitWidth {
                SpringAnimation { spring: 7.0; damping: 0.15 }
            }

            Row {
                id: wsRow
                anchors.centerIn: parent
                spacing: 3

                property int activeWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

                onActiveWsChanged: if (root.ambientMotion) collisionAnim.restart()

                SequentialAnimation {
                    id: collisionAnim
                    NumberAnimation { target: wsRow; property: "spacing"; to: -10; duration: 80; easing.type: Easing.OutQuad }
                    SpringAnimation { target: wsRow; property: "spacing"; to: 3; spring: 5.0; damping: 0.12 }
                }

                Repeater {
                    model: root.wsIds

                    Rectangle {
                        id: wsBtn
                        required property int modelData
                        property bool isActive: wsRow.activeWs === modelData
                        property bool isHovered: wsMouse.containsMouse
                        property bool isOccupied: root.wsOccupied[modelData] === true

                        implicitWidth: isActive ? 54 : (isHovered ? 34 : 28)
                        implicitHeight: 28
                        radius: 14

                        // Flotación continua del número activo (se apaga en modo gaming).
                        // RENDIMIENTO: al ser infinita, redibuja la barra en cada frame.
                        property real floatY: 0
                        onIsActiveChanged: if (!isActive) floatY = 0
                        SequentialAnimation on floatY {
                            loops: Animation.Infinite
                            running: root.ambientMotion && wsBtn.isActive
                            NumberAnimation { to: -1.5; duration: 1200 + (wsBtn.modelData * 150); easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.5; duration: 1200 + (wsBtn.modelData * 150); easing.type: Easing.InOutSine }
                        }

                        // Botón activo = "gel" aqua de Aero; hover = cristal tenue
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: wsBtn.isActive ? "#a6f4ff" : (wsBtn.isHovered ? "#3300f2fe" : "transparent") }
                            GradientStop { position: 0.5; color: wsBtn.isActive ? "#22c4ee" : (wsBtn.isHovered ? "#2200b4d8" : "transparent") }
                            GradientStop { position: 1.0; color: wsBtn.isActive ? "#0a7fbf" : (wsBtn.isHovered ? "#1a0077b6" : "transparent") }
                        }
                        border.color: wsBtn.isActive ? "#e6ffffff" : (wsBtn.isHovered ? "#5900f2fe" : "transparent")
                        border.width: 1

                        // Reflejo superior del gel (solo en el activo)
                        Rectangle {
                            visible: wsBtn.isActive
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                            height: parent.height * 0.45
                            radius: height / 2
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#b3ffffff" }
                                GradientStop { position: 1.0; color: "#14ffffff" }
                            }
                        }

                        // Sombra del número activo
                        Text {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 1 + wsBtn.floatY
                            text: wsBtn.modelData
                            color: "#66003a5c"
                            font.bold: true
                            font.pixelSize: 13
                            font.family: root.fontFam
                            visible: wsBtn.isActive
                            scale: textMain.scale
                        }

                        Text {
                            id: textMain
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: wsBtn.floatY - (wsBtn.isOccupied && !wsBtn.isActive ? 2 : 0)
                            text: wsBtn.modelData
                            color: wsBtn.isActive ? "#ffffff" : (wsBtn.isHovered ? "#d8f6ff" : (wsBtn.isOccupied ? "#c0ecff" : "#66b0e8ff"))
                            font.bold: true
                            font.pixelSize: 13
                            font.family: root.fontFam
                            scale: wsBtn.isActive ? 1.25 : 1.0
                            Behavior on scale { SpringAnimation { spring: 9.0; damping: 0.15 } }
                        }

                        // Puntito: el workspace tiene ventanas abiertas
                        Rectangle {
                            visible: wsBtn.isOccupied && !wsBtn.isActive
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            width: 4; height: 4; radius: 2
                            color: "#00f2fe"
                        }

                        Behavior on implicitWidth { SpringAnimation { spring: 8.5; damping: 0.12; epsilon: 0.01 } }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                // Tu Hyprland usa config Lua: el dispatch va en formato hl.dsp.*
                                Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsBtn.modelData + " })");
                            }
                        }
                    }
                }
            }
        }

        // ESPACIADOR IZQUIERDO (Para empujar el reproductor al centro exacto)
        Item { Layout.fillWidth: true }

        // ========================================================
        // CENTRO: REPRODUCTOR EXPANDIBLE Y CAVA REAL
        // ========================================================
        GlassCapsule {
            id: mediaCapsule
            property bool isExpanded: false

            implicitWidth: isExpanded
                ? cavaRow.width + 14 + Math.min(trackLabel.implicitWidth, 260) + 36
                : cavaRow.width + 40

            Behavior on implicitWidth {
                SpringAnimation { spring: 7.0; damping: 0.15 }
            }

            Process {
                id: cavaProcess
                // RENDIMIENTO: 5 barras (solo se dibujan 5), 30 fps y sleep_timer
                // para que cava deje de enviar datos tras 2 s de silencio
                // "exec": bash se reemplaza por cava, así al pararlo se cierra cava
                // y no queda un cava huérfano gastando CPU
                command: ["bash", "-c", "exec stdbuf -oL cava -p <(printf '[general]\\nbars=5\\nframerate=30\\nsleep_timer=2\\n[input]\\nmethod=pipewire\\nsource=auto\\n[output]\\nmethod=raw\\nchannels=mono\\ndata_format=ascii\\nascii_max_range=16\\n')"]
                // Se cierra en modo gaming y vuelve a arrancar al salir
                running: !root.gameMode
                onRunningChanged: if (!running) { bar0.val = 0; bar1.val = 0; bar2.val = 0; bar3.val = 0; bar4.val = 0; }
                stdout: SplitParser {
                    onRead: (data) => {
                        let vals = data.trim().split(";");
                        if (vals.length >= 5) {
                            bar0.val = parseInt(vals[0]) || 0;
                            bar1.val = parseInt(vals[1]) || 0;
                            bar2.val = parseInt(vals[2]) || 0;
                            bar3.val = parseInt(vals[3]) || 0;
                            bar4.val = parseInt(vals[4]) || 0;
                        }
                    }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 14

                Row {
                    id: cavaRow
                    anchors.verticalCenter: parent.verticalCenter
                    height: 32
                    spacing: 3
                    CavaBar { id: bar0 }
                    CavaBar { id: bar1 }
                    CavaBar { id: bar2 }
                    CavaBar { id: bar3 }
                    CavaBar { id: bar4 }
                }

                // Canción (aparece al expandir con clic)
                Text {
                    id: trackLabel
                    anchors.verticalCenter: parent.verticalCenter
                    visible: mediaCapsule.isExpanded || opacity > 0
                    opacity: mediaCapsule.isExpanded ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.InOutQuad } }

                    text: root.trackText
                    // Títulos largos: se cortan con "…" para no desbordar la cápsula
                    width: Math.min(implicitWidth, 260)
                    elide: Text.ElideRight
                    color: "#ffffff"
                    font.bold: true
                    font.pixelSize: 12
                    font.family: root.fontFam
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true

                Rectangle {
                    anchors.fill: parent
                    color: parent.containsMouse ? "#14ffffff" : "transparent"
                    radius: height / 2
                }

                onClicked: mediaCapsule.isExpanded = !mediaCapsule.isExpanded
            }
        }

        // ESPACIADOR DERECHO (Para equilibrar el centrado)
        Item { Layout.fillWidth: true }

        // ========================================================
        // DERECHA: ESTADO DEL SISTEMA
        // ========================================================
        GlassCapsule {
            implicitWidth: sysRow.implicitWidth + 16

            Row {
                id: sysRow
                anchors.centerIn: parent
                spacing: 14

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.volIcon
                        color: root.volMuted ? "#80b0e8ff" : "#00f2fe"
                        font.pixelSize: 16
                        font.family: root.fontFam
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.volText
                        color: "#ffffff"
                        font.bold: true
                        font.pixelSize: 12
                        font.family: root.fontFam
                    }
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.netIcon
                        color: "#00f2fe"
                        font.pixelSize: 16
                        font.family: root.fontFam
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.netText
                        width: Math.min(implicitWidth, 120)
                        elide: Text.ElideRight
                        color: "#d8f6ff"
                        font.bold: true
                        font.pixelSize: 12
                        font.family: root.fontFam
                    }
                }

                // Reloj: pastilla "gel" dentro de la cápsula
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 30
                    implicitWidth: clockText.implicitWidth + 22
                    radius: height / 2
                    clip: true

                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#8c5fdcff" }
                        GradientStop { position: 1.0; color: "#8c0070b0" }
                    }
                    border.color: "#b3ffffff"
                    border.width: 1

                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                        height: parent.height * 0.45
                        radius: height / 2
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#80ffffff" }
                            GradientStop { position: 1.0; color: "#0affffff" }
                        }
                    }

                    Text {
                        id: clockText
                        anchors.centerIn: parent
                        text: Qt.formatDateTime(sysClock.date, "hh:mm - dd/MM")
                        color: "#ffffff"
                        style: Text.Raised
                        styleColor: "#4d003a5c"
                        font.bold: true
                        font.pixelSize: 12
                        font.family: root.fontFam
                    }
                }
            }
        }
    }
}
