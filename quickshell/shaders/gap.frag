#version 440
// HUECO: borra un trozo del borde de abajo de la pastilla de la fecha, por donde sale la cascada.
// Compilar: /usr/lib/qt6/bin/qsb --qt6 -o gap.frag.qsb gap.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float gap;        // medio ancho del hueco, en px
    vec2 size;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float cut = smoothstep(gap + 1.0, gap - 5.0, abs(p.x)) * step(0.0, p.y) * step(0.5, gap);
    fragColor = texture(source, qt_TexCoord0) * (1.0 - cut) * qt_Opacity;
}
