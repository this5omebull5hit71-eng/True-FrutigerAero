#version 440
// CAVA DE FONDO en el bloqueo (LockScene.qml): las barras de la música, grandes, en el cielo
// y DETRÁS de la ciudad y las lomas (solo se pintan donde la máscara dice que hay cielo).
// En espejo, graves en el centro. Mismos datos que la barra (Visualizer.qml: a0..b3 y phase).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float count;      // barras por lado
    vec2 size;        // px del dibujo
    float vfrac;      // alto del dibujo / alto de la pantalla (para leer la máscara)
    float maxH;       // px: alto máximo de una barra
    float phase;
    float neon;       // 0 = bloqueo (cristal claro); 1 = escritorio: cian, con borde de luz
    vec4 a0;
    vec4 a1;
    vec4 a2;
    vec4 a3;
    vec4 b0;
    vec4 b1;
    vec4 b2;
    vec4 b3;
};
layout(binding = 1) uniform sampler2D sky;   // máscara: 1 = cielo

float level(float i) {
    vec4 v = i < 4.0 ? mix(a0, b0, phase) : i < 8.0 ? mix(a1, b1, phase)
           : i < 12.0 ? mix(a2, b2, phase) : mix(a3, b3, phase);
    float k = mod(i, 4.0);
    return k < 0.5 ? v.x : k < 1.5 ? v.y : k < 2.5 ? v.z : v.w;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float m = texture(sky, vec2(uv.x, uv.y * vfrac)).r;
    if (m < 0.01) { fragColor = vec4(0.0); return; }
    vec2 p = vec2(uv.x - 0.5, 1.0 - uv.y) * size;        // y hacia arriba desde la base
    float pitch = size.x * 0.5 / count;
    float ax = abs(p.x);
    float i = min(floor(ax / pitch), count - 1.0);
    float x = ax - (i + 0.5) * pitch;
    float hw = pitch * 0.31;
    float h = 10.0 + maxH * pow(clamp(level(i), 0.0, 1.0), 0.6);    // la base queda tras las lomas
    // barra con la punta redonda: distancia a un segmento vertical de ancho 2*hw
    float d = length(vec2(abs(x), max(p.y - (h - hw), 0.0))) - hw;
    d = p.y < h - hw ? abs(x) - hw : d;
    float body = clamp(0.5 - d, 0.0, 1.0);
    float t = clamp(p.y / max(h, 1.0), 0.0, 1.0);
    // tubo de cristal: centro más claro, bordes cian, punta casi blanca
    float across = abs(x) / hw;
    vec3 col = mix(vec3(0.0, 0.5, 0.82), vec3(0.45, 0.95, 1.0), t);
    col = mix(col, vec3(0.9, 1.0, 1.0), smoothstep(0.75, 1.0, t) * 0.7);
    col += vec3(0.5, 0.8, 1.0) * smoothstep(0.7, 0.95, across) * 0.35;      // canto
    col += vec3(1.0) * smoothstep(0.35, 0.0, abs(across - 0.45)) * 0.18;     // reflejo vertical
    float a = body * mix(0.22, 0.62, t);
    float glow = 0.55 * exp(-max(d, 0.0) * 0.09) * (1.0 - body) * step(0.0, p.y);
    if (neon > 0.5) {
        // cuerpo oscuro y azulado (para que se lea sobre el agua clara) y contorno encendido
        vec3 in1 = mix(vec3(0.0, 0.20, 0.36), vec3(0.0, 0.62, 0.82), t * t);
        col = in1 + vec3(0.35, 0.75, 0.85) * smoothstep(0.35, 0.0, abs(across + 0.0 - 0.5)) * 0.22 * step(x, 0.0);
        float rim = smoothstep(2.4, 0.6, abs(d + 1.2)) * mix(0.35, 1.0, t);
        col = mix(col, vec3(0.55, 1.0, 1.0), rim);
        a = body * max(mix(0.42, 0.62, t), rim * 0.95);
        glow = 0.6 * exp(-max(d, 0.0) * 0.16) * (1.0 - body) * step(0.0, p.y);
    }
    float fade = smoothstep(0.0, 90.0, p.y + 40.0);
    vec3 outC = col * a + vec3(0.15, 0.75, 1.0) * glow * mix(0.25, 0.6, t);
    float outA = a + glow * 0.3;
    fragColor = vec4(outC, outA) * fade * m * qt_Opacity;
}
