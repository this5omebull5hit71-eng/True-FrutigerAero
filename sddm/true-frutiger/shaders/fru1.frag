#version 440
#extension GL_GOOGLE_include_directive : require
// Mundo Frutiger, cielo: Darwin entre las lomas, aurora y ciudad que crece
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 reg;
    float t;
    float e;
};
layout(binding = 1) uniform sampler2D cie;
layout(binding = 2) uniform sampler2D gas;
#include "comun.glsl"

// ---------- Ciudad detrás de las lomas (su base queda tapada por la foto) ----------
// Como la primera versión, que el usuario prefirió: cerca, grande y con rascacielos.
const float CITY_Y = 446.0;              // pie de los edificios (escondido tras la hierba)
const float CITY_X = 860.0;              // centro (los más altos)
vec4 city(vec2 P) {
    if (P.x < 560.0 || P.x > 1250.0 || P.y > CITY_Y) return vec4(0.0);
    float env = exp(-pow((P.x - CITY_X) / 230.0, 2.0));
    for (int layer = 0; layer < 2; layer++) {
        float w = layer == 0 ? 15.0 : 22.0;
        float off = float(layer) * 7.0;
        float id = floor((P.x - 560.0 + off) / w);
        float fx = fract((P.x - 560.0 + off) / w);
        float hh = (layer == 0 ? 30.0 : 40.0) + (layer == 0 ? 60.0 : 130.0) * env * (0.35 + 0.65 * h2(vec2(id, float(layer) + 3.0)));
        if (h2(vec2(id, 9.0 + float(layer))) > 0.85) hh *= 1.3;               // alguna torre
        hh *= smoothstep(0., 1., e*2.1 - .35 - .75*h2(vec2(id, 77. + float(layer))));   // crece
        hh *= 1. - .42*smoothstep(260., 90., abs(P.x - 683.));                          // no le tapa la cara
        if (hh < 2.) continue;
        if (P.y > CITY_Y - hh && fx > 0.06 && fx < 0.94) {
            vec3 b = layer == 0 ? vec3(0.012, 0.02, 0.045) : vec3(0.03, 0.05, 0.1);
            b += vec3(0.05, 0.08, 0.15) * smoothstep(0.7, 0.94, fx) * 0.6;      // lado que da a la luna
            vec2 wc = floor(P / vec2(3.0, 4.0));
            vec2 wf = fract(P / vec2(3.0, 4.0));
            float on = step(0.84, h2(wc + id * 7.3)) * step(0.3, wf.x) * step(0.3, wf.y) * step(CITY_Y - hh + 4.0, P.y);
            vec3 lamp = h2(wc * 1.7 + id) > 0.4 ? vec3(1.0, 0.78, 0.45) : vec3(0.55, 0.8, 1.0);
            b += lamp * on * (layer == 0 ? 0.85 : 0.5);
            // luz roja en lo alto de las torres
            if (hh > 120.0) b += vec3(1.0, 0.15, 0.1) * smoothstep(2.0, 0.5, length(P - vec2(560.0 - off + (id + 0.5) * w, CITY_Y - hh - 2.0)));
            return vec4(b, 1.0);
        }
    }
    return vec4(0.0);
}

void main(){vec2 P=P0;vec3 col=texture(cie,qt_TexCoord0).rgb;float a=smoothstep(.25,1.,e);
  {vec4 g=texture(gas,qt_TexCoord0);col=col*(1.-g.a*.93)+g.rgb*vec3(.80,.95,1.10);}
  float o=0.;vec3 au=vec3(0);for(int i=0;i<3;i++){float f=float(i);float y=205.+f*46.+46.*sin(P.x*.0042+t*.16+f*1.9)+18.*sin(P.x*.011-t*.22+f);float d=P.y-y;float r=.55+.45*ns(vec2(P.x*.028+f*7.,t*.35));float v=step(0.,d)*exp(-d/7.)+step(d,0.)*exp(d/(62.+20.*f))*.62;au+=mix(vec3(.12,1.,.72),vec3(.25,.55,1.),f*.42+.25*sin(P.x*.004))*v*r;}
  col+=au*.26*a*smoothstep(430.,250.,P.y);
  vec4 ct=city(P);col=mix(col,ct.rgb*1.15,ct.a);fragColor=vec4(col,1.);}
