#version 440
// PECERA DE CRISTAL ROTA del bloqueo (LockFront.qml): foto real (assets/bloqueo/pecera.png,
// pedida por el usuario en vez del globo dibujado), pasada a noche.
// - La foto tiene el cristal blanco por dentro: lo claro y sin color se vuelve transparente
//   (queda el cristal: sus bordes y reflejos) y el pez y la planta se ven a través.
// - Agua por dentro hasta `level` (px de pantalla desde el centro, hacia abajo): la pecera
//   va inclinada (`tilt`), así que la línea del agua se calcula en horizontal de pantalla.
// - El hombro derecho está roto (dientes de cristal); por ahí sale el chorro.
// beat: la música mueve el agua; flood: al desbloquear el agua la llena.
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
};
layout(binding = 1) uniform sampler2D source;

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
    // cristal: lo más claro desaparece; quedan las sombras del borde y las líneas, en azul luna
    float gA = (1.0 - smoothstep(0.62, 0.95, lum)) * 0.95 + 0.12;
    vec3 gC = mix(vec3(0.45, 0.62, 0.8), vec3(0.85, 0.93, 1.0), smoothstep(0.3, 0.8, lum)) * 0.75;
    vec3 col = mix(c.rgb * vec3(0.72, 0.76, 0.86), gC, glass);
    float alpha = a * mix(1.0, gA, glass);

    // el agua de dentro
    vec2 p = (uv - 0.5) * size;
    float ys = p.x * sin(tilt) + p.y * cos(tilt);
    float xs = p.x * cos(tilt) - p.y * sin(tilt);
    float wl = level + (2.0 + 4.0 * beat) * sin(xs * 0.06 + time * 2.2) + 1.2 * sin(xs * 0.13 - time * 3.0);
    wl = mix(wl, -size.y, flood);
    float inside = step(0.5, c.a) * step(0.1, uv.y) * smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x);
    if (ys > wl && inside > 0.0 && a > 0.0) {
        float d = clamp((ys - wl) / size.y, 0.0, 1.0);
        vec3 w = mix(vec3(0.16, 0.42, 0.62), vec3(0.03, 0.14, 0.3), d);
        float ca = noise(p * 0.08 + vec2(time * 0.5, -time * 0.3)) * noise(p * 0.13 - vec2(time * 0.2, 0.0));
        w += vec3(0.35, 0.6, 0.8) * smoothstep(0.3, 0.65, ca) * 0.25 * (1.0 - d);
        float wa = 0.5 * glass + 0.25;                          // el pez se ve a través del agua
        col = mix(col, w, wa);
        alpha = max(alpha, 0.55);
        float surf = smoothstep(2.2, 0.0, ys - wl);
        col = mix(col, vec3(0.75, 0.9, 1.0), surf * 0.8);
    }
    // canto del cristal roto
    col = mix(col, vec3(0.8, 0.92, 1.0), edge * 0.8);
    alpha = max(alpha, edge * 0.7 * a + edge * 0.5 * step(0.04, c.a));

    fragColor = vec4(col * alpha, alpha) * qt_Opacity;
}
