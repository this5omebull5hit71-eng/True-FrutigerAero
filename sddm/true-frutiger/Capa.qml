import QtQuick
// Una foto de algo que se dibuja aparte; solo se rehace cuando se le pide (scheduleUpdate)
ShaderEffectSource {
    width: 1366; height: 768
    live: false
    hideSource: true
    visible: false
    smooth: true
    textureSize: Qt.size(1366, 768)
}
