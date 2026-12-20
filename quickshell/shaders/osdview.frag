#version 440
// Indicador de volumen y brillo (Osd.qml): cápsula de cristal con la ciudad de noche. El planeta
// cruza el cielo hasta el nivel; a su paso se encienden las ventanas, la pradera y el sendero.
// slosh (1 a 0) = onda de luz al cambiar. off = silenciado. warm = brillo: planeta dorado y
// el paisaje más claro cuanto más sube.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float level;
    float slosh;
    float off;
    float warm;
    float x0;          // el nivel va de x0 a x1 (px)
    float x1;
    vec2 size;
    vec2 worldSize;
};
layout(binding = 1) uniform sampler2D land;
layout(binding = 2) uniform sampler2D planet;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 gray(vec3 c) { return vec3(dot(c, vec3(0.299, 0.587, 0.114))) * vec3(0.80, 0.90, 1.0); }

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 P = vec2(uv.x, 1.0 - uv.y) * size;
    float r = size.y * 0.5;
    float d = r - length(vec2(max(abs(P.x - size.x * 0.5) - (size.x * 0.5 - r), 0.0), P.y - r));   // dentro, positivo
    float cover = smoothstep(-0.6, 0.6, d - 0.6);
    if (cover <= 0.0) { fragColor = vec4(0.0); return; }

    float front = mix(x0, x1, level);
    vec2 W = vec2(front, r + 9.0 + 5.0 * sin(level * 3.1416));
    float far = length(P - W);
    float power = warm > 0.5 ? mix(0.60, 1.30, level) : 1.0;
    vec3 tone = warm > 0.5 ? vec3(1.0, 0.66, 0.26) : vec3(0.22, 0.78, 1.0);

    // cielo
    vec3 col = mix(vec3(0.085, 0.120, 0.180), vec3(0.016, 0.034, 0.075), smoothstep(0.25, 1.0, P.y / size.y));
    vec2 cs = floor(P / 8.0);
    float tw = 0.7 + 0.3 * sin(time * (1.5 + 3.0 * hash(cs)) + 6.28 * hash(cs + 3.0));
    vec2 at = vec2(hash(cs + 1.3), hash(cs + 2.7)) * 0.7 + 0.15;
    col += vec3(0.85, 0.92, 1.0) * step(0.62, hash(cs + 8.0)) * smoothstep(1.0, 0.0, length(fract(P / 8.0) - at) * 8.0) * tw * 0.8;
    col += tone * exp(-far * far / 1500.0) * 0.26 * (1.0 - off);
    col += tone * smoothstep(7.0, 0.0, abs(far - (1.0 - slosh) * 130.0)) * slosh * 0.34 * (1.0 - off);

    // planeta
    vec2 w = (P - W) / worldSize + 0.5;
    if (w.x > 0.0 && w.x < 1.0 && w.y > 0.0 && w.y < 1.0) {
        vec4 pl = texture(planet, vec2(w.x, 1.0 - w.y));
        vec3 c = mix(pl.rgb, vec3(pl.b, pl.g * 0.74 + pl.r * 0.16, pl.r * 0.8 + pl.g * 0.06), warm);
        c = mix(c, gray(c) * 0.62, off);
        col = col * (1.0 - pl.a) + c;
    }

    // ciudad y pradera: encendidas hasta el nivel; cada ventana se enciende en su momento
    vec4 l = texture(land, uv);
    if (l.a > 0.003) {
        vec3 c = l.rgb / l.a;
        vec2 cell = floor(P / vec2(3.0, 3.0));
        float lightUp = smoothstep(-3.0, 3.0, front - P.x + (hash(cell) - 0.5) * 16.0);
        float bright = smoothstep(0.22, 0.50, max(c.r, c.b)) * step(18.0, P.y);
        float on = mix(smoothstep(-26.0, 16.0, front - P.x), lightUp, bright) * (1.0 - off);
        float wave = smoothstep(16.0, 0.0, abs(far - (1.0 - slosh) * 130.0)) * slosh;
        float blink = 1.0 + 0.30 * bright * sin(time * (1.0 + 3.0 * hash(cell)) + 6.28 * hash(cell + 4.0));
        vec3 dim = gray(c) * vec3(0.21, 0.29, 0.42) + c * 0.07;
        c = mix(dim, c * blink * (1.18 + 0.7 * wave), on);
        col = mix(col, c, l.a);
    }
    col *= power;

    // sendero de luz en la hierba: el nivel exacto
    float tx = clamp(P.x, x0, x1);
    float path = length(vec2(P.x - tx, P.y - 9.0));
    col = mix(col, vec3(0.02, 0.06, 0.06), smoothstep(2.6, 1.4, path) * 0.60);
    float run = length(vec2(P.x - clamp(P.x, x0, front), P.y - 9.0));
    vec3 pc = mix(mix(vec3(0.72, 1.0, 0.55), vec3(1.0, 0.86, 0.46), warm), vec3(0.46, 0.54, 0.60), off);
    col = mix(col, pc, smoothstep(1.9, 0.7, run));
    col += pc * exp(-run * run / 14.0) * 0.30 * (1.0 - off);
    for (int i = 1; i < 4; i++) {                                   // marcas cada 25 %
        float mx = mix(x0, x1, float(i) * 0.25);
        col = mix(col, vec3(0.80, 0.92, 0.88), smoothstep(1.0, 0.2, abs(P.x - mx)) * step(4.0, P.y) * step(P.y, 6.0) * 0.6);
    }

    // los extremos, oscuros: ahí van el icono y el número
    float ends = max(smoothstep(x0 - 4.0, x0 - 26.0, P.x), smoothstep(x1 + 12.0, x1 + 34.0, P.x));
    col = mix(col, vec3(0.012, 0.035, 0.060), ends * 0.72);

    // cristal: canto claro de luna y reflejo arriba, como en el historial de avisos
    float lit = clamp(0.35 + 0.75 * P.y / size.y - 0.25 * uv.x, 0.15, 1.0);
    col += vec3(0.30, 0.42, 0.44) * exp(-max(d, 0.0) / 5.0) * 0.35 * lit;
    col += vec3(0.62, 0.82, 0.86) * smoothstep(size.y * 0.62, size.y, P.y) * 0.07;
    col = mix(col, vec3(0.86, 0.96, 0.95), smoothstep(1.5, 0.3, abs(d - 1.4)) * (0.25 + 0.60 * lit));
    fragColor = vec4(min(col, vec3(1.0)), 1.0) * cover * qt_Opacity;
}
