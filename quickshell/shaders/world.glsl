// Planeta con anillos del historial de avisos: lo incluye notifscene.frag. Al tocarlo,
// compilar ese shader.
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
const float TILT = 0.36;                    // inclinación de los anillos
const float FLAT = 0.27;                    // lo tumbados que se ven

vec4 over(vec4 a, vec4 b) {                 // b encima de a (sin premultiplicar)
    float o = b.a + a.a * (1.0 - b.a);
    return o > 0.0 ? vec4((b.rgb * b.a + a.rgb * a.a * (1.0 - b.a)) / o, o) : vec4(0.0);
}
// p = desde su centro (y hacia arriba), R = radio, en px. Devuelve color sin premultiplicar y alfa.
vec4 world(vec2 p, float R) {
    float cs = cos(TILT), sn = sin(TILT);
    vec2 q = vec2(p.x * cs + p.y * sn, -p.x * sn + p.y * cs) / R;    // ejes del planeta
    float r = length(q);
    vec2 toSun = normalize(vec2(-0.62, 0.60));

    // ---- Anillos: bandas de cristal de turquesa a lila, con huecos ----
    float rr = length(vec2(q.x, q.y / FLAT));
    float k = (rr - 1.28) / (2.12 - 1.28);
    vec4 ring = vec4(0.0);
    if (k > 0.0 && k < 1.0) {
        float bands = 0.55 + 0.25 * sin(k * 34.0) + 0.20 * sin(k * 71.0 + 1.0) + 0.16 * (noise(vec2(k * 60.0, 2.0)) - 0.5);
        bands = mix(0.78, bands, smoothstep(22.0, 55.0, R));      // en pequeño, sin rayas finas: harían ruido
        float gap = 1.0 - 0.88 * smoothstep(0.030, 0.012, abs(k - 0.60)) - 0.5 * smoothstep(0.016, 0.006, abs(k - 0.84));
        vec3 rc = mix(vec3(0.50, 0.95, 0.98), vec3(0.80, 0.66, 1.00), smoothstep(0.1, 0.8, k));
        rc = mix(rc, vec3(1.0, 0.84, 0.90), smoothstep(0.75, 1.0, k));
        float shadow = smoothstep(0.80, 1.06, length(vec2(dot(q, vec2(toSun.y, -toSun.x)), min(dot(q, toSun), 0.0) * 0.35)));
        float side = 0.62 + 0.38 * smoothstep(1.6, -1.8, q.x);
        float a = clamp(bands, 0.12, 1.0) * gap * smoothstep(0.0, 0.05, k) * smoothstep(1.0, 0.93, k) * 0.86;
        ring = vec4(rc * side * mix(0.20, 1.12, shadow), a);
    }

    // ---- Esfera ----
    float aa = 1.2 / R;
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
        float gl = smoothstep(1.0, 0.0, length((p / R - vec2(-0.34, 0.50)) / vec2(0.46, 0.26)));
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
        vec2 at = (i == 0 ? vec2(-1.68, 0.46) : vec2(1.24, 0.89)) * R;
        float mr = (i == 0 ? 0.115 : 0.068) * R;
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
