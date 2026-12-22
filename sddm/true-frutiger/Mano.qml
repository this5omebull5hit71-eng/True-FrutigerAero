import QtQuick
// Una mano de Darwin (se dibuja detrás de los logos)
ShaderEffect {
    property real cx: 683
    property real cy: 200
    property real tam: 92
    property real r: tam * 1.55
    property real t: 0
    property real op: 1
    property real lado: 1
    property real cierra: 0
    property vector2d cen: Qt.vector2d(cx, cy)
    property vector4d gir: Qt.vector4d(0, 0, 0, 0)
    property vector4d w: Qt.vector4d(0, 0, 0, 0)
    property vector3d tono: Qt.vector3d(0.35, 0.85, 1)
    property vector4d reg: Qt.vector4d(x, y, width, height)
    property var letras
    x: cx - r; y: cy - r; width: 2 * r; height: 2 * r
    visible: op > 0.01
    fragmentShader: "shaders/mano.frag.qsb"
}
