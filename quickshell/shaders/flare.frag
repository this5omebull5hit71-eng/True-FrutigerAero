#version 440
// DESTELLO del flash (ShotMenu.qml): fogonazo, raya de luz horizontal, estrella y reflejos de lente.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float k;         // fuerza, 0 a 1
    vec2 at;
    vec2 size;
};
float disc(vec2 p, vec2 c, float r) { float d = length(p - c); return smoothstep(r, r - 6.0, d) * (0.55 + 0.45 * smoothstep(r * 0.6, r, d)); }
void main() {
    vec2 P = qt_TexCoord0 * size, p = P - at, m = size * 0.5 - at;
    float d = length(p);
    vec3 c = vec3(1.0) * exp(-d / (30.0 + 130.0 * k)) + vec3(0.25, 0.85, 1.0) * exp(-d / (70.0 + 240.0 * k)) * 0.75;
    c += vec3(0.55, 0.95, 1.0) * exp(-abs(p.y) / (1.5 + 3.0 * k)) * exp(-abs(p.x) / (420.0 * k + 1.0));
    float a = atan(p.y, p.x);
    c += vec3(0.80, 1.0, 1.0) * pow(abs(cos(a * 4.0 + 0.4)), 40.0) * exp(-d / (150.0 * k + 1.0)) * 0.6;
    c += (vec3(0.4, 0.8, 1.0) * disc(P, at + m * 0.7, 26.0) + vec3(0.75, 0.55, 1.0) * disc(P, at + m * 1.25, 44.0) + vec3(0.5, 1.0, 0.75) * disc(P, at + m * 1.6, 18.0)) * 0.16;
    c *= k;
    float al = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0);
    fragColor = vec4(min(c, vec3(1.0)), al * 0.8) * qt_Opacity;
}
