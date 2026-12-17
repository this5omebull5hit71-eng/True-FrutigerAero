#version 440
// VISUALIZADOR: pinta todas las barras de una vez, en espejo desde el centro.
// Tras cambiar este archivo hay que compilarlo (desde quickshell/shaders):
//   /usr/lib/qt6/bin/qsb --qt6 -o cava.frag.qsb cava.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float count;      // barras por lado
    float barW;       // ancho de cada barra, en px
    float pitch;      // ancho + hueco
    vec2 size;        // tamaño del dibujo, en px
    float phase;      // 0-1: cuánto se ha pasado de las alturas viejas a las nuevas
    vec4 a0;          // alturas viejas (0-1), del centro hacia fuera
    vec4 a1;
    vec4 a2;
    vec4 a3;
    vec4 b0;          // alturas nuevas
    vec4 b1;
    vec4 b2;
    vec4 b3;
};

float level(float i) {
    vec4 v = i < 4.0 ? mix(a0, b0, phase) : i < 8.0 ? mix(a1, b1, phase)
           : i < 12.0 ? mix(a2, b2, phase) : mix(a3, b3, phase);
    float k = mod(i, 4.0);
    return k < 0.5 ? v.x : k < 1.5 ? v.y : k < 2.5 ? v.z : v.w;
}

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float ax = abs(p.x);
    float i = min(floor(ax / pitch), count - 1.0);
    float x = ax - (i + 0.5) * pitch;
    float r = barW * 0.5;
    float h = mix(3.0, size.y * 0.5 - 2.0, level(i));          // media altura
    float d = length(vec2(x, max(abs(p.y) - (h - r), 0.0))) - r; // distancia al borde

    float t = clamp((p.y + h) / (2.0 * h), 0.0, 1.0);
    vec3 tube = t < 0.4 ? mix(vec3(1.0), vec3(0.0, 0.95, 1.0), t / 0.4)
                        : mix(vec3(0.0, 0.95, 1.0), vec3(0.0, 0.47, 0.66), (t - 0.4) / 0.6);
    float body = clamp(0.5 - d, 0.0, 1.0);
    float glow = 0.38 * exp(-max(d, 0.0) * 1.1) * (1.0 - body);
    fragColor = vec4(tube * body + vec3(0.0, 0.95, 1.0) * glow, body + glow) * qt_Opacity;
}
