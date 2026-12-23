#version 440
// Paso al modo lectura y vuelta (Fireflies.qml). `still` es la pantalla tomada un instante antes:
// donde ya llegó la luz se pinta en su otra versión, y al final se funde con la pantalla de verdad.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float entering;
    float frozen;       // cuánto tapa la foto
    float ping;         // segundos desde que llegan al libro (< 0: aún no)
    vec4 tint;          // lo cálido que falta por poner (el resto ya lo pone la pantalla)
    vec4 capA;          // cápsulas de la barra: x, ancho, x, ancho
    vec4 capB;
    vec4 capC;
    vec2 size;
    vec2 book;
    float barTop;
    float barH;
};
layout(binding = 1) uniform sampler2D still;
layout(binding = 2) uniform sampler2D field;
vec3 toHsl(vec3 c) {
    float M = max(c.r, max(c.g, c.b)), m = min(c.r, min(c.g, c.b)), l = (M + m) * 0.5, d = M - m;
    if (d < 0.001) return vec3(0.0, 0.0, l);
    float s = d / max(1.0 - abs(2.0 * l - 1.0), 0.001);
    float h = M == c.r ? mod((c.g - c.b) / d, 6.0) : M == c.g ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0;
    return vec3(h / 6.0, min(s, 1.0), l);
}
vec3 toRgb(vec3 k) {
    vec3 c = clamp(abs(mod(k.x * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    return k.z + k.y * (c - 0.5) * (1.0 - abs(2.0 * k.z - 1.0));
}
float cap(vec2 p, vec2 xw) {
    if (xw.y < 1.0) return 0.0;
    vec2 h = vec2(xw.y, barH) * 0.5, q = abs(p - vec2(xw.x + h.x, barTop + h.y)) - h + h.y;
    return smoothstep(2.0, -0.5, length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - h.y);
}
void main() {
    vec2 uv = qt_TexCoord0, p = uv * size;
    vec2 f = texture(field, uv).rg;
    vec3 col = vec3(0.0);
    if (frozen > 0.0) {
        vec3 a = texture(still, uv).rgb, b = a;
        if (p.y < barTop + barH + 3.0) {      // la barra cambia de color, como en Paleta.qml
            float k = max(max(max(cap(p, capA.xy), cap(p, capA.zw)), max(cap(p, capB.xy), cap(p, capB.zw))), max(cap(p, capC.xy), cap(p, capC.zw)));
            vec3 h = toHsl(a);
            bool ours = entering > 0.5 ? (h.x > 0.42 && h.x < 0.64) : (h.x > 0.05 && h.x < 0.15);
            if (k > 0.0 && ours) {
                h = entering > 0.5 ? vec3(0.095 + 0.02 * h.z, h.y * 0.55, h.z * 0.95) : vec3(0.51, min(h.y * 1.8, 1.0), h.z * 1.05);
                b = mix(a, toRgb(h), k);
            }
        }
        col = entering > 0.5 ? mix(a, b * tint.rgb, f.r) : mix(a * tint.rgb, b, f.r);
    }
    vec3 light = vec3(1.0, 0.72, 0.30) * f.g * 0.55;
    if (ping >= 0.0 && ping < 0.8) {
        float d = length(p - book), r = 18.0 + 90.0 * (1.0 - exp(-ping * 5.0));
        light += vec3(1.0, 0.72, 0.34) * (exp(-abs(d - r) * 0.35) * exp(-ping * 5.0) + 0.9 * exp(-d * 0.045) * exp(-ping * 6.0)) * smoothstep(0.8, 0.6, ping);
    }
    fragColor = vec4(col * frozen + light, frozen) * qt_Opacity;
}
