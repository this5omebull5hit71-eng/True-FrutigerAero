#version 440
// BLOQUEO "CIUDAD Y ACUARIO DE NOCHE" (LockScene.qml): lo quieto, pintado una sola vez y
// guardado como foto (no gasta después). Pedido por el usuario: la escena Frutiger de su
// referencia (ciudad, hierba con margaritas, agua con peces) pero real y de noche.
// - Fondo: foto real de la ciudad de noche (assets/bloqueo/ciudad.jpg). Su cielo se
//   cambia por uno más rico: vía láctea, estrellas de varios tamaños y colores, nubes
//   finas y una luna grande y lejana como una esfera de cristal (dibujo de luna.jpg).
// - Delante: las lomas y el árbol de la foto de la pradera (pradera.jpg), pasadas a
//   noche con un filo de luz de luna. Su cielo se detecta por el color (skyAt).
// El agua (que sí se mueve) la pinta lockwater.frag encima.
// Medidas en px de una pantalla de 1366x768.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;          // 0 = la escena; 1 = solo la máscara del cielo (para las barras de cava)
};
layout(binding = 1) uniform sampler2D city;
layout(binding = 2) uniform sampler2D moon;
layout(binding = 3) uniform sampler2D grass;

// Ciudad (2400x1678) a 1161x812, centrada; a los lados se refleja en espejo.
const vec2 CITY_O = vec2(102.5, -84.0);
const vec2 CITY_S = vec2(1161.0, 812.0);
// Lomas (pradera.jpg, 16:9) a 847x476, algo a la izquierda; la orilla de su lago queda en y ~533.
const vec2 HILL_O = vec2(208.0, 156.0);
const vec2 HILL_S = vec2(847.0, 476.3);
const float HILL_END = 0.79;             // en la foto, donde empieza su lago
// Luna grande de fondo, detrás de la ciudad (pedida por el usuario como la esfera de su
// referencia): solo se pinta en el cielo, así que edificios, lomas y árbol quedan delante.
const vec2 MOON = vec2(405.0, 245.0);
const float MOON_R = 185.0;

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

// Una capa de estrellas: celdas de `cell` px; `prob` = cuántas celdas tienen estrella
vec3 stars(vec2 P, float cell, float prob, float size, float bright) {
    vec2 c = floor(P / cell);
    float h = hash2(c + cell);
    if (h < prob) return vec3(0.0);
    vec2 pos = vec2(hash2(c + 1.3), hash2(c + 2.7)) * 0.8 + 0.1;
    float d = length(fract(P / cell) - pos) * cell;
    float b = pow(hash2(c + 5.1), 2.0);
    float s = smoothstep(size, 0.0, d) * (0.3 + 0.7 * b) * bright;
    // color: de azul blanco a amarillo pálido, como las de verdad
    float k = hash2(c + 8.8);
    vec3 tint = k < 0.6 ? vec3(0.8, 0.88, 1.0) : (k < 0.85 ? vec3(1.0, 0.95, 0.85) : vec3(1.0, 0.8, 0.65));
    // las más brillantes con un halo y una cruz suave
    vec2 q = abs(fract(P / cell) - pos) * cell;
    float cross = b > 0.7 ? (exp(-q.x / 0.8) * exp(-q.y / (size * 3.0)) + exp(-q.y / 0.8) * exp(-q.x / (size * 3.0))) * 0.35 : 0.0;
    float halo = exp(-d / (size * 1.6)) * 0.25 * b;
    return tint * (s + (cross + halo) * bright);
}

// ¿Este punto de la foto de la pradera es cielo? (como en night.frag)
float skyAt(vec2 uv) {
    vec3 c = texture(grass, uv).rgb;
    float m = max(smoothstep(0.0, 0.045, c.b - c.g), smoothstep(0.74, 0.8, luma(c)) * step(c.g, c.b + 0.02));
    return m * (1.0 - smoothstep(0.58, 0.62, uv.y));
}

void main() {
    vec2 P = qt_TexCoord0 * vec2(1366.0, 768.0);

    // ---------- Ciudad (foto) ----------
    vec2 u = (P - CITY_O) / CITY_S;
    if (u.x < 0.0) u.x = -u.x;
    if (u.x > 1.0) u.x = 2.0 - u.x;
    u.y = max(u.y, 0.002);
    vec3 c = texture(city, u).rgb;
    float skyM = smoothstep(0.025, 0.08, c.b - c.r) * (1.0 - smoothstep(0.18, 0.3, luma(c)))
               * (1.0 - smoothstep(0.6, 0.66, u.y));

    // ---------- Cielo nuevo ----------
    float g = clamp(P.y / 440.0, 0.0, 1.0);
    vec3 sky = mix(vec3(0.004, 0.012, 0.04), vec3(0.03, 0.085, 0.16), pow(g, 1.5));
    sky += vec3(0.16, 0.11, 0.08) * 0.35 * smoothstep(250.0, 460.0, P.y);     // la ciudad alumbra la bruma
    float dm = length(P - MOON);
    float de = max(dm - MOON_R, 0.0);                    // distancia al borde de la luna

    // vía láctea: banda en diagonal, con nubes de estrellas y franjas de polvo oscuro
    vec2 dir = normalize(vec2(1366.0, -470.0));
    vec2 o = P - vec2(0.0, 420.0);
    float along = dot(o, dir);
    float across = dot(o, vec2(-dir.y, dir.x));
    float wob = 40.0 * (fbm(vec2(along * 0.004, 3.0)) - 0.5);
    float band = exp(-pow((across + wob) / 85.0, 2.0));
    vec2 mw = vec2(along * 0.012, across * 0.02);
    float glow = fbm(mw * 1.3) * band;
    float dust = smoothstep(0.45, 0.75, fbm(mw * 2.2 + 11.0)) * exp(-pow((across + wob + 10.0) / 30.0, 2.0));
    vec3 mwCol = mix(vec3(0.3, 0.4, 0.62), vec3(0.62, 0.55, 0.5), smoothstep(400.0, 1000.0, along));
    float moonDim = 1.0;                                 // estrellas y vía láctea siguen hasta la luna (lo pidió el usuario)
    sky += mwCol * glow * 0.32 * (1.0 - 0.8 * dust) * moonDim;
    // nubecitas de estrellas dentro de la banda
    sky += stars(P, 2.0, 1.0 - 0.06 * band, 0.8, 0.35 * band) * moonDim;

    // estrellas en tres capas
    vec3 st = stars(P, 3.0, 0.993, 0.9, 0.55) + stars(P + 37.0, 7.0, 0.975, 1.3, 0.9) + stars(P + 91.0, 26.0, 0.82, 1.7, 1.3);
    sky += st * moonDim * (1.0 - smoothstep(330.0, 450.0, P.y));

    // nubes finas que la luna ilumina por el borde
    vec2 q = P / vec2(300.0, 70.0) + vec2(5.0, 2.0);
    float n = fbm(q + 0.6 * vec2(fbm(q * 1.7), fbm(q * 1.7 + 4.0)));
    float cl = smoothstep(0.56, 0.86, n) * smoothstep(20.0, 140.0, P.y) * (1.0 - smoothstep(250.0, 340.0, P.y));
    vec3 cloudCol = mix(vec3(0.04, 0.07, 0.14), vec3(0.45, 0.55, 0.75), 0.15 + 0.85 * exp(-de / 220.0));

    // la luna
    vec2 m = (P - MOON) / MOON_R;
    float mr = length(m);
    // bruma del horizonte: la parte de abajo de la luna se pierde en ella (se ve lejana)
    float haze = smoothstep(150.0, 430.0, P.y);
    if (mr < 1.0) {
        // Esfera de cristal lejana, como la de la referencia del usuario: de la foto solo
        // se toma el dibujo de los mares, suave y con poco contraste, en los azules del cielo.
        float L = luma(texture(moon, vec2(0.5 + m.x * 0.438, 0.5 + m.y * 0.461)).rgb);
        float detail = clamp(mix(0.42, L, 1.05) + 0.05, 0.0, 1.0);
        vec3 mc = mix(vec3(0.2, 0.32, 0.52), vec3(0.82, 0.9, 1.0), detail);
        float z = sqrt(1.0 - mr * mr);
        // translúcida: más opaca en el centro, deja ver el cielo y las estrellas hacia el borde
        float body = 0.72 * pow(z, 0.5) * (1.0 - 0.75 * haze);
        body *= smoothstep(1.0, 0.86, mr);                  // borde que se funde, sin anillo
        vec3 inside = mix(sky, mc, body);
        // filo de cristal (fresnel) cian y un brillo grande arriba a la izquierda
        inside += vec3(0.3, 0.6, 0.95) * pow(1.0 - z, 3.0) * 0.18 * (1.0 - 0.5 * haze);   // filo muy leve, sin aura
        float spec = smoothstep(1.0, 0.0, length((m - vec2(-0.38, -0.46)) / vec2(0.42, 0.26)));
        inside += vec3(0.75, 0.88, 1.0) * spec * spec * 0.22;
        // reflejo en el lado de abajo (la luz de la ciudad en el cristal)
        inside += vec3(0.35, 0.3, 0.25) * smoothstep(0.55, 0.95, m.y) * smoothstep(0.6, 1.0, mr) * 0.25;
        sky = mix(sky, inside, smoothstep(1.0, 0.985, mr));
    }
    // y la bruma misma, azulada, encima de todo el cielo bajo
    sky = mix(sky, vec3(0.06, 0.12, 0.22), 0.25 * haze);
    // las nubes pasan por delante de la luna
    sky = mix(sky, cloudCol, cl * 0.55 * (1.0 - smoothstep(1.0, 0.99, mr)) + cl * 0.25 * smoothstep(1.0, 0.99, mr));

    // el cielo nuevo va donde la foto tenía cielo; en los edificios, la foto
    vec3 col = mix(c, sky, skyM);
    float skyOut = skyM;
    // la ciudad recibe un poco de luz de luna fría
    col += vec3(0.02, 0.035, 0.06) * (1.0 - skyM);

    // ---------- Lomas y árbol (pradera.jpg pasada a noche) ----------
    // a los lados, la foto en espejo (sin escalón). HILL_O.x deja el espejo de la izquierda
    // justo antes de la copa del árbol (x < 0.25 de la foto)
    vec2 h = (P - HILL_O) / HILL_S;
    if (h.x < 0.0) h.x = -h.x;
    if (h.x > 1.0) h.x = 2.0 - h.x;
    h.y = min(h.y, HILL_END - 0.004);
    if (h.y > 0.25) {
        float hs = skyAt(h);
        if (hs < 0.99) {
            vec3 gc = texture(grass, h).rgb;
            float L = luma(gc);
            vec3 night = gc * vec3(0.32, 0.46, 0.6) * 0.62;
            night = mix(vec3(L) * vec3(0.22, 0.36, 0.58) * 0.55, night, 0.62);
            night += vec3(0.16, 0.28, 0.34) * pow(L, 3.2) * 0.9;
            // filo de luz de luna: el cielo está justo encima
            float above = skyAt(h - vec2(0.0, 2.5 / HILL_S.y)) + skyAt(h - vec2(0.0, 5.0 / HILL_S.y));
            night += vec3(0.4, 0.55, 0.75) * 0.22 * min(above, 1.0);
            // la luz de la ciudad, detrás, tiñe las crestas de un poco de cálido
            night += vec3(0.1, 0.07, 0.04) * 0.4 * min(above, 1.0);
            // a lo lejos más bruma; cerca de la orilla, más oscuro
            night = mix(night, vec3(0.03, 0.06, 0.12), 0.3 * (1.0 - smoothstep(0.45, 0.6, h.y)));
            night *= mix(1.0, 0.7, smoothstep(0.7, HILL_END, h.y));
            col = mix(col, night, 1.0 - hs);
            skyOut *= hs;
        }
    }
    if (part > 0.5) { fragColor = vec4(skyOut, skyOut, skyOut, 1.0) * qt_Opacity; return; }
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
