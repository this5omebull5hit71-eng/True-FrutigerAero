import QtQuick
import Quickshell.Widgets

// FEDE EN SU MARCO (FedeToast.qml y el historial, NotifPanel.qml): la silueta del meme en 3D
// (assets/fede-cuerpo.svg + fede-cabeza.svg, dibujo propio) dentro de un marco brillante de
// mensajero: verde = disponible; rojo (`busy`) = urgente o "no molestar".
// `hi` (0..1) es el saludo: dos saltitos y la cabeza de lado a lado; en 1 está quieto.
// Lo que se meta dentro (p. ej. el icono de la app) va encima, en el marco.
Rectangle {
    id: frame
    property bool busy: false
    property real hi: 1

    radius: width * 0.14
    gradient: Gradient {
        GradientStop { position: 0.0; color: frame.busy ? "#ffb3a8" : "#c8f5a8" }
        GradientStop { position: 0.5; color: frame.busy ? "#e0453a" : "#56c23c" }
        GradientStop { position: 1.0; color: frame.busy ? "#a8241c" : "#2f8f24" }
    }
    border.width: 1; border.color: frame.busy ? "#8a1d17" : "#287a1f"
    // brillo del marco
    Rectangle {
        x: 3; y: 2; width: parent.width - 6; height: parent.height * 0.42; radius: parent.radius - 2
        gradient: Gradient { GradientStop { position: 0; color: "#b0ffffff" } GradientStop { position: 1; color: "#00ffffff" } }
    }
    ClippingRectangle {
        anchors { fill: parent; margins: Math.round(frame.width * 0.09) }
        radius: 4
        color: "#ffffff"
        border.width: 1; border.color: "#7aa6c9"
        Item {
            id: fede
            anchors.fill: parent
            readonly property real k: frame.hi
            readonly property real fall: 1 - k
            readonly property real u: height / 54          // los saltos van a escala
            // dos saltos que se apagan; al tocar el suelo se aplasta un poco
            readonly property real hop: Math.abs(Math.sin(k * Math.PI * 2)) * fall
            readonly property real land: Math.pow(Math.max(0, Math.cos(k * Math.PI * 2)), 8) * fall * (k > 0.05 ? 1 : 0)
            Image {
                anchors.fill: parent
                source: "assets/fede-cuerpo.svg"
                sourceSize: Qt.size(Math.max(108, fede.width * 2), Math.max(108, fede.height * 2))
                transform: [
                    Scale { origin.x: fede.width / 2; origin.y: fede.height; yScale: 1 - 0.08 * fede.land; xScale: 1 + 0.05 * fede.land },
                    Translate { y: -9 * fede.u * fede.hop }
                ]
            }
            Image {
                anchors.fill: parent
                source: "assets/fede-cabeza.svg"
                sourceSize: Qt.size(Math.max(108, fede.width * 2), Math.max(108, fede.height * 2))
                transform: [
                    Rotation { origin.x: fede.width * 0.5; origin.y: fede.height * 0.58; angle: 20 * Math.sin(fede.k * Math.PI * 5) * fede.fall },
                    Translate { y: (-12 * fede.hop + 3 * fede.land) * fede.u }
                ]
            }
        }
    }
}
