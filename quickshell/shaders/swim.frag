#version 440
// NADAR (Fish.qml y las algas de AquariumPanel.qml): dobla un dibujo en ondas.
//   Pez: la cola (izquierda) se mueve y la cabeza casi no. Alga: la punta se mece y el pie no.
// Compilar: /usr/lib/qt6/bin/qsb --qt6 -o swim.frag.qsb swim.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float phase;
    float amp;        // fuerza, en fracción del dibujo
    float plant;      // 0 = pez, 1 = alga
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec2 c = qt_TexCoord0;
    if (plant > 0.5) {
        float h = 1.0 - c.y;
        c.x += amp * h * h * sin(phase + c.x * 14.0 - h * 2.2);
    } else {
        float b = 1.0 - c.x;
        c.y += amp * b * b * sin(phase - b * 2.6);
        c.x = 1.0 - b * (1.0 + 0.10 * b * sin(phase * 1.0 + 1.0));   // la cola también se acorta al girar
    }
    vec2 in_ = step(vec2(0.0), c) * step(c, vec2(1.0));
    fragColor = texture(source, c) * in_.x * in_.y * qt_Opacity;
}
