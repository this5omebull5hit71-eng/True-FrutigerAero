#version 440
// Burbuja grande de cristal/jabón estilo Frutiger (LockScene.qml): casi transparente (se ve
// lo de detrás), borde con reflejos de arcoíris que giran, brillo grande arriba a la
// izquierda, uno pequeño abajo y un reflejo de la luna. Se deforma un poco (wobble).
// pop: 0 = entera; hacia 1 revienta (el borde se rompe y se apaga).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float seed;
    float wobble;
    float pop;
};

void main() {
    vec2 q = (qt_TexCoord0 - 0.5) * 2.0;
    float w = wobble * sin(time * 5.0 + seed * 6.0);
    q *= vec2(1.0 + w, 1.0 - w) * (1.0 - 0.25 * pop);
    float d = length(q);
    float body = smoothstep(1.0, 0.95, d);
    if (body <= 0.0) { fragColor = vec4(0.0); return; }
    float ang = atan(q.y, q.x);

    // película fina: colores de arcoíris en el borde, que se mueven. Vueltas enteras (2.0): con 1.5 se veía un corte a la izquierda
    vec3 irid = 0.5 + 0.5 * cos(6.2832 * (ang / 6.2832 * 2.0 + d * 0.8 + time * 0.07 + seed + vec3(0.0, 0.33, 0.67)));
    float rim = smoothstep(0.55, 0.97, d);
    vec3 col = mix(vec3(0.5, 0.85, 1.0), irid, 0.55) * rim;
    float a = 0.08 + 0.7 * rim * rim;

    // brillos
    float spec = smoothstep(1.0, 0.15, length((q - vec2(-0.36, -0.42)) / vec2(0.34, 0.2)));
    float spec2 = smoothstep(1.0, 0.2, length((q - vec2(0.4, 0.45)) / vec2(0.18, 0.09)));
    float moonDot = smoothstep(1.0, 0.3, length((q - vec2(0.42, -0.5)) / 0.07));
    col += vec3(0.95, 0.98, 1.0) * (spec * 0.9 + moonDot) + vec3(0.6, 0.88, 1.0) * spec2 * 0.6;
    a = max(a, max(spec * 0.85, max(spec2 * 0.5, moonDot)));

    // al reventar: el borde se rompe en trozos y todo se apaga
    if (pop > 0.0) {
        float shard = step(pop * 0.9, fract(sin(floor((ang + 3.1416) * 4.0) * 43.7) * 917.3));
        a *= (1.0 - pop) * mix(1.0, shard, smoothstep(0.0, 0.3, pop));
    }
    fragColor = vec4(col * a, a) * body * qt_Opacity;
}
