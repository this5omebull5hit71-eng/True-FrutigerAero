#version 440
// TUBO DE AGUA VIVA: el progreso de la canción en el reproductor (MediaPanel.qml). Nació en el
// indicador de volumen, y gustó: el agua llena el tubo de izquierda a derecha hasta `level`. Su frente se mueve como
// una ola y por arriba tiene oleaje; dentro suben burbujitas y hay reflejos de luz.
// `slosh` (0..1) = cuánto se agita (al cambiar el valor sube y se va calmando). `off` = silenciado.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float level;
    float slosh;
    float off;
    vec2 size;
};

float hash(float n) { return fract(sin(n) * 43758.5453); }

void main() {
    vec2 p = qt_TexCoord0 * size;                 // px dentro del tubo
    float h = size.y;
    float r = h * 0.5;
    // forma del tubo (pastilla): fuera, nada
    float dx = max(max(r - p.x, p.x - (size.x - r)), 0.0);
    float dTube = length(vec2(dx, p.y - r)) - r;
    float inTube = smoothstep(0.8, -0.8, dTube);
    if (inTube <= 0.0) { fragColor = vec4(0.0); return; }

    float a = 0.9 + 1.6 * slosh;                  // fuerza de las olas
    // frente del agua: ola vertical que se mueve
    float front = level * size.x + a * 1.6 * sin(p.y * 0.55 + time * 7.0) + a * 0.8 * sin(p.y * 1.3 - time * 11.0);
    front = max(front, level > 0.0 ? h * 0.55 : -10.0);          // con poco, una gotita
    // superficie de arriba: oleaje que corre hacia el frente
    float surf = h * 0.22 + a * 0.9 * sin(p.x * 0.18 - time * 6.0) + a * 0.5 * sin(p.x * 0.41 + time * 4.0);
    float water = smoothstep(front + 0.8, front - 0.8, p.x) * smoothstep(surf - 0.8, surf + 0.8, p.y);

    // color del agua: más claro arriba, profundo abajo; brillo que corre
    float depth = clamp((p.y - surf) / (h - surf), 0.0, 1.0);
    vec3 col = mix(vec3(0.62, 0.97, 1.0), vec3(0.0, 0.47, 0.68), depth);
    col += vec3(0.35, 0.6, 0.7) * pow(0.5 + 0.5 * sin(p.x * 0.09 - time * 3.0 + p.y * 0.2), 6.0) * 0.35;  // luz
    // espuma en la superficie y en el frente
    float crest = smoothstep(1.6, 0.0, abs(p.y - surf)) + smoothstep(2.0, 0.0, abs(p.x - front)) * step(surf, p.y);
    col = mix(col, vec3(0.92, 1.0, 1.0), clamp(crest, 0.0, 1.0) * 0.8);

    // burbujitas que suben dentro del agua
    float bub = 0.0;
    for (int i = 0; i < 7; i++) {
        float fi = float(i);
        float bx = hash(fi * 3.1) * max(front - 4.0, 0.0);
        float sp = 0.6 + hash(fi * 7.7) * 0.8;
        float by = h - fract(time * sp * 0.9 + hash(fi)) * (h - surf);
        float br = 0.9 + hash(fi * 1.9) * 1.1;
        float d = length(p - vec2(bx + sin(time * 3.0 + fi) * 1.2, by));
        bub += smoothstep(br + 0.6, br, d) - smoothstep(br - 0.3, br - 0.9, d);
    }
    col = mix(col, vec3(1.0), clamp(bub, 0.0, 1.0) * 0.85);

    // silenciado: agua gris y quieta, casi apagada
    col = mix(col, vec3(0.35, 0.45, 0.5), off * 0.75);
    float alpha = water * mix(0.95, 0.35, off);
    // reflejo de cristal del tubo, encima de todo
    float gloss = smoothstep(2.5, 0.5, abs(p.y - h * 0.2)) * 0.25 * smoothstep(r, r + 6.0, p.x) * smoothstep(size.x - r, size.x - r - 6.0, p.x);
    col = col * alpha + vec3(gloss);
    alpha = max(alpha, gloss);
    fragColor = vec4(col, alpha) * inTube * qt_Opacity;
}
