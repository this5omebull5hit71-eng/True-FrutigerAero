import QtQuick

// VENTANITA dibujada: marco de cristal con su barra de título.
// En los workspaces: tres apiladas = tres apps o más; una sola = app sin icono.
Rectangle {
    radius: 2
    color: Paleta.c("#f2053a50")
    border { width: 1; color: Paleta.c("#bffcff") }
    Rectangle { x: 1; y: 1; width: parent.width - 2; height: 2; color: Paleta.c("#00c8e8") }
}
