#version 440
// BLOQUEO "CIUDAD Y ACUARIO DE NOCHE" (LockScene.qml): lo quieto, pintado una sola vez y
// guardado como foto (no gasta después). Pedido por el usuario: la escena Frutiger de su
// referencia (ciudad, hierba con margaritas, agua con peces) pero real y de noche.
// - Arriba: foto real de la ciudad de noche (assets/bloqueo/ciudad.jpg), con su cielo
//   más profundo, estrellas y la luna (assets/pradera/luna.jpg).
// - Debajo de la ciudad: una franja de hierba de la foto de la pradera, pasada a noche.
// El agua (que sí se mueve) la pinta lockwater.frag encima.
// Medidas en px de una pantalla de 1366x768.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
};
layout(binding = 1) uniform sampler2D city;
layout(binding = 2) uniform sampler2D moon;
layout(binding = 3) uniform sampler2D grass;

// La foto de la ciudad (2400x1678) se ve a 1161x812, centrada; la aguja de la torre
// queda arriba (y ~45) y la orilla iluminada en y ~472. A los lados se refleja en espejo.
const vec2 CITY_O = vec2(102.5, -84.0);
const vec2 CITY_S = vec2(1161.0, 812.0);
const vec2 MOON = vec2(1172.0, 104.0);
const float MOON_R = 40.0;
const float GRASS_TOP = 468.0;           // donde empieza la hierba (tapa la orilla)

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

float grassTop(float x) {
    return GRASS_TOP + 3.0 * sin(x * 0.011) + 2.0 * sin(x * 0.037 + 1.0) + 4.0 * (noise(vec2(x * 0.08, 0.0)) - 0.5);
}

void main() {
    vec2 P = qt_TexCoord0 * vec2(1366.0, 768.0);

    // ---------- Ciudad y cielo (foto) ----------
    vec2 u = (P - CITY_O) / CITY_S;
    if (u.x < 0.0) u.x = -u.x;
    if (u.x > 1.0) u.x = 2.0 - u.x;
    u.y = max(u.y, 0.002);
    vec3 c = texture(city, u).rgb;
    // cielo = azul oscuro y liso (los edificios son marrones o tienen luces)
    float skyM = smoothstep(0.025, 0.08, c.b - c.r) * (1.0 - smoothstep(0.18, 0.3, luma(c)))
               * (1.0 - smoothstep(0.6, 0.66, u.y));
    vec3 col = c;
    // cielo más profundo arriba, como en la pradera
    vec3 deep = c * mix(0.5, 1.05, smoothstep(0.0, 420.0, P.y)) + vec3(0.0, 0.006, 0.02);
    col = mix(col, deep, skyM);

    // luna y su resplandor
    float dm = length(P - MOON);
    col += (vec3(0.55, 0.72, 1.0) * 0.3 * exp(-dm / 100.0) + vec3(0.25, 0.42, 0.85) * 0.1 * exp(-dm / 400.0)) * (0.3 + 0.7 * skyM);
    // estrellas (solo en el cielo)
    vec2 sc = floor(P / 3.0);
    if (hash2(sc) > 0.9955) {
        float d = length(fract(P / 3.0) - vec2(hash2(sc + 1.3), hash2(sc + 2.7)));
        float star = smoothstep(0.55, 0.0, d) * (0.25 + 0.75 * pow(hash2(sc + 5.1), 3.0));
        col += vec3(0.85, 0.9, 1.0) * star * skyM * smoothstep(60.0, 160.0, dm) * (1.0 - smoothstep(330.0, 440.0, P.y));
    }
    vec2 m = (P - MOON) / MOON_R;
    float mr = length(m);
    if (mr < 1.02) {
        vec3 mc = texture(moon, vec2(0.5 + m.x * 0.438, 0.5 + m.y * 0.461)).rgb * vec3(0.95, 0.98, 1.08) * 1.35;
        col = mix(col, mc, smoothstep(1.0, 0.97, mr));
    }

    // ---------- Hierba (foto de la pradera pasada a noche) ----------
    float gt = grassTop(P.x);
    if (P.y > gt - 1.5) {
        // la hierba más cercana de la foto, casi a escala 1:1 (si se estira salen rayas)
        vec2 g = vec2(P.x / 1366.0, mix(0.7, 0.785, clamp((P.y - gt) / 58.0, 0.0, 1.0)));
        vec3 gc = texture(grass, g).rgb;
        float L = luma(gc);
        vec3 night = gc * vec3(0.32, 0.46, 0.6) * 0.62;
        night = mix(vec3(L) * vec3(0.22, 0.36, 0.58) * 0.55, night, 0.62);
        night += vec3(0.16, 0.28, 0.34) * pow(L, 3.2) * 0.9;
        // filo de luz en el borde de arriba (la ciudad y la luna la iluminan por detrás)
        night += vec3(0.35, 0.45, 0.6) * 0.3 * exp(-(P.y - gt) / 2.0);
        // a lo lejos, más bruma
        night = mix(night, vec3(0.03, 0.06, 0.12), 0.25 * exp(-(P.y - gt) / 14.0));
        col = mix(col, night, smoothstep(gt - 1.5, gt + 1.0, P.y));
    }
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
