#version 440
// GOTA DE ROCÍO (Meadow.qml): una lente de agua colgando de una brizna.
// Dentro se ve la pradera del revés y ampliada, como en una gota de verdad.
// scene  = foto quieta del cielo y las colinas
// center = centro de la gota en esa foto (0..1); radius = su medio tamaño (0..1)

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 center;
    vec2 radius;
    float hover;
};
layout(binding = 1) uniform sampler2D scene;

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * 2.0;           // -1..1
    // Forma de gota colgante: arriba se estrecha hacia la brizna
    float up = max(-p.y, 0.0);
    vec2 q = vec2(p.x * (1.0 + 0.55 * up * up * up), p.y);
    float r = length(q);
    float a = smoothstep(1.0, 0.955, r);
    if (a <= 0.0) { fragColor = vec4(0.0); return; }

    // Refracción: imagen invertida, con ojo de pez hacia el borde
    vec2 look = center - q * radius * (2.6 + 1.4 * r * r);
    vec3 col = texture(scene, clamp(look, 0.001, 0.999)).rgb;
    col = mix(col, vec3(0.86, 0.97, 1.0), 0.10);            // agua clara
    col = (col - 0.5) * 1.08 + 0.5;                          // algo más de contraste

    // Borde: el agua se oscurece hacia azul y lleva un filo blanco
    float edge = smoothstep(0.5, 1.0, r);
    col = mix(col, vec3(0.04, 0.33, 0.62), edge * 0.42);
    col += smoothstep(0.84, 0.95, r) * smoothstep(1.0, 0.95, r) * 0.55;

    // Cáustica: luz que se concentra abajo a la derecha
    vec2 n = q / max(r, 0.001);
    float caus = smoothstep(0.45, 0.85, r) * smoothstep(1.0, 0.86, r)
               * pow(max(dot(n, normalize(vec2(0.45, 0.9))), 0.0), 2.0);
    col += vec3(0.95, 1.0, 0.85) * caus * 0.75;

    // Brillos del sol arriba a la izquierda
    float spec = smoothstep(1.0, 0.15, length((q - vec2(-0.36, -0.44)) / vec2(0.30, 0.17)));
    float dot2 = smoothstep(1.0, 0.3, length((q - vec2(0.38, -0.5)) / 0.07));
    col += (spec * 0.95 + dot2 * 0.8);

    col *= 1.0 + 0.10 * hover;
    fragColor = vec4(min(col, 1.0) * a, a) * qt_Opacity;
}
