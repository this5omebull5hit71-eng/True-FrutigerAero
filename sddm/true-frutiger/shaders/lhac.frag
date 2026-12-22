#version 440
#extension GL_GOOGLE_include_directive : require
// Logo hacker: letras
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
layout(binding = 2) uniform sampler2D letras;
#define CON_LOGO
#include "comun.glsl"

float glifo(vec2 f0,vec2 id,float r){float g=floor(h2(id+floor(t*r+h2(id)*7.)*.37)*64.);vec2 f=f0;return texture(letras,(vec2(mod(g,8.),floor(g/8.))+f)/8.).r;}

void main(){vec2 P=P0;vec2 cel=S*vec2(1./42.,1./28.),q=P-C,id=floor(q/cel),c=(id+.5)*cel+C;float d=lg(c).r,dr=lg(P).r;
  float m=smoothstep(-.004,.012,d);float bor=m*smoothstep(.05,.004,d);float y=(c.y-C.y)/S;float onda=exp(-pow((y-mod(t*.32,1.9)+.75)*12.,2.));
  float g=glifo(fract(q/cel),id+90.,3.+4.*viva);float lv=step(.5-1.*clamp(.25+fill,0.,1.),y);
  float I=g*m*(.36+.30*h2(id+floor(t*3.))+.65*bor+.9*onda+.35*lv);
  vec3 k=mix(vec3(.03,.9,.30),vec3(.78,1.,.86),clamp(bor*.45+onda*.8,0.,1.))*I*1.35;float a=smoothstep(-.012,.01,dr)*.90;
  k+=vec3(0.,.15,.055)*m+vec3(.25,1.,.5)*exp(-pow((dr-.002)*S/1.3,2.))*.55;k*=.86+.14*sin(P.y*2.1);
  if(h2(vec2(floor(t*7.),3.))>.90){float b=step(.5,h2(vec2(floor(P.y/14.),floor(t*14.))));k=mix(k,k.grb,b*.35*viva);}
  k+=vec3(0.,.42,.15)*exp(min(dr,0.)*10.)*(.10+.32*viva)*smoothstep(1.,.75,length((P-C)/S));sale(vec4(k,a),P);}
