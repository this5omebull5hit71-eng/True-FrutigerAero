#version 440
// ACUARIO (AquariumPanel.qml): de una vez pinta la cápsula partida, la cascada, el agua,
// los rayos de luz, las burbujas y el cristal de la pecera.
// Compilar: /usr/lib/qt6/bin/qsb --qt6 -o aquarium.frag.qsb aquarium.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;          // reloj, en segundos
    vec2 size;
    vec4 tank;        // pecera: x, y, ancho, alto
    float lineY;      // línea de abajo de la cápsula
    float pillY;      // línea de abajo de la pastilla de la fecha
    float cx;         // centro de la cascada
    float mouth;      // medio ancho de la rotura en la pastilla
    float split;      // 0-1: cuánto se ha abierto la cápsula
    float front;      // hasta dónde ha caído el agua
    float level;      // altura de la superficie
    float slosh;      // oleaje, en px
    float glass;      // 0-1: cristal de la pecera
};

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x),
               mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
vec4 over(vec4 under, vec3 c, float a) {   // pinta encima (color premultiplicado)
    a = clamp(a, 0.0, 1.0);
    return under * (1.0 - a) + vec4(c * a, a);
}

// Borde de cristal roto: recto en la bisagra (x = wide) y doblado hacia abajo en la punta (x = 0)
float brokenEdge(float x, float y, float wide, float drop) {
    if (x < -2.0 || x > wide + 3.0 || y < -3.0 || y > drop + 4.0) return 0.0;
    float v = clamp(x / wide, 0.0, 1.0);
    float slope = 2.0 * drop * (1.0 - v) / wide;
    float d = abs(y - 0.5 - drop * (1.0 - v) * (1.0 - v)) / sqrt(1.0 + slope * slope);
    float on = smoothstep(-1.0, 0.5, x) * smoothstep(wide + 3.0, wide - 2.0, x) * smoothstep(drop + 1.0, drop * 0.15, y);
    return (smoothstep(1.4, 0.3, d) + 0.25 * exp(-d * 0.8)) * on;
}

const vec3 NEON = vec3(0.0, 0.95, 1.0);

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec4 o = vec4(0.0);
    float bottom = tank.y + tank.w;

    // Pecera: abierta por arriba, esquinas redondas abajo
    vec2 half_ = vec2(tank.z * 0.5, tank.w * 0.5 + 40.0);
    vec2 q = abs(p - vec2(tank.x + half_.x, bottom - half_.y)) - half_ + 28.0;
    float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 28.0;
    float inside = clamp(0.5 - sd, 0.0, 1.0);

    // ---- Superficie: olas suaves, vaivén de lado a lado y el bulto donde cae el agua ----
    float dx = p.x - cx;
    float u = (p.x - tank.x) / tank.z;
    float fall = split * smoothstep(0.0, 1.0, (front - level + 8.0) / 8.0);   // 1 = la cascada ya llega
    float surf = level + 2.2 * sin(p.x * 0.045 + t * 1.9) + 1.3 * sin(p.x * 0.093 - t * 2.7)
               + slosh * cos(u * 3.1416 + t * 5.5)
               - fall * (4.0 * exp(-dx * dx / 2200.0) + 2.5 * exp(-dx * dx / 900.0) * sin(t * 13.0 + dx * 0.16));
    float d = p.y - surf;
    float wet = smoothstep(-0.8, 0.8, d) * inside * step(level, bottom - 1.0);

    if (wet > 0.0) {
        float depth = clamp(d / tank.w, 0.0, 1.0);
        vec3 col = mix(vec3(0.05, 0.60, 0.80), vec3(0.0, 0.31, 0.53), smoothstep(0.0, 0.32, depth));
        col = mix(col, vec3(0.0, 0.15, 0.32), smoothstep(0.3, 1.0, depth));
        // Rayos de sol, inclinados
        float rx = p.x + d * 0.42;
        float ray = max(0.0, sin(rx * 0.047 + t * 0.35) * sin(rx * 0.019 - t * 0.21 + 1.3));
        col += vec3(0.35, 0.85, 0.95) * ray * 0.34 * (1.0 - depth) * smoothstep(0.0, 30.0, d);
        // Reflejos que bailan bajo la superficie
        float ca = 0.5 + 0.5 * sin(p.x * 0.085 + t * 1.6 + 2.0 * sin(p.x * 0.043 - t) + d * 0.12);
        col += vec3(0.5, 0.95, 1.0) * ca * ca * 0.38 * exp(-d * 0.085);
        float a = mix(0.74, 0.88, depth);

        // Espuma y burbujitas donde entra la cascada
        float plume = fall * exp(-dx * dx / (500.0 + d * 14.0)) * exp(-d / 34.0);
        float foam = noise(vec2(p.x * 0.26, p.y * 0.26 - t * 5.0)) * noise(vec2(p.x * 0.11 + 7.0, p.y * 0.13 + t * 3.0));
        float f = clamp(plume * (0.35 + 1.9 * foam), 0.0, 0.92);
        col = mix(col, vec3(0.86, 1.0, 1.0), f);

        // Burbujas que suben
        float tall = bottom - 12.0 - level;
        for (int i = 0; i < 16; i++) {
            float n = float(i) + 1.0;
            float r = 1.6 + 4.4 * hash(n * 3.7) * hash(n * 1.9);
            float by = bottom - 12.0 - mod(t * (22.0 + r * 8.0) + hash(n) * 400.0, max(tall, 1.0));
            float bx = tank.x + 18.0 + hash(n * 7.3) * (tank.z - 36.0) + 4.0 * sin(t * 1.7 + n * 2.1 + by * 0.03);
            vec2 b = p - vec2(bx, by);
            float l = length(b);
            if (l > r + 1.0) continue;
            float edge = clamp(r + 0.5 - l, 0.0, 1.0);
            float rim = smoothstep(r * 0.45, r, l) * 0.75 + 0.10;
            rim += 0.9 * smoothstep(r * 0.36, r * 0.1, length(b + r * vec2(0.36, 0.38)));
            col = mix(col, vec3(0.82, 1.0, 1.0), clamp(rim, 0.0, 1.0) * edge * smoothstep(0.0, 10.0, by - level));
        }
        // Línea brillante de la superficie y una segunda ola fina debajo, como en la lámina
        col = mix(col, vec3(0.93, 1.0, 1.0), 0.95 * smoothstep(2.6, 0.6, d));
        float d2 = d - 9.0 - 4.0 * sin(p.x * 0.031 + t * 1.1);
        col = mix(col, vec3(0.85, 1.0, 1.0), 0.45 * smoothstep(1.4, 0.2, abs(d2)) * (0.5 + 0.5 * sin(p.x * 0.02 - t * 0.6)));
        o = over(o, col, a * wet);
    }

    // ---- Cristal de la pecera: se apaga hacia el borde de arriba ----
    float up = smoothstep(tank.y - 2.0, tank.y + 26.0, p.y) * glass;
    float g = smoothstep(1.1, 0.2, abs(sd)) * 0.85 + 0.30 * exp(-max(sd, 0.0) * 0.55) * step(0.0, sd);
    o = over(o, NEON, g * up);
    // Brillo vertical del cristal, a la izquierda
    float gl = smoothstep(1.6, 0.2, abs(p.x - tank.x - 8.0)) * smoothstep(0.0, 60.0, p.y - tank.y - 30.0) * smoothstep(0.0, 70.0, tank.y + 170.0 - p.y);
    o = over(o, vec3(1.0), gl * 0.45 * glass);

    // ---- Dos cristales partidos, uno tras otro: la pastilla de la fecha y la cápsula ----
    float y = p.y - pillY;                          // 0 = línea de abajo de la pastilla
    float y2 = p.y - lineY;                         // 0 = línea de abajo de la cápsula
    float ax = abs(dx);
    float hw = max(mouth - 13.0, 8.0) * split;                        // medio ancho de la abertura
    float lip = 15.0 * split;                       // lo que cuelga el borde de la pastilla
    float lip2 = 8.0 * split;                       // y el de la cápsula

    // ---- Cascada ----
    float end = min(front + 16.0 * noise(vec2(p.x * 0.16, 3.0)) - 8.0, mix(bottom, surf + 3.0, step(level, bottom - 1.0)));
    if (split > 0.0 && y > -11.0 && p.y < end) {
        float w = hw + 13.0 * (1.0 - sqrt(clamp(y / max(lip, 0.01), 0.0, 1.0))) + 1.1 * min(y, 0.0);
        if (y2 > 0.0) w = max(w, hw + 10.0 * (1.0 - sqrt(clamp(y2 / max(lip2, 0.01), 0.0, 1.0))));
        w += (1.6 * noise(vec2(p.y * 0.07 - t * 9.0, sign(dx) * 5.0)) - 0.8) * smoothstep(8.0, 20.0, y);
        float body = clamp(w - ax + 0.5, 0.0, 1.0) * smoothstep(0.0, 5.0, end - p.y);
        // Hilos de agua: se estiran al acelerar, por eso la raíz cuadrada
        float s = sqrt(y + 16.0) * 1.5 - t * 9.0;
        float thread = 0.6 * noise(vec2(dx * 0.30, s * 0.55)) + 0.4 * noise(vec2(dx * 0.75 + 9.0, s));
        vec3 col = mix(vec3(0.0, 0.45, 0.64), vec3(0.80, 1.0, 1.0), smoothstep(0.35, 0.80, thread));
        col = mix(col, vec3(0.0, 0.74, 0.86), 0.85 * smoothstep(w - 7.0, w - 0.5, ax));   // lados: el cian de la cápsula, no blanco
        col = mix(col, vec3(0.95, 1.0, 1.0), 0.7 * smoothstep(26.0, 0.0, end - p.y));
        col = mix(vec3(0.06, 0.64, 0.76), col, smoothstep(-9.0, 9.0, y));   // arriba, el color del agua de la pastilla
        o = over(o, col, body * (0.66 + 0.26 * thread) * smoothstep(-11.0, 5.0, y));   // nace dentro de la cápsula, para que no se vea un corte
    }
    // Vapor de agua al chocar
    float my = p.y - (min(level, bottom) - 5.0);
    float mist = fall * exp(-dx * dx / 1500.0 - my * my / 70.0) * (0.25 + 0.75 * noise(vec2(p.x * 0.12 + t, p.y * 0.12 + t * 2.0)));
    o = over(o, vec3(0.92, 1.0, 1.0), mist * 0.62 * max(inside, glass * step(p.y, tank.y + 30.0)));

    // Los bordes rotos, encima del agua: se doblan hacia la cascada y se apagan en ella
    if (split > 0.0) {
        o = over(o, NEON, brokenEdge(ax - hw, y, 13.0, lip) * 0.85);
        o = over(o, NEON, brokenEdge(ax - hw, y2, 10.0, lip2) * 0.6);
    }
    fragColor = o * qt_Opacity;
}
