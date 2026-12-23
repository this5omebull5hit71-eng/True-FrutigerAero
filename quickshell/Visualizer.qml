import QtQuick
import Quickshell
import Quickshell.Io

// VISUALIZADOR DE MÚSICA. cava escucha el sonido y manda una altura por barra;
// un shader (shaders/cava.frag) las suaviza y las pinta todas de una vez en la gráfica.
// En espejo: los graves en el centro y los agudos hacia los dos lados.
Item {
    id: vis

    // ============ TAMAÑO ============
    property int side: 14        // barras por lado (máx. 16): se ven el doble
    property real barW: 4        // ancho de cada barra
    property real gap: 3         // hueco entre barras
    property int rate: 20        // datos por segundo: es lo que más gasta. La gráfica rellena
                                 // el movimiento entre uno y otro, así que se ve fluido igual
    property bool paused: false  // modo gaming o nada sonando: cierra cava
    property real level: 0       // nivel medio (0..1): la cascada del bloqueo late con él
    readonly property alias bars: fx   // las alturas (a0..b3, phase): las lee la cava de fondo del bloqueo

    implicitWidth: side * 2 * (barW + gap) + 4   // +4: sitio para el brillo de los bordes
    implicitHeight: 36

    // Alturas nuevas (de "n;n;n;..."). Las que se están viendo pasan a ser las viejas y
    // `phase` lleva de unas a otras. Sin datos nuevos no se mueve: en silencio no gasta.
    function feed(line) {
        const n = line.split(";").map(s => (parseInt(s) || 0) / 1000), f = fx.phase;
        vis.level = n.reduce((a, b) => a + b, 0) / Math.max(1, n.length);
        const mix = (a, b) => Qt.vector4d(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, a.z + (b.z - a.z) * f, a.w + (b.w - a.w) * f);
        const four = i => Qt.vector4d(n[i] || 0, n[i + 1] || 0, n[i + 2] || 0, n[i + 3] || 0);
        glide.stop();
        fx.a0 = mix(fx.a0, fx.b0); fx.a1 = mix(fx.a1, fx.b1); fx.a2 = mix(fx.a2, fx.b2); fx.a3 = mix(fx.a3, fx.b3);
        fx.b0 = four(0); fx.b1 = four(4); fx.b2 = four(8); fx.b3 = four(12);
        glide.start();
    }

    // Si cava se cierra solo, se vuelve a lanzar. Pasa al encender el PC: la barra puede salir
    // antes que el sonido (PipeWire) y cava se rinde. Espera 1 s, 2, 4... hasta 30 entre intentos.
    property int retryMs: 1000
    property double startedAt: 0
    Timer {
        id: retry
        interval: vis.retryMs
        onTriggered: {
            vis.retryMs = Math.min(30000, vis.retryMs * 2);
            cava.running = Qt.binding(() => !vis.paused);
        }
    }

    Process {
        id: cava
        onStarted: vis.startedAt = Date.now()
        onExited: {
            if (vis.paused) return;                                       // cerrado a propósito
            if (Date.now() - vis.startedAt > 10000) vis.retryMs = 1000;   // iba bien: reintento rápido
            retry.restart();
        }
        // sleep_timer: cava calla tras 2 s de silencio.
        // "exec": bash se reemplaza por cava, así al pararlo se cierra cava.
        // "setpriv --pdeathsig TERM": si Quickshell muere, el kernel cierra cava
        // también y no quedan huérfanos.
        command: ["bash", "-c", "exec setpriv --pdeathsig TERM stdbuf -oL cava -p <(printf '[general]\\nbars=" + vis.side + "\\nframerate=" + vis.rate + "\\nsleep_timer=2\\n[input]\\nmethod=pipewire\\nsource=auto\\n[output]\\nmethod=raw\\nchannels=mono\\ndata_format=ascii\\nascii_max_range=1000\\n')"]
        running: !vis.paused
        onRunningChanged: if (!running) vis.feed("")
        stdout: SplitParser {
            onRead: (data) => vis.feed(data)
        }
    }

    // Un poco más largo que el tiempo entre datos, para que no se pare entre uno y otro
    NumberAnimation { id: glide; target: fx; property: "phase"; from: 0; to: 1; duration: 1300 / vis.rate }

    ShaderEffect {
        id: fx
        anchors.fill: parent
        property real count: vis.side
        property real barW: vis.barW
        property real pitch: vis.barW + vis.gap
        property size size: Qt.size(width, height)
        property real phase: 1
        property color tone: Paleta.c("#00f2ff")    // el cuerpo de las barras y su brillo
        property color deep: Paleta.c("#0078a8")    // abajo
        property vector4d a0
        property vector4d a1
        property vector4d a2
        property vector4d a3
        property vector4d b0
        property vector4d b1
        property vector4d b2
        property vector4d b3
        fragmentShader: "file://" + Quickshell.shellPath("shaders/cava.frag.qsb")
    }
}
