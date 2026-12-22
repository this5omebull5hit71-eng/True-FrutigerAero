#version 440
// BURBUJA DEL NAVEGADOR (WebBubble.qml): una burbuja de cristal con un mundo dentro, como el
// icono de un navegador, que sale del borde de abajo estirando un cuello y se despega.
// El mundo es una esfera de verdad: el mapa (assets/mundo/mapa.png) gira con `spin`.
// Medidas en px desde el borde de abajo, con x = 0 en el centro de la burbuja.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float spin;       // giro del mundo (radianes)
    float blurx;      // velocidad del giro: difumina el mapa para que no parpadee
    float cy;         // altura del centro sobre el borde de abajo
    float radius;
    float stretch;    // 1 = redonda; más = alargada hacia arriba
    float neck;       // medio grosor del cuello en su punto más fino (negativo = roto)
    float grip;       // dónde agarra el cuello a la burbuja; 1,57 = ya no hay cuello
    float open;       // 0 a 1: la burbuja se disuelve al abrirse la ventana
    float low;        // px sobre el borde donde empieza este dibujo
    vec2 size;
};
layout(binding = 1) uniform sampler2D map;
const float TAU = 6.28318;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec3 p) {
    vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    vec2 a = i.xy + i.z * vec2(37.0, 17.0), b = a + vec2(37.0, 17.0), e = vec2(0, 1);
    return mix(mix(mix(hash(a), hash(a + e.yx), f.x), mix(hash(a + e.xy), hash(a + e.yy), f.x), f.y),
               mix(mix(hash(b), hash(b + e.yx), f.x), mix(hash(b + e.xy), hash(b + e.yy), f.x), f.y), f.z);
}
// Silueta: burbuja + cuello. El cuello es una curva que sale tangente a la burbuja (a `grip`
// radianes bajo su ecuador), se afina hasta `neck` y se abre como un charco en el borde.
float shape(vec2 P) {
    float ball = length(vec2(P.x * sqrt(stretch), (P.y - cy) / stretch)) - radius;
    float ya = cy - radius * stretch * sin(grip);
    if (P.y > ya || ya < 1.0 || grip > 1.45) return ball;
    float xa = radius / sqrt(stretch) * cos(grip), yw = ya * 0.42, w, k;     // k = pendiente
    float sink = exp(min(neck, 0.0) / 22.0);                                  // roto: el charco se hunde
    if (P.y > yw * sink) {
        float h = ya - yw, s = max(P.y - yw, 0.0) / h, m = min(tan(grip) / pow(stretch, 1.5) * h, 3.0 * max(xa - neck, 0.0));
        w = neck + (xa - neck) * s * s * (3.0 - 2.0 * s) + m * s * s * (s - 1.0);
        k = ((xa - neck) * 6.0 * s * (1.0 - s) + m * s * (3.0 * s - 2.0)) / h;
    } else {
        float s = 1.0 - P.y / (yw * sink);
        w = neck + (150.0 - neck) * s * s * s;
        k = (150.0 - neck) * 3.0 * s * s / (yw * sink);
    }
    return min(ball, (abs(P.x) - w) / sqrt(1.0 + k * k));
}

vec4 globe(vec2 q, float r) {                                      // q: -1..1 dentro del mundo
    float z = sqrt(max(1.0 - r * r, 0.0));
    vec3 n = vec3(q, z);
    const float K = 0.36;                                          // inclinación del eje
    vec3 m = vec3(n.x * cos(K) + n.y * sin(K), -n.x * sin(K) + n.y * cos(K), n.z);
    float lat = asin(clamp(m.y, -1.0, 1.0)), lon = atan(m.x, m.z) - spin;
    vec2 uv = vec2(fract(lon / TAU + 0.5), 0.5 - lat / 3.14159);
    float land = 0.0;
    for (int i = -1; i <= 1; i++) land += textureLod(map, vec2(fract(uv.x + float(i) * blurx), uv.y), 0.0).r;
    land /= 3.0;
    vec3 s = vec3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon));   // punto fijo en el mundo
    float rough = noise(s * 7.0) * 0.6 + noise(s * 17.0) * 0.4;
    float shelf = smoothstep(0.02, 0.45, land);
    land = smoothstep(0.42, 0.58, land + (rough - 0.5) * 0.22);

    vec3 sea = mix(vec3(0.00, 0.22, 0.56), vec3(0.02, 0.66, 0.88), 0.25 + 0.45 * rough * 0.6 + 0.55 * shelf);
    float dry = smoothstep(0.50, 0.12, abs(abs(lat) - 0.42) / 0.55) * smoothstep(0.35, 0.65, noise(s * 3.0 + 5.0));
    vec3 grass = mix(vec3(0.10, 0.50, 0.10), vec3(0.62, 0.94, 0.24), rough);
    grass = mix(grass, vec3(0.86, 0.78, 0.42), dry * 0.25);
    grass = mix(grass, vec3(0.92, 0.98, 1.0), smoothstep(1.02, 1.22, abs(lat) + rough * 0.15));
    vec3 col = mix(sea, grass, land);
    // nubes, que van un poco más rápido que el suelo
    float cl = time * 0.10;
    vec3 k = vec3(s.x * cos(cl) + s.z * sin(cl), s.y * 2.1, -s.x * sin(cl) + s.z * cos(cl));
    float cloud = smoothstep(0.54, 0.80, noise(k * 3.2 + 9.0) * 0.62 + noise(k * 8.0) * 0.38);
    col = mix(col, vec3(0.97, 1.0, 1.0), cloud * 0.80);

    // luz, meridianos y paralelos de luz (lo que hace que se lea como "navegador")
    float lit = smoothstep(-0.35, 0.80, dot(n, normalize(vec3(-0.45, 0.62, 0.62))));
    col *= mix(vec3(0.20, 0.30, 0.48), vec3(1.10), lit);
    vec2 g = vec2(lon / TAU * 12.0, lat / 3.14159 * 6.0);
    vec2 w = vec2(12.0 / TAU / max(cos(lat), 0.12), 6.0 / 3.14159) / (radius * 0.74) / max(z, 0.22);
    vec2 l = smoothstep(w * 1.3, w * 0.3, abs(fract(g + 0.5) - 0.5));
    l.x *= smoothstep(0.10, 0.30, cos(lat));
    col += vec3(0.55, 0.95, 1.0) * max(l.x, l.y) * 0.42 * smoothstep(0.0, 0.35, z);

    // reflejos Aero: media luna de luz arriba, sol en el mar y atmósfera en el canto
    col += vec3(1.0, 0.99, 0.92) * pow(max(dot(n, normalize(vec3(-0.34, 0.46, 1.0))), 0.0), 60.0) * (1.0 - 0.6 * land) * 0.75;
    float gl = smoothstep(1.0, 0.80, length((q - vec2(0.0, 0.50)) / vec2(0.78, 0.44)));
    col += vec3(0.85, 0.98, 1.0) * gl * smoothstep(0.10, 0.95, q.y) * 0.34;
    col = mix(col, vec3(0.35, 0.95, 1.0), pow(1.0 - z, 2.6) * 0.75);
    return vec4(min(col, vec3(1.0)), 1.0);
}

void main() {
    vec2 P = vec2((qt_TexCoord0.x - 0.5) * size.x, low + (1.0 - qt_TexCoord0.y) * size.y);
    float d = shape(P);
    if (d > 34.0) { fragColor = vec4(0.0); return; }
    vec2 q = vec2(P.x * sqrt(stretch), (P.y - cy) / stretch) / radius;
    float r = length(q), ang = atan(q.y, q.x);

    // halo cian alrededor, que se apaga hacia fuera
    float halo = exp(-max(d, 0.0) / 9.0) * 0.30 * smoothstep(34.0, 14.0, d);
    vec4 res = vec4(vec3(0.0, 0.85, 1.0) * halo, halo * 0.55);

    // Al abrirse, el cristal se va antes que el mundo: su borde ya lo lleva la ventana que crece
    float glass = 1.0 - smoothstep(0.0, 0.35, open);
    res *= glass;
    float body = smoothstep(0.8, -0.8, d);
    if (body > 0.0) {
        float in_ = -d, ball = smoothstep(1.04, 0.90, r);
        // cielo dentro del cristal: azul arriba, luz verde de pradera abajo y rayos de sol, con
        // arcoíris en la película
        vec3 irid = 0.5 + 0.5 * cos(TAU * (ang / TAU * 2.0 + r * 0.8 + time * 0.09 + vec3(0.0, 0.33, 0.67)));
        float rim = smoothstep(17.0, 0.0, in_);
        vec3 sky = mix(vec3(0.42, 0.84, 0.22), vec3(0.08, 0.50, 0.88), smoothstep(-0.95, 0.05, q.y));
        sky = mix(sky, vec3(0.60, 0.92, 1.0), smoothstep(0.2, 1.1, q.y) * 0.55);
        vec2 sq = q - vec2(-0.50, 0.80);                              // el sol, arriba a la izquierda
        float sa = atan(sq.y, sq.x);
        float rays = 0.5 + 0.5 * sin(sa * 15.0 + time * 0.7) * sin(sa * 8.0 - time * 0.5);
        float sun = exp(-dot(sq, sq) * 3.2);
        sky += vec3(1.0, 0.97, 0.76) * (sun * 0.55 + rays * 0.22 * exp(-length(sq) * 1.1));
        vec3 col = mix(sky, mix(vec3(0.45, 0.92, 1.0), irid, 0.45 * ball), rim * rim * 0.85);
        float a = mix(0.54, 0.44, 1.0 - ball) + 0.46 * rim * rim;
        // luz del mundo sobre el aire de dentro
        float g = 0.0;
        col += vec3(0.55, 0.95, 0.60) * exp(-max(r - 0.74, 0.0) * 11.0) * 0.40 * ball;

        // el mundo flota dentro
        float gr = r / 0.74;
        g = smoothstep(1.0, 1.0 - 1.6 / (radius * 0.74), gr);
        if (g > 0.0) { col = mix(col, globe(q / 0.74, gr).rgb, g); a = mix(a, 1.0, g); }

        // brillos del cristal, por encima de todo
        float ed = smoothstep(1.7, 0.2, abs(in_ - 1.4));
        float spec = smoothstep(1.0, 0.1, length((mat2(0.74, -0.67, 0.67, 0.74) * (q - vec2(-0.56, 0.62))) / vec2(0.27, 0.10))) * ball;
        float spec2 = smoothstep(1.0, 0.1, length((mat2(0.70, -0.71, 0.71, 0.70) * (q - vec2(0.62, -0.60))) / vec2(0.17, 0.055))) * ball;
        float arc = smoothstep(0.035, 0.0, abs(r - 0.90)) * smoothstep(0.55, 1.0, cos(ang - 2.25)) * ball;
        vec3 hi = vec3(0.92, 1.0, 1.0);
        float hl = clamp(spec * 0.95 + spec2 * 0.55 + arc * 0.35 + ed * 0.80, 0.0, 1.0) * glass;
        col = mix(col, hi, hl); a = max(a, hl);
        res = mix(res, vec4(min(col, vec3(1.0)) * a, a) * mix(glass, 1.0, g), body);
    }
    fragColor = res * (1.0 - open) * qt_Opacity;
}
