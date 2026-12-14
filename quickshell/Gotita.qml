import QtQuick

// MUELLE "GOTITA": para piezas pequeñas (botones, números, pastillas).
// Rebota más que "Gota": en algo de 30 px, el rebote de las ventanas sería
// de 1 px y no se vería. Menos damping = más rebote.
SpringAnimation {
    spring: 4.8
    damping: 0.26
    epsilon: 0.002
}
