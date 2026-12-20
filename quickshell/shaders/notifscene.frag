#version 440
// HISTORIAL DE AVISOS (NotifMeadow.qml): el paisaje quieto, pintado una sola vez.
// Con las mismas fotos del bloqueo y la pradera: cielo con estrellas y luna, la ciudad
// (ciudad.jpg) y delante las lomas con su árbol (pradera.jpg) pasadas a noche.
// part 1 = solo la loma de delante, que sobresale de la cúpula y la "planta" en el suelo.
// Se mide desde abajo a la izquierda, en px: así sirve para cualquier alto.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
    vec2 size;
};
layout(binding = 1) uniform sampler2D city;
layout(binding = 2) uniform sampler2D grass;
layout(binding = 3) uniform sampler2D moon;

const vec2 CITY_S = vec2(470.0, 328.6);     // ciudad.jpg (2400x1678)
const vec2 CITY_O = vec2(-2.0, 72.0);       // izquierda, y altura sobre el suelo de su orilla
const vec2 HILL_S = vec2(640.0, 360.0);     // pradera.jpg (16:9)
const float HILL_X = -142.0;                // el árbol queda a la izquierda
const float HILL_END = 0.785;               // en la foto, donde empieza su lago
const vec2 MOON = vec2(352.0, 262.0);       // si se mueve, también en notifglass.frag
const float MOON_R = 25.0;

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float stars(vec2 P, float cell, float prob, float r) {
    vec2 c = floor(P / cell);
    if (hash(c + cell) < prob) return 0.0;
    vec2 at = vec2(hash(c + 1.3), hash(c + 2.7)) * 0.7 + 0.15;
    return smoothstep(r, 0.0, length(fract(P / cell) - at) * cell) * (0.35 + 0.65 * hash(c + 5.1));
}
// ¿Es cielo este punto de la foto de la pradera? (como en lockscene.frag)
float skyAt(vec2 uv) {
    vec3 c = texture(grass, uv).rgb;
    float m = max(smoothstep(0.0, 0.045, c.b - c.g), smoothstep(0.74, 0.8, luma(c)) * step(c.g, c.b + 0.02));
    return m * (1.0 - smoothstep(0.58, 0.62, uv.y));
}
vec3 toNight(vec3 g) {
    float L = luma(g);
    vec3 n = mix(vec3(L) * vec3(0.20, 0.36, 0.44), g * vec3(0.42, 0.60, 0.50), 0.68) * 0.72;
    return n + vec3(0.16, 0.30, 0.26) * pow(L, 3.0);
}

void main() {
    vec2 P = vec2(qt_TexCoord0.x * size.x, (1.0 - qt_TexCoord0.y) * size.y);   // y hacia arriba

    if (part > 0.5) {
        // ---- Loma de delante: hierba de cerca, con el canto irregular y luz de luna ----
        float k = (P.x / size.x - 0.5) * 2.0;
        float crest = (size.y - 14.0) * (1.0 - pow(abs(k), 1.9)) * (0.86 + 0.14 * sin(P.x * 0.016 + 0.8));
        float blade = noise(vec2(P.x * 0.9, 1.0)) * 5.0 + noise(vec2(P.x * 2.3, 7.0)) * 3.5;
        float d = crest + blade * smoothstep(1.0, 0.8, abs(k)) - P.y;
        if (d <= 0.0) { fragColor = vec4(0.0); return; }
        vec2 uv = vec2(0.10 + P.x / 1500.0, 0.765 - P.y / 840.0);
        vec3 c = toNight(texture(grass, uv).rgb);
        c *= 0.82 + 0.36 * noise(P * vec2(1.1, 0.35));                 // briznas
        c += vec3(0.30, 0.46, 0.40) * exp(-d / 3.5) * 0.45;            // filo de luna
        c *= mix(0.55, 1.0, smoothstep(0.0, 34.0, P.y));
        fragColor = vec4(c, 1.0) * smoothstep(0.0, 1.2, d) * qt_Opacity;
        return;
    }

    // ---- Cielo: casi negro arriba (ahí van los textos), azul cálido junto a la ciudad ----
    float h = P.y / 360.0;
    vec3 col = mix(vec3(0.085, 0.120, 0.175), vec3(0.014, 0.030, 0.066), smoothstep(0.18, 0.95, h));
    col += vec3(0.34, 0.17, 0.06) * exp(-max(P.y - 70.0, 0.0) / 62.0) * 0.62;  // resplandor de las calles
    float st = stars(P, 5.0, 0.972, 0.9) * 0.8 + stars(P + 31.0, 17.0, 0.80, 1.25);
    col += vec3(0.86, 0.92, 1.0) * st * smoothstep(130.0, 250.0, P.y);
    float cloud = smoothstep(0.50, 0.82, noise(P * vec2(0.010, 0.034) + 3.0) * 0.65 + noise(P * vec2(0.026, 0.080)) * 0.35);
    col += vec3(0.070, 0.085, 0.110) * cloud * smoothstep(110.0, 200.0, P.y);

    // luna: suave y sin halo, como la del bloqueo
    vec2 m = (P - MOON) / MOON_R;
    float mr = length(m);
    if (mr < 1.05) {
        float L = luma(texture(moon, vec2(0.5 + m.x * 0.438, 0.5 - m.y * 0.461)).rgb);
        // poco contraste, translúcida y con el borde y la parte de abajo fundidos en el cielo:
        // que no parezca una foto pegada (lo pidió el usuario en la del bloqueo)
        vec3 mc = mix(vec3(0.34, 0.46, 0.62), vec3(0.84, 0.91, 0.98), clamp(mix(0.5, L, 0.75) * 1.1, 0.0, 1.0));
        float body = pow(sqrt(max(1.0 - mr * mr, 0.0)), 0.55) * mix(0.42, 0.86, smoothstep(-0.9, 0.6, m.y));
        col = mix(col, mc, body);
    }

    // ---- Ciudad ----
    vec2 u = vec2((P.x - CITY_O.x) / CITY_S.x, 0.688 - (P.y - CITY_O.y) / CITY_S.y);
    if (u.x < 0.0) u.x = -u.x;
    if (u.y > 0.10 && u.y < 0.70) {
        vec3 c = texture(city, u).rgb;
        float sky = smoothstep(0.025, 0.08, c.b - c.r) * (1.0 - smoothstep(0.18, 0.3, luma(c))) * (1.0 - smoothstep(0.6, 0.66, u.y));
        col = mix(c * 1.32 + vec3(0.016, 0.022, 0.034), col, sky);
    }

    // ---- Lomas y árbol ----
    vec2 g = vec2((P.x - HILL_X) / HILL_S.x, HILL_END - P.y / HILL_S.y);
    if (g.x > 1.0) g.x = 2.0 - g.x;
    if (g.y > 0.25) {
        float s = skyAt(g);
        if (s < 0.99) {
            vec3 n = toNight(texture(grass, g).rgb);
            float up = min(skyAt(g - vec2(0.0, 0.006)) + skyAt(g - vec2(0.0, 0.012)), 1.0);
            n += (vec3(0.16, 0.26, 0.25) + vec3(0.14, 0.07, 0.02)) * up * 0.55;   // luna y ciudad en la cresta
            n *= mix(1.0, 0.72, smoothstep(0.66, HILL_END, g.y));
            col = mix(col, n, 1.0 - s);
        }
    }
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
