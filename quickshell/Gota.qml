import QtQuick

// MUELLE "GOTA": el mismo que abre tus ventanas (curva "gota" de hypr/Animations.lua).
// Para paneles y piezas grandes.
// Qt usa otras unidades que Hyprland. Para copiar un muelle de allí, divide entre 62.5:
//   spring  = stiffness / 62.5   (220 / 62.5 = 3.52)
//   damping = dampening / 62.5   ( 21 / 62.5 = 0.336)
SpringAnimation {
    spring: 3.52
    damping: 0.336
    epsilon: 0.002   // por debajo de esto se da por parado (y deja de gastar)
}
