import QtQuick
// Un logo de Arch. Se dibuja en un cuadrado alrededor de su centro (cx, cy)
ShaderEffect {
    property string cual
    property real cx: 683
    property real cy: 374
    property real tam: 168
    property real r: tam * 1.02
    property real t: 0
    property real fill: 0.2
    property real viva: 0
    property real op: 1
    property real dorm: 0
    property vector2d cen: Qt.vector2d(cx, cy)
    property vector4d reg: Qt.vector4d(x, y, width, height)
    property var logo
    property var bg
    property var letras
    x: cx - r; y: cy - r; width: 2 * r; height: 2 * r
    visible: op > 0.01
    blending: true
    fragmentShader: "shaders/" + cual + ".frag.qsb"
}
