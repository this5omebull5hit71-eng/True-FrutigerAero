#version 440
#extension GL_GOOGLE_include_directive : require
// Logo pixel art: montana
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 reg;
    vec2 cen;
    float t;
    float fill;
    float tam;
    float viva;
    float op;
    float dorm;
};
layout(binding = 1) uniform sampler2D logo;
#define CON_LOGO
#include "comun.glsl"

const vec3 K[8]=vec3[8](vec3(.075,.06,.19),vec3(.13,.085,.31),vec3(.25,.12,.43),vec3(.44,.17,.50),vec3(.70,.25,.50),vec3(.92,.40,.43),vec3(1.,.63,.40),vec3(1.,.85,.55));
float bay(vec2 c){int x=int(mod(c.x,4.)),y=int(mod(c.y,4.));float b[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);return (b[y*4+x]+.5)/16.;}
float cresta(float x,float s,float k){return floor((ns(vec2(x*.012*k,s))*.7+ns(vec2(x*.04*k,s+4.))*.3)*22.)*4.;}

void main(){float n=mix(34.,96.,smoothstep(0.,.8,viva));n=floor(n/8.)*8.;vec2 z=(floor((P0-C)/S*n)+.5)/n;vec2 P=C+z*S,q=z,c=floor(z*n);float d=lg(P).r;vec4 k=vec4(0);
  if(d<=0.&&abs(q.x)<.17&&q.y>.02&&q.y<.45&&lg(P+vec2(0.,-.17*S)).r+lg(P+vec2(-.16*S,.02*S)).r+lg(P+vec2(.16*S,.02*S)).r>.0){float lz=1.-length((q-vec2(0.,.33))/vec2(.19,.36));lz+=.06*sin(floor(t*7.)*2.3)-.35*(1.-viva);k=vec4(lz+bay(c)*.18>.72?vec3(1.,.86,.48):lz+bay(c)*.2>.48?vec3(.98,.52,.24):lz+bay(c)*.2>.26?vec3(.58,.20,.24):vec3(.17,.07,.18),1.);}
  if(d>0.){vec3 col;float lad=q.x+.035*sin(q.y*30.)-.02+(ns(q*13.)-.5)*.10;bool luz=lad>0.;float niv=-.10+.05*floor(4.*ns(vec2(q.x*22.,1.)))-.025*floor(3.*ns(vec2(q.x*60.,6.)));
    if(q.y<niv)col=luz?vec3(1.,.95,.90):vec3(.66,.62,.90);else if(q.y<niv+.022)col=luz?vec3(.93,.68,.70):vec3(.46,.40,.72);
    else{float r=h2(floor(q*vec2(36.,54.)));col=luz?(r>.74?vec3(.76,.40,.52):vec3(.62,.31,.49)):(r>.76?vec3(.31,.18,.45):vec3(.24,.13,.38));}
    if(d<1.1/n)col=q.x>0.&&q.y<.3?vec3(1.,.86,.66):col*.72;
    float ln=fract((q.x+q.y)*.8-t*.22);if(ln<.035&&viva>.5)col=mix(col,vec3(1.),.45);k=vec4(col,1.);}
  k.rgb+=vec3(1.,.42,.35)*floor(exp(min(lg(P0).r,0.)*9.)*5.+bay(c)-.5)/5.*(.05+.12*viva)*(1.-k.a);sale(k,P0);}
