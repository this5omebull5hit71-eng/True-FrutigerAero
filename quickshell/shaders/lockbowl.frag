#version 440
// PECERA DE CRISTAL ROTA del bloqueo (LockFront.qml): foto real (assets/bloqueo/pecera.png,
// pedida por el usuario en vez del globo dibujado), pasada a noche.
// - La foto tiene el cristal blanco por dentro: lo claro y sin color se vuelve transparente
//   (queda el cristal: sus bordes y reflejos) y el pez y la planta se ven a través.
// - Agua por dentro hasta `level` (px de pantalla desde el centro, hacia abajo): la pecera
//   va inclinada (`tilt`), así que la línea del agua se calcula en horizontal de pantalla.
// - El hombro derecho está roto (dientes de cristal); por ahí sale el chorro.
// beat: la música mueve el agua; flood: al desbloquear el agua la llena.
// - Más real (lo pidió el usuario: "muy simple"): el cristal hace de lente y enseña el fondo
//   de detrás (la ciudad) invertido y aumentado; el agua de dentro es la foto real del agua,
//   con la ciudad refractada, cáusticas y burbujitas que suben.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float beat;
    float flood;
    float tilt;          // radianes, a favor del reloj
    float level;         // px
    vec2 size;           // px del cuadro
    vec2 center;         // px: centro de la pecera en la pantalla
    vec2 screen;         // px: tamaño de la pantalla
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D still;     // el fondo quieto (LockScene): se ve refractado
layout(binding = 3) uniform sampler2D water;     // foto real del agua (agua.jpg)

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }

// borde roto: por encima de esta línea (en la foto) no hay cristal, del centro de la boca
// hacia el hombro derecho
float brokenV(float u) {
    float k = smoothstep(0.5, 0.93, u);
    return 0.02 + 0.36 * k + (0.05 + 0.05 * k) * tri(u * 13.0 + 0.3) + 0.02 * tri(u * 37.0);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 c = texture(source, uv);
    float a = c.a;
    if (uv.x > 0.5 && uv.y < brokenV(uv.x)) a = 0.0;
    float edge = smoothstep(0.012, 0.0, abs(uv.y - brokenV(uv.x))) * step(0.52, uv.x) * step(0.04, c.a);

    float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
    float glass = (1.0 - smoothstep(0.08, 0.2, sat));            // cristal (gris) o pez/planta (color)

    // dónde está este punto en la pantalla (la pecera va girada) y qué se ve a través
    vec2 p = (uv - 0.5) * size;
    vec2 ps = vec2(p.x * cos(tilt) - p.y * sin(tilt), p.x * sin(tilt) + p.y * cos(tilt));
    float rr = length(p / (size * 0.5));
    vec2 lens = -ps * (0.55 + 0.25 * rr * rr);               // lente: invertido y aumentado
    vec3 refr = texture(still, (center + lens) / screen).rgb;
    float body = step(0.5, c.a) * step(0.0001, a);

    // el cristal: lo de detrás refractado, con las sombras y brillos de la foto encima
    vec3 direct = texture(still, (center + ps) / screen).rgb;          // lo de detrás, sin lente
    vec3 gcol = mix(refr, direct, 0.4) * vec3(0.78, 0.9, 1.05) + vec3(0.02, 0.05, 0.09);
    gcol *= mix(1.0, 0.35 + 0.8 * smoothstep(0.25, 0.95, lum), 0.7);
    gcol += vec3(0.85, 0.95, 1.0) * smoothstep(0.955, 1.0, lum) * 0.3;
    // filo de cristal (más claro hacia el borde) y un brillo grande arriba a la izquierda
    gcol += vec3(0.5, 0.8, 1.0) * smoothstep(0.7, 1.0, rr) * 0.35;
    gcol += vec3(1.0) * pow(smoothstep(0.28, 0.0, length((uv - vec2(0.3, 0.32)) / vec2(1.0, 0.6))), 2.0) * 0.45;
    vec3 col = mix(c.rgb * vec3(0.72, 0.76, 0.86), gcol, glass);
    float alpha = a * mix(1.0, mix(0.25, 1.0, body), glass);

    // el agua de dentro
    float ys = ps.y, xs = ps.x;
    float wl = level + (2.0 + 4.0 * beat) * sin(xs * 0.06 + time * 2.2) + 1.2 * sin(xs * 0.13 - time * 3.0);
    wl = mix(wl, -size.y, flood);
    float inside = step(0.5, c.a) * step(0.1, uv.y) * smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x);
    if (ys > wl && inside > 0.0 && a > 0.0) {
        float d = clamp((ys - wl) / size.y, 0.0, 1.0);
        vec2 wuv = vec2(0.5 + xs / size.x * 0.45 + 0.004 * sin(ys * 0.08 + time * 1.3), 0.35 + (ys - wl) / size.y * 0.45);
        vec3 w = texture(water, wuv).rgb * vec3(0.5, 0.72, 0.95) + vec3(0.0, 0.03, 0.07);
        w = mix(w, refr * vec3(0.35, 0.6, 0.85), 0.35);                // la ciudad, a través del agua
        w *= mix(1.1, 0.55, d);
        float ca = noise(p * 0.08 + vec2(time * 0.5, -time * 0.3)) * noise(p * 0.13 - vec2(time * 0.2, 0.0));
        w += vec3(0.35, 0.65, 0.85) * smoothstep(0.3, 0.65, ca) * 0.3 * (1.0 - d);
        col = mix(col, w, 0.62 * glass + 0.25 * (1.0 - glass));       // el pez se ve a través
        alpha = max(alpha, 0.9);
        // burbujitas que suben
        for (int i = 0; i < 6; i++) {
            float h = fract(sin(float(i) * 12.9898) * 43758.5453);
            float ph = fract(time * (0.18 + 0.12 * h) + h);
            vec2 bp = vec2((h - 0.5) * size.x * 0.6 + 3.0 * sin(time * 2.0 + float(i)), mix(size.y * 0.4, wl, ph));
            float br = 1.6 + 1.6 * h;
            float dd = length(vec2(xs, ys) - bp);
            float ring = smoothstep(br + 0.8, br, dd) - smoothstep(br - 0.3, br - 1.2, dd);
            col = mix(col, vec3(0.85, 0.96, 1.0), clamp(ring, 0.0, 1.0) * 0.75);
        }
        float surf = smoothstep(2.2, 0.0, ys - wl);
        col = mix(col, vec3(0.75, 0.92, 1.0), surf * 0.85);
    }
    // el cristal sigue delante del agua: filo claro y la sombra del fondo de la pecera
    col += vec3(0.5, 0.8, 1.0) * smoothstep(0.78, 1.0, rr) * 0.3 * body;
    col *= mix(1.0, 0.75, smoothstep(0.75, 0.98, uv.y) * body);
    // canto del cristal roto
    col = mix(col, vec3(0.8, 0.92, 1.0), edge * 0.8);
    alpha = max(alpha, edge * 0.7 * a + edge * 0.5 * step(0.04, c.a));

    fragColor = vec4(col * alpha, alpha) * qt_Opacity;
}
