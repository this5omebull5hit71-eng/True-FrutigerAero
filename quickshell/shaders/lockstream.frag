#version 440
// CHORRO de la pecera (LockFront.qml): foto real de agua (assets/bloqueo/chorro.png, ya girada:
// sale arriba a la izquierda, hace un arco y cae abajo a la derecha), pasada a noche.
// La forma es la de la foto; lo que se mueve es su interior, que corre a lo largo del arco
// (s, de 0 a 1, medido como ángulo alrededor de C) y brilla en vetas. Con beat (la música)
// corre más rápido y brilla más.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float beat;
    float flood;
};
layout(binding = 1) uniform sampler2D source;

const vec2 C = vec2(0.12, 0.96);       // centro del arco (en la foto)
const vec2 RAD = vec2(0.65, 0.88);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 e = (uv - C) / RAD;
    float s = (atan(e.y, e.x) + 1.5708) / 1.5708;      // 0 al salir, 1 al llegar
    float r = length(e);
    float speed = 0.9 + 0.9 * beat + 1.5 * flood;

    // el interior "corre": la foto se desliza un poco a lo largo del arco, en dos fases que
    // se cruzan para que no se note el salto
    vec2 tang = normalize(vec2(-e.y * RAD.x, e.x * RAD.y));
    float ph = fract(time * speed * 0.35);
    vec4 c1 = texture(source, uv - tang * 0.03 * ph);
    vec4 c2 = texture(source, uv - tang * 0.03 * fract(ph + 0.5));
    vec4 c = mix(c1, c2, abs(ph * 2.0 - 1.0));
    vec4 base = texture(source, uv);
    c.a = base.a;                                       // la forma no cambia

    // vetas de luz que bajan
    float v = noise(vec2(s * 16.0 - time * speed * 3.0, r * 40.0));
    float glint = smoothstep(0.62, 0.9, v) * (0.35 + 0.5 * beat);

    vec3 col = c.rgb * vec3(0.55, 0.7, 0.88) + vec3(0.6, 0.85, 1.0) * glint;
    float a = c.a * (0.85 + 0.15 * beat);
    fragColor = vec4(col * a, a) * qt_Opacity;
}
