#version 440
// Foto de algo transparente (burbuja de jabón, salpicadura, nube) sobre la noche: lo oscuro de
// la foto se vuelve transparente (bright: cuánto), y todo se tiñe con la luz de la luna (tint).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 tint;          // rgb multiplica; a = cuánto se vuelve transparente lo oscuro
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 c = texture(source, qt_TexCoord0);
    float lum = max(c.r, max(c.g, c.b));
    float a = c.a * mix(1.0, smoothstep(0.08, 0.7, lum), tint.a);
    vec3 col = c.rgb * tint.rgb;
    fragColor = vec4(col * a, a) * qt_Opacity;
}
