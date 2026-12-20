#version 440
// HISTORIAL DE AVISOS (NotifMeadow.qml): el paisaje quieto, pintado una sola vez.
// Con las mismas fotos del bloqueo y la pradera: cielo con estrellas y un planeta con anillos, la ciudad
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

const vec2 CITY_S = vec2(470.0, 328.6);     // ciudad.jpg (2400x1678)
const vec2 CITY_O = vec2(-2.0, 72.0);       // izquierda, y altura sobre el suelo de su orilla
const vec2 HILL_S = vec2(640.0, 360.0);     // pradera.jpg (16:9)
const float HILL_X = -142.0;                // el árbol queda a la izquierda
const float HILL_END = 0.785;               // en la foto, donde empieza su lago
// El mundo: grande y fantástico, con anillos (pedido por el usuario; la luna real le sobraba)
const vec2 WORLD = vec2(300.0, 236.0);
const float WORLD_R = 74.0;
const float TILT = 0.36;                    // inclinación de los anillos
const float FLAT = 0.27;                    // lo tumbados que se ven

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
vec4 over(vec4 a, vec4 b) {                 // b encima de a (sin premultiplicar)
    float o = b.a + a.a * (1.0 - b.a);
    return o > 0.0 ? vec4((b.rgb * b.a + a.rgb * a.a * (1.0 - b.a)) / o, o) : vec4(0.0);
}
vec4 world(vec2 P) {
    vec2 p = P - WORLD;
    float cs = cos(TILT), sn = sin(TILT);
    vec2 q = vec2(p.x * cs + p.y * sn, -p.x * sn + p.y * cs) / WORLD_R;    // ejes del planeta
    float r = length(q);
    vec2 toSun = normalize(vec2(-0.62, 0.60));

    // ---- Anillos: bandas de cristal de turquesa a lila, con huecos ----
    float rr = length(vec2(q.x, q.y / FLAT));
    float k = (rr - 1.28) / (2.12 - 1.28);
    vec4 ring = vec4(0.0);
    if (k > 0.0 && k < 1.0) {
        float bands = 0.55 + 0.25 * sin(k * 34.0) + 0.20 * sin(k * 71.0 + 1.0) + 0.16 * (noise(vec2(k * 60.0, 2.0)) - 0.5);
        float gap = 1.0 - 0.88 * smoothstep(0.030, 0.012, abs(k - 0.60)) - 0.5 * smoothstep(0.016, 0.006, abs(k - 0.84));
        vec3 rc = mix(vec3(0.50, 0.95, 0.98), vec3(0.80, 0.66, 1.00), smoothstep(0.1, 0.8, k));
        rc = mix(rc, vec3(1.0, 0.84, 0.90), smoothstep(0.75, 1.0, k));
        float shadow = smoothstep(0.80, 1.06, length(vec2(dot(q, vec2(toSun.y, -toSun.x)), min(dot(q, toSun), 0.0) * 0.35)));
        float side = 0.62 + 0.38 * smoothstep(1.6, -1.8, q.x);
        float a = clamp(bands, 0.12, 1.0) * gap * smoothstep(0.0, 0.05, k) * smoothstep(1.0, 0.93, k) * 0.86;
        ring = vec4(rc * side * mix(0.20, 1.12, shadow), a);
    }

    // ---- Esfera ----
    float aa = 1.2 / WORLD_R;
    vec4 ball = vec4(0.0);
    if (r < 1.0 + aa) {
        float z = sqrt(max(1.0 - r * r, 0.0));
        // corrientes de nubes: bandas que se ondulan, curvadas como la superficie
        float lat = q.y * 0.96 + z * 0.27 * 0.9;
        float lon = q.x / max(sqrt(1.0 - min(lat * lat, 0.96)), 0.2);
        float swirl = noise(vec2(lon * 2.6 + 4.0, lat * 7.0)) * 0.6 + noise(vec2(lon * 6.0, lat * 17.0 + 3.0)) * 0.4;
        float l = lat + (swirl - 0.5) * 0.17;
        float b1 = 0.5 + 0.5 * sin(l * 11.0 + 0.6);
        float b2 = 0.5 + 0.5 * sin(l * 24.0 + 2.0);
        vec3 c = mix(vec3(0.05, 0.40, 0.62), vec3(0.16, 0.80, 0.86), b1);
        c = mix(c, vec3(0.60, 0.48, 0.94), smoothstep(0.05, -0.75, l) * 0.80);
        c = mix(c, vec3(0.84, 0.98, 0.96), smoothstep(0.62, 1.0, b2 * 0.6 + swirl * 0.6) * 0.46 * smoothstep(0.86, 0.62, abs(lat)));
        float eye = length(vec2((lon + 0.28) * 0.75, (lat + 0.26) * 1.9));          // una tormenta
        c = mix(c, mix(vec3(1.0, 0.82, 0.90), vec3(0.74, 0.50, 0.88), smoothstep(0.0, 0.20, eye)), smoothstep(0.235, 0.19, eye) * 0.72);

        float sun = dot(vec3(q, z), normalize(vec3(toSun * 0.9, 0.62)));
        c *= mix(0.07, 1.16, smoothstep(-0.28, 0.85, sun));
        // sombra de los anillos sobre el planeta
        float sh = length(vec2(q.x, (q.y - 0.20) / FLAT));
        c *= 1.0 - 0.42 * smoothstep(1.26, 1.36, sh) * smoothstep(2.1, 1.9, sh) * step(q.y, 0.35) * smoothstep(0.0, 0.4, sun);
        // atmósfera en el canto y brillo de cristal, como las esferas Aero
        float rim = pow(1.0 - z, 2.6);
        c += mix(vec3(0.22, 0.30, 0.85), vec3(0.45, 1.0, 1.0), smoothstep(-0.4, 0.6, sun)) * rim * (0.28 + 0.75 * smoothstep(-0.5, 0.7, sun));
        float gl = smoothstep(1.0, 0.0, length((p / WORLD_R - vec2(-0.34, 0.50)) / vec2(0.46, 0.26)));
        c += vec3(0.92, 1.0, 1.0) * gl * gl * 0.52;
        float low = smoothstep(0.72, 0.96, r) * smoothstep(0.15, 0.95, dot(normalize(p + 1e-4), vec2(0.50, -0.86)));
        c += vec3(0.50, 0.42, 1.0) * low * 0.34;
        ball = vec4(min(c, vec3(1.0)), smoothstep(1.0 + aa * 0.5, 1.0 - aa * 0.5, r));
    }
    // halo corto de atmósfera
    float halo = r > 1.0 ? exp(-(r - 1.0) * 13.0) * 0.40 * smoothstep(-1.3, 0.7, dot(q, toSun)) : 0.0;
    vec4 air = vec4(0.35, 0.86, 1.0, halo);

    // media vuelta de anillo por detrás y media por delante
    vec4 o = q.y > 0.0 ? over(over(ring, air), ball) : over(over(air, ball), ring);

    // dos lunitas de cristal
    for (int i = 0; i < 2; i++) {
        vec2 at = i == 0 ? vec2(-124.0, 34.0) : vec2(92.0, 66.0);
        float mr = i == 0 ? 8.5 : 5.0;
        vec2 m = (p - at) / mr;
        float d = length(m);
        if (d < 1.2) {
            float mz = sqrt(max(1.0 - d * d, 0.0));
            vec3 mc = mix(vec3(0.08, 0.10, 0.26), i == 0 ? vec3(0.92, 0.78, 1.0) : vec3(0.70, 1.0, 0.94), smoothstep(-0.25, 0.9, dot(vec3(m, mz), normalize(vec3(toSun, 0.5)))));
            mc += smoothstep(0.5, 0.0, length(m - vec2(-0.32, 0.40))) * 0.5;
            o = over(o, vec4(min(mc, vec3(1.0)), smoothstep(1.0 + 0.6 / mr, 1.0 - 0.6 / mr, d)));
        }
    }
    return o;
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

    float calm = 0.0;      // 1 = aquí nada titila (planeta y lomas)
    // ---- Cielo: casi negro arriba (ahí van los textos), azul cálido junto a la ciudad ----
    float h = P.y / 360.0;
    vec3 col = mix(vec3(0.085, 0.120, 0.175), vec3(0.014, 0.030, 0.066), smoothstep(0.18, 0.95, h));
    col += vec3(0.34, 0.17, 0.06) * exp(-max(P.y - 70.0, 0.0) / 62.0) * 0.62;  // resplandor de las calles
    float st = stars(P, 5.0, 0.972, 0.9) * 0.8 + stars(P + 31.0, 17.0, 0.80, 1.25);
    col += vec3(0.86, 0.92, 1.0) * st * smoothstep(130.0, 250.0, P.y);
    float cloud = smoothstep(0.50, 0.82, noise(P * vec2(0.010, 0.034) + 3.0) * 0.65 + noise(P * vec2(0.026, 0.080)) * 0.35);
    col += vec3(0.070, 0.085, 0.110) * cloud * smoothstep(110.0, 200.0, P.y);

    // nebulosa suave alrededor del planeta
    vec2 w = P - WORLD;
    float neb = noise(P * 0.011 + 8.0) * 0.6 + noise(P * 0.027) * 0.4;
    col += (vec3(0.10, 0.06, 0.20) * neb + vec3(0.00, 0.09, 0.12) * (1.0 - neb)) * exp(-dot(w, w) / 26000.0) * 1.1;

    vec4 pl = world(P);
    col = mix(col, pl.rgb, pl.a);
    calm = max(calm, pl.a);

    // ---- Ciudad ----
    vec2 u = vec2((P.x - CITY_O.x) / CITY_S.x, 0.688 - (P.y - CITY_O.y) / CITY_S.y);
    if (u.x < 0.0) u.x = -u.x;
    if (u.y > 0.10 && u.y < 0.70) {
        vec3 c = texture(city, u).rgb;
        float sky = smoothstep(0.025, 0.08, c.b - c.r) * (1.0 - smoothstep(0.18, 0.3, luma(c))) * (1.0 - smoothstep(0.6, 0.66, u.y));
        col = mix(c * 1.32 + vec3(0.016, 0.022, 0.034), col, sky);
        calm *= sky;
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
            calm = max(calm, 1.0 - s);
        }
    }
    fragColor = vec4(col, 1.0 - 0.5 * calm);      // el alfa le dice a notifglass.frag dónde titilar
}
