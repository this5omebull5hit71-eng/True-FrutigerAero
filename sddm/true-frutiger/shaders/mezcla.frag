#version 440
#extension GL_GOOGLE_include_directive : require
// El espacio, Darwin y el mundo que se abre
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 reg;
    vec4 w;
    vec4 ax;
    vec4 ay;
    vec4 dor;
    float t;
    float op;
};
layout(binding = 1) uniform sampler2D gas;
layout(binding = 2) uniform sampler2D m0;
#define CON_MASCARA
#include "comun.glsl"

const vec3 T[4]=vec3[4](vec3(.25,.9,1.),vec3(.2,1.,.45),vec3(1.,.55,.50),vec3(1.,.58,.28));
void main(){vec2 P=P0,u=qt_TexCoord0;vec4 d=dist4(P);
  vec3 n=mix(vec3(.004,.007,.016),vec3(.014,.026,.045),P.y/768.);n+=vec3(.05,.085,.13)*pow(fb(vec2(P.x*.003-t*.02,P.y*.006+t*.01)),2.)*.8;vec2 c=floor(P/3.);if(h2(c)>.9965)n+=vec3(.75,.88,1.)*pow(h2(c+4.),4.)*(.6+.4*sin(t+h2(c)*40.));
  vec4 k=exp(-d*d*150.)*.13*op;n+=T[0]*k.x+T[1]*k.y+T[2]*k.z+T[3]*k.w;
  vec4 su=exp(-d*d*16.)*.13*dor;n+=T[0]*su.x+T[1]*su.y+T[2]*su.z+T[3]*su.w;   // un mundo dormido solo tine el espacio
  {vec4 g=texture(gas,u);n=n*(1.-g.a)+g.rgb;}
  vec4 m=masc(P);float r=dot(m,w*1.55-d)+(ns(P*.007+t*.1)-.5)*.13-.10;float p=smoothstep(0.,.30,r);vec3 col=n;
  if(p>0.){vec2 dd=(1.-p)*vec2(ns(P*.012+t*.3)-.5,ns(P*.012-t*.3+9.)-.5)*.05;vec2 q=u+dd;vec3 a=vec3(0);if(m.x>.002)a+=texture(m0,q).rgb*m.x;
    vec3 tt=T[0]*m.x+T[1]*m.y+T[2]*m.z+T[3]*m.w;float bo=1.-dot(m,m);col=mix(n,a,p)+tt*(bo*bo*.75+p*(1.-p)*.35);}
  fragColor=vec4(col,1.);}
