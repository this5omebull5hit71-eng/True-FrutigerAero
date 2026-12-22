#version 440
// OBTURADOR (ShotMenu.qml): ocho láminas de cristal azul que se cierran sobre lo capturado y se abren.
// Cada lámina es medio plano; la de delante es la que tiene a su vecina por debajo, así se cruzan en espiral.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float ab;        // 0 cerrado, 1 abierto del todo
    float glow;      // luz que se cuela por el hueco
    vec2 size;
};
const float STEP = 0.785398;
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float R = length(size) * 0.5, a = ab * R * 1.09, rot = ab * 1.25 + 0.2;
    float d = -1.0, near = 1e5, lam = 0.0, lapse = 0.0;
    for (int i = 0; i < 8; i++) {
        float t0 = rot + float(i) * STEP, t1 = t0 + STEP;
        float d0 = dot(p, vec2(cos(t0), sin(t0))) - a, d1 = dot(p, vec2(cos(t1), sin(t1))) - a;
        if (d0 > 0.0 && d1 <= 0.0) { d = d0; lam = t0; lapse = -d1; }
    }
    if (d < 0.0) {                                                   // hueco: solo un poco de luz junto al filo
        float inner = 0.0;
        for (int i = 0; i < 8; i++) { float t0 = rot + float(i) * STEP; inner = max(inner, exp((dot(p, vec2(cos(t0), sin(t0))) - a) / 14.0)); }
        float l = inner * 0.75 * glow;
        fragColor = vec4(vec3(0.70, 1.0, 1.0) * l, l) * qt_Opacity;
        return;
    }
    float sheen = 0.5 + 0.5 * cos(lam - 4.0);
    vec3 col = mix(vec3(0.01, 0.13, 0.24), vec3(0.06, 0.46, 0.66), sheen * 0.75 + 0.20 * smoothstep(R, 0.0, d));
    col += vec3(0.30, 0.80, 0.95) * 0.20 * smoothstep(0.30, 0.0, abs(fract(lapse / (R * 0.9) + 0.15) - 0.5));   // brillo largo
    col *= 0.72 + 0.28 * smoothstep(0.0, 26.0, lapse);                // sombra que deja la vecina
    col = mix(col, vec3(0.86, 1.0, 1.0), smoothstep(2.4, 0.4, d) * 0.92 + 0.30 * exp(-d / 12.0));
    fragColor = vec4(min(col + glow * 0.25 * exp(-d / 60.0), vec3(1.0)), 1.0) * 0.985 * qt_Opacity;
}
