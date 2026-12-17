#version 440
// AGUA DENTRO DE LA PASTILLA DE LA FECHA (shell.qml, con el calendario acuario abierto):
// sube desde la rotura hasta llenarla, del mismo color que el nacimiento de la cascada.
// Compilar: /usr/lib/qt6/bin/qsb --qt6 -o pill.frag.qsb pill.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;          // reloj del acuario
    float fill;       // 0 = vacía, 1 = llena
    vec2 size;
};
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x),
               mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    // Forma de pastilla (esquinas del todo redondas)
    float r = size.y * 0.5;
    vec2 q = abs(p - size * 0.5) - (size * 0.5 - r);
    float inside = clamp(0.5 - (length(max(q, 0.0)) - r), 0.0, 1.0);
    // Superficie que sube, con olas; llena del todo, queda por encima del borde
    float dx = p.x - size.x * 0.5;
    float surf = mix(size.y + 2.0, -4.0, fill) + 1.6 * sin(p.x * 0.11 + t * 3.0) + 1.0 * sin(p.x * 0.23 - t * 4.1);
    float wet = smoothstep(-0.8, 0.8, p.y - surf);
    // El mismo color que la cascada al nacer, con hilos que se van hacia la rotura
    vec3 col = vec3(0.06, 0.64, 0.76);
    float flow = 0.6 * noise(vec2(dx * 0.30, p.y * 0.12 - t * 2.2)) + 0.4 * noise(vec2(dx * 0.7 + 9.0, p.y * 0.25 - t * 3.5));
    col = mix(col, vec3(0.55, 0.95, 1.0), 0.32 * smoothstep(0.45, 0.9, flow) * smoothstep(0.0, size.y, p.y));
    col = mix(col, vec3(0.85, 1.0, 1.0), 0.6 * smoothstep(1.6, 0.2, abs(p.y - surf)) * (1.0 - smoothstep(0.85, 1.0, fill)));
    float a = 0.82 * wet * inside;
    fragColor = vec4(col * a, a) * qt_Opacity;
}
