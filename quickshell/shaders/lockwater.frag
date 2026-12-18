#version 440
// BLOQUEO: EL AGUA (LockScene.qml), la parte que se mueve. Cubre de y = topY hasta abajo.
// Como en la referencia del usuario, el agua se ve "cortada", como en un acuario:
// - juncos en las dos orillas, que se mecen;
// - una franja de superficie vista desde arriba (refleja las lomas y brilla con la luna);
// - la línea del corte, que ondula, con su filo de luz (el menisco) y, justo debajo, la
//   cara de abajo de la superficie, que hace de espejo;
// - debajo, el agua por dentro: foto real (assets/bloqueo/agua.jpg) pasada a noche, que se
//   mece, con rayos de luna, cáusticas, motas que flotan y rocas al fondo;
// - burbujas de cristal que suben y revientan en la superficie con un anillo.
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

const float SHORE = 534.0;    // donde las lomas tocan el agua (orilla del lago de pradera.jpg)
const float CUT = 557.0;      // línea del corte (media)
const float MOON_X = 405.0;     // la luna grande (MOON en lockscene.frag)

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float mirror1(float v) { float f = mod(v, 2.0); return f > 1.0 ? 2.0 - f : f; }

float shoreY(float x) { return SHORE + 1.5 * sin(x * 0.013 + time * 0.9) + 1.0 * sin(x * 0.031 - time * 1.4); }
float cutY(float x) {
    return CUT + 4.0 * sin(x * 0.009 - time * 1.1) + 2.2 * sin(x * 0.023 + time * 1.7) + 1.0 * sin(x * 0.051 - time * 2.6);
}
// perfil de las rocas del fondo (0..1)
float rocks(float x) { return noise(vec2(x * 0.012, 1.0)) * 0.65 + noise(vec2(x * 0.05, 2.0)) * 0.35; }

// Juncos en las orillas (siluetas que la luna toca por un lado). Devuelve (color, alfa).
vec4 reeds(vec2 P) {
    vec4 outc = vec4(0.0);
    // solo los juncos que pueden tocar este punto (5 de cada lado)
    bool left = P.x < 683.0;
    float j0 = left ? floor((P.x - 8.0) / 17.0) - 2.0 : floor((1358.0 - P.x) / 19.0) - 2.0;
    for (int n = 0; n < 5; n++) {
        float j = j0 + float(n);
        if (j < 0.0 || j > (left ? 11.0 : 9.0)) continue;
        float fi = left ? j : j + 12.0;
        float bx = left ? 8.0 + j * 17.0 + 8.0 * hash2(vec2(fi, 1.0))
                        : 1358.0 - j * 19.0 - 8.0 * hash2(vec2(fi, 1.0));
        float hgt = 30.0 + 52.0 * hash2(vec2(fi, 2.0)) * (1.0 - j / (left ? 14.0 : 12.0));
        float base = SHORE + 6.0;
        float k = (base - P.y) / hgt;                       // 0 abajo, 1 en la punta
        if (k < 0.0 || k > 1.0) continue;
        float lean = (hash2(vec2(fi, 3.0)) - 0.5) * 18.0 + (left ? 6.0 : -6.0);
        float sway = 5.0 * sin(time * 0.9 + fi * 1.7) + 2.0 * sin(time * 2.3 + fi);
        float cx = bx + (lean + sway) * k * k;
        float w = mix(2.2, 0.3, k);
        float d = abs(P.x - cx);
        float a = smoothstep(w + 0.7, w - 0.3, d);
        // espiga (cabeza de la anea) en algunos
        if (hash2(vec2(fi, 4.0)) > 0.55 && k > 0.72 && k < 0.9) a = max(a, smoothstep(3.6, 2.6, d));
        if (a > 0.0) {
            vec3 rc = vec3(0.012, 0.03, 0.035) + vec3(0.25, 0.35, 0.45) * 0.35 * smoothstep(-1.0, 2.0, P.x - cx) * k;
            outc = vec4(mix(outc.rgb, rc, a), max(outc.a, a));
        }
    }
    return outc;
}

// Una burbuja de cristal/jabón (estilo Frutiger): casi transparente, con el borde que
// brilla con reflejos de arcoíris, un brillo grande arriba y uno pequeño abajo. Se deforma
// un poco al subir. Devuelve (luz que suma, cuánto oscurece el centro).
vec4 bubble(vec2 P, vec2 c, float r, float seed) {
    vec2 q = (P - c) / r;
    float wob = 0.07 * sin(time * 7.0 + seed * 6.0);
    q *= vec2(1.0 + wob, 1.0 - wob);
    float d = length(q);
    if (d > 1.08) return vec4(0.0);
    float body = smoothstep(1.02, 0.96, d);
    float rim = smoothstep(0.62, 0.98, d) * body;
    float ang = atan(q.y, q.x);
    vec3 irid = 0.5 + 0.5 * cos(6.2832 * (ang / 6.2832 + d * 0.6 + time * 0.08 + seed + vec3(0.0, 0.33, 0.67)));
    vec3 add = mix(vec3(0.55, 0.88, 1.0), irid, 0.5) * rim * 0.75;
    add += vec3(0.9, 0.97, 1.0) * smoothstep(1.0, 0.2, length((q - vec2(-0.36, -0.42)) / vec2(0.36, 0.22))) * 0.85 * body;
    add += vec3(0.6, 0.85, 1.0) * smoothstep(1.0, 0.3, length((q - vec2(0.38, 0.42)) / vec2(0.16, 0.1))) * 0.5 * body;
    return vec4(add, 0.18 * body * (1.0 - rim));
}

// Burbujas que suben en columnas (tres tamaños; las grandes, más deprisa, como las de
// verdad) y, al llegar a la superficie, revientan con un anillo que se abre.
vec4 bubbleField(vec2 P) {
    vec4 acc = vec4(0.0);
    for (int l = 0; l < 3; l++) {
        float fl = float(l);
        float cw = l == 0 ? 41.0 : (l == 1 ? 67.0 : 113.0);
        float id = floor(P.x / cw);
        vec2 key = vec2(id, fl * 13.0);
        if (hash2(key) < 0.5) continue;
        float rad = (l == 0 ? 1.5 : (l == 1 ? 3.0 : 5.5)) + (l == 0 ? 1.0 : 2.5) * hash2(key + 4.0);
        float speed = (l == 0 ? 25.0 : (l == 1 ? 38.0 : 52.0)) + 12.0 * hash2(key + 9.0);
        float span = 768.0 - CUT + 60.0;
        float travel = mod(time * speed + hash2(key + 2.0) * span, span);
        float by = 768.0 + 20.0 - travel;
        float bx = (id + 0.5) * cw + (hash2(key + 3.0) - 0.5) * cw * 0.4 + rad * 1.6 * sin(time * (2.0 + fl) + id * 1.7);
        float sy = cutY(bx);
        if (by > sy + rad) {
            acc += bubble(P, vec2(bx, by), rad, hash2(key + 5.0));
        } else {
            // reventó: anillo aplanado sobre la superficie que se abre y se apaga
            float age = (sy + rad - by) / speed;
            if (age < 0.7) {
                vec2 q = (P - vec2(bx, sy)) / vec2(1.0, 0.3);
                float rr = rad + age * (30.0 + 6.0 * rad);
                float ring = exp(-pow((length(q) - rr) / 1.3, 2.0)) * (1.0 - age / 0.7);
                acc.rgb += vec3(0.7, 0.92, 1.0) * ring * 0.8;
            }
        }
    }
    return acc;
}

void main() {
    vec2 P = vec2(qt_TexCoord0.x * 1366.0, topY + qt_TexCoord0.y * (768.0 - topY));
    float sy = shoreY(P.x);
    vec4 rd = (P.x < 260.0 || P.x > 1110.0) ? reeds(P) : vec4(0.0);
    if (P.y < sy - 1.0) { fragColor = vec4(rd.rgb * rd.a, rd.a) * qt_Opacity; return; }
    float cy = cutY(P.x);
    vec3 col;

    if (P.y < cy) {
        // ---------- Superficie vista desde arriba ----------
        float d = P.y - sy;
        float w = noise(vec2(P.x * 0.03 + time * 0.4, P.y * 0.6 - time * 1.6)) - 0.5;
        float w2 = noise(vec2(P.x * 0.09 - time * 0.3, P.y * 1.3 - time * 2.2)) - 0.5;
        // reflejo de las lomas y del cielo (espejo respecto a la orilla), movido por las ondas
        vec2 r = vec2(P.x + (w + 0.5 * w2) * 12.0, sy - d * 3.5 - 3.0 + w * 4.0);
        vec3 refl = texture(still, clamp(r / vec2(1366.0, 768.0), 0.001, 0.999)).rgb;
        col = mix(vec3(0.01, 0.035, 0.08), refl * 1.1, 0.6) + vec3(0.02, 0.05, 0.09) * (w + w2);
        // camino de la luna: chispas en las crestas
        float crest = smoothstep(0.2, 0.42, w + 0.6 * w2 + 0.15 * noise(vec2(P.x * 0.3, P.y - time * 4.0)));
        col += vec3(0.65, 0.8, 1.0) * crest * (0.06 + 1.1 * exp(-abs(P.x - MOON_X) / 55.0));
        // más oscuro justo antes del corte (se ve el grosor del agua)
        col *= 1.0 - 0.35 * smoothstep(cy - 8.0, cy, P.y);
    } else {
        // ---------- Por dentro ----------
        float depth = clamp((P.y - cy) / (768.0 - CUT), 0.0, 1.0);
        float near = 1.0 - depth;
        vec2 a = vec2(P.x / 1366.0, 0.02 + depth * 0.82);
        a.x += 0.012 * sin(time * 0.25) * near + 0.006 * sin(a.y * 30.0 + time * 1.3) * near;
        a.y += 0.006 * sin(a.x * 25.0 + time * 1.1) * near;
        a.x = mirror1(a.x + time * 0.003 * near);
        vec3 c = texture(water, a).rgb;
        col = c * vec3(0.42, 0.62, 0.78) * 0.85;
        col *= mix(1.0, 0.4, pow(depth, 1.1));
        col += vec3(0.0, 0.06, 0.08) * pow(near, 4.0);       // la luz que entra

        // cara de abajo de la superficie: bandas de luz que se mueven
        float e = P.y - cy;
        float under = exp(-e / 10.0);
        float band = noise(vec2(P.x * 0.05 + time * 0.6, e * 0.25 - time));
        col += vec3(0.25, 0.6, 0.75) * under * band * 0.45;

        // rayos de luna, inclinados desde la luna (arriba a la izquierda), que se mecen
        float xr = P.x - (P.y - CUT) * 0.42 + 14.0 * sin(time * 0.3 + P.y * 0.01);
        float ray = pow(noise(vec2(xr * 0.011, time * 0.12)), 3.0) + 0.7 * pow(noise(vec2(xr * 0.028 + 7.0, time * 0.18)), 4.0);
        col += vec3(0.25, 0.55, 0.7) * ray * 0.45 * pow(near, 1.6) * (0.6 + 0.4 * exp(-abs(xr - MOON_X) / 400.0));

        // cáusticas cerca del corte
        float k = noise(P * vec2(0.09, 0.14) + vec2(time * 0.5, 0.0)) + noise(P * vec2(0.15, 0.22) - vec2(0.0, time * 0.6));
        col += vec3(0.4, 0.75, 0.9) * pow(1.0 - abs(k - 1.0), 14.0) * 0.12 * pow(near, 4.0);

        // motas que flotan despacio (plancton)
        vec2 sp = P + vec2(time * 4.0, -time * 6.0);
        vec2 cell = floor(sp / 9.0);
        if (hash2(cell) > 0.93) {
            vec2 pp = (vec2(hash2(cell + 1.1), hash2(cell + 2.2)) * 0.8 + 0.1) * 9.0;
            float dd = length(mod(sp, 9.0) - pp);
            col += vec3(0.55, 0.75, 0.85) * smoothstep(1.2, 0.0, dd) * 0.3 * (0.4 + 0.6 * near);
        }

        // ---------- El fondo: rocas ----------
        float rk = 768.0 - 10.0 - 30.0 * rocks(P.x);
        if (P.y > rk - 2.0) {
            float rn = noise(P * 0.08) * 0.5 + noise(P * 0.25) * 0.25;
            vec3 rc = vec3(0.008, 0.02, 0.03) + vec3(0.03, 0.06, 0.07) * rn;
            rc += vec3(0.1, 0.2, 0.22) * 0.4 * exp(-(P.y - rk) / 3.0);            // borde que recibe luz
            col = mix(col, rc, smoothstep(rk - 1.0, rk + 1.0, P.y));
        }

        // el corte: filo de luz (menisco)
        col += vec3(0.55, 0.9, 1.0) * (exp(-e / 1.2) * 0.9 + exp(-e / 7.0) * 0.15);
    }

    // burbujas (bajo el agua) y sus anillos al reventar (en la superficie)
    if (P.y > CUT - 12.0) {
        vec4 b = bubbleField(P);
        col = col * (1.0 - b.a) + b.rgb;
    }

    float alpha = smoothstep(sy - 1.0, sy + 1.0, P.y);
    col = mix(col, rd.rgb, rd.a);
    alpha = max(alpha, rd.a);
    fragColor = vec4(col * alpha, alpha) * qt_Opacity;
}
