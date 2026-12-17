#version 440
// BOCA DE LA GOTA (DropPanel.qml): las puntas del contorno nacen transparentes junto a la
// cápsula y se encienden poco a poco, para que no se vea dónde empiezan.
// Compilar: /usr/lib/qt6/bin/qsb --qt6 -o mouth.frag.qsb mouth.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float foot;       // medio ancho de la boca
    float fade;       // px que tarda en encenderse
    vec2 size;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec2 p = qt_TexCoord0 * size;
    float on = smoothstep(0.0, fade, foot - abs(p.x - size.x * 0.5));
    on = mix(on, 1.0, smoothstep(1.5, 4.5, p.y));   // solo arriba del todo
    fragColor = texture(source, qt_TexCoord0) * on * qt_Opacity;
}
