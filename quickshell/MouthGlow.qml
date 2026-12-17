import QtQuick
import QtQuick.Shapes

// RESPLANDOR DE LA BOCA: lo pinta la cápsula de la que cuelga un DropPanel. El color del
// cuello empieza aquí dentro y sube apagándose, para que no se vea dónde acaba una y
// empieza la otra. (Dentro de la ventana de la gota no sirve: su blur borra lo de debajo.)
Item {
    id: mouth
    property var panel: null     // el DropPanel abierto, o null
    readonly property color water: panel ? panel.water : "transparent"
    readonly property real r: Math.min(width / 2 - 2, (panel ? panel.neck : 0) + 72)
    function fade(a) { return Qt.rgba(water.r, water.g, water.b, water.a * a); }

    visible: panel !== null
    opacity: panel ? panel.pour : 0
    clip: true
    Shape {
        width: mouth.width; height: width
        y: mouth.height - height / 2          // solo se ve la mitad de arriba
        transform: Scale { origin.y: mouth.width / 2; yScale: (mouth.height - 1) / mouth.r }   // círculo aplastado
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: mouth.width / 2; centerY: centerX; focalX: centerX; focalY: centerX; centerRadius: mouth.r
                GradientStop { position: 0.0; color: mouth.fade(1) }
                GradientStop { position: 0.3; color: mouth.fade(0.72) }
                GradientStop { position: 0.6; color: mouth.fade(0.32) }
                GradientStop { position: 0.8; color: mouth.fade(0.1) }
                GradientStop { position: 1.0; color: mouth.fade(0) }
            }
            PathRectangle { width: mouth.width; height: mouth.width }
        }
    }
}
