#version 440
// PRADERA DE NOCHE (Meadow.qml): la escena entera, pintada una sola vez y guardada como foto.
// part = 0: cielo, luna, planeta y ciudad (opaco)
// part = 1: colinas con hierba, árbol y televisor (con transparencia arriba)
// Medidas en px de una pantalla de 1366x768; se estira a otras.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
};

const float HY = 548.0;                 // horizonte (pie de la ciudad, tras las colinas)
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

// ---------- Colinas: lomas redondeadas, de la más lejana (0) a la más cercana (3) ----------
float gs(float x, float c, float w) { return exp(-pow((x - c) / w, 2.0)); }
float hillTop(int k, float x) {
    if (k == 0) return 548.0 - 62.0 * gs(x, 190.0, 330.0) - 44.0 * gs(x, 1240.0, 260.0) + 3.0 * sin(x / 60.0);
    if (k == 1) return 600.0 - 52.0 * gs(x, 560.0, 280.0) - 48.0 * gs(x, 1060.0, 250.0);
    if (k == 2) return 652.0 - 46.0 * gs(x, 250.0, 300.0) - 22.0 * gs(x, 880.0, 230.0) + 14.0 * gs(x, 1240.0, 150.0);
    return 714.0 - 30.0 * gs(x, 1220.0, 260.0) - 22.0 * gs(x, 520.0, 260.0);
}

// Televisor de tubo tirado en la hierba (la pantalla animada la pone Meadow.qml encima)
const vec2 TV = vec2(722.0, 534.0);
const float TV_S = 1.3;               // tamaño
const float TV_ANG = -0.17;              // radianes (unos -10°)
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

vec3 grass(int k, vec2 P, float top, float nextTop) {
    float x = P.x;
    float d = P.y - top;                                   // cuánto se baja desde la cresta
    float slope = (hillTop(k, x + 2.0) - hillTop(k, x - 2.0)) / 4.0;
    // Luz de luna: brilla la ladera que mira a la derecha y la cresta; los valles, en sombra
    float lit = 0.45 + 0.55 * clamp(slope * 3.0, -1.0, 1.0) * exp(-d / 110.0);
    lit = lit * (0.55 + 0.45 * exp(-d / 160.0));
    float ao = 0.45 + 0.55 * smoothstep(0.0, 55.0, nextTop - P.y);  // sombra donde la loma de delante tapa
    float sc = 0.6 + 0.45 * float(k);                       // las de cerca, con brizna más grande
    float fine = noise(vec2(x * 0.8 / sc, P.y * 0.28 / sc) + float(k) * 13.0);
    float wind = fbm(P / vec2(230.0, 70.0) * vec2(1.0, 1.0) + vec2(float(k) * 4.0, 0.0));
    vec3 dark = vec3(0.012, 0.05, 0.03);
    vec3 green = vec3(0.07, 0.24, 0.11);
    vec3 col = mix(dark, green, clamp(lit * ao, 0.0, 1.0));
    col *= (0.86 + 0.28 * fine) * (0.75 + 0.5 * wind);
    // terciopelo plateado en la cresta
    col += vec3(0.26, 0.46, 0.44) * exp(-d / 5.0) * 0.55 * (0.6 + 0.4 * clamp(slope * 3.0 + 0.5, 0.0, 1.0));
    col += vec3(0.05, 0.13, 0.12) * exp(-d / 35.0) * 0.6;
    // las lomas lejanas, más azuladas por la bruma
    col = mix(col, vec3(0.04, 0.08, 0.16), 0.22 * float(3 - k) / 3.0);
    // luz cian del televisor sobre la hierba
    col += vec3(0.08, 0.5, 0.6) * 0.42 * exp(-length((P - TV - vec2(0.0, 30.0)) / vec2(150.0, 55.0)) * 1.4) * step(1.0, float(k) + 0.5);
    // flores que brillan un poco (rosa y cian) en las lomas cercanas
    if (k >= 2) {
        vec2 fc = floor(P / 7.0);
        if (hash2(fc + 11.0) > 0.988 && d > 10.0) {
            float fd = length(fract(P / 7.0) - 0.5);
            vec3 fcol = hash2(fc + 3.0) > 0.5 ? vec3(1.0, 0.45, 0.75) : vec3(0.4, 0.9, 1.0);
            col += fcol * smoothstep(0.35, 0.0, fd) * 0.5;
        }
    }
    return col;
}

// Árbol frondoso en la loma del fondo, a contraluz de la luna
const vec2 TREE = vec2(1248.0, 398.0);  // centro de la copa
vec4 tree(vec2 P) {
    vec2 q = (P - TREE) / vec2(92.0, 74.0);
    float edge = length(q) + 0.33 * (fbm(P / 16.0) - 0.5) + 0.12 * (fbm(P / 5.0) - 0.5);
    float base = hillTop(0, TREE.x);
    // tronco con dos ramas
    float tx = P.x - TREE.x + 4.0 * sin(P.y / 14.0);
    float trunk = step(abs(tx), mix(4.0, 9.0, smoothstep(TREE.y + 20.0, base, P.y))) * step(TREE.y + 10.0, P.y) * step(P.y, base + 4.0);
    if (edge < 1.0) {
        vec2 n = q / max(length(q), 0.001);
        float lit = max(dot(n, normalize(vec2(-0.5, -0.86))), 0.0);   // la luna queda arriba a la izquierda del árbol
        float leaves = fbm(P / 4.0 + 7.0);
        vec3 c = mix(vec3(0.008, 0.03, 0.02), vec3(0.06, 0.18, 0.1), leaves * (0.4 + 0.6 * lit * smoothstep(0.3, 1.0, edge)));
        c += vec3(0.25, 0.42, 0.45) * pow(lit, 3.0) * smoothstep(0.75, 1.0, edge) * 0.6;
        return vec4(c, smoothstep(1.0, 0.94, edge));
    }
    if (trunk > 0.0) return vec4(vec3(0.02, 0.025, 0.03), 1.0);
    return vec4(0.0);
}

vec4 television(vec2 P) {
    vec2 p = P - TV;
    float cs = cos(TV_ANG), sn = sin(TV_ANG);
    p = vec2(cs * p.x + sn * p.y, -sn * p.x + cs * p.y) / TV_S;
    // antena de conejo
    float ant = 0.0;
    for (int i = 0; i < 2; i++) {
        vec2 dir = normalize(i == 0 ? vec2(-0.55, -1.0) : vec2(0.7, -1.0));
        vec2 a = p - vec2(4.0, -31.0);
        float t = clamp(dot(a, dir), 0.0, 40.0);
        ant = max(ant, smoothstep(1.3, 0.3, length(a - dir * t)));
    }
    float back = box(p - vec2(7.0, -6.0), vec2(36.0, 25.0), 9.0);        // la parte de atrás del tubo
    float body = box(p, vec2(44.0, 31.0), 6.0);
    float scr = box(p - vec2(-9.0, 0.0), vec2(28.0, 22.0), 7.0);
    vec4 o = vec4(0.0);
    if (back < 0.0) o = vec4(vec3(0.05, 0.055, 0.07), 1.0);
    if (body < 0.0) {
        vec3 c = vec3(0.13, 0.14, 0.17);
        c += vec3(0.25, 0.35, 0.45) * smoothstep(-3.0, 0.0, body) * 0.6;      // filo de luz
        c *= 0.85 + 0.15 * noise(p * 0.6);
        // mandos a la derecha
        c = mix(c, vec3(0.05, 0.05, 0.06), smoothstep(4.5, 3.5, length(p - vec2(31.0, -10.0))));
        c = mix(c, vec3(0.05, 0.05, 0.06), smoothstep(4.5, 3.5, length(p - vec2(31.0, 6.0))));
        c += vec3(0.5, 0.9, 1.0) * smoothstep(1.6, 0.4, length(p - vec2(31.0, 18.0))) * 0.8;   // piloto encendido
        if (scr < 0.0) c = vec3(0.04, 0.3, 0.42) * (1.0 - 0.5 * smoothstep(-12.0, 0.0, scr));
        c += vec3(0.1, 0.4, 0.5) * smoothstep(3.0, 0.0, abs(scr)) * 0.5;     // marco iluminado por la pantalla
        o = vec4(c, 1.0);
    }
    if (o.a < 1.0 && ant > 0.0) o = vec4(vec3(0.35, 0.4, 0.48), ant);
    return o;
}

void main() {
    vec2 P = qt_TexCoord0 * vec2(1366.0, 768.0);

    if (part < 0.5) {
        fragColor = vec4(world(P), 1.0) * qt_Opacity;   // bajo el horizonte lo tapan las colinas
        return;
    }

    // ---------- Colinas, árbol y televisor (de lejos a cerca) ----------
    vec4 outc = vec4(0.0);
    for (int k = 0; k < 4; k++) {
        float top = hillTop(k, P.x);
        if (k >= 2) top -= 5.0 * pow(noise(vec2(P.x * 0.5, float(k))), 2.0) + 2.5 * noise(vec2(P.x * 1.4, 7.0));
        if (P.y >= top - 1.0) {
            float nextTop = k < 3 ? hillTop(k + 1, P.x) : 9999.0;
            float a = smoothstep(top - 1.0, top + 0.7, P.y);
            outc = mix(outc, vec4(grass(k, P, top, nextTop), 1.0), a);
        }
        if (k == 0) { vec4 tr = tree(P); outc = mix(outc, vec4(tr.rgb, 1.0), tr.a); }
        if (k == 1) {
            vec4 tv = television(P);
            // briznas delante del pie del televisor: queda hundido en la hierba
            float tuft = TV.y + 31.0 - 9.0 * noise(vec2(P.x * 0.7, 3.0)) + 0.17 * (P.x - TV.x);
            if (P.y > tuft) tv.a *= 0.0;
            outc = mix(outc, vec4(tv.rgb, 1.0), tv.a);
        }
    }
    fragColor = vec4(outc.rgb * outc.a, outc.a) * qt_Opacity;
}
