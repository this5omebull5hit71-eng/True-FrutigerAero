#version 440
// TELEVISOR DE LA PRADERA (Meadow.qml): foto real de un televisor de tubo (tele.png).
// La carcasa se oscurece para la noche y la pantalla se enciende: luz cian que se mueve,
// rayas de tubo y un leve parpadeo. La pantalla es un cuadrilátero medido en la foto.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float power;      // 0 = apagada, 1 = encendida
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 t = texture(source, uv);                 // premultiplicado
    vec3 c = t.a > 0.0 ? t.rgb / t.a : vec3(0.0);

    // Pantalla: entre x 0.045 y 0.47; arriba y abajo inclinados por la perspectiva
    float top = mix(0.165, 0.112, (uv.x - 0.045) / 0.425);
    float bot = mix(0.66, 0.70, (uv.x - 0.045) / 0.425);
    float scr = smoothstep(0.045, 0.06, uv.x) * smoothstep(0.47, 0.455, uv.x)
              * smoothstep(top, top + 0.02, uv.y) * smoothstep(bot, bot - 0.02, uv.y);

    // Carcasa de noche: oscura y fría, con algo de la luz de la pantalla
    vec3 body = c * vec3(0.32, 0.42, 0.56) * 0.85;
    body += vec3(0.05, 0.3, 0.38) * smoothstep(0.6, 0.0, length((uv - vec2(0.26, 0.4)) / vec2(0.5, 0.45))) * 0.35;

    // Pantalla encendida
    vec2 s = vec2((uv.x - 0.045) / 0.425, (uv.y - top) / (bot - top));
    vec3 glow = mix(vec3(0.02, 0.32, 0.5), vec3(0.1, 0.75, 0.9), smoothstep(1.0, 0.1, s.y));
    float wave = smoothstep(0.18, 0.0, abs(s.y - 0.55 - 0.18 * sin(s.x * 5.0 + time * 1.3)));
    glow += vec3(0.4, 0.95, 1.0) * wave * 0.45;
    float bub = smoothstep(0.07, 0.05, length((s - vec2(0.3 + 0.1 * sin(time), 1.1 - fract(time * 0.25) * 1.3)) * vec2(1.0, 1.25)));
    glow += vec3(0.8, 1.0, 1.0) * bub * 0.4;
    glow *= 0.82 + 0.18 * step(0.5, fract(uv.y * 200.0 / 3.0));   // rayas de tubo
    glow *= 0.92 + 0.08 * sin(time * 23.0) * sin(time * 7.0);       // parpadeo
    glow *= 1.0 - 0.45 * length(s - 0.5);                             // más oscuro en las esquinas
    glow += (c - 0.2) * 0.35;                                         // reflejos del cristal de la foto

    vec3 col = mix(body, mix(body, glow, power), scr);
    fragColor = vec4(col * t.a, t.a) * qt_Opacity;
}
