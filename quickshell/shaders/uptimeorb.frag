#version 440
// BURBUJA DEL TIEMPO EN USO del bloqueo (LockFront.qml), como una clepsidra: se llena de agua
// (la foto real agua.jpg, pasada a noche) según el tiempo que lleva el PC encendido.
// Alrededor, un aro con una marca por hora y un arco cian que avanza con el tiempo.
// level: 0..1, lo lleno que está (fill = cuánto del aro). Medidas en radios de la burbuja;
// el cuadro mide K radios de medio lado (para que quepa el aro).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float level;
    float fill;
    float hours;        // marcas del aro
};
layout(binding = 1) uniform sampler2D water;

const float K = 1.22;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void lay(inout vec4 acc, vec3 c, float a) {
    acc.rgb = c * a + acc.rgb * (1.0 - a);
    acc.a = a + acc.a * (1.0 - a);
}

void main() {
    vec2 q = (qt_TexCoord0 - 0.5) * 2.0 * K;
    float r = length(q);
    vec4 acc = vec4(0.0);

    // ---- el aro de fuera: marcas por hora y el arco que avanza ----
    float ang = atan(q.x, -q.y);                         // 0 arriba, a favor del reloj
    float u = fract(ang / 6.28318);
    float band = smoothstep(1.16, 1.14, r) * smoothstep(1.08, 1.1, r);
    lay(acc, vec3(0.1, 0.25, 0.4), band * 0.55);         // carril
    float on = step(u, fill);
    float tipGlow = exp(-abs(u - fill) * 60.0) * step(0.001, fill);
    lay(acc, mix(vec3(0.3, 0.8, 1.0), vec3(0.85, 0.97, 1.0), tipGlow), band * on * 0.95);
    // una marca (puntito) por hora
    float ha = floor(u * hours + 0.5) / hours * 6.28318;
    vec2 tp = vec2(sin(ha), -cos(ha)) * 1.12;
    lay(acc, vec3(0.85, 0.95, 1.0), smoothstep(0.035, 0.015, length(q - tp)) * 0.9);
    // brillo en la punta del arco
    vec2 tipP = vec2(sin(fill * 6.28318), -cos(fill * 6.28318)) * 1.12;
    lay(acc, vec3(0.9, 0.98, 1.0), smoothstep(0.09, 0.0, length(q - tipP)) * step(0.001, fill));

    if (r < 1.0) {
        float z = sqrt(1.0 - r * r);
        // fondo oscuro del cristal
        lay(acc, vec3(0.01, 0.05, 0.1), 0.72);
        // ---- el agua de dentro (foto real), hasta level, con olas ----
        float wl = 1.0 - 2.0 * level + 0.035 * sin(q.x * 6.0 + time * 1.6) + 0.02 * sin(q.x * 11.0 - time * 2.3);
        if (q.y > wl) {
            vec2 wuv = vec2(0.5 + q.x * 0.22 + 0.01 * sin(q.y * 9.0 + time), 0.45 + q.y * 0.22 + time * 0.004);
            vec3 w = texture(water, wuv).rgb;
            w = w * vec3(0.45, 0.68, 0.95) + vec3(0.0, 0.04, 0.09);
            float d = clamp((q.y - wl) / 1.2, 0.0, 1.0);
            w = mix(w * 1.15, w * 0.55, d);
            lay(acc, w, 0.9);
            // burbujitas que suben
            for (int i = 0; i < 7; i++) {
                float h = hash(float(i) * 7.13);
                float ph = fract(time * (0.12 + 0.1 * h) + h);
                vec2 bp = vec2((h - 0.5) * 1.3 + 0.05 * sin(time * 2.0 + float(i)), mix(1.0, wl, ph));
                float br = 0.035 + 0.03 * hash(float(i) * 3.1);
                float ring = smoothstep(br, br * 0.6, length(q - bp)) - smoothstep(br * 0.7, br * 0.3, length(q - bp));
                lay(acc, vec3(0.8, 0.95, 1.0), clamp(ring, 0.0, 1.0) * 0.7 * step(bp.y, 0.98));
            }
            // la superficie brilla
            lay(acc, vec3(0.75, 0.95, 1.0), smoothstep(0.045, 0.0, q.y - wl) * 0.85);
        }
        // ---- el cristal: filo cian, brillo grande arriba y uno pequeño abajo ----
        lay(acc, vec3(0.45, 0.85, 1.0), pow(1.0 - z, 3.0) * 0.85);
        float hl = smoothstep(1.0, 0.0, length((q - vec2(-0.32, -0.55)) / vec2(0.48, 0.24)));
        lay(acc, vec3(1.0), hl * hl * 0.5);
        lay(acc, vec3(1.0), smoothstep(0.12, 0.0, length((q - vec2(0.45, 0.62)) / vec2(1.4, 0.7))) * 0.45);
        acc *= smoothstep(1.0, 0.985, r);
    }
    fragColor = acc * qt_Opacity;
}
