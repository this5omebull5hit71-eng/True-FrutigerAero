#version 440
// PRADERA DE NOCHE (Meadow.qml): la escena entera, pintada una sola vez y guardada como foto.
// part = 0: cielo, luna, planeta, ciudad y lago (opaco)
// part = 1: colinas con hierba (con transparencia arriba)
// Medidas en px de una pantalla de 1366x768; se estira a otras.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
};

const float HY = 522.0;                 // horizonte (orilla del lago)
const vec2 MOON = vec2(1110.0, 122.0);
const float MOON_R = 40.0;
const vec2 EARTH = vec2(372.0, 318.0);
const float EARTH_R = 250.0;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Azar para las estrellas: sin patrones en diagonal
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 6; i++) { v += a * noise(p); p = p * 2.03 + vec2(17.1, 9.2); a *= 0.5; }
    return v;
}

// ---------- Cielo: degradado, luz de luna, estrellas, nubes, luna y planeta ----------
vec3 sky(vec2 P) {
    float g = clamp(P.y / HY, 0.0, 1.0);
    vec3 col = mix(vec3(0.006, 0.016, 0.055), vec3(0.035, 0.11, 0.26), pow(g, 1.7));
    float dm = length(P - MOON);
    col += vec3(0.55, 0.72, 1.0) * 0.30 * exp(-dm / 120.0) + vec3(0.25, 0.42, 0.85) * 0.16 * exp(-dm / 430.0);

    // Estrellas: puntos de distinto brillo, menos cerca de la luna y del horizonte
    vec2 c = floor(P / 3.0);
    float h = hash2(c);
    float star = 0.0;
    if (h > 0.9955) {
        vec2 at = vec2(hash2(c + 1.3), hash2(c + 2.7));
        float d = length(fract(P / 3.0) - at);
        star = smoothstep(0.55, 0.0, d) * (0.25 + 0.75 * pow(hash2(c + 5.1), 3.0));
    }
    star *= smoothstep(60.0, 220.0, dm) * (1.0 - smoothstep(0.55, 0.95, g));

    // Nubes finas, con el borde plateado por la luna
    vec2 q = P / vec2(300.0, 95.0) + vec2(3.0, 1.0);
    float n = fbm(q + 0.6 * vec2(fbm(q * 1.7), fbm(q * 1.7 + 4.0)));
    float cl = smoothstep(0.52, 0.82, n) * (0.35 + 0.65 * smoothstep(80.0, 330.0, P.y)) * (1.0 - smoothstep(470.0, 520.0, P.y));
    float lit = exp(-dm / 380.0);
    vec3 cloudCol = mix(vec3(0.05, 0.09, 0.19), vec3(0.42, 0.52, 0.72), 0.25 + 0.75 * lit);
    cloudCol += vec3(0.5, 0.6, 0.8) * smoothstep(0.55, 0.65, n) * (1.0 - smoothstep(0.65, 0.8, n)) * lit * 0.8;
    col = mix(col, cloudCol, cl * 0.8);
    col += vec3(0.85, 0.9, 1.0) * star * (1.0 - cl);

    // Planeta gigante y transparente, como una burbuja (detrás de las nubes bajas)
    vec2 e = (P - EARTH) / EARTH_R;
    float r2 = dot(e, e);
    float glow = 0.28 * exp(-(sqrt(r2) - 1.0) * EARTH_R / 16.0);
    if (r2 >= 1.0) col += vec3(0.2, 0.45, 1.0) * glow;
    if (r2 < 1.0) {
        vec3 before = col;
        float z = sqrt(1.0 - r2);
        vec3 nrm = vec3(e.x, e.y, z);
        vec2 s = e / (1.0 + z) * 2.2 + vec2(1.7, 0.4);
        float land = smoothstep(0.5, 0.58, fbm(s * 1.6));
        float clouds = smoothstep(0.55, 0.8, fbm(s * 3.0 + 9.0));
        vec3 surf = mix(vec3(0.02, 0.09, 0.24), vec3(0.06, 0.16, 0.14), land);
        surf = mix(surf, vec3(0.55, 0.62, 0.75), clouds * 0.6);
        float light = max(dot(nrm, normalize(vec3(0.75, -0.45, 0.5))), 0.0);
        surf *= 0.12 + 0.95 * light;
        float rim = pow(1.0 - z, 2.5);
        col = mix(col, surf, 0.55 * (1.0 - rim * 0.5));
        col += vec3(0.25, 0.55, 1.0) * rim * 0.75;
        col += vec3(0.8, 0.9, 1.0) * pow(max(dot(reflect(vec3(0, 0, -1), nrm), normalize(vec3(0.6, -0.5, 0.6))), 0.0), 40.0) * 0.5;
        // borde suave (sin escalones)
        col = mix(before + vec3(0.2, 0.45, 1.0) * 0.28, col, smoothstep(1.0, 0.993, sqrt(r2)));
    }

    // Luna: disco con mares oscuros y borde más apagado
    if (dm < MOON_R + 2.0) {
        float limb = sqrt(max(1.0 - (dm / MOON_R) * (dm / MOON_R), 0.0));
        float maria = smoothstep(0.45, 0.7, fbm((P - MOON) / 14.0 + 3.0));
        vec3 mc = vec3(0.93, 0.96, 1.0) * (0.7 + 0.3 * limb) - maria * 0.16;
        col = mix(col, mc, smoothstep(MOON_R, MOON_R - 1.5, dm));
    }
    return col;
}

// ---------- Ciudad lejana en la orilla, con ventanas encendidas ----------
// Devuelve el color y en w si hay edificio (1) o no (0)
vec4 city(vec2 P) {
    float env = exp(-pow((P.x - 880.0) / 230.0, 2.0));
    if (P.x < 520.0 || P.x > 1250.0 || P.y > HY) return vec4(0.0);
    for (int layer = 0; layer < 2; layer++) {
        float w = layer == 0 ? 15.0 : 22.0;
        float id = floor((P.x - 520.0 + float(layer) * 7.0) / w);
        float fx = fract((P.x - 520.0 + float(layer) * 7.0) / w);
        float hh = (layer == 0 ? 8.0 : 4.0) + (layer == 0 ? 60.0 : 135.0) * env * (0.35 + 0.65 * hash(vec2(id, float(layer))));
        if (hash(vec2(id, 3.0 + float(layer))) > 0.85) hh *= 1.35;          // alguna torre
        if (P.y > HY - hh && fx > 0.06 && fx < 0.94) {
            vec3 b = layer == 0 ? vec3(0.012, 0.02, 0.045) : vec3(0.03, 0.05, 0.1);
            b += vec3(0.05, 0.08, 0.15) * smoothstep(0.7, 0.94, fx) * 0.6;   // lado que da a la luna
            vec2 wc = floor(P / vec2(3.0, 4.0));
            vec2 wf = fract(P / vec2(3.0, 4.0));
            float on = step(0.84, hash(wc + id * 7.0)) * step(0.3, wf.x) * step(0.3, wf.y) * step(P.y, HY - 3.0) * step(HY - hh + 4.0, P.y);
            vec3 lamp = hash(wc * 1.7 + id) > 0.4 ? vec3(1.0, 0.78, 0.45) : vec3(0.55, 0.8, 1.0);
            b += lamp * on * (layer == 0 ? 0.85 : 0.5);
            return vec4(b, 1.0);
        }
    }
    return vec4(0.0);
}

vec3 world(vec2 P) {
    vec3 col = sky(P);
    // Resplandor de la ciudad sobre el horizonte
    float env = exp(-pow((P.x - 880.0) / 300.0, 2.0));
    col += vec3(0.25, 0.35, 0.65) * 0.22 * env * exp(-max(HY - P.y, 0.0) / 70.0);
    vec4 c = city(P);
    return mix(col, c.rgb, c.w);
}

void main() {
    vec2 P = qt_TexCoord0 * vec2(1366.0, 768.0);

    if (part < 0.5) {
        if (P.y < HY) { fragColor = vec4(world(P), 1.0) * qt_Opacity; return; }
        // Lago: refleja todo, ondulado y algo más oscuro
        float d = P.y - HY;
        float wave = (noise(P * vec2(0.02, 0.35)) - 0.5) * (2.0 + d * 0.12);
        vec2 R = vec2(P.x + wave * 3.0, HY - d * 1.15 - wave);
        vec3 col = world(R) * (0.55 - 0.25 * smoothstep(0.0, 200.0, d));
        col = mix(col, vec3(0.01, 0.03, 0.07), 0.25);
        // Camino de luz de la luna sobre el agua
        float glit = smoothstep(0.55, 0.9, noise(P * vec2(0.08, 0.9)));
        col += vec3(0.6, 0.72, 1.0) * glit * 0.5 * exp(-abs(P.x - MOON.x) / (10.0 + d * 0.7));
        // Reflejos de las ventanas: rayitas verticales
        col += vec3(1.0, 0.8, 0.5) * 0.05 * exp(-pow((P.x - 880.0) / 200.0, 2.0)) * step(0.8, noise(P * vec2(0.5, 0.06))) * exp(-d / 40.0);
        col += vec3(0.5, 0.65, 1.0) * 0.6 * smoothstep(1.5, 0.0, abs(d - 0.5)) * 0.3;   // filo de la orilla
        fragColor = vec4(col, 1.0) * qt_Opacity;
        return;
    }

    // ---------- Colinas con hierba ----------
    float x = P.x;
    float back = 560.0 - 78.0 * exp(-pow((x - 130.0) / 360.0, 2.0)) + 10.0 * sin(x / 150.0 + 1.0) + 38.0 * smoothstep(480.0, 900.0, x);
    float front = 650.0 - 40.0 * exp(-pow((x - 330.0) / 420.0, 2.0)) + 26.0 * exp(-pow((x - 1000.0) / 300.0, 2.0)) - 16.0 * exp(-pow((x - 1300.0) / 160.0, 2.0)) + 6.0 * sin(x / 90.0);
    // Puntas de hierba en el borde
    float tufts = 9.0 * pow(noise(vec2(x * 0.45, 1.0)), 2.0) + 5.0 * noise(vec2(x * 1.3, 7.0));
    float backTop = back - tufts * 0.6;
    float frontTop = front - tufts;

    vec4 outc = vec4(0.0);
    for (int k = 0; k < 2; k++) {
        float top = k == 0 ? backTop : frontTop;
        if (P.y < top - 1.0) continue;
        float a = smoothstep(top - 1.0, top + 0.6, P.y);
        float depth = P.y - top;
        vec3 g = k == 0 ? vec3(0.015, 0.05, 0.05) : vec3(0.02, 0.075, 0.05);
        // textura de hierba: rayas finas verticales
        // hierba: briznas finas e irregulares, y manchas más grandes de luz y sombra
        float blades = noise(vec2(x * 0.55 + 3.0 * noise(P * 0.03), P.y * 0.045 + float(k) * 5.0));
        g *= 0.82 + 0.36 * blades;
        g *= 0.6 + 0.8 * fbm(P / vec2(140.0, 45.0) + float(k) * 3.0);
        // brillo de la luna sobre la hierba, más fuerte hacia su lado
        g += vec3(0.04, 0.09, 0.11) * smoothstep(200.0, 1300.0, x) * exp(-depth / 90.0);
        // luz de luna en la cresta (borde plateado)
        g += vec3(0.32, 0.5, 0.62) * exp(-depth / (k == 0 ? 3.0 : 4.5)) * (k == 0 ? 0.45 : 0.75);
        g += vec3(0.05, 0.12, 0.14) * exp(-depth / 40.0) * 0.6;
        g *= 1.0 - 0.55 * smoothstep(0.0, 200.0, depth);
        // flores que brillan un poco (rosa y cian)
        vec2 fc = floor(P / 7.0);
        if (k == 1 && hash(fc + 11.0) > 0.988 && depth > 12.0) {
            float fd = length(fract(P / 7.0) - 0.5);
            vec3 fcol = hash(fc + 3.0) > 0.5 ? vec3(1.0, 0.45, 0.75) : vec3(0.4, 0.9, 1.0);
            g += fcol * smoothstep(0.35, 0.0, fd) * 0.55 * (1.0 - smoothstep(40.0, 160.0, depth) * 0.6);
        }
        outc = mix(outc, vec4(g, 1.0), a);
    }
    fragColor = vec4(outc.rgb * outc.a, outc.a) * qt_Opacity;
}
