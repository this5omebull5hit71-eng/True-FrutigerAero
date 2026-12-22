#version 440
#extension GL_GOOGLE_include_directive : require
// Mundo Frutiger, delante: burbujas y luciernagas
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 reg;
    float t;
    float e;
};
layout(binding = 1) uniform sampler2D bg;
#include "comun.glsl"

vec3 B(vec2 P){return texture(bg,clamp(P/vec2(1366.,768.),.001,.999)).rgb;}
void main(){vec2 P=P0;vec3 col=B(P);
  for(int i=0;i<15;i++){float f=float(i);float k=fract(h2(vec2(f,31.))+t*(.022+.022*h2(vec2(f,12.))));vec2 o=vec2(h2(vec2(f,21.))*1366.+26.*sin(t*.5+f*2.),810.-k*900.);float R=(7.+34.*pow(h2(vec2(f,14.)),2.))*smoothstep(f*.04,f*.04+.35,e);vec2 q=(P-o)/max(R,.1);float l=length(q);if(l<1.){vec3 b=B(P-q*l*l*R*1.3);b+=(.5+.5*cos(6.2832*(l*.8+q.x*.3+f*.2+vec3(0.,.33,.67))))*pow(l,5.)*.4+vec3(.8,1.,1.)*(smoothstep(.34,0.,length(q+vec2(.42,.45)))*.7+pow(l,14.)*.35);col=mix(col,b,smoothstep(1.,.95,l));}}
  for(int i=0;i<18;i++){float f=float(i);vec2 o=vec2(h2(vec2(f,41.))*1366.+40.*sin(t*.35+f),420.+h2(vec2(f,43.))*170.+22.*sin(t*.6+f*1.7));float l=length(P-o);col+=vec3(.75,1.,.35)*(exp(-l*.32)+.25*exp(-l*.07))*pow(.5+.5*sin(t*1.6+f*2.4),2.)*.85*smoothstep(.6,1.,e);}
  vec2 F=P-vec2(1110.,112.);float fl=0.;for(int i=0;i<5;i++){float f=float(i);vec2 o=vec2(1110.,112.)+(vec2(683.,384.)-vec2(1110.,112.))*(.45+f*.36);float r=length(P-o)/(16.+22.*h2(vec2(f,3.)));fl+=smoothstep(1.,.93,r)*(.25+.75*smoothstep(.3,1.,r))*.055;}
  col+=vec3(.55,.9,1.)*fl*smoothstep(.7,1.,e);fragColor=vec4(col,1.);}
