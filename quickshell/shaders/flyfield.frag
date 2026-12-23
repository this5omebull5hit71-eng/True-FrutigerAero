#version 440
// Luz de las luciérnagas, en pequeño (Fireflies.qml): r = cuánto ha cambiado cada sitio, g = resplandor.
// El recorrido es el mismo que path() en Fireflies.qml: cambiar los dos a la vez.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float entering;     // 1 = al encender, 0 = al apagar
    vec2 size;
    vec2 book;
};
float f1(float v) { return fract(v); }
float ss(float a, float b, float x) { return smoothstep(a, b, x); }
vec2 homeOf(float i) { return vec2(f1(i * 0.618034 + 0.31), 0.12 + 0.80 * f1(i * 0.754878 + 0.17)) * size; }
vec2 edgeOf(float i) {
    float a = f1(i * 0.381966 + 0.05), e = f1(i * 0.569840 + 0.4);
    if (a < 0.55) return vec2(e * size.x, size.y + 30.0);
    return a < 0.78 ? vec2(-30.0, size.y * (0.3 + 0.7 * e)) : vec2(size.x + 30.0, size.y * (0.3 + 0.7 * e));
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    float w = 0.0, g = 0.0;
    for (int k = 0; k < 46; k++) {
        float i = float(k);
        float d0 = f1(i * 0.7320508), d1 = f1(i * 0.4142136), side = f1(i * 0.2360680) - 0.5;
        vec2 m = homeOf(i), q; float live;
        if (entering > 0.5) {
            float u = ss(0.3 * d0, 0.3 * d0 + 0.75, t), x = ss(1.15 + 0.25 * d1, 1.65 + 0.25 * d1, t); x *= x;
            q = mix(edgeOf(i), m, u);
            if (x > 0.0) q = mix(m, book, x) + vec2(book.y - m.y, m.x - book.x) * 0.32 * side * sin(3.14159 * x);
            live = ss(0.3 * d0, 0.3 * d0 + 0.15, t) * (1.0 - ss(0.93, 1.0, x));
        } else {
            float u = ss(0.2 * d0, 0.2 * d0 + 0.7, t), x = ss(1.15 + 0.25 * d1, 1.95 + 0.25 * d1, t);
            q = mix(book, m, u) + vec2(book.y - m.y, m.x - book.x) * 0.32 * side * sin(3.14159 * u);
            q = mix(q, edgeOf(i), x);
            live = ss(0.2 * d0, 0.2 * d0 + 0.08, t) * (1.0 - ss(0.8, 1.0, x));
        }
        g += live * 0.12 * exp(-length(p - q) * 0.020);
        float t1 = 0.3 * d0 + 0.22, r = 430.0 * ss(t1, t1 + 0.95, t);
        if (r > 1.0) w = max(w, ss(r, r * 0.30, length(p - m)));
    }
    w = max(w, ss(1.0, 1.5, t));
    fragColor = vec4(w, clamp(g, 0.0, 1.0), 0.0, 1.0);
}
