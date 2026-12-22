#version 440
// GOTA DE ROCÍO (Meadow.qml): una lente de agua colgando de una brizna.
// Dentro se ve la pradera del revés y ampliada, como en una gota de verdad.
// sky, ground = fotos quietas del cielo y de las colinas (night.frag)
// center = centro de la gota en esa foto (0..1); radius = su medio tamaño (0..1)

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 center;
    vec2 radius;
    float hover;
    float sphere;  // 1 = esfera de cristal (sin pico arriba)
    // Al soltarse (en reposo: 1, 0, 0): el cuerpo sigue redondo y lo de arriba se estira en un cuello
    float len;     // largo de la mitad de arriba, en radios
    float neck;    // 0 = gota colgando, 1 = bola con cuello
    float thin;    // grosor del cuello
};
layout(binding = 1) uniform sampler2D sky;
layout(binding = 2) uniform sampler2D ground;

vec3 scene(vec2 uv) {
    uv = clamp(uv, 0.001, 0.999);
    vec4 g = texture(ground, uv);
    return texture(sky, uv).rgb * (1.0 - g.a) + g.rgb;
}

void main() {
    float x = (qt_TexCoord0.x - 0.5) * 2.0;                     // -1..1
    float y = qt_TexCoord0.y * (1.0 + len) - len;               // -len..1, con el cuerpo en 0
    float up = max(-y, 0.0) / len;
    // Medio ancho a esta altura: colgando se estrecha hacia la brizna; al soltarse, bola y cuello
    float arc = sqrt(max(1.0 - up * up, 0.0));
    float hang = arc / (1.0 + 0.55 * (1.0 - sphere) * up * up * up);
    float ball = sqrt(max(1.0 - y * y, 0.0));
    float cord = thin * (0.16 + 0.55 * pow(abs(up - 0.62) / 0.62, 2.0)) * sqrt(clamp((1.0 - up) / 0.25, 0.0, 1.0));
    float g = max(0.22 - abs(ball - cord), 0.0) / 0.22;
    float w = mix(hang, max(ball, cord) + g * g * 0.055 * thin, neck);
    if (w < 0.004) { fragColor = vec4(0.0); return; }
    vec2 q = y > 0.0 ? vec2(x, y) : vec2(x / w * arc, -up);
    float r = length(q);
    float a = smoothstep(1.0, 1.0 - max(0.045, fwidth(r)), r);
    if (a <= 0.0) { fragColor = vec4(0.0); return; }

    // Refracción: imagen invertida, con ojo de pez hacia el borde
    vec2 look = center - q * radius * (2.6 + 1.4 * r * r);
    vec3 col = scene(look) * 1.35;                           // el agua junta la luz
    col = mix(col, vec3(0.10, 0.25, 0.45), 0.18);            // agua de noche

    // Borde: el agua se oscurece hacia el azul de la noche
    float edge = smoothstep(0.5, 1.0, r);
    col = mix(col, vec3(0.0, 0.08, 0.2), edge * 0.5);
    // filo cian que brilla (se ve en la oscuridad)
    col += vec3(0.25, 0.85, 1.0) * smoothstep(0.82, 0.95, r) * smoothstep(1.0, 0.95, r) * (0.55 + 0.45 * hover);

    // Cáustica: la luz de la luna se concentra abajo a la izquierda
    vec2 n = q / max(r, 0.001);
    float caus = smoothstep(0.45, 0.85, r) * smoothstep(1.0, 0.86, r)
               * pow(max(dot(n, normalize(vec2(-0.45, 0.9))), 0.0), 2.0);
    col += vec3(0.55, 0.85, 1.0) * caus * 0.55;

    // Brillos de la luna (está arriba a la derecha)
    float spec = smoothstep(1.0, 0.15, length((q - vec2(0.36, -0.44)) / vec2(0.30, 0.17)));
    float dot2 = smoothstep(1.0, 0.3, length((q - vec2(-0.38, -0.5)) / 0.07));
    col += vec3(0.85, 0.92, 1.0) * (spec * 0.75 + dot2 * 0.8);

    col *= 1.0 + 0.25 * hover;
    fragColor = vec4(min(col, 1.0) * a, a) * qt_Opacity;
}
