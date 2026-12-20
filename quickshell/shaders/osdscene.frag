#version 440
#extension GL_GOOGLE_include_directive : require
// Piezas quietas del indicador de volumen y brillo (Osd.qml), pintadas una sola vez:
// part 0 = la ciudad y las lomas con su árbol, sin cielo (fotos en pequeño, assets/osd);
// part 1 = el planeta con anillos, aparte porque viaja con el nivel.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
    float radius;      // del planeta
    vec2 size;
};
layout(binding = 1) uniform sampler2D city;
layout(binding = 2) uniform sampler2D grass;
#include "world.glsl"

const vec2 CITY_S = vec2(250.0, 122.0);
const vec2 CITY_O = vec2(35.0, 17.0);       // la torre queda en el centro
const vec2 HILL_S = vec2(220.0, 124.0);
const float HILL_X = 12.0;

float skyAt(vec2 uv) {
    vec3 c = texture(grass, uv).rgb;
    float m = max(smoothstep(0.0, 0.045, c.b - c.g), smoothstep(0.74, 0.8, luma(c)) * step(c.g, c.b + 0.02));
    return m * (1.0 - smoothstep(0.58, 0.62, uv.y));
}

void main() {
    vec2 P = vec2(qt_TexCoord0.x * size.x, (1.0 - qt_TexCoord0.y) * size.y);
    if (part > 0.5) {
        vec4 w = world(P - size * 0.5, radius);
        fragColor = vec4(w.rgb * w.a, w.a);
        return;
    }
    vec4 o = vec4(0.0);
    vec2 u = vec2((P.x - CITY_O.x) / CITY_S.x, 0.688 - (P.y - CITY_O.y) / CITY_S.y);
    u.x = u.x < 0.0 ? -u.x : (u.x > 1.0 ? 2.0 - u.x : u.x);
    if (u.y > 0.10 && u.y < 0.70) {
        vec3 c = texture(city, u).rgb;
        float sky = smoothstep(0.025, 0.08, c.b - c.r) * (1.0 - smoothstep(0.18, 0.3, luma(c))) * (1.0 - smoothstep(0.6, 0.66, u.y));
        o = vec4(c * 1.5 + vec3(0.016, 0.022, 0.034), 1.0) * (1.0 - sky);
    }
    vec2 g = vec2((P.x - HILL_X) / HILL_S.x, 0.785 - P.y / HILL_S.y);
    g.x = g.x < 0.0 ? -g.x : (g.x > 1.0 ? 2.0 - g.x : g.x);
    if (g.y > 0.25) {
        float s = skyAt(g);
        vec3 c = texture(grass, g).rgb;
        vec3 n = mix(vec3(luma(c)) * vec3(0.20, 0.36, 0.44), c * vec3(0.46, 0.66, 0.52), 0.7) * 0.85;
        n += vec3(0.30, 0.38, 0.26) * min(skyAt(g - vec2(0.0, 0.012)) + skyAt(g - vec2(0.0, 0.02)), 1.0) * 0.5;
        o = mix(o, vec4(n, 1.0), 1.0 - s);
    }
    fragColor = o;
}
