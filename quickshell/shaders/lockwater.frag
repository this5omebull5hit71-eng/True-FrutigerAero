#version 440
// BLOQUEO: EL AGUA (LockScene.qml), la parte que se mueve. Cubre de y = TOP hasta abajo.
// Como en la referencia del usuario, el agua se ve "cortada", como en un acuario:
// - una franja de superficie vista desde arriba (refleja la orilla y brilla con la luna);
// - la línea del corte, que ondula, con su filo de luz (el menisco);
// - debajo, el agua por dentro: foto real (assets/bloqueo/agua.jpg) pasada a noche, que se
//   mece, con rayos de luna que se mueven, cáusticas y burbujas que suben.
// Medidas en px de una pantalla de 1366x768.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float topY;         // y (px) donde empieza este rectángulo
};
layout(binding = 1) uniform sampler2D still;   // lo quieto (lockscene.frag), para los reflejos
layout(binding = 2) uniform sampler2D water;   // agua.jpg

const float SHORE = 522.0;    // donde la hierba toca el agua
const float CUT = 550.0;      // línea del corte (media)
const float MOON_X = 1172.0;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float mirror1(float v) { float f = mod(v, 2.0); return f > 1.0 ? 2.0 - f : f; }

float shoreY(float x) { return SHORE + 1.8 * sin(x * 0.013 + time * 0.9) + 1.2 * sin(x * 0.031 - time * 1.4); }
float cutY(float x) {
    return CUT + 4.0 * sin(x * 0.009 - time * 1.1) + 2.2 * sin(x * 0.023 + time * 1.7) + 1.0 * sin(x * 0.051 - time * 2.6);
}

void main() {
    vec2 P = vec2(qt_TexCoord0.x * 1366.0, topY + qt_TexCoord0.y * (768.0 - topY));
    float sy = shoreY(P.x);
    if (P.y < sy - 1.0) { fragColor = vec4(0.0); return; }
    float cy = cutY(P.x);
    vec3 col;

    if (P.y < cy) {
        // ---------- Superficie vista desde arriba ----------
        float d = P.y - sy;
        float w = noise(vec2(P.x * 0.03 + time * 0.4, P.y * 0.6 - time * 1.6)) - 0.5;
        // reflejo de la orilla (espejo respecto a la línea de la orilla), movido por las ondas
        vec2 r = vec2(P.x + w * 10.0, sy - d * 1.6 - 2.0 + w * 3.0);
        vec3 refl = texture(still, r / vec2(1366.0, 768.0)).rgb;
        col = mix(vec3(0.01, 0.04, 0.09), refl, 0.55) + vec3(0.02, 0.06, 0.1) * (1.0 + w);
        // chispas de luna en las crestas
        float crest = smoothstep(0.25, 0.45, w + 0.15 * noise(vec2(P.x * 0.3, P.y - time * 4.0)));
        col += vec3(0.6, 0.75, 1.0) * crest * (0.08 + 0.9 * exp(-abs(P.x - MOON_X) / 60.0));
        // más oscuro justo antes del corte (se ve el grosor del agua)
        col *= 1.0 - 0.35 * smoothstep(cy - 8.0, cy, P.y);
    } else {
        // ---------- Por dentro ----------
        float depth = clamp((P.y - cy) / (768.0 - CUT), 0.0, 1.0);
        float near = 1.0 - depth;
        // la foto: arriba la cara de abajo de las olas, que se desliza y se mece
        vec2 a = vec2(P.x / 1366.0, 0.02 + depth * 0.8);
        a.x += 0.012 * sin(time * 0.25) * near + 0.006 * sin(a.y * 30.0 + time * 1.3) * near;
        a.y += 0.006 * sin(a.x * 25.0 + time * 1.1) * near;
        a.x = mirror1(a.x + time * 0.003 * near);
        vec3 c = texture(water, a).rgb;
        // de noche: más oscuro y frío, pero sigue siendo el agua turquesa del Aero
        col = c * vec3(0.42, 0.62, 0.78) * 0.85;
        col *= mix(1.0, 0.45, pow(depth, 1.2));

        // rayos de luna, inclinados desde la luna (arriba a la derecha), que se mueven
        float xr = P.x + (P.y - CUT) * 0.42;
        float ray = pow(noise(vec2(xr * 0.011, time * 0.12)), 3.0) + 0.6 * pow(noise(vec2(xr * 0.025 + 7.0, time * 0.2)), 4.0);
        col += vec3(0.25, 0.55, 0.7) * ray * 0.35 * near * near;

        // cáusticas cerca del corte
        float k = noise(P * vec2(0.09, 0.14) + vec2(time * 0.5, 0.0)) + noise(P * vec2(0.15, 0.22) - vec2(0.0, time * 0.6));
        col += vec3(0.4, 0.75, 0.9) * pow(1.0 - abs(k - 1.0), 14.0) * 0.12 * pow(near, 4.0);

        // burbujas que suben, en columnas
        for (int l = 0; l < 2; l++) {
            float cw = l == 0 ? 47.0 : 83.0;
            float id = floor(P.x / cw);
            if (hash2(vec2(id, float(l))) < 0.55) continue;
            float rad = (l == 0 ? 1.6 : 3.2) + 1.5 * hash2(vec2(id, 4.0 + float(l)));
            float span = 768.0 - CUT + 40.0;
            float by = 768.0 + 20.0 - mod(time * (22.0 + 25.0 * hash2(vec2(id, 9.0))) + hash2(vec2(id, 2.0)) * span, span);
            float bx = (id + 0.5) * cw + 6.0 * sin(time * 2.0 + id) + (hash2(vec2(id, 3.0)) - 0.5) * cw * 0.5;
            float dd = length(P - vec2(bx, by)) / rad;
            if (by > cy + rad) {
                col += vec3(0.6, 0.85, 1.0) * (smoothstep(1.0, 0.75, dd) * smoothstep(0.45, 0.85, dd) * 0.6
                     + smoothstep(0.45, 0.0, length(P - vec2(bx - rad * 0.35, by - rad * 0.35)) / rad) * 0.8);
            }
        }

        // el corte: filo de luz (menisco) y una sombra fina debajo
        float e = P.y - cy;
        col += vec3(0.55, 0.9, 1.0) * (exp(-e / 1.2) * 0.9 + exp(-e / 7.0) * 0.18);
    }

    float alpha = smoothstep(sy - 1.0, sy + 1.0, P.y);
    fragColor = vec4(col * alpha, alpha) * qt_Opacity;
}
