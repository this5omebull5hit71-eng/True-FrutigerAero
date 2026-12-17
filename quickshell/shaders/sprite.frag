#version 440
// Recorte de foto (pez, paloma, margarita) pasado a noche, con un meneo opcional:
// - tint: el color de la luz que le llega (bajo el agua, azul; en el aire, la luna).
// - wiggle: cuánto se dobla la cola (peces) o el tallo (flores). tail: 0 = cola a la
//   izquierda, 1 = a la derecha (para los tallos, 2 = se dobla desde abajo).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float wiggle;
    float tail;
    vec4 tint;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    if (tail < 1.5) {
        float k = tail < 0.5 ? 1.0 - uv.x : uv.x;           // 0 en la cabeza, 1 en la cola
        uv.y += wiggle * k * k * sin(time * 7.0 - k * 4.0);
    } else {
        float k = 1.0 - uv.y;                                // 0 abajo, 1 arriba
        uv.x += wiggle * k * k * sin(time * 1.3);
    }
    vec4 c = texture(source, uv);
    vec3 rgb = c.rgb * tint.rgb + vec3(0.02, 0.05, 0.09) * c.a * tint.a;
    fragColor = vec4(rgb, c.a) * qt_Opacity;
}
