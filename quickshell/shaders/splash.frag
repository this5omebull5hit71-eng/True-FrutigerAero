#version 440
#extension GL_GOOGLE_include_directive : enable
// SALPICADURA DE LA GOTA (Meadow.qml): agua en 3D, calculada por trazado de rayos.
//   1) corona: una lámina fina que se abre y suelta gotitas por sus puntas
//   2) chorro: al cerrarse el hueco, el agua salta por el centro y se le desprende una gota
// Las ondas y el hueco los pone lake.frag. Todo sale de T (segundos desde el choque).
// Medidas en px de 1366x768, con el origen en el punto del choque y la y hacia arriba.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float hitT;      // segundos desde el choque
    vec2 box;        // tamaño de esta pieza
    vec2 foot;       // punto del choque dentro de la pieza
    vec2 at;         // punto del choque en la pantalla
};
layout(binding = 1) uniform sampler2D sky;
layout(binding = 2) uniform sampler2D ground;

const float PITCH = 0.26;        // seno de la inclinación con que se mira el lago (igual en lake.frag)
#define T hitT
const float TAU = 6.2831853;

float hash(float n) { return fract(sin(n * 91.345) * 43758.5453); }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }

float crownH() { float u = T / 0.44; return u < 1.0 ? 4.0 * 66.0 * u * (1.0 - u) : 0.0; }
float crownR(float y) { return 24.0 + 120.0 * sqrt(T) + 0.30 * y + 0.0035 * y * y; }

// Gotitas en corro: n huecos, cada uno con su gota en vuelo
float spray(vec3 p, float rho, float th, float n, float ph, float seed, float size, float speed) {
    float c = (th + ph) / TAU * n;
    float id = mod(floor(c), n);
    float h1 = hash(id + seed), h2 = hash(id * 1.7 + seed + 5.0), h3 = hash(id * 2.3 + seed + 9.0);
    float a = (fract(c) - 0.5 - 0.3 * (h3 - 0.5)) / n * TAU;
    float s = T - 0.05 - 0.10 * h1;
    if (s < 0.0) return 1e3;
    float y = 20.0 + speed * (0.65 + 0.6 * h2) * s - 0.5 * 1150.0 * s * s;
    float r = crownR(18.0) * 0.95 + (90.0 + 110.0 * h1) * s;
    float rad = size * (0.55 + 0.75 * h3);
    if (y < -rad) return 1e3;
    vec3 q = vec3(rho * cos(a) - r, p.y - y, rho * sin(a));
    q.y /= 1.0 + 0.25 * sin(s * 40.0 + id);              // tiemblan al volar
    return length(q) - rad;
}

float map(vec3 p) {
    float rho = length(p.xz), th = atan(p.z, p.x), d = 1e3;
    float H = crownH();
    if (H > 1.0) {
        float lobe = sin(13.0 * th + 1.0) * 0.6 + sin(7.0 * th + 2.0) * 0.4;
        float top = H * (1.0 + 0.26 * lobe + 0.10 * sin(23.0 * th));
        float y = clamp(p.y, 0.0, top);
        // la lámina no es lisa: pliegues que suben hacia cada punta
        float fold = (0.8 * sin(26.0 * th + 0.6) + 0.25 * sin(41.0 * th + p.y * 0.05) + 0.3 * sin(p.y * 0.22 - T * 45.0 + 2.0 * lobe)) * smoothstep(0.0, 14.0, p.y);
        float wall = abs(rho - crownR(y) - fold) - mix(3.4, 1.1, y / max(top, 1.0));
        d = max(wall * 0.8, p.y - top);
        float rim = length(vec2(rho - crownR(top), p.y - top)) - (2.0 + 1.5 * max(lobe, 0.0));
        d = max(smin(d, rim, 5.0), -2.0 - p.y);          // nada bajo el agua
    }
    d = min(d, spray(p, rho, th, 13.0, 0.35, 1.0, 4.6, 330.0));
    d = min(d, spray(p, rho, th, 22.0, 0.10, 40.0, 2.3, 430.0));
    // chorro central
    float u = (T - 0.25) / 0.60;
    if (u > 0.0) {
        float Hj = 4.0 * 92.0 * u * (1.0 - u);
        if (Hj > 0.5) {
            float y = clamp(p.y, 0.0, Hj);
            float body = rho - (22.0 * exp(-y / 11.0) + 6.5 * (1.0 - 0.45 * y / Hj) + 0.8 * sin(y * 0.22 - T * 30.0));
            float j = max(body * 0.75, p.y - Hj);
            j = smin(j, length(vec2(rho, p.y - Hj)) - 7.0, 6.0);
            d = min(d, max(j, -2.0 - p.y));
        }
        float s = T - 0.42;                                // la gota que se desprende
        if (s > 0.0) {
            float y = 82.0 + 175.0 * s - 0.5 * 1500.0 * s * s, w = 0.18 * exp(-3.0 * s) * sin(s * 34.0);
            if (y > -9.0) d = smin(d, length(vec2(rho / (1.0 - w), (p.y - y) / (1.0 + w))) - 8.5, 5.0);
        }
    }
    return d;
}

vec3 scene(vec2 uv) {
    uv = clamp(uv, 0.001, 0.999);
    vec4 g = texture(ground, uv);
    return texture(sky, uv).rgb * (1.0 - g.a) + g.rgb;
}

void main() {
    vec2 s = qt_TexCoord0 * box - foot; s.y = -s.y;
    float c = sqrt(1.0 - PITCH * PITCH);
    vec3 up = vec3(0.0, c, -PITCH), back = vec3(0.0, PITCH, c);
    vec3 o = vec3(s.x, 0.0, 0.0) + up * s.y + back * 230.0;
    float t = 0.0, d = 0.0;
    bool hit = false;
    float near = 1e3;
    for (int i = 0; i < 64; i++) {
        d = map(o - back * t);
        near = min(near, d);
        if (d < 0.35) { hit = true; break; }
        t += min(d * 0.75, 16.0);
        if (t > 460.0) break;
    }
    vec3 p = o - back * t;
    // borde suave: los rayos que pasan rozando cuentan un poco
    float a = hit ? 1.0 : smoothstep(1.1, 0.35, near) * 0.5 * step(0.0, s.y + 34.0);
    if (a <= 0.0) { fragColor = vec4(0.0); return; }
    if (hit) a *= smoothstep(-1.0, 5.0, p.y);              // la base se funde con el lago

    vec2 e = vec2(0.6, -0.6);
    vec3 n = normalize(e.xyy * map(p + e.xyy) + e.yyx * map(p + e.yyx) + e.yxy * map(p + e.yxy) + e.xxx * map(p + e.xxx) + 1e-5);
    float nx = n.x, ny = dot(n, up), nz = clamp(dot(n, back), 0.0, 1.0);
    vec2 uv = (at + vec2(s.x, -s.y)) / vec2(1366.0, 768.0);

    // Agua: lo de detrás, torcido, y el cielo reflejado en los cantos
    vec3 thru = scene(uv - vec2(nx, -ny) * vec2(0.07, 0.13)) * 1.35;
    thru = mix(thru, vec3(0.05, 0.22, 0.32), 0.20);
    vec3 refl = texture(sky, clamp(vec2(uv.x + nx * 0.35, 0.34 - ny * 0.30), 0.01, 0.99)).rgb * 1.5;
    float fres = 0.05 + 0.95 * pow(1.0 - nz, 3.0);
    vec3 col = mix(thru, refl + vec3(0.05, 0.16, 0.24), fres);
    // luz del planeta, arriba a la derecha: brillo fino y contraluz en los cantos
    vec3 L = normalize(vec3(0.55, 0.75, 0.35));
    float spec = pow(max(dot(n, normalize(L + back)), 0.0), 130.0);
    float back2 = pow(1.0 - nz, 2.0) * max(dot(n, normalize(vec3(0.6, 0.8, -0.4))), 0.0);
    col += vec3(0.88, 0.98, 1.0) * spec * 0.8 + vec3(0.42, 0.82, 0.95) * back2 * 0.9
         + vec3(0.12, 0.52, 0.66) * pow(1.0 - nz, 2.2) * 0.75;           // filo cian, como las gotas que cuelgan
    fragColor = vec4(min(col, 1.0) * a, a) * qt_Opacity;
}
