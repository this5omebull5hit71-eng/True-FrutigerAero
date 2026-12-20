#version 440
// BRILLO (OsdWorld.qml): un mundo de fantasía que asoma por el borde de abajo y sale más cuanto
// más brillo, hasta verse medio planeta. La forma es la foto de la NASA (assets/osd/tierra.jpg)
// teñida a lo Frutiger Aero: mares turquesa, tierras verdes, nubes blancas. Con poco brillo es
// de noche (ciudades encendidas); al subir, amanece. Alrededor todo se apaga poco a poco, sin
// ningún borde recto, para que no parezca pegado en la pantalla.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float level;
    float cap;        // px que asoma el planeta
    float radius;
    float slosh;      // onda de luz al cambiar (1 a 0)
    vec2 size;
};
layout(binding = 1) uniform sampler2D earth;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void main() {
    vec2 P = vec2((qt_TexCoord0.x - 0.5) * size.x, (1.0 - qt_TexCoord0.y) * size.y);
    vec2 p = P - vec2(0.0, cap - radius);
    vec2 q = p / radius;
    float r = length(q), out_ = (r - 1.0) * radius;               // px fuera del planeta
    float day = smoothstep(0.05, 0.85, level);
    float ang = atan(q.x, q.y);                                    // 0 arriba

    // ---- Fuera: penumbra azul, atmósfera y aurora, que se funden con el escritorio ----
    float o = max(out_, 0.0);
    float side = smoothstep(size.x * 0.5, size.x * 0.5 - 130.0, abs(P.x)) * smoothstep(size.y, size.y - 70.0, P.y);
    float veil = exp(-o / 62.0) * 0.62 * side;
    vec3 air = mix(vec3(0.10, 0.42, 0.95), vec3(0.35, 0.95, 1.0), day);
    float glow = exp(-o / 6.0) * 0.55 + exp(-o / 30.0) * mix(0.20, 0.28, day);
    float curt = noise(vec2(ang * 9.0 + time * 0.25, time * 0.2)) * 0.65 + noise(vec2(ang * 30.0 - time * 0.4, 4.0)) * 0.35;
    float aur = smoothstep(0.32, 0.85, curt) * smoothstep(0.0, 9.0, o) * exp(-o / (16.0 + 34.0 * curt)) * smoothstep(1.5, 0.5, abs(ang));
    vec3 ac = mix(vec3(0.30, 1.0, 0.62), vec3(0.62, 0.45, 1.0), smoothstep(8.0, 60.0, o));
    float ring = smoothstep(9.0, 0.0, abs(o - (1.0 - slosh) * 110.0)) * slosh * 0.30;
    vec3 light = (air * (glow + ring) + ac * aur * mix(0.75, 0.42, day)) * side;
    float la = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
    vec4 res = vec4(vec3(0.010, 0.035, 0.075) * veil * (1.0 - la) + light, max(veil, la * 0.85));

    // ---- El planeta ----
    float body = smoothstep(0.7, -0.7, out_);
    if (body > 0.0) {
        float turn = -0.55 + level * 0.9 + time * 0.012;           // gira al subir, como si rodara
        vec2 m = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * q * 0.985;
        vec3 c = texture(earth, vec2(0.498 + m.x * 0.446, 0.498 - m.y * 0.446)).rgb;
        float L = dot(c, vec3(0.299, 0.587, 0.114));
        float cloud = smoothstep(0.50, 0.92, L) * smoothstep(0.16, 0.02, c.r - c.b);
        float land = smoothstep(-0.05, 0.05, c.r - c.b + 0.10 * (noise(m * 5.0 + 3.0) - 0.45)) * (1.0 - cloud);
        float z = sqrt(max(1.0 - r * r, 0.0));

        vec3 sea = mix(vec3(0.00, 0.24, 0.50), vec3(0.04, 0.74, 0.86), smoothstep(0.12, 0.60, L) * 0.70 + (1.0 - z) * 0.18);
        vec3 grass = mix(vec3(0.04, 0.34, 0.12), vec3(0.42, 0.80, 0.28), smoothstep(0.22, 0.75, L));
        vec3 col = mix(sea, grass, land);
        col = mix(col, vec3(0.90, 0.96, 0.98), cloud * 0.85);

        // luz: con poco brillo solo un filo arriba; con mucho, pleno día
        vec3 n = vec3(q, z);
        float sun = dot(n, normalize(vec3(-0.42, 0.80, mix(-0.75, 0.62, day))));
        float lit = smoothstep(-0.10, 0.85, sun);
        vec3 night = col * vec3(0.05, 0.09, 0.17) + vec3(0.004, 0.014, 0.034);
        vec2 cell = floor(m * radius / 2.6);
        float town = step(0.80, hash(cell)) * smoothstep(0.42, 0.70, noise(m * 9.0 + 2.0)) * max(land, 0.55 * smoothstep(0.55, 0.75, noise(m * 4.0)));
        vec2 cf = fract(m * radius / 2.6) - 0.5;
        night += vec3(1.0, 0.74, 0.34) * town * smoothstep(0.5, 0.1, length(cf)) * (0.75 + 0.25 * sin(time * 2.0 + 40.0 * hash(cell + 2.0)));
        col = mix(night, col * mix(0.62, 1.0, lit), lit);

        // cristal Aero: brillo del sol en el mar, atmósfera en el canto y gran reflejo ovalado
        vec3 h = normalize(vec3(-0.30, 0.62, 1.0));
        col += vec3(1.0, 0.98, 0.88) * pow(max(dot(n, h), 0.0), 42.0) * (1.0 - land * 0.7) * 0.60 * day;
        float rim = pow(1.0 - z, 2.4);
        col = mix(col, air * 1.05, rim * mix(0.40, 0.62, lit));
        float gl = smoothstep(1.0, 0.55, length((q - vec2(0.0, 0.66)) / vec2(0.62, 0.29)));
        col += vec3(0.80, 0.97, 1.0) * gl * smoothstep(0.45, 0.95, q.y) * mix(0.07, 0.15, day);
        col += vec3(0.75, 1.0, 1.0) * smoothstep(1.6, 0.0, abs(out_ + 1.4)) * mix(0.35, 0.65, day);
        res = mix(res, vec4(min(col, vec3(1.0)), 1.0), body);
    }
    fragColor = res * qt_Opacity;
}
