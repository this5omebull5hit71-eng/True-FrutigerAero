#version 440
// CASCADA del bloqueo (LockFront.qml): sale del borde roto de la esfera (lip), cae en curva
// y se hunde en el agua (base) con espuma, gotas que saltan y anillos.
// Es la música (idea del usuario): con beat (0..1) se ensancha, corre más y salpica más.
// Medidas en px de una pantalla de 1366x768. box = dónde está este cuadro (x, y, ancho, alto).
// El camino: x = lip.x + reach·τ, y = lip.y + H·(0.25τ + 0.75τ²), τ de 0 a 1.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float beat;
    float flood;
    vec4 box;
    vec2 lip;
    float base;
    float reach;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void lay(inout vec4 acc, vec3 c, float a) {
    acc.rgb = c * a + acc.rgb * (1.0 - a);
    acc.a = a + acc.a * (1.0 - a);
}

void main() {
    vec2 P = box.xy + qt_TexCoord0 * box.zw;
    vec4 acc = vec4(0.0);
    float H = base - lip.y;
    float dy = P.y - lip.y;
    float tau = (-0.25 + sqrt(0.0625 + 3.0 * max(dy, 0.0) / H)) / 1.5;
    float cx = lip.x + reach * tau;
    float slope = reach / (H * (0.25 + 1.5 * tau));            // dx/dy del camino
    float hw = (3.5 + 8.0 * tau + 4.0 * beat) * (1.0 + 1.2 * flood);
    float dx = (P.x - cx) / sqrt(1.0 + slope * slope) / hw;    // distancia al centro, en anchos
    float speed = 2.6 + 2.5 * beat + 3.0 * flood;

    // el chorro
    float along = smoothstep(-3.0, 2.0, dy) * (1.0 - smoothstep(base - 3.0, base + 4.0, P.y));
    float body = smoothstep(1.0, 0.7, abs(dx)) * along;
    if (body > 0.0) {
        float s1 = noise(vec2(dx * 2.5 + 7.0, tau * 9.0 - time * speed));
        float s2 = noise(vec2(dx * 6.0 + 3.0, tau * 24.0 - time * speed * 1.8));
        float rim = smoothstep(0.45, 0.9, abs(dx));
        vec3 c = mix(vec3(0.25, 0.72, 0.95), vec3(0.92, 0.99, 1.0), clamp(s1 * 0.5 + s2 * 0.35 + rim * 0.6, 0.0, 1.0));
        lay(acc, c, body * (0.38 + 0.3 * s1 + 0.25 * s2 + 0.3 * rim));
        // una línea de brillo a un lado, como un tubo de cristal
        lay(acc, vec3(1.0), body * smoothstep(0.18, 0.0, abs(dx + 0.45)) * 0.5);
    }

    // abajo: espuma, anillos y gotas que saltan
    vec2 B = vec2(lip.x + reach, base);
    vec2 e2 = (P - B) / vec2(24.0 + 14.0 * beat, 7.0 + 3.0 * beat);
    float e = length(e2);
    float foam = smoothstep(1.0, 0.2, e) * (0.35 + 0.65 * noise(P * 0.3 + vec2(time * 1.5, -time * 3.0)));
    lay(acc, vec3(0.85, 0.96, 1.0), foam * 0.75);
    float ringA = (P.y > base - 2.0) ? smoothstep(2.6, 1.0, e) : 0.0;
    float rings = smoothstep(0.75, 1.0, sin(e * 5.0 - time * 5.0)) * ringA * step(0.7, e);
    lay(acc, vec3(0.75, 0.94, 1.0), rings * 0.45);
    for (int i = 0; i < 9; i++) {
        float h1 = hash(vec2(float(i), 1.7)), h2 = hash(vec2(float(i), 5.3));
        float ph = fract(time * (0.9 + 0.6 * h2) * (1.0 + 0.6 * beat) + h1);
        vec2 p = B + vec2((h1 - 0.5) * 70.0 * ph, -(18.0 + 30.0 * h2 + 25.0 * beat) * 4.0 * ph * (1.0 - ph));
        float dot_ = smoothstep(1.8, 0.6, length(P - p)) * (1.0 - ph);
        lay(acc, vec3(0.9, 0.98, 1.0), dot_ * 0.9);
    }

    fragColor = acc * qt_Opacity;
}
