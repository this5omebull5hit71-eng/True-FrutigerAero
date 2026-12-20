import QtQuick
import Quickshell

// VOLUMEN: la pradera que se llena de vida (idea del usuario). Cruza la pantalla de lado a lado,
//   así no tiene bordes. Cada cosa aparece a partir de su nivel (`at`): primero la hierba,
//   luego flores y luciérnagas, las lomas, los árboles, mariposas, pájaros y palomas.
//   Todo sale de `level` (0..1) y `rise` (entrada). Silenciado: la pradera se duerme.
Item {
    id: land
    property real t: 0
    property real level: 0
    property real rise: 0
    property real slosh: 0
    property bool off: false
    readonly property real crest: (52 + 84 * Math.min(1, level * 1.3)) * rise - 60 * (1 - rise)   // dónde flota el número
    readonly property real wake: 0.62 + 0.38 * Math.round(level * 12) / 12                       // luz general
    function grown(at) {                       // 0 a 1 con un pequeño rebote
        const g = Math.max(0, Math.min(1, (level - at) / 0.07));
        return g * (1 + 0.3 * Math.sin(Math.PI * g)) * Math.min(1, rise);
    }
    function lit(r, g, b) { const k = off ? 0.42 : wake; return Qt.vector4d(r * k, g * k, b * k, 0.3); }

    // Penumbra que se apaga hacia arriba: la pradera sale de la pantalla, no va pegada encima
    Rectangle {
        anchors.fill: parent
        opacity: Math.min(1, land.rise)
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#00041018" }
            GradientStop { position: 0.45; color: "#38041420" }
            GradientStop { position: 1.0; color: "#d0062028" }
        }
    }

    Image { id: photo; visible: false; source: "assets/osd/pradera.jpg" }
    component Art: ShaderEffect {
        visible: false
        property real part: 0
        property size size: Qt.size(width, height)
        property var grass: photo
        fragmentShader: "file://" + Quickshell.shellPath("shaders/osdland.frag.qsb")
    }
    component Baked: ShaderEffectSource { live: false; visible: false; textureSize: Qt.size(sourceItem.width * 1.5, sourceItem.height * 1.5) }
    Art { id: hillArt; width: land.width; height: 170 }
    Art { id: grassArt; part: 1; width: land.width; height: 84 }
    Art { id: treeArt; part: 2; width: 182; height: 122 }
    Baked { id: hillTex; sourceItem: hillArt }
    Baked { id: grassTex; sourceItem: grassArt }
    Baked { id: treeTex; sourceItem: treeArt }
    component Piece: ShaderEffect {            // una pieza de la foto o un recorte, con su luz
        property var source
        property real time: wiggle > 0 ? land.t : 0   // lo que no se dobla no se redibuja
        property real wiggle: 0
        property real tail: 2
        property vector4d tint: land.lit(1, 1, 1)
        fragmentShader: "file://" + Quickshell.shellPath("shaders/sprite.frag.qsb")
    }

    // ---------- Pájaros a lo lejos ----------
    Repeater {
        model: [ { at: 0.40, x: 0.16, y: 226 }, { at: 0.45, x: 0.135, y: 214 }, { at: 0.50, x: 0.18, y: 210 }, { at: 0.72, x: 0.80, y: 240 }, { at: 0.76, x: 0.825, y: 228 }, { at: 0.82, x: 0.775, y: 225 } ]
        Image {
            required property var modelData
            required property int index
            source: "assets/pradera/bird.svg"
            sourceSize: Qt.size(44, 28)
            width: 20; height: 12
            x: land.width * modelData.x + 26 * land.t + 4 * Math.sin(land.t + index)
            y: land.height - modelData.y * land.rise + 5 * Math.sin(land.t * 1.1 + index)
            opacity: Math.min(1, land.grown(modelData.at)) * 0.85
            transform: Scale { origin.y: 6; yScale: 0.45 + 0.55 * Math.abs(Math.sin(land.t * 5 + index)) }
        }
    }

    // ---------- Lomas de atrás y árboles: suben con el volumen ----------
    Item {
        id: hills
        readonly property real show: Math.max(0, Math.min(1, (land.level - 0.04) / 0.66))
        width: land.width; height: 170
        y: land.height - (20 + 150 * show) * land.rise
        Repeater {
            // x, base (px desde abajo), tamaño
            model: [ { at: 0.30, x: 481, b: 85, s: 1.0, m: false }, { at: 0.55, x: 1040, b: 122, s: 0.72, m: true }, { at: 0.68, x: 130, b: 112, s: 0.62, m: false }, { at: 0.86, x: 862, b: 88, s: 0.5, m: true } ]
            Item {
                id: tree
                required property var modelData
                x: modelData.x * land.width / 1366; y: hills.height - modelData.b
                z: 1
                scale: land.grown(modelData.at)
                Piece {
                    width: 182 * tree.modelData.s; height: 122 * tree.modelData.s
                    x: -width * 0.446; y: -height
                    source: treeTex
                    wiggle: 0.012
                    transform: Scale { origin.x: width * 0.446; xScale: tree.modelData.m ? -1 : 1 }
                }
            }
        }
        Piece { anchors.fill: parent; source: hillTex }
    }

    // ---------- Palomas (foto) ----------
    Repeater {
        model: [ { at: 0.52, x: 0.24, y: 196, w: 58 }, { at: 0.66, x: 0.66, y: 214, w: 46 }, { at: 0.80, x: 0.36, y: 238, w: 40 }, { at: 0.92, x: 0.84, y: 190, w: 62 } ]
        Piece {
            required property var modelData
            required property int index
            readonly property real g: land.grown(modelData.at)
            width: modelData.w; height: width
            x: land.width * modelData.x + 34 * land.t * (0.8 + 0.2 * index) - 60 * (1 - g)
            y: land.height - modelData.y * land.rise + 30 * (1 - g) + 8 * Math.sin(land.t * 1.2 + index * 2)
            opacity: Math.min(1, g)
            visible: g > 0.01
            source: doveTex
            tint: land.lit(0.84, 0.92, 1.0)
            transform: Scale { origin.y: height / 2; yScale: 0.80 + 0.20 * Math.sin(land.t * 7 + index * 2) }
        }
    }
    Image { id: doveTex; visible: false; source: "assets/osd/paloma.png" }

    // ---------- Hierba de delante ----------
    Piece {
        id: meadow
        width: parent.width; height: 84
        y: parent.height - (34 + 42 * Math.min(1, land.level * 1.6)) * land.rise
        source: grassTex
    }

    // ---------- Flores: 54, de cuatro colores; brotan repartidas según sube ----------
    Repeater {
        model: 54
        Item {
            id: flower
            required property int index
            readonly property real h1: (index * 0.6180339 + 0.13) % 1
            readonly property real h2: (index * 0.7548776 + 0.31) % 1
            readonly property real h3: (index * 0.5698403 + 0.57) % 1
            readonly property real g: land.grown(0.04 + 0.90 * index / 54)
            readonly property real big: 9 + 21 * h2 * h2         // tamaño de la flor: las de delante, más grandes
            x: 14 + (land.width - 28) * h1
            y: meadow.y + 78 - 50 * (1 - h2)
            z: h2
            scale: g
            visible: g > 0.01
            rotation: 5 * Math.sin(land.t * 1.5 + h1 * 12) + 9 * (h3 - 0.5)
            transformOrigin: Item.TopLeft
            Rectangle {
                x: -1; y: -height; width: 2; height: flower.big * (0.9 + 0.8 * flower.h3)
                radius: 1
                color: "#2a5a24"
                Image {   // ya teñidas (flor-0 a flor-7: cuatro colores, oscura y clara): así se pintan en grupo
                    width: flower.big; height: width
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -height * 0.52
                    source: "assets/osd/flor-" + (Math.floor(flower.h1 * 97) % 4 * 2 + (flower.h2 > 0.45 ? 1 : 0)) + ".png"
                    mipmap: true
                }
            }
        }
    }

    // ---------- Mariposas (foto): salen de entre las flores ----------
    Repeater {
        model: [ { at: 0.24, x: 0.40, y: 92 }, { at: 0.36, x: 0.62, y: 104 }, { at: 0.46, x: 0.20, y: 110 }, { at: 0.58, x: 0.76, y: 96 }, { at: 0.70, x: 0.32, y: 138 }, { at: 0.78, x: 0.56, y: 124 }, { at: 0.88, x: 0.90, y: 128 }, { at: 0.95, x: 0.08, y: 116 } ]
        Item {
            id: fly
            required property var modelData
            required property int index
            readonly property real g: land.grown(modelData.at)
            readonly property real w: 22 + 5 * (index % 3)
            readonly property real flap: 0.2 + 0.8 * Math.abs(Math.sin(land.t * 8.5 + index * 1.9))
            x: land.width * modelData.x + 46 * Math.sin(land.t * 0.6 + index * 1.4) + 12 * Math.sin(land.t * 1.9 + index)
            y: land.height - (modelData.y * Math.min(1, g) + 20) * land.rise + 14 * Math.sin(land.t * 1.1 + index * 2)
            rotation: 16 * Math.cos(land.t * 1.3 + index)
            opacity: Math.min(1, g)
            visible: g > 0.01
            Repeater {
                model: 2
                Image {   // media mariposa cada una, que se pliega
                    required property int index
                    width: fly.w / 2; height: fly.w * 0.9
                    x: index === 0 ? 0 : -width; y: -height / 2
                    source: "assets/osd/mariposa.png"
                    sourceClipRect: Qt.rect(index === 0 ? 45 : 0, 0, 45, 82)
                    transform: Scale { origin.x: index === 0 ? 0 : fly.w / 2; xScale: fly.flap }
                }
            }
        }
    }

    // ---------- Luciérnagas ----------
    Repeater {
        model: 18
        Image {
            required property int index
            readonly property real h1: (index * 0.6180339 + 0.4) % 1
            readonly property real h2: (index * 0.7548776 + 0.7) % 1
            source: "assets/pradera/firefly.svg"
            sourceSize: Qt.size(48, 48)
            width: 11 + 8 * h2; height: width
            x: land.width * h1 + 22 * Math.sin(land.t * (0.4 + 0.3 * h2) + index)
            y: land.height - (26 + 80 * h2) * land.rise + 10 * Math.sin(land.t * 0.8 + index * 2)
            opacity: Math.min(1, land.grown(0.02 + index * 0.045)) * (0.35 + 0.65 * Math.abs(Math.sin(land.t * (0.9 + h2) + index * 1.3)))
        }
    }
}
