// Silueta de las burbujas de agua: cuerpo con esquinas redondas que acaba en un cuello. Media
// figura (la otra es su espejo): 24 puntos en pa, pb, pc más halfW, top_ y rt, que declara cada
// shader. La incluyen bubbleglass.frag (apps) y dropglass.frag (reproductor, boca arriba): al
// tocarla, compilar los dos.
vec2 pt(int i) {
    mat4 m = i < 8 ? pa : (i < 16 ? pb : pc);
    int k = i - (i / 8) * 8;
    vec4 c = m[k / 2];
    return (k - (k / 2) * 2) == 0 ? c.xy : c.zw;
}
float seg(vec2 p, vec2 a, vec2 b) {
    vec2 d = b - a, q = p - a;
    return length(q - d * clamp(dot(q, d) / max(dot(d, d), 1e-4), 0.0, 1.0));
}
// Distancia al borde: positiva dentro, negativa fuera
float edge(vec2 p) {
    vec2 a = pt(0);
    float d = 1e5;
    bool inside = false;
    if (p.y < a.y) {   // cuerpo: lados rectos y esquinas redondas
        vec2 q = vec2(p.x - (halfW - rt), (top_ + rt) - p.y);
        float box = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - rt;
        inside = box < 0.0;
        d = abs(box);
    } else {
        d = seg(p, vec2(halfW, top_ + rt), a);
    }
    for (int i = 1; i < 24; i++) {
        vec2 b = pt(i);
        d = min(d, seg(p, a, b));
        if (p.y >= a.y && p.y < b.y && p.x < mix(a.x, b.x, (p.y - a.y) / (b.y - a.y))) inside = true;
        a = b;
    }
    return inside ? d : -d;
}

