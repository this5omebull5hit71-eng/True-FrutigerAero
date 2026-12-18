#version 440
// Luz suave en óvalo (LockFront.qml): el brillo que la pecera y el chorro dejan en la hierba
// y la bruma donde cae el agua. color.a = intensidad; se apaga hacia el borde del cuadro.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;
};

void main() {
    float r = length((qt_TexCoord0 - 0.5) * 2.0);
    float a = color.a * exp(-r * r * 3.0) * smoothstep(1.0, 0.8, r);
    fragColor = vec4(color.rgb * a, a) * qt_Opacity;
}
