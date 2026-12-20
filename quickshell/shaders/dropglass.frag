#version 440
#extension GL_GOOGLE_include_directive : require
// GOTA DEL REPRODUCTOR (DropPanel.qml): cristal irisado lleno de agua. La cápsula vierte un
// chorro por el cuello, que cae en la superficie y levanta burbujas. flow = fuerza del chorro
// (1 sonando, casi 0 en pausa) y beat = nivel de la música, que agita la superficie.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 size;      // px de la pieza
    float halfW;    // medio ancho del cuerpo
    float top_;     // margen de abajo (la silueta se mide desde abajo hacia arriba)
    float rt;       // radio de las esquinas de abajo
    float wet;      // 0..1: cuánto se ha formado
    float bodyY;    // y donde empieza el cuerpo
    float surf;     // y de la superficie del agua
    float neck;     // medio ancho del cuello
    float foot;     // medio ancho de la boca
    float flow;
    float beat;
    vec4 mouthCol;  // color del agua en la boca (el mismo con que MouthGlow tiñe la cápsula)
    mat4 pa;
    mat4 pb;
    mat4 pc;
};
#include "silhouette.glsl"
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

void main() {
    vec2 uv = qt_TexCoord0 * size;
    vec2 c = vec2(uv.x - size.x * 0.5, uv.y);
    float d = edge(vec2(abs(c.x), size.y - c.y));
    float cover = smoothstep(-0.7, 0.7, d);
    // junto a la cápsula todo nace transparente, para que no se vea dónde empieza
    float on = mix(smoothstep(0.0, max(min(18.0, foot - neck), 1.0), foot - abs(c.x)), 1.0, smoothstep(1.5, 6.0, c.y));
    float away = smoothstep(4.0, 46.0, c.y);       // 0 en la boca, 1 ya en el cristal

    float glow = exp(d * 0.30) * 0.22 * step(d, 0.7) * mix(0.6, 1.0, away);
    vec4 outer = vec4(vec3(0.15, 0.85, 1.0) * glow, glow);
    if (cover <= 0.0) { fragColor = outer * smoothstep(-18.0, -9.0, d) * on * qt_Opacity; return; }

    float H = size.y - top_ - bodyY;
    float v = clamp((c.y - bodyY) / H, 0.0, 1.0);
    float side = c.x / halfW;
    float stir = (0.8 + 4.5 * beat) * (0.35 + 0.65 * flow) * wet;

    // ---- Aire dentro del cristal, sobre el agua ----
    vec3 air = vec3(0.006, 0.048, 0.078);
    float airA = 0.60;

    // ---- Superficie: oleaje que sale de donde cae el chorro ----
    float far = abs(c.x);
    float wave = sin(far * 0.085 - time * 5.2) * exp(-far / 120.0) * 1.5 * stir
               + sin(c.x * 0.032 + time * 1.5) * 1.1 + sin(c.x * 0.071 - time * 2.1) * 0.6 * stir;
    float pit = exp(-far * far / 190.0) * 4.0 * flow * wet;          // el chorro hunde la superficie
    float S = surf + wave * wet + pit;
    float under = smoothstep(-0.9, 0.9, c.y - S);
    float deep = max(c.y - S, 0.0);

    vec3 w = mix(vec3(0.010, 0.170, 0.235), vec3(0.006, 0.085, 0.140), smoothstep(0.0, 70.0, deep));
    w = mix(w, vec3(0.0, 0.255, 0.360), smoothstep(0.60, 1.05, v));
    // rayos de luz que entran por la superficie
    float ray = c.x * (1.0 - deep * 0.0022) + deep * 0.30;
    float rays = 0.5 + 0.5 * sin(ray * 0.050 + time * 0.35) * sin(ray * 0.023 - time * 0.22 + 1.3);
    w += vec3(0.05, 0.30, 0.36) * rays * rays * exp(-deep / 60.0) * 0.60 * wet;
    // cáusticas en el fondo
    vec2 q = c * vec2(0.034, 0.055) + vec2(time * 0.11, -time * 0.08);
    for (int i = 0; i < 3; i++) q += 0.55 * sin(q.yx * 1.7 + vec2(time * 0.24, time * 0.19) + float(i) * 1.9);
    float net = pow(1.0 - abs(sin(q.x) * cos(q.y)), 7.0);
    w += vec3(0.16, 0.66, 0.74) * net * smoothstep(0.62, 1.0, v) * 0.34 * wet;
    // línea brillante del agua y su luz por debajo
    w += vec3(0.20, 0.62, 0.68) * exp(-deep / 5.0) * 0.50;

    // ---- Chorro: se estrecha al caer y lleva vetas que corren ----
    float fallen = clamp(c.y / max(S, 1.0), 0.0, 1.0);
    float half_ = mix(neck * 0.62, 9.0, pow(fallen, 0.55)) * mix(0.16, 1.0, flow) + 0.9 * sin(c.y * 0.16 - time * 9.0) * flow;
    float jet = smoothstep(1.2, -1.2, abs(c.x) - half_) * (1.0 - under) * wet;
    float nx = c.x / max(half_, 1.0);
    float streak = 0.5 + 0.5 * sin(nx * 7.0 + 1.6 * sin(c.y * 0.07 - time * 8.0) + c.y * 0.02);
    vec3 jc = mix(vec3(0.02, 0.36, 0.48), vec3(0.50, 0.96, 1.0), streak * streak * 0.55 + pow(abs(nx), 3.0) * 0.45);
    // penacho de burbujas donde entra
    float plume = exp(-c.x * c.x / (90.0 + deep * 26.0)) * exp(-deep / 30.0) * flow * wet;
    float fizz = smoothstep(0.25, 0.85, noise(vec2(c.x * 0.30, c.y * 0.16 - time * 5.0)) * 0.6 + noise(vec2(c.x * 0.75 + 9.0, c.y * 0.42 - time * 8.0)) * 0.4) * 1.3;
    w += vec3(0.42, 0.90, 0.96) * plume * fizz * 0.46;

    // burbujitas que suben y se abren en la superficie
    for (int i = 0; i < 14; i++) {
        float f = float(i), life = fract(time * (0.07 + 0.07 * hash(f + 3.0)) + hash(f));
        float bx = (hash(f + 9.0) * 2.0 - 1.0) * halfW * 0.86 + 4.0 * sin(time * 1.1 + f * 2.0);
        float by = mix(size.y - top_ - 8.0, surf + 3.0, life);
        float r = mix(1.2, 3.8, hash(f + 5.0)) * mix(0.7, 1.1, life);
        float e = length(c - vec2(bx, by));
        if (e < r + 1.5) {
            float ring = smoothstep(1.2, 0.2, abs(e - r)) * 0.5 + smoothstep(r * 0.5, 0.0, length(c - vec2(bx - r * 0.35, by - r * 0.35))) * 0.6;
            w += vec3(0.55, 0.95, 1.0) * ring * smoothstep(1.0, 0.93, life) * wet * 0.62;
        }
    }

    vec3 col = mix(air, w, under);
    float a = mix(airA, mix(0.80, 0.86, v), under);
    col = mix(col, jc, jet * 0.82);
    a = max(a, jet * 0.86);
    float skin = smoothstep(1.7, 0.2, abs(c.y - S)) * wet;           // espuma fina
    col = mix(col, vec3(0.72, 1.0, 1.0), skin * (0.42 + 0.50 * exp(-far / 46.0) * flow));
    a = max(a, skin * 0.85);

    // ---- Boca: el mismo color que la cápsula, sin corte ----
    float lip = 1.0 - smoothstep(0.0, 30.0, c.y);
    col = mix(col, mouthCol.rgb, lip);
    a = mix(a, mouthCol.a, lip);

    // ---- Cristal ----
    float lit = clamp(0.62 - 0.42 * side - 0.80 * (v - 0.25), 0.0, 1.0);
    float bounce = clamp(0.25 + 0.5 * side + 0.75 * (v - 0.45), 0.0, 1.0);
    vec3 cyan = vec3(0.0, 0.95, 1.0);
    vec3 irid = 0.5 + 0.5 * cos(6.2832 * (c.x * 0.0018 + c.y * 0.0042 + d * 0.018 + time * 0.035 + vec3(0.0, 0.33, 0.67)));
    irid = mix(vec3(0.25, 0.82, 1.0), irid, 0.58 * away);
    float thick = exp(-max(d, 0.0) / 7.5) * away;
    float haze = exp(-max(d, 0.0) / 26.0) * away;
    col += irid * thick * (0.42 + 0.42 * max(lit, bounce));
    col += vec3(0.02, 0.22, 0.30) * haze * 0.5;
    a = max(a, 0.70 + 0.28 * thick);
    float line = smoothstep(1.6, 0.3, abs(d - 0.9));
    vec3 lc = mix(cyan, mix(vec3(0.30, 0.92, 1.0), vec3(0.95, 1.0, 1.0), max(lit, bounce * 0.8)), away);
    col = mix(col, lc, line * mix(0.80, 0.66 + 0.34 * max(lit, bounce), away));
    a = max(a, line * 0.92);
    float inner = smoothstep(1.2, 0.2, abs(d - 8.0)) * away;
    col += irid * inner * (0.08 + 0.30 * lit * lit + 0.20 * bounce * bounce) * wet;

    // reflejos: curva de luz en el hombro izquierdo, destello a la derecha y luz en la panza
    float band = smoothstep(11.0, 13.5, d) * (1.0 - smoothstep(14.0, 26.0, d));
    col += vec3(0.82, 0.98, 1.0) * band * smoothstep(0.62, 0.22, v) * smoothstep(-0.45, -0.85, side) * 0.46 * wet;
    col += vec3(0.9, 1.0, 1.0) * smoothstep(1.0, 0.0, length((c - vec2(halfW - 34.0, bodyY + 46.0)) / vec2(6.0, 11.0))) * 0.42 * wet;
    col += vec3(0.25, 0.85, 0.95) * band * smoothstep(0.75, 0.98, v) * smoothstep(-0.2, 0.8, side) * 0.26 * wet;

    vec4 body = vec4(min(col, vec3(1.0)) * a, a);
    fragColor = mix(outer, body, cover) * on * qt_Opacity;
}
