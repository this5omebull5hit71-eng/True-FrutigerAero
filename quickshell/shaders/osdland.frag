#version 440
// VOLUMEN (OsdMeadow.qml): piezas de la pradera, pintadas una vez a partir de la foto
// (assets/osd/pradera.jpg): part 0 = lomas de atrás sin el árbol, part 1 = hierba de delante,
// part 2 = el árbol suelto, para que pueda crecer.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
    vec2 size;
};
layout(binding = 1) uniform sampler2D grass;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float skyAt(vec2 uv) {
    vec3 c = texture(grass, uv).rgb;
    float m = max(smoothstep(0.0, 0.045, c.b - c.g), smoothstep(0.74, 0.8, luma(c)) * step(c.g, c.b + 0.02));
    return m * (1.0 - smoothstep(0.58, 0.62, uv.y));
}
vec3 dusk(vec3 c) { return mix(vec3(luma(c)) * vec3(0.30, 0.52, 0.56), c * vec3(0.66, 0.84, 0.62), 0.72); }
float crestAt(float x) { return mix(0.488, 0.547, (x - 0.25) / 0.24); }   // cresta detrás del árbol

void main() {
    vec2 P = vec2(qt_TexCoord0.x * size.x, (1.0 - qt_TexCoord0.y) * size.y);
    if (part > 1.5) {
        vec2 g = vec2(mix(0.25, 0.49, qt_TexCoord0.x), mix(0.30, 0.585, qt_TexCoord0.y));
        vec3 c = texture(grass, g).rgb;
        float a = 1.0 - skyAt(g);
        float low = smoothstep(-0.006, 0.004, g.y - crestAt(g.x) + 0.006);
        a *= mix(1.0, smoothstep(0.0115, 0.0075, abs(g.x - mix(0.366, 0.357, smoothstep(0.50, 0.58, g.y)))), low);
        a *= smoothstep(0.0, 0.02, qt_TexCoord0.x) * smoothstep(1.0, 0.98, qt_TexCoord0.x);
        fragColor = vec4(dusk(c), 1.0) * a;
        return;
    }
    if (part > 0.5) {
        float crest = size.y - 22.0 + 9.0 * sin(P.x * 0.0046 + 1.1) + 5.0 * sin(P.x * 0.0117 + 0.4);
        float blade = noise(vec2(P.x * 0.9, 1.0)) * 7.0 + noise(vec2(P.x * 2.3, 7.0)) * 5.0;
        float d = crest + blade - P.y;
        if (d <= 0.0) { fragColor = vec4(0.0); return; }
        vec3 c = dusk(texture(grass, vec2(0.04 + P.x / 1500.0, 0.765 - P.y / 840.0)).rgb);
        c *= (0.80 + 0.40 * noise(P * vec2(1.1, 0.30))) * mix(0.50, 0.95, smoothstep(0.0, 60.0, P.y));
        c += vec3(0.42, 0.62, 0.40) * exp(-d / 4.0) * 0.40;
        fragColor = vec4(c, 1.0) * smoothstep(0.0, 1.4, d);
        return;
    }
    vec2 g = vec2((P.x - (size.x - 760.0) * 0.5 + 95.0) / 760.0, 0.785 - P.y / 427.5);
    g.x = g.x < 0.0 ? -g.x : (g.x > 1.0 ? 2.0 - g.x : g.x);
    if (g.y < 0.25) { fragColor = vec4(0.0); return; }
    float s = skyAt(g);
    vec2 u = g;
    float patch_ = 0.0;
    if (g.x > 0.25 && g.x < 0.49) {
        float k = smoothstep(0.25, 0.27, g.x) * smoothstep(0.49, 0.47, g.x);   // en los bordes, la foto tal cual
        s = mix(s, smoothstep(0.003, -0.002, g.y - crestAt(g.x)), k);
        patch_ = smoothstep(0.034, 0.012, abs(g.x - 0.36)) * smoothstep(0.61, 0.585, g.y);
        u.y = mix(u.y, max(u.y, crestAt(u.x) + 0.012), k);
    }
    vec3 c = dusk(mix(texture(grass, u).rgb, texture(grass, u + vec2(0.052, 0.006)).rgb, patch_));   // tapa el tronco con hierba de al lado
    float up = g.x > 0.25 && g.x < 0.49 ? smoothstep(0.016, 0.0, g.y - crestAt(g.x)) : min(skyAt(g - vec2(0.0, 0.006)) + skyAt(g - vec2(0.0, 0.014)), 1.0);
    c += vec3(0.30, 0.46, 0.36) * up * 0.45;
    fragColor = vec4(c, 1.0) * (1.0 - s);
}
