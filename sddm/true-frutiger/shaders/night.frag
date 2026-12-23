#version 440
// PRADERA DE NOCHE, copia de quickshell/shaders/night.frag sin la ciudad: se pinta una sola vez y se guarda como foto.
// La base es una foto real de día (assets/pradera/pradera.jpg) pasada a noche
// ("noche americana", como en el cine): se oscurece y enfría, y su cielo se cambia
// por uno nocturno con estrellas, nubes, la luna (luna.jpg) y la Tierra (tierra.jpg).
// part = 0: cielo (opaco)
// part = 1: colinas, árbol y lago de la foto (transparente donde la foto tenía cielo)
// Medidas en px de una pantalla de 1366x768; la foto es 16:9 y se estira igual.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
};
layout(binding = 1) uniform sampler2D photo;
layout(binding = 2) uniform sampler2D moon;
layout(binding = 3) uniform sampler2D earth;

const vec2 MOON = vec2(1130.0, 215.0);   // si se mueve, cambiar moonX en Main.qml
const float MOON_R = 122.0;
const vec2 EARTH = vec2(250.0, 205.0);
const float EARTH_R = 185.0;
const vec2 TV = vec2(1252.0, 322.0);     // televisor tirado en la loma (su imagen la pone Meadow.qml)
const float WATER = 0.792;               // donde empieza el lago en la foto (0..1)

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 6; i++) { v += a * noise(p); p = p * 2.03 + vec2(17.1, 9.2); a *= 0.5; }
    return v;
}
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

// ¿Este punto de la foto es cielo? (cian o muy claro y arriba; la hierba y el árbol son verdes)
float skyAt(vec2 uv) {
    vec3 c = texture(photo, uv).rgb;
    float m = max(smoothstep(0.0, 0.045, c.b - c.g), smoothstep(0.74, 0.8, luma(c)) * step(c.g, c.b + 0.02));
    return m * (1.0 - smoothstep(0.58, 0.62, uv.y));
}

// ---------- Ciudad detrás de las lomas (su base queda tapada por la foto) ----------
// Como la primera versión, que el usuario prefirió: cerca, grande y con rascacielos.
const float CITY_Y = 446.0;              // pie de los edificios (escondido tras la hierba)
const float CITY_X = 860.0;              // centro (los más altos)
vec4 city(vec2 P) {
    if (P.x < 560.0 || P.x > 1250.0 || P.y > CITY_Y) return vec4(0.0);
    float env = exp(-pow((P.x - CITY_X) / 230.0, 2.0));
    for (int layer = 0; layer < 2; layer++) {
        float w = layer == 0 ? 15.0 : 22.0;
        float off = float(layer) * 7.0;
        float id = floor((P.x - 560.0 + off) / w);
        float fx = fract((P.x - 560.0 + off) / w);
        float hh = (layer == 0 ? 30.0 : 40.0) + (layer == 0 ? 60.0 : 130.0) * env * (0.35 + 0.65 * hash2(vec2(id, float(layer) + 3.0)));
        if (hash2(vec2(id, 9.0 + float(layer))) > 0.85) hh *= 1.3;               // alguna torre
        if (P.y > CITY_Y - hh && fx > 0.06 && fx < 0.94) {
            vec3 b = layer == 0 ? vec3(0.012, 0.02, 0.045) : vec3(0.03, 0.05, 0.1);
            b += vec3(0.05, 0.08, 0.15) * smoothstep(0.7, 0.94, fx) * 0.6;      // lado que da a la luna
            vec2 wc = floor(P / vec2(3.0, 4.0));
            vec2 wf = fract(P / vec2(3.0, 4.0));
            float on = step(0.84, hash2(wc + id * 7.3)) * step(0.3, wf.x) * step(0.3, wf.y) * step(CITY_Y - hh + 4.0, P.y);
            vec3 lamp = hash2(wc * 1.7 + id) > 0.4 ? vec3(1.0, 0.78, 0.45) : vec3(0.55, 0.8, 1.0);
            b += lamp * on * (layer == 0 ? 0.85 : 0.5);
            // luz roja en lo alto de las torres
            if (hh > 120.0) b += vec3(1.0, 0.15, 0.1) * smoothstep(2.0, 0.5, length(P - vec2(560.0 - off + (id + 0.5) * w, CITY_Y - hh - 2.0)));
            return vec4(b, 1.0);
        }
    }
    return vec4(0.0);
}

// ---------- Cielo de noche ----------
vec3 sky(vec2 P) {
    float g = clamp(P.y / 420.0, 0.0, 1.0);
    vec3 col = mix(vec3(0.004, 0.012, 0.045), vec3(0.03, 0.09, 0.2), pow(g, 1.6));
    float dm = length(P - MOON);
    col += vec3(0.25, 0.42, 0.85) * 0.10 * exp(-dm / 430.0);

    // estrellas
    vec2 c = floor(P / 3.0);
    float star = 0.0;
    if (hash2(c) > 0.9955) {
        float d = length(fract(P / 3.0) - vec2(hash2(c + 1.3), hash2(c + 2.7)));
        star = smoothstep(0.55, 0.0, d) * (0.25 + 0.75 * pow(hash2(c + 5.1), 3.0));
    }
    star *= (1.0 - smoothstep(0.6, 1.0, g));

    // nubes finas, plateadas cerca de la luna
    vec2 q = P / vec2(320.0, 90.0) + vec2(3.0, 1.0);
    float n = fbm(q + 0.6 * vec2(fbm(q * 1.7), fbm(q * 1.7 + 4.0)));
    float cl = smoothstep(0.54, 0.84, n) * smoothstep(40.0, 260.0, P.y) * (1.0 - smoothstep(330.0, 420.0, P.y));
    float lit = 0.6 * exp(-max(dm - MOON_R, 0.0) / 220.0);
    vec3 cloudCol = mix(vec3(0.05, 0.08, 0.17), vec3(0.42, 0.52, 0.72), 0.2 + 0.8 * lit);
    col = mix(col, cloudCol, cl * 0.7);
    col += vec3(0.85, 0.9, 1.0) * star * (1.0 - cl);

    // la Tierra, como una burbuja enorme y transparente
    vec2 e = (P - EARTH) / EARTH_R;
    float r = length(e);
    col += vec3(0.2, 0.45, 1.0) * 0.3 * exp(-max(r - 1.0, 0.0) * EARTH_R / 18.0) * step(1.0, r);
    if (r < 1.0) {
        vec3 ec = texture(earth, 0.5 + e * 0.468).rgb;
        ec = ec * vec3(0.55, 0.7, 1.0) * 0.75;                     // de noche, más fría
        float z = sqrt(1.0 - r * r);
        float rim = pow(1.0 - z, 2.5);
        vec3 inside = mix(col, ec, 0.5);
        inside += vec3(0.25, 0.55, 1.0) * rim * 0.8;
        col = mix(col, inside, smoothstep(1.0, 0.99, r));
    }

    // la luna: la esfera de cristal del bloqueo (lockscene.frag). De la foto solo se toma el dibujo
    // de los mares, suave; deja ver las estrellas, sin aura, y por abajo se pierde en la bruma.
    vec2 m = (P - MOON) / MOON_R;
    float mr = length(m);
    float haze = smoothstep(110.0, 350.0, P.y);
    if (mr < 1.0) {
        float L = luma(texture(moon, vec2(0.5 + m.x * 0.438, 0.5 + m.y * 0.461)).rgb);
        float detail = clamp(mix(0.42, L, 0.85) + 0.05, 0.0, 1.0);
        vec3 mc = mix(vec3(0.2, 0.32, 0.52), vec3(0.82, 0.9, 1.0), detail);
        float z = sqrt(1.0 - mr * mr);
        float body = 0.62 * pow(z, 0.35) * (1.0 - 0.75 * haze) * smoothstep(1.0, 0.95, mr);
        vec3 inside = mix(col, mc, body);
        inside += vec3(0.3, 0.6, 0.95) * pow(1.0 - z, 3.0) * 0.05 * (1.0 - 0.5 * haze);
        float spec = smoothstep(1.0, 0.0, length((m - vec2(-0.38, -0.46)) / vec2(0.42, 0.26)));
        inside += vec3(0.75, 0.88, 1.0) * spec * spec * 0.22;
        inside = mix(inside, cloudCol, cl * 0.35);              // las nubes pasan por delante
        col = mix(col, inside, smoothstep(1.0, 0.985, mr));
    }
    // resplandor sobre las colinas (el horizonte nunca es negro del todo)
    col += vec3(0.1, 0.2, 0.38) * 0.4 * smoothstep(200.0, 470.0, P.y);
    // la ciudad y su resplandor
    col += vec3(0.25, 0.35, 0.65) * 0.25 * exp(-pow((P.x - CITY_X) / 300.0, 2.0)) * exp(-max(CITY_Y - P.y, 0.0) / 90.0);
    vec4 ct = vec4(0.0);   // aqui la ciudad la pone fru1, para que crezca
    col = mix(col, ct.rgb, ct.a);
    return col;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 P = uv * vec2(1366.0, 768.0);

    if (part < 0.5) {
        fragColor = vec4(sky(P), 1.0) * qt_Opacity;
        return;
    }

    vec3 c = texture(photo, uv).rgb;
    float L = luma(c);
    float s = skyAt(uv);
    if (s > 0.999) { fragColor = vec4(0.0); return; }

    // De día a noche: más oscuro, más frío y con menos color; lo que daba el sol
    // ahora lo toca la luna (un brillo plateado)
    vec3 night = c * vec3(0.32, 0.46, 0.6) * 0.62;
    night = mix(vec3(L) * vec3(0.22, 0.36, 0.58) * 0.55, night, 0.62);
    night += vec3(0.16, 0.28, 0.34) * pow(L, 3.2) * 0.9;

    // filo de luz de luna en la cresta de las lomas y en la copa del árbol
    float rim = 0.0;
    for (int i = 1; i <= 4; i++) rim = max(rim, skyAt(uv - vec2(0.0, float(i) * 1.3 / 768.0)) * (1.0 - 0.2 * float(i)));
    night += vec3(0.35, 0.55, 0.68) * rim * (1.0 - s) * 0.55;

    // lago: refleja la noche, con el camino de la luna sobre las ondas de la foto
    float wm = smoothstep(WATER - 0.004, WATER + 0.004, uv.y);
    if (wm > 0.0) {
        float d = P.y - WATER * 768.0;
        vec3 refl = sky(vec2(P.x, WATER * 768.0 - d * 2.4 - 10.0)) * 0.55;
        vec3 water = mix(night * 0.8, refl, 0.55);
        float ripple = smoothstep(0.5, 0.75, L);                      // crestas de las ondas
        water += vec3(0.6, 0.74, 1.0) * ripple * 0.75 * exp(-abs(P.x - MOON.x) / (14.0 + d * 0.9));
        water += vec3(0.15, 0.25, 0.4) * ripple * 0.12;
        night = mix(night, water, wm);
    }

    // luz cian del televisor sobre la hierba de alrededor
    night += vec3(0.08, 0.5, 0.62) * 0.5 * exp(-length((P - TV - vec2(-8.0, 26.0)) / vec2(95.0, 32.0)) * 1.5) * (1.0 - wm);

    // un poco de viñeta abajo y en los lados, como una foto de noche
    night *= 1.0 - 0.35 * smoothstep(0.5, 1.15, length((uv - vec2(0.5, 0.45)) * vec2(1.2, 1.0)));

    float a = 1.0 - s;
    fragColor = vec4(night * a, a) * qt_Opacity;
}
