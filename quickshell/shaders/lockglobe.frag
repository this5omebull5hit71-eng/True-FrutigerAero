#version 440
// ESFERA DE CRISTAL ROTA del bloqueo (LockFront.qml; idea del usuario con su lámina: un globo
// de cristal con la tapa rota del que sale una cascada al agua). Dentro lleva agua, a ras del
// borde roto de la derecha, por donde se derrama (la cascada es shaders/lockfall.frag).
// Medidas en radios de la esfera; el cuadro mide K radios de medio lado.
// beat: la música (0..1) mueve el agua; flood: al desbloquear el agua sube y la llena.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float beat;
    float flood;
};

const float K = 1.35;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Borde roto: una línea inclinada (más baja a la derecha, por donde se sale el agua) con picos
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }
float cutY(float x) {
    // dientes grandes de cristal, de distinto tamaño, y unos pocos pequeños encima
    float j = 0.11 * tri(x * 3.1 + 0.2) * (0.6 + 0.4 * sin(x * 5.0 + 1.0)) + 0.035 * tri(x * 9.0 + 0.4);
    return -0.6 + 0.42 * x + j;
}

// capa encima (premultiplicado)
void lay(inout vec4 acc, vec3 c, float a) {
    acc.rgb = c * a + acc.rgb * (1.0 - a);
    acc.a = a + acc.a * (1.0 - a);
}

// líneas de latitud y longitud del globo
float grid(float lon, float lat) {
    float a = abs(fract(lon * 12.0 / 6.2832) - 0.5);
    float b = abs(fract(lat * 10.0 / 6.2832) - 0.5);
    return max(smoothstep(0.42, 0.5, a), smoothstep(0.43, 0.5, b));
}

void main() {
    vec2 q = (qt_TexCoord0 - 0.5) * 2.0 * K;
    float r = length(q);
    vec4 acc = vec4(0.0);
    if (r > 1.0) { fragColor = vec4(0.0); return; }

    float z = sqrt(max(1.0 - r * r, 0.0));
    float fres = pow(1.0 - z, 2.0);
    float disc = smoothstep(1.0, 0.985, r);
    float cy = cutY(q.x);
    bool open = q.y < cy;

    // 1) pared de atrás (por dentro), vista a través: muy tenue, con su rejilla
    float spin = time * 0.04;
    lay(acc, vec3(0.08, 0.28, 0.48), 0.14 + 0.3 * fres);
    lay(acc, vec3(0.5, 0.85, 1.0), 0.07 * grid(atan(q.x, -z) + spin, asin(clamp(q.y, -1.0, 1.0))));

    // 2) el agua de dentro, a ras del borde roto de la derecha; se mueve con la música
    float wl = -0.1 - 0.05 * q.x
             + (0.022 + 0.04 * beat) * sin(q.x * 7.0 + time * 2.2)
             + 0.012 * sin(q.x * 13.0 - time * 3.1);
    wl = mix(wl, -1.15, flood);
    if (q.y > wl && r < 0.975) {
        float depth = clamp((q.y - wl) / 1.0, 0.0, 1.0);
        vec3 wc = mix(vec3(0.3, 0.8, 0.98), vec3(0.03, 0.22, 0.5), depth);
        float ca = noise(q * 7.0 + vec2(time * 0.6, -time * 0.4)) * noise(q * 11.0 - vec2(time * 0.3, 0.0));
        wc += vec3(0.4, 0.8, 1.0) * smoothstep(0.25, 0.6, ca) * 0.35 * (1.0 - depth);
        lay(acc, wc, 0.62 + 0.2 * depth);
        // la superficie brilla
        lay(acc, vec3(0.85, 0.97, 1.0), smoothstep(0.03, 0.0, q.y - wl) * 0.85);
    }

    // 3) cristal de delante (solo donde no está roto): azul, filo brillante, rejilla y brillos
    if (!open) {
        lay(acc, vec3(0.12, 0.5, 0.82), 0.16);
        lay(acc, vec3(0.6, 0.9, 1.0), 0.13 * grid(atan(q.x, z) + spin, asin(clamp(q.y, -1.0, 1.0))));
        lay(acc, vec3(0.6, 0.92, 1.0), pow(1.0 - z, 3.0) * 0.8);
        // brillo largo a la izquierda y uno pequeño abajo a la derecha
        float hl = smoothstep(0.22, 0.0, abs(length(q - vec2(0.18, 0.1)) - 0.72)) * smoothstep(0.1, -0.6, q.x) * smoothstep(0.7, -0.2, q.y);
        lay(acc, vec3(1.0), hl * 0.45);
        lay(acc, vec3(1.0), smoothstep(0.16, 0.0, length((q - vec2(0.5, 0.62)) / vec2(1.6, 0.7))) * 0.6);
    }

    // 4) el canto del cristal roto: una línea quebrada brillante
    float d = q.y - cy;
    float edge = smoothstep(0.0, 0.012, d) * smoothstep(0.05, 0.02, d);
    lay(acc, vec3(0.8, 0.97, 1.0), edge * 0.9 * step(r, 0.995));

    fragColor = acc * disc * qt_Opacity;
}
