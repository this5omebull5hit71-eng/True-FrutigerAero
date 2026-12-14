import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// MENÚ BURBUJA: sube desde el borde de abajo como una burbuja a punto de despegarse
// (se estira, se le forma un cuello...) pero se queda pegada. Es la base de
// AppMenu.qml (Super + D) y ClipMenu.qml (Super + Shift + V): aquí están la ventana,
// la forma, la búsqueda y la lista; ellos ponen los datos y qué pasa al elegir.
PanelWindow {
    id: menu

    signal finished()            // avisa a shell.qml de que ya puede destruirlo
    signal accepted(var item)    // Enter o clic en una fila
    property bool animate: true  // false en modo gaming: aparece sin animación
    property bool shown: false
    property var items: []       // filas: { text, icon (ruta) o glyph, warn }
    property int promptIcon: 0xF0349
    property string placeholder: "Escribe para buscar…"
    property string emptyText: "Nada por aquí"
    property alias query: input.text
    property int startIndex: 0   // fila marcada al abrir

    readonly property string fontFam: "JetBrainsMono Nerd Font"
    readonly property color neon: "#00f2fe"
    function icon(code) { return String.fromCodePoint(code); }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-bubble"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // Empieza a subir cuando la ventana ya tiene tamaño (si no, se perdería el principio)
    onHeightChanged: if (height > 100 && !shown && !closeTimer.running) shown = true
    function close() {
        if (!shown) return;
        shown = false;
        closeTimer.start();
    }
    Timer { id: closeTimer; interval: menu.animate ? 230 : 1; onTriggered: menu.finished() }

    MouseArea { anchors.fill: parent; onClicked: menu.close() }   // clic fuera = cerrar

    // ========================================================
    // LA FORMA. Todo sale de un solo número, "rise": lo que ha subido la parte de arriba.
    //   rise < bodyH : cúpula pegada al borde que va creciendo
    //   rise > bodyH : el cuerpo ya no crece; lo que sobra estira el cuello ("gap")
    // El muelle se pasa de largo: ahí el cuello se afina, como si fuera a soltarse, y vuelve.
    // ========================================================
    Item {
        id: bubble
        anchors.fill: parent

        // AJUSTES
        readonly property real bodyW: 520
        readonly property real bodyH: 462
        readonly property real restGap: 92     // largo del cuello en reposo
        readonly property real neckHalf: 58    // medio grosor del cuello en reposo
        readonly property real corner: 58      // esquinas de arriba
        readonly property real belly: 74       // cuánto se redondea la panza hacia el cuello

        property real rise: menu.animate ? 0 : bodyH + restGap
        // Muelle propio, con más rebote que "Gota": aquí el rebote ES el efecto
        SpringAnimation {
            running: menu.shown && menu.animate
            target: bubble; property: "rise"
            to: bubble.bodyH + bubble.restGap
            spring: 2.3; damping: 0.17; epsilon: 0.2
        }
        // Cerrar: se hunde en el borde, sin rebote
        NumberAnimation {
            running: closeTimer.running && menu.animate
            target: bubble; property: "rise"; to: 0
            duration: 220; easing.type: Easing.InOutCubic
        }

        function mix(a, b, t) { return a + (b - a) * t; }
        readonly property real base: 14                                  // falda pegada al borde
        readonly property real gap: Math.max(base, rise - bodyH)         // largo del cuello ahora
        readonly property real q: Math.min(1, (gap - base) / (restGap - base))   // 0 = cúpula, 1 = burbuja
        readonly property real over: Math.max(0, gap - restGap)          // cuánto se ha pasado
        readonly property real grown: Math.min(1, rise / bodyH)
        // Al estirarse se estrecha un poco, como el agua
        readonly property real w: mix(220, bodyW, 1 - Math.pow(1 - grown, 2)) - Math.min(28, over * 0.25)
        readonly property real neck: mix(w / 2, neckHalf, Math.sqrt(q)) - Math.min(neckHalf - 20, over * 0.42)
        readonly property real cx: width / 2
        readonly property real topY: height - Math.max(rise, 0.1)
        readonly property real botY: height - gap

        readonly property string path: {
            const B = height + 2, L = cx - w / 2, h = Math.max(1, botY - topY);
            const rb = mix(1, belly, q);                              // dónde empieza a curvarse la panza
            const rt = Math.min(mix(w / 2, corner, Math.pow(grown, 3)), h);   // arriba: de cúpula a esquina
            const foot = neck + mix(34, 120, q), m = height - gap * 0.42, k = 0.552;
            // Mitad izquierda de abajo a arriba; la derecha es su espejo (2·cx - x)
            const pts = [
                [cx - foot, B], [cx - neck - (foot - neck) * 0.45, B], [cx - neck, B - gap * 0.08], [cx - neck, m],   // falda
                [cx - neck, mix(m, botY - 8, q)], [L, botY + 34 * q], [L, botY - rb],                                  // del cuello a la panza
                [L, topY + rt],
                [L, topY + rt * (1 - k)], [L + rt * (1 - k), topY], [L + rt, topY]                                     // esquina de arriba
            ];
            const f = p => p[0].toFixed(1) + " " + p[1].toFixed(1);
            const r = pts.map(p => [2 * cx - p[0], p[1]]);
            return `M ${f(pts[0])} C ${f(pts[1])} ${f(pts[2])} ${f(pts[3])} C ${f(pts[4])} ${f(pts[5])} ${f(pts[6])} `
                 + `L ${f(pts[7])} C ${f(pts[8])} ${f(pts[9])} ${f(pts[10])} `
                 + `L ${f(r[10])} C ${f(r[9])} ${f(r[8])} ${f(r[7])} L ${f(r[6])} `
                 + `C ${f(r[5])} ${f(r[4])} ${f(r[3])} C ${f(r[2])} ${f(r[1])} ${f(r[0])}`;
        }

        component Edge: ShapePath {
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: bubble.path }
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer   // bordes suaves sin gastar en antialias
            // Cristal: oscuro arriba, cian hacia el borde, que es donde está "el agua"
            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 0; x2: 0; y1: bubble.topY; y2: bubble.height
                    GradientStop { position: 0.0;  color: "#a603101c" }
                    GradientStop { position: 0.55; color: "#a603101c" }
                    GradientStop { position: 0.88; color: "#b3004a60" }
                    GradientStop { position: 1.0;  color: "#cc0090b4" }
                }
                PathSvg { path: bubble.path }
            }
            // Halo (dos trazos anchos y tenues) y borde neón
            Edge { strokeWidth: 7; strokeColor: "#1400f2fe" }
            Edge { strokeWidth: 3; strokeColor: "#4000f2fe" }
            Edge { strokeWidth: 1.2; strokeColor: "#d900f2fe" }
            // Brillo de burbuja en la esquina de arriba a la izquierda
            ShapePath {
                fillColor: "transparent"
                strokeWidth: 2.5
                strokeColor: Qt.rgba(1, 1, 1, 0.5 * bubble.q)
                capStyle: ShapePath.RoundCap
                startX: bubble.cx - bubble.w / 2 + 8; startY: bubble.topY + 50
                PathQuad {
                    x: bubble.cx - bubble.w / 2 + 50; y: bubble.topY + 8
                    controlX: bubble.cx - bubble.w / 2 + 11; controlY: bubble.topY + 11
                }
            }
        }

        // ====================================================
        // CONTENIDO: viaja con la parte de arriba y aparece cuando ya cabe
        // ====================================================
        Item {
            x: bubble.cx - width / 2
            y: bubble.topY + 20
            width: 474
            height: bubble.bodyH - 38
            opacity: Math.max(0, Math.min(1, (bubble.rise - bubble.bodyH * 0.7) / (bubble.bodyH * 0.3)))
            visible: opacity > 0

            MouseArea { anchors.fill: parent }   // los clics dentro no cierran

            // --- Búsqueda ---
            Rectangle {
                id: box
                width: parent.width; height: 42; radius: 21
                color: "#73000a12"
                border.width: 1
                border.color: "#bf00f2fe"
                Text {
                    id: prompt
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    text: menu.icon(menu.promptIcon)
                    color: menu.neon
                    font { family: menu.fontFam; pixelSize: 17 }
                }
                TextInput {
                    id: input
                    anchors { left: prompt.right; leftMargin: 12; right: totalText.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    focus: true
                    clip: true
                    color: "#ffffff"
                    selectionColor: "#8000a0c0"
                    font { family: menu.fontFam; pixelSize: 14 }
                    onTextChanged: list.currentIndex = 0
                    Keys.onEscapePressed: menu.close()
                    Keys.onUpPressed: list.step(-1)
                    Keys.onDownPressed: list.step(1)
                    Keys.onTabPressed: list.step(1)
                    Keys.onBacktabPressed: list.step(-1)
                    Keys.onReturnPressed: list.choose(list.currentIndex)
                    Keys.onEnterPressed: list.choose(list.currentIndex)
                    Text {
                        visible: input.text === ""
                        text: menu.placeholder
                        color: "#73ffffff"
                        font: input.font
                    }
                }
                Text {
                    id: totalText
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    text: list.count
                    color: "#73ffffff"
                    font { family: menu.fontFam; pixelSize: 12 }
                }
            }

            // --- Filas ---
            ListView {
                id: list
                anchors { top: box.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: menu.items
                // Al cambiar la lista (buscar), vuelve a la primera
                onModelChanged: currentIndex = input.text === "" ? Math.min(menu.startIndex, count - 1) : 0
                highlightFollowsCurrentItem: false
                // La marca resbala de fila en fila con el muelle de las piezas pequeñas
                highlight: Rectangle {
                    width: list.width; height: 44; radius: 14
                    y: list.currentItem ? list.currentItem.y + 1 : 0
                    visible: list.count > 0
                    color: "#4000f2fe"
                    border.width: 1
                    border.color: "#bf00f2fe"
                    Behavior on y { enabled: menu.animate && menu.shown; Gotita { epsilon: 0.1 } }
                }
                function step(n) { if (count > 0) currentIndex = (currentIndex + n + count) % count; }
                function choose(i) { if (i >= 0 && i < count) menu.accepted(menu.items[i]); }

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width; height: 46
                    Item {
                        id: pic
                        x: 12; width: 26; height: 26
                        anchors.verticalCenter: parent.verticalCenter
                        Image {
                            id: img
                            anchors.fill: parent
                            source: row.modelData.icon || ""
                            sourceSize: Qt.size(52, 52)
                            asynchronous: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: img.status !== Image.Ready
                            text: menu.icon(row.modelData.glyph || 0xF003B)
                            color: row.modelData.warn ? "#ff6b7a" : menu.neon
                            font { family: menu.fontFam; pixelSize: 18 }
                        }
                    }
                    Text {
                        anchors { left: pic.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        text: row.modelData.text
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: row.modelData.warn ? "#ffb3bb" : (row.ListView.isCurrentItem ? "#ffffff" : "#e0f4fa")
                        font { family: menu.fontFam; pixelSize: 14; bold: row.ListView.isCurrentItem }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // Solo si el ratón se mueve: si no, la fila que cae bajo él robaría la marca al abrir
                        property point last: Qt.point(-1, -1)
                        onPositionChanged: (m) => {
                            const g = mapToItem(null, m.x, m.y);
                            if (last.x >= 0 && (Math.abs(g.x - last.x) > 1 || Math.abs(g.y - last.y) > 1)) list.currentIndex = row.index;
                            last = g;
                        }
                        onClicked: list.choose(row.index)
                    }
                }
            }
            Text {
                anchors.centerIn: list
                visible: list.count === 0
                text: menu.emptyText
                color: "#8fd8e8"
                font { family: menu.fontFam; pixelSize: 13 }
            }
        }
    }
}
