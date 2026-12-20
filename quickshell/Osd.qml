import QtQuick
import Quickshell
import Quickshell.Wayland

// INDICADOR DE VOLUMEN Y BRILLO
//   Una cápsula de cristal que nace de un punto y se va sola. Dentro, la CIUDAD DE NOCHE con su
//   pradera (pedido por el usuario: como el historial de avisos, en lugar del tubo de agua).
//   Un planeta cruza el cielo hasta el nivel y a su paso se encienden la ciudad y un sendero en
//   la hierba. Volumen = planeta turquesa; brillo = dorado, y el paisaje se aclara al subir.
//   shaders/osdscene.frag pinta una vez lo quieto y shaders/osdview.frag lo junta y lo mueve.
//   shell.qml lo crea cuando cambia un valor; escondido no existe y no gasta nada.
//   Deja pasar los clics y no toma el teclado: nunca estorba a lo que usas.
PanelWindow {
    id: osd

    signal finished()             // avisa a shell.qml de que ya puede destruirlo
    property bool animate: true   // false en modo gaming: aparece sin animación
    property string glyph: ""
    property int value: 0         // 0-100
    property int from: 0          // valor anterior: el planeta sale de ahí y viaja hasta el nuevo
    property bool off: false      // silenciado: la ciudad se apaga
    property bool warm: false     // brillo: planeta dorado

    readonly property int stay: 1400   // milisegundos en pantalla desde el último cambio
    readonly property string fontFam: "JetBrainsMono Nerd Font"
    property bool shown: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 56
    implicitWidth: 380
    implicitHeight: 130
    color: "transparent"
    mask: Region { }   // región vacía = los clics pasan a lo de debajo

    // Cada cambio de valor vuelve a empezar la cuenta
    function revive() { shown = true; stayTimer.restart(); goneTimer.stop(); if (animate) sloshAnim.restart(); }
    Component.onCompleted: { mark.level = Qt.binding(() => osd.value / 100); revive(); }
    // Reloj de las luces: solo corre mientras se ve (en modo gaming, quietas)
    property real t: 0
    FrameAnimation { running: osd.animate && osd.visible; onTriggered: osd.t += frameTime }
    // Cada cambio suelta una onda de luz desde el planeta
    property real slosh: 0
    NumberAnimation { id: sloshAnim; target: osd; property: "slosh"; from: 1; to: 0; duration: 1300; easing.type: Easing.OutQuad }
    Timer { id: stayTimer; interval: osd.stay; onTriggered: { osd.shown = false; goneTimer.start(); } }
    Timer { id: goneTimer; interval: osd.animate ? 200 : 1; onTriggered: osd.finished() }

    Rectangle {
        id: drop
        anchors.centerIn: parent
        width: 320; height: 84; radius: 42
        color: "#0a1420"           // solo se vería si fallara el dibujo
        scale: 0.01
        opacity: osd.shown ? 1 : 0
        Behavior on opacity { enabled: osd.animate; NumberAnimation { duration: 160 } }
        states: State { name: "on"; when: osd.shown; PropertyChanges { drop.scale: 1 } }
        transitions: [
            Transition { to: "on"; enabled: osd.animate; Gota { property: "scale" } },
            Transition { from: "on"; enabled: osd.animate; NumberAnimation { property: "scale"; duration: 180; easing.type: Easing.InOutCubic } }
        ]

        // nivel (0..1): viaja hasta el valor nuevo con un muelle
        Item {
            id: mark
            property real level: osd.from / 100
            Behavior on level { enabled: osd.animate; Gotita { } }
        }

        // ---------- Lo quieto, pintado una vez (fotos pequeñas, para que salga al instante) ----------
        component Still: ShaderEffect {
            visible: false
            property real part: 0
            property real radius: 15
            property size size: Qt.size(width, height)
            property var city: cityPic
            property var grass: grassPic
            fragmentShader: "file://" + Quickshell.shellPath("shaders/osdscene.frag.qsb")
        }
        component Baked: ShaderEffectSource {
            live: false; visible: false
            textureSize: Qt.size(sourceItem.width * 2, sourceItem.height * 2)
        }
        Image { id: cityPic; visible: false; source: "assets/osd/ciudad.jpg" }
        Image { id: grassPic; visible: false; source: "assets/osd/pradera.jpg" }
        Still { id: landArt; anchors.fill: parent }
        Still { id: worldArt; part: 1; width: 70; height: 46 }
        Baked { id: landTex; sourceItem: landArt }
        Baked { id: worldTex; sourceItem: worldArt }

        ShaderEffect {
            anchors.fill: parent
            property real time: osd.t
            property real level: Math.max(0, Math.min(1, mark.level))
            property real slosh: osd.slosh
            property real off: osd.off ? 1 : 0
            property real warm: osd.warm ? 1 : 0
            property real x0: 62
            property real x1: width - 88
            property size size: Qt.size(width, height)
            property size worldSize: Qt.size(worldArt.width, worldArt.height)
            property var land: landTex
            property var planet: worldTex
            fragmentShader: "file://" + Quickshell.shellPath("shaders/osdview.frag.qsb")
        }

        Text {
            x: 20
            width: 26
            horizontalAlignment: Text.AlignHCenter
            anchors.verticalCenter: parent.verticalCenter
            text: osd.glyph
            color: osd.off ? "#8fa3ad" : (osd.warm ? "#ffe2a0" : "#c8fbff")
            style: Text.Outline
            styleColor: "#80001018"
            font { pixelSize: 24; family: osd.fontFam }
        }
        Text {
            x: parent.width - 62
            width: 50
            horizontalAlignment: Text.AlignHCenter
            anchors.verticalCenter: parent.verticalCenter
            text: osd.off ? "Mute" : osd.value
            color: osd.off ? "#a9bac2" : "#ffffff"
            style: Text.Outline
            styleColor: "#80001018"
            font { pixelSize: osd.off ? 15 : 23; weight: Font.ExtraBold; family: "Cantarell" }
        }
    }
}
