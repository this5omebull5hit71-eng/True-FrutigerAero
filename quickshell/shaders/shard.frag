#version 440
// Trozo de cristal de la pecera rota (LockFront.qml): un triángulo recortado de la misma foto
// (pecera.png, con sourceClipRect), pasado a cristal como en lockbowl.frag, con el canto
// brillante. Los vértices (a, b, c) van en coordenadas del cuadro (0..1).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 a;
    vec2 b;
    vec2 c;
    float shine;         // brillo del canto (0..1), cambia al girar
};
layout(binding = 1) uniform sampler2D source;

float side(vec2 p, vec2 p1, vec2 p2) {
    vec2 e = p2 - p1;
    return (e.x * (p.y - p1.y) - e.y * (p.x - p1.x)) / length(e);
}

void main() {
    vec2 uv = qt_TexCoord0;
    float s1 = side(uv, a, b), s2 = side(uv, b, c), s3 = side(uv, c, a);
    float sg = sign(side(c, a, b));
    float d = min(min(s1 * sg, s2 * sg), s3 * sg);       // > 0 dentro, distancia al canto
    if (d <= 0.0) { fragColor = vec4(0.0); return; }
    vec4 t = texture(source, uv);
    float lum = dot(t.rgb, vec3(0.299, 0.587, 0.114)) * t.a;
    // cristal casi transparente: un poco del dibujo de la foto, un reflejo que cruza al girar
    // y el canto brillante
    vec3 col = mix(vec3(0.55, 0.78, 0.95), vec3(0.92, 0.98, 1.0), lum);
    float sheen = shine * smoothstep(0.12, 0.0, abs(uv.x - uv.y + 0.6 * shine - 0.3));
    float al = 0.07 + 0.12 * lum + 0.45 * sheen;
    float edge = smoothstep(0.035, 0.0, d);
    col = mix(col, vec3(0.95, 0.99, 1.0), max(edge, sheen));
    al = max(al, edge * (0.55 + 0.45 * shine));
    al *= smoothstep(0.0, 0.01, d);
    fragColor = vec4(col * al, al) * qt_Opacity;
}
