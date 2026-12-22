#version 440
// LAGO ANIMADO (Meadow.qml): una capa de agua encima del lago de la foto.
// Refleja lo que hay encima (lomas, árbol, ciudad y cielo, leídos de las dos fotos
// quietas de la escena) movido por ondas que avanzan. Las ondas mezclan las de la
// foto real (desplazadas poco a poco) con ondas suaves inventadas.
// El camino de la luna centellea sobre las crestas.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float waterY;       // dónde empieza el agua (0..1 de la pantalla)
    float moonX;        // x del planeta (0..1)
    float dropT;        // segundos desde que cae la gota (negativo = no ha caído)
    vec2 dropAt;        // dónde cae (px de 1366x768)
};
layout(binding = 1) uniform sampler2D sky;
layout(binding = 2) uniform sampler2D ground;
layout(binding = 3) uniform sampler2D photo;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

// Altura de las ondas: alargadas a lo ancho, más juntas a lo lejos (arriba) y más
// grandes cerca; avanzan hacia quien mira. La foto real añade su textura de ondas, suavizada.
float waves(vec2 uv) {
    float d = uv.y - waterY;                         // 0 en la orilla
    float k = 1.0 / (0.12 + d * 4.5);                // perspectiva
    vec2 p = vec2(uv.x * 1366.0, uv.y * 768.0);
    float n = noise(vec2(p.x * 0.012 * k, p.y * 0.22 * k - time * 1.1)) * 0.55
            + noise(vec2(p.x * 0.03 * k + time * 0.3, p.y * 0.45 * k - time * 1.7)) * 0.3
            + noise(vec2(p.x * 0.07 * k - time * 0.4, p.y * 0.9 * k - time * 2.4)) * 0.15;
    vec2 f = vec2(fract(uv.x + time * 0.004), uv.y);
    float ph = luma(texture(photo, f).rgb + texture(photo, f + vec2(2.0 / 1366.0, 0.0)).rgb
                  + texture(photo, f + vec2(0.0, 2.0 / 768.0)).rgb) / 3.0;
    return 0.75 * n + 0.25 * ph;
}

// Ondas de la gota: un tren de anillos que se abre y se apaga (r = distancia sobre el agua)
float train(float r, float s, float amp) {
    if (s <= 0.0) return 0.0;
    float front = 165.0 * s, w = 20.0 + 75.0 * s;            // el tren se alarga al viajar
    float x = (r - front) / w;
    return amp * sin((r - front) * 0.20 / (1.0 + 0.5 * s)) * exp(-x * x * 2.2) / (1.0 + r / 130.0) * exp(-0.9 * s);
}
float rings(float r) {
    float hole = exp(-pow(r / (30.0 + 95.0 * sqrt(dropT)), 2.0) * 2.0) * smoothstep(0.0, 0.05, dropT) * smoothstep(0.34, 0.16, dropT);
    return train(r, dropT, 7.0) + train(r, dropT - 0.26, 4.5) + train(r, dropT - 0.87, 3.5) - 20.0 * hole;
}

vec3 scene(vec2 uv) {
    uv = clamp(uv, vec2(0.001), vec2(0.999));
    vec4 g = texture(ground, uv);
    return texture(sky, uv).rgb * (1.0 - g.a) + g.rgb;
}

void main() {
    vec2 uv = vec2(qt_TexCoord0.x, waterY + qt_TexCoord0.y * (1.0 - waterY));
    float d = uv.y - waterY;
    float h = waves(uv);
    float px = 1.0 / 768.0;
    float hy = (waves(uv + vec2(0.0, 2.0 * px)) - h) * 0.5;
    float hx = (waves(uv + vec2(2.0 / 1366.0, 0.0)) - h) * 0.5;

    // La gota: sus anillos inclinan el agua, así que tuercen el reflejo como las demás ondas
    float glint = 0.0;
    if (dropT > 0.0) {
        vec2 v = (uv * vec2(1366.0, 768.0) - dropAt) / vec2(1.0, 0.26);    // 0.26 = PITCH en splash.frag
        float r = max(length(v), 0.5);
        vec2 sl = (rings(r + 1.5) - rings(r - 1.5)) / 3.0 * v / r;
        hx += sl.x * 0.17; hy += sl.y * 0.17;
        glint = dot(sl, vec2(-0.55, 0.85));
    }

    // Reflejo: espejo respecto a la orilla (estirado, para que llegue al cielo, la luna
    // y la ciudad), torcido por la pendiente de las ondas
    float bend = 0.03 + d * 1.2;
    vec2 r = vec2(uv.x + hx * bend * 2.0, waterY - d * 2.3 - 0.004 + hy * bend * 3.0);
    vec3 refl = scene(r);
    // a veces se cuela un poco más de cielo (las crestas miran hacia arriba)
    refl = mix(refl, scene(vec2(r.x, r.y - 0.03)), clamp(hy * 18.0, 0.0, 0.5));

    // Agua de noche: refleja más lejos y menos cerca (Fresnel), con color propio
    float fres = mix(0.85, 0.6, smoothstep(0.0, 0.2, d));
    vec3 col = mix(vec3(0.01, 0.03, 0.06), refl * 0.9, fres);
    col *= 0.9 + 0.35 * (h - 0.45);

    // Camino de la luna: chispas en las crestas que se mueven con las ondas
    float crest = smoothstep(0.6, 0.78, h + 0.12 * noise(vec2(uv.x * 300.0, uv.y * 200.0 - time * 3.0)));
    float path = exp(-abs(uv.x - moonX) * 1366.0 / (12.0 + d * 768.0 * 0.8));
    col += vec3(0.65, 0.78, 1.0) * crest * path * 0.9;
    col += vec3(0.4, 0.5, 0.7) * crest * 0.05;

    col *= 1.0 - 0.6 * clamp(-glint, 0.0, 1.0);
    col += vec3(0.42, 0.78, 0.92) * pow(clamp(glint, 0.0, 1.2), 1.5) * 1.0;

    // Borde con la orilla: se funde en 3 px
    float a = smoothstep(0.0, 3.0 * px, d);
    fragColor = vec4(col * a, a) * qt_Opacity;
}
