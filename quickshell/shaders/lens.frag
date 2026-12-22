#version 440
// LENTE (ShotMenu.qml): el puntero de las capturas y la lupa. Aro de metal claro, cristal con sus
// reflejos morados y verdes, y las láminas del obturador asomando por dentro. El centro queda limpio.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float rad;       // radio en px
    float zoom;      // 1 = tal cual; más = lupa
    float ab;        // apertura (0 a 1)
    float turn;      // giro del aro al enfocar
    vec2 at;         // punto de la pantalla que se mira
    vec2 screen;
    vec2 size;
};
layout(binding = 1) uniform sampler2D src;
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size, q = p / rad;
    float d = length(q), ang = atan(q.y, q.x), px = 1.0 / rad;
    float body = smoothstep(1.0, 1.0 - 1.5 * px, d);
    float shade = 0.40 * exp(-max(d - 1.0, 0.0) * rad / 5.0) * step(1.0, d);
    vec4 res = vec4(0.0, 0.0, 0.0, shade * smoothstep(size.x * 0.5 / rad, 1.0, d));
    if (body > 0.0) {
        const float IN = 0.83;
        // cristal: lo de detrás, con la curva de una lente cerca del borde
        float bend = 1.0 - 0.10 * smoothstep(0.35, IN, d);
        vec2 s = at + p / zoom * bend;
        if (zoom > 2.0) s = floor(s) + 0.5;                          // en la lupa, píxeles nítidos
        vec3 col = texture(src, s / screen).rgb;
        float edge = smoothstep(0.30, IN, d);
        col = mix(col, vec3(0.02, 0.16, 0.30), edge * edge * 0.55);
        // láminas del obturador
        float a = ab * IN, best = 9.0, lam = -1.0;
        for (int i = 0; i < 7; i++) {
            float t0 = float(i) * 0.897598 + ab * 1.3 + turn * 0.3, t1 = t0 + 0.897598;
            float d0 = dot(q, vec2(cos(t0), sin(t0))) - a, d1 = dot(q, vec2(cos(t1), sin(t1))) - a;
            if (d0 > 0.0 && d1 <= 0.0) { best = d0; lam = float(i); }
        }
        if (lam >= 0.0) {
            vec3 blade = mix(vec3(0.03, 0.22, 0.36), vec3(0.10, 0.52, 0.70), 0.5 + 0.5 * sin(lam * 2.1 + 0.8));
            col = mix(col, blade, 0.74);
            col += vec3(0.60, 0.98, 1.0) * smoothstep(2.0 * px, 0.0, best) * 0.8;
        }
        // reflejos del recubrimiento
        col += vec3(0.55, 0.25, 0.95) * smoothstep(0.42, 0.0, length(q - vec2(0.34, 0.36))) * 0.34;
        col += vec3(0.10, 0.85, 0.55) * smoothstep(0.30, 0.0, length(q - vec2(-0.10, 0.52))) * 0.22;
        float gl = smoothstep(1.0, 0.55, length((mat2(0.80, -0.60, 0.60, 0.80) * (q - vec2(-0.36, -0.44))) / vec2(0.36, 0.15)));
        col += vec3(0.95, 1.0, 1.0) * gl * 0.72;
        // aro de metal: brillo en ángulo, estrías que giran y dos filos
        float ring = smoothstep(IN - px, IN + px, d);
        float met = 0.60 + 0.28 * cos(2.0 * (ang + 0.8)) + 0.16 * cos(5.0 * ang + 1.0);
        vec3 metal = mix(vec3(0.20, 0.52, 0.66), vec3(0.96, 1.0, 1.0), clamp(met, 0.0, 1.0));
        float teeth = smoothstep(0.25, 0.75, 0.5 + 0.5 * cos((ang + turn) * 36.0)) * smoothstep(0.90, 0.93, d) * smoothstep(0.985, 0.95, d);
        metal *= 1.0 - 0.38 * teeth;
        col = mix(col, metal, ring);
        col = mix(col, vec3(1.0), smoothstep(1.8 * px, 0.0, abs(d - 0.985)) * 0.8 + smoothstep(1.5 * px, 0.0, abs(d - IN)) * 0.55);
        res = mix(res, vec4(min(col, vec3(1.0)), 1.0), body);
    }
    fragColor = res * qt_Opacity;
}
