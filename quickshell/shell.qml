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
    WlrLayershell.namespace: "quickshell"

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 52
    color: "transparent"

    // MODO GAMING: lo activa hypr/scripts/gamemode.sh con
    //   quickshell ipc call bar gamemode true|false
    // Pausa cava y la flotación para que la barra no gaste mientras juegas.
    property bool gameMode: false
    IpcHandler {
        target: "bar"
        function gamemode(on: bool): void { root.gameMode = on; }
    }

    // RENDIMIENTO: la flotación continua obliga a redibujar el panel en cada frame.
    // Se apaga sola en modo gaming; cambia "!root.gameMode" por false para quitarla siempre.
    property bool ambientMotion: !root.gameMode

    // ========================================================
    // DATOS REALES (todo por eventos, sin sondeo ni procesos extra)
    // ========================================================

    // --- Volumen (PipeWire) ---
    property PwNode sink: Pipewire.defaultAudioSink
    // Sin el tracker, las propiedades de audio del nodo no se rellenan
    PwObjectTracker { objects: [root.sink] }
    property string volText: {
        if (!sink || !sink.audio) return "VOL --";
        if (sink.audio.muted) return "MUTE";
        return "VOL " + Math.round(sink.audio.volume * 100) + "%";
    }

    // --- Reproductor (MPRIS): el que esté sonando, o el primero ---
    property var player: {
        const ps = Mpris.players.values;
        for (let i = 0; i < ps.length; i++)
            if (ps[i].isPlaying) return ps[i];
        return ps.length > 0 ? ps[0] : null;
    }
    property string trackText: {
        if (!player) return "Sin reproducción";
        const artist = player.trackArtist ? player.trackArtist + " - " : "";
        return (player.isPlaying ? "▶ " : "⏸ ") + artist + (player.trackTitle || "Sin título");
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
    property string netText: {
        if (wiredUp) return "ETH";
        if (!Networking.wifiEnabled) return "WiFi: Off";
        if (!wifiNet) return "WiFi: --";
        return "WiFi: " + wifiNet.name + " " + Math.round(wifiNet.signalStrength * 100) + "%";
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        // ========================================================
        // IZQUIERDA: CÁPSULA WORKSPACES (COLISIÓN CARTOON + FLOTACIÓN)
        // ========================================================
        Rectangle {
            id: wsCapsule
            implicitHeight: 40
            implicitWidth: wsRow.implicitWidth + 24
            radius: 20
            clip: true

            gradient: Gradient {
                GradientStop { position: 0.0; color: "#1a00f2fe" }
                GradientStop { position: 0.4; color: "#05ffffff" }
                GradientStop { position: 1.0; color: "#26000000" }
            }
            border.width: 0

            Behavior on implicitWidth {
                SpringAnimation { spring: 7.0; damping: 0.15 }
            }

            Row {
                id: wsRow
                anchors.centerIn: parent
                spacing: 3

                property int activeWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
                
                onActiveWsChanged: {
                    collisionAnim.restart()
                }

                SequentialAnimation {
                    id: collisionAnim
                    NumberAnimation { target: wsRow; property: "spacing"; to: -10; duration: 80; easing.type: Easing.OutQuad }
                    SpringAnimation { target: wsRow; property: "spacing"; to: 3; spring: 5.0; damping: 0.12 }
                }

                Repeater {
                    model: [1, 2, 3, 4, 5]

                    Rectangle {
                        id: wsBtn
                        required property int modelData
                        property bool isActive: wsRow.activeWs === modelData
                        property bool isHovered: wsMouse.containsMouse

                        implicitWidth: wsBtn.isActive ? 54 : (wsBtn.isHovered ? 34 : 28)
                        implicitHeight: 28
                        radius: 14

                        property real floatY: 0
                        // RENDIMIENTO: solo flota el workspace activo (antes flotaban los 5 siempre)
                        onIsActiveChanged: if (!isActive) floatY = 0
                        SequentialAnimation on floatY {
                            loops: Animation.Infinite
                            running: root.ambientMotion && wsBtn.isActive
                            NumberAnimation { to: -1.5; duration: 1200 + (wsBtn.modelData * 150); easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.5; duration: 1200 + (wsBtn.modelData * 150); easing.type: Easing.InOutSine }
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -1
                            radius: parent.radius + 1
                            color: "transparent"
                            border.color: wsBtn.isActive ? "#5900f2fe" : "transparent"
                            border.width: 1
                            visible: wsBtn.isActive
                        }

                        gradient: Gradient {
                            GradientStop { position: 0.0; color: wsBtn.isActive ? "#cc00f2fe" : (wsBtn.isHovered ? "#3300f2fe" : "transparent") }
                            GradientStop { position: 1.0; color: wsBtn.isActive ? "#40003b5e" : (wsBtn.isHovered ? "#1a0077b6" : "transparent") }
                        }
                        border.color: wsBtn.isActive ? "#b300f2fe" : (wsBtn.isHovered ? "#4000f2fe" : "transparent")
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: 1
                            anchors.verticalCenterOffset: 1 + wsBtn.floatY
                            text: wsBtn.modelData
                            color: "#40000000"
                            font.bold: true
                            font.pixelSize: 13
                            font.family: "JetBrains Mono"
                            visible: wsBtn.isActive
                            scale: textMain.scale
                        }

                        Text {
                            id: textMain
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: wsBtn.floatY
                            text: wsBtn.modelData
                            color: wsBtn.isActive ? "#ffffff" : (wsBtn.isHovered ? "#b0e8ff" : "#66b0e8ff")
                            font.bold: true
                            font.pixelSize: 13
                            font.family: "JetBrains Mono"
                            scale: wsBtn.isActive ? 1.25 : 1.0
                            Behavior on scale { SpringAnimation { spring: 9.0; damping: 0.15 } }
                        }

                        Behavior on implicitWidth { SpringAnimation { spring: 8.5; damping: 0.12; epsilon: 0.01 } }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                collisionAnim.restart();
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
        Rectangle {
            id: mediaCapsule
            property bool isExpanded: false

            implicitHeight: 40
            implicitWidth: isExpanded ? 340 : 70
            radius: 20
            clip: true

            gradient: Gradient {
                GradientStop { position: 0.0; color: "#1a00f2fe" }
                GradientStop { position: 0.4; color: "#05ffffff" }
                GradientStop { position: 1.0; color: "#26000000" }
            }
            border.width: 0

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
                spacing: 12

                // BARRAS DE CAVA REAL
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Rectangle { id: bar0; property int val: 0; width: 4; height: 6 + (val * 2.2); radius: 2; color: "#00f2fe" }
                    Rectangle { id: bar1; property int val: 0; width: 4; height: 6 + (val * 2.2); radius: 2; color: "#00f2fe" }
                    Rectangle { id: bar2; property int val: 0; width: 4; height: 6 + (val * 2.2); radius: 2; color: "#00f2fe" }
                    Rectangle { id: bar3; property int val: 0; width: 4; height: 6 + (val * 2.2); radius: 2; color: "#00f2fe" }
                    Rectangle { id: bar4; property int val: 0; width: 4; height: 6 + (val * 2.2); radius: 2; color: "#00f2fe" }
                }

                // CONTENIDO OCULTO (Expandible al dar clic)
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    visible: mediaCapsule.implicitWidth > 100
                    opacity: mediaCapsule.isExpanded ? 1.0 : 0.0

                    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.InOutQuad } }

                    Text {
                        text: root.trackText
                        // Títulos largos: se cortan con "…" para no desbordar la cápsula
                        width: Math.min(implicitWidth, 200)
                        elide: Text.ElideRight
                        color: "#ffffff"
                        font.bold: true
                        font.pixelSize: 12
                        font.family: "JetBrains Mono"
                    }

                    Rectangle { width: 1; height: 14; color: "#40ffffff" }

                    Text {
                        text: root.volText
                        color: "#00f2fe"
                        font.bold: true
                        font.pixelSize: 12
                        font.family: "JetBrains Mono"
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                
                Rectangle {
                    anchors.fill: parent
                    color: parent.containsMouse ? "#1affffff" : "transparent"
                    radius: 20
                }

                onClicked: { mediaCapsule.isExpanded = !mediaCapsule.isExpanded; }
            }
        }

        // ESPACIADOR DERECHO (Para equilibrar el centrado)
        Item { Layout.fillWidth: true }

        // ========================================================
        // DERECHA: ESTADO DEL SISTEMA
        // ========================================================
        Rectangle {
            implicitHeight: 40
            implicitWidth: sysRow.implicitWidth + 28
            radius: 20
            clip: true

            gradient: Gradient {
                GradientStop { position: 0.0; color: "#1a00f2fe" }
                GradientStop { position: 0.4; color: "#05ffffff" }
                GradientStop { position: 1.0; color: "#26000000" }
            }
            border.width: 0

            Row {
                id: sysRow
                anchors.centerIn: parent
                spacing: 14

                Text {
                    text: root.volText
                    color: "#ffffff"
                    font.bold: true
                    font.pixelSize: 12
                    font.family: "JetBrains Mono"
                }

                Text {
                    text: root.netText
                    color: "#b0e8ff"
                    font.bold: true
                    font.pixelSize: 12
                    font.family: "JetBrains Mono"
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 26
                    implicitWidth: clockText.implicitWidth + 18
                    radius: 13

                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#4000a3e0" }
                        GradientStop { position: 1.0; color: "#2000629b" }
                    }
                    border.color: "#40ffffff"
                    border.width: 1

                    Text {
                        id: clockText
                        anchors.centerIn: parent
                        text: Qt.formatDateTime(new Date(), "hh:mm - dd/MM")
                        color: "#ffffff"
                        font.bold: true
                        font.pixelSize: 12
                        font.family: "JetBrains Mono"

                        Timer {
                            interval: 1000
                            running: true
                            repeat: true
                            onTriggered: { clockText.text = Qt.formatDateTime(new Date(), "hh:mm - dd/MM"); }
                        }
                    }
                }
            }
        }
    }
}