#version 440
// CRISTAL DEL BUSCADOR DE APPS (BubbleShape.qml con glass: true): la burbuja grande, hecha
// del mismo cristal que las de las apps. Borde grueso con arcoíris, reflejos y, dentro, agua
// de noche con rayos de luz, cáusticas y burbujitas que suben desde el cuello.
// La silueta es la misma de BubbleShape: media figura (la otra mitad es su espejo), con la
// panza y el cuello en 24 puntos (pa, pb, pc: x e y seguidas) que calcula el QML.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 size;      // px de la pieza
    float halfW;    // medio ancho del cuerpo
    float top_;      // y de arriba
    float rt;       // radio de las esquinas de arriba
    float wet;      // 0..1: cuánto se ha formado (apaga los detalles mientras nace)
    mat4 pa;
    mat4 pb;
    mat4 pc;
};

vec2 pt(int i) {
    mat4 m = i < 8 ? pa : (i < 16 ? pb : pc);
    int k = i - (i / 8) * 8;
    vec4 c = m[k / 2];
    return (k - (k / 2) * 2) == 0 ? c.xy : c.zw;
}
float seg(vec2 p, vec2 a, vec2 b) {
    vec2 d = b - a, q = p - a;
    return length(q - d * clamp(dot(q, d) / max(dot(d, d), 1e-4), 0.0, 1.0));
}
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

// Distancia al borde: positiva dentro, negativa fuera
float edge(vec2 p) {
    vec2 a = pt(0);
    float d = 1e5;
    bool inside = false;
    if (p.y < a.y) {   // cuerpo: lados rectos y esquinas redondas
        vec2 q = vec2(p.x - (halfW - rt), (top_ + rt) - p.y);
        float box = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - rt;
        inside = box < 0.0;
        d = abs(box);
    } else {
        d = seg(p, vec2(halfW, top_ + rt), a);
    }
    for (int i = 1; i < 24; i++) {
        vec2 b = pt(i);
        d = min(d, seg(p, a, b));
        if (p.y >= a.y && p.y < b.y && p.x < mix(a.x, b.x, (p.y - a.y) / (b.y - a.y))) inside = true;
        a = b;
    }
    return inside ? d : -d;
}

void main() {
    vec2 uv = qt_TexCoord0 * size;
    vec2 c = vec2(uv.x - size.x * 0.5, uv.y);      // x desde el centro
    float d = edge(vec2(abs(c.x), c.y));
    float cover = smoothstep(-0.7, 0.7, d);

    // ---- Fuera: un resplandor corto ----
    float glow = exp(d * 0.22) * 0.20 * step(d, 0.7);
    vec4 outer = vec4(vec3(0.15, 0.85, 1.0) * glow, glow);
    if (cover <= 0.0) { fragColor = outer * smoothstep(-24.0, -12.0, d) * qt_Opacity; return; }

    float H = size.y - top_;
    float v = clamp((c.y - top_) / H, 0.0, 1.0);    // 0 arriba, 1 abajo
    float side = c.x / halfW;                      // -1..1

    // ---- Agua: oscura arriba, cian y con luz hacia el cuello ----
    vec3 col = mix(vec3(0.010, 0.060, 0.105), vec3(0.008, 0.150, 0.215), smoothstep(0.0, 0.6, v));
    col = mix(col, vec3(0.0, 0.33, 0.46), smoothstep(0.58, 1.05, v));
    float a = mix(0.70, 0.80, v);

    // luz que sube desde el cuello
    float well = exp(-pow(length(vec2(c.x / 250.0, (c.y - size.y + 40.0) / 190.0)), 2.0) * 1.6);
    col += vec3(0.01, 0.20, 0.26) * well;

    // rayos de luz desde arriba a la izquierda, muy suaves
    float ray = c.x + (c.y - top_) * 0.55;
    float rays = 0.5 + 0.5 * sin(ray * 0.021 + time * 0.22) * sin(ray * 0.047 - time * 0.15 + 1.3);
    col += vec3(0.05, 0.26, 0.33) * rays * rays * (1.0 - smoothstep(0.0, 0.75, v)) * 0.62 * wet;

    // cáusticas en el agua de abajo: red de luz que ondula
    vec2 q = c * vec2(0.030, 0.046) + vec2(time * 0.10, -time * 0.07);
    for (int i = 0; i < 3; i++) q += 0.55 * sin(q.yx * 1.7 + vec2(time * 0.22, time * 0.18) + float(i) * 1.9);
    float net = pow(1.0 - abs(sin(q.x) * cos(q.y)), 7.0);
    col += vec3(0.16, 0.62, 0.70) * net * smoothstep(0.66, 0.98, v) * 0.30 * wet;

    // burbujitas que suben desde el cuello y se abren
    for (int i = 0; i < 12; i++) {
        float f = float(i), life = fract(time * (0.045 + 0.04 * hash(f + 3.0)) + hash(f));
        float by = size.y - life * H * 0.93;
        float bx = (hash(f + 9.0) - 0.5) * 2.0 * mix(34.0, halfW * 0.92, smoothstep(0.10, 0.42, life)) + 5.0 * sin(time * 0.9 + f * 2.0);
        float r = mix(1.4, 4.2, hash(f + 5.0));
        float e = length(c - vec2(bx, by));
        if (e < r + 1.5) {
            float ring = smoothstep(1.3, 0.2, abs(e - r)) * 0.55 + smoothstep(r * 0.5, 0.0, length(c - vec2(bx - r * 0.35, by - r * 0.35))) * 0.6;
            col += vec3(0.55, 0.95, 1.0) * ring * (1.0 - smoothstep(0.75, 1.0, life)) * wet * 0.7;
        }
    }

    // ---- Cristal: grueso en el borde ----
    // luz según hacia dónde mira cada parte: fuerte arriba-izquierda y, de rebote, abajo-derecha
    float lit = clamp(0.5 - 0.42 * side - 0.75 * (v - 0.35), 0.0, 1.0);
    float bounce = clamp(0.30 + 0.5 * side + 0.75 * (v - 0.45), 0.0, 1.0);
    vec3 irid = 0.5 + 0.5 * cos(6.2832 * (c.x * 0.0016 + c.y * 0.0030 + d * 0.016 + time * 0.035 + vec3(0.0, 0.33, 0.67)));
    irid = mix(vec3(0.25, 0.82, 1.0), irid, 0.62);

    float thick = exp(-max(d, 0.0) / 9.0);         // banda irisada que se apaga hacia dentro
    float haze = exp(-max(d, 0.0) / 34.0);         // volumen: el canto se aclara poco a poco
    col += irid * thick * mix(1.0, 0.62, smoothstep(0.7, 0.95, v)) * (0.46 + 0.40 * max(lit, bounce));
    col += vec3(0.03, 0.30, 0.40) * haze * mix(0.55, 0.25, smoothstep(0.65, 0.9, v));
    a = max(a, 0.70 + 0.28 * thick);

    // canto de fuera, nítido, y la cara de dentro del cristal, tenue
    float line = smoothstep(1.7, 0.3, abs(d - 1.0));
    col = mix(col, mix(vec3(0.30, 0.90, 1.0), vec3(0.95, 1.0, 1.0), max(lit, bounce * 0.8)), line * (0.62 + 0.38 * max(lit, bounce)));
    a = max(a, line * 0.96);
    float inner = smoothstep(1.3, 0.2, abs(d - 10.0));
    col += irid * inner * (0.10 + 0.34 * lit * lit + 0.22 * bounce * bounce) * wet;

    // ---- Reflejos ----
    // ventana de luz curva que sigue el canto de arriba, más viva a la izquierda
    float band = smoothstep(13.5, 16.5, d) * (1.0 - smoothstep(17.0, 34.0, d));
    float arc = (1.0 - smoothstep(0.0, 0.26, v)) * smoothstep(0.10, -0.95, side);
    col += vec3(0.80, 0.97, 1.0) * band * arc * 0.30 * wet;
    // destello a la derecha y luz recogida en la panza
    float dot1 = smoothstep(1.0, 0.0, length((c - vec2(halfW - 37.0, top_ + 35.0)) / vec2(11.0, 7.0)));
    col += vec3(0.9, 1.0, 1.0) * dot1 * 0.55 * wet;
    float low = smoothstep(13.0, 17.0, d) * (1.0 - smoothstep(17.0, 40.0, d)) * smoothstep(0.50, 0.68, v) * (1.0 - smoothstep(0.76, 0.86, v));
    col += vec3(0.25, 0.85, 0.95) * low * smoothstep(0.15, 0.85, side) * 0.30 * wet;

    vec4 body = vec4(min(col, vec3(1.0)) * a, a);
    fragColor = mix(outer, body, cover) * qt_Opacity;
}
