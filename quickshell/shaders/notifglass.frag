#version 440
// Cúpula de cristal del historial de avisos (NotifMeadow.qml): enseña el paisaje ya pintado
// (notifscene.frag) pegado al suelo, hace titilar ventanas y estrellas y le pone el cristal.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float pad;       // margen alrededor de la cúpula (para su resplandor)
    float radius;
    vec2 size;       // px de la pieza, con el margen
    vec2 sceneSize;  // px del paisaje
};
layout(binding = 1) uniform sampler2D scene;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void main() {
    vec2 uv = qt_TexCoord0 * size;
    vec2 box = vec2(size.x - pad * 2.0, size.y - pad);          // abajo llega hasta el suelo
    vec2 p = vec2(uv.x - pad, uv.y - pad);
    vec2 q = abs(vec2(p.x - box.x * 0.5, 0.0)) - vec2(box.x * 0.5 - radius, 0.0);
    vec2 e = vec2(q.x, radius - p.y);
    float d = radius - (length(max(e, 0.0)) + min(max(e.x, e.y), 0.0));   // dentro, positivo
    float cover = smoothstep(-0.7, 0.7, d);
    float shade = exp(min(d, 0.0) / 7.0) * 0.28;                // sombra suave alrededor
    if (cover <= 0.0) { fragColor = vec4(vec3(0.0), shade * smoothstep(-pad, -pad * 0.5, d)) * qt_Opacity; return; }

    vec2 P = vec2(p.x + (sceneSize.x - box.x) * 0.5, box.y - p.y);       // desde el suelo
    // el canto del cristal dobla un poco lo que hay detrás
    float bend = exp(-max(d, 0.0) / 7.0);
    vec2 dir = normalize(vec2(p.x - box.x * 0.5, box.y * 0.5 - p.y) + 1e-4);
    vec3 col = texture(scene, vec2(0.0, 1.0) + vec2(1.0, -1.0) * (P - dir * bend * 12.0) / sceneSize).rgb;

    // titilan los puntos de luz: ventanas (cálidas, despacio) y estrellas (más vivas)
    float light = smoothstep(0.30, 0.62, max(col.r, col.b)) * step(64.0, P.y)
                * step(30.0, length(P - vec2(352.0, 262.0)));      // la luna no parpadea (MOON en notifscene.frag)
    vec2 cell = floor(P / vec2(6.0, 5.0));
    float pulse = sin(time * (0.5 + 2.2 * hash(cell)) + 6.28 * hash(cell + 4.0));
    col *= 1.0 + light * step(0.55, hash(cell + 9.0)) * pulse * 0.42;

    // cristal: canto claro de luna, más vivo arriba a la izquierda, y un reflejo en diagonal
    float side = p.x / box.x, v = clamp(p.y / 320.0, 0.0, 1.0);
    float lit = clamp(1.05 - side * 0.75 - v * 0.65, 0.12, 1.0);
    col += vec3(0.30, 0.42, 0.44) * bend * (0.18 + 0.42 * lit);
    col = mix(col, vec3(0.86, 0.96, 0.95), smoothstep(1.7, 0.3, abs(d - 0.9)) * (0.34 + 0.56 * lit));
    float sheen = p.x + p.y * 0.62;
    float band = smoothstep(78.0, 96.0, sheen) * smoothstep(168.0, 130.0, sheen) + 0.6 * smoothstep(186.0, 192.0, sheen) * smoothstep(212.0, 204.0, sheen);
    col += vec3(0.62, 0.80, 0.82) * band * 0.055 * (1.0 - smoothstep(0.15, 0.75, v));
    float dotl = smoothstep(1.0, 0.0, length((p - vec2(radius * 0.62, radius * 0.46)) / vec2(15.0, 6.0)));
    col += vec3(0.9, 1.0, 1.0) * dotl * 0.30;

    fragColor = mix(vec4(0.0, 0.0, 0.0, shade), vec4(min(col, vec3(1.0)), 1.0), cover) * qt_Opacity;
}
