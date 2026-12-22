#version 440
#extension GL_GOOGLE_include_directive : require
// Logo futurista: vidrio oscuro y orbitas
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
layout(binding = 2) uniform sampler2D bg;
#define CON_LOGO
#include "comun.glsl"

vec3 B(vec2 P){return texture(bg,clamp(P/vec2(1366.,768.),.001,.999)).rgb;}
float anillo(vec2 P,float a,float rx,float ry,float vel,out float fr){vec2 q=P-vec2(C.x,C.y+S*.03);float s=sin(a),c=cos(a);q=mat2(c,-s,s,c)*q;fr=q.y;vec2 k=q/vec2(rx,ry);float r=length(k);float g=abs(r-1.)*ry/max(.25,length(vec2(k.x*ry/rx,k.y)));float an=atan(k.y,k.x)+t*vel;float tr=step(.10,fract(an*6./6.2832*2.));float md=step(.5,fract(an*90./6.2832));float g2=abs(r-1.05)*ry/max(.25,length(vec2(k.x*ry/rx,k.y)));return exp(-g*g/1.3)*(.35+.65*tr)+exp(-g2*g2/5.)*md*.35+exp(-g/9.)*.10;}
void main(){vec2 P=P0;vec3 col=vec3(0);float al=0.,A=smoothstep(.15,1.,viva);float f1,f2;
  float a1=anillo(P,.20,S*mix(.3,.72,A),S*mix(.06,.15,A),.22,f1),a2=anillo(P,-.34,S*mix(.25,.62,A),S*mix(.08,.21,A),-.16,f2);vec3 c1=vec3(1.,.47,.18),c2=vec3(.72,.9,1.);
  col+=(c1*a1*step(f1,0.)+c2*a2*step(f2,0.)*.6)*A;
  vec2 v=lg(P);float d=v.r;vec2 q=(P-C)/S;
  float e=.005;vec2 g=vec2(lg(P+vec2(e*S,0)).g-lg(P-vec2(e*S,0)).g,lg(P+vec2(0,e*S)).g-lg(P-vec2(0,e*S)).g);vec3 n=normalize(vec3(-g*2.2,1.));
  col+=vec3(.45,.72,1.)*exp(min(d,0.)*13.)*(.08+.16*A)*smoothstep(1.,.75,length((P-C)/S));
  float m=smoothstep(-.002,.002,d);
  if(m>0.){vec3 r=B(P+n.xy*70.)*1.1;vec3 k=mix(vec3(.05,.058,.075),vec3(.11,.125,.15),n.x*.5+.5-q.y*.5);k+=r*.55;
    k+=vec3(.75,.86,1.)*pow(max(dot(n,normalize(vec3(-.5,-.6,.6))),0.),10.)*.55;k+=vec3(1.,.5,.2)*pow(max(dot(n,normalize(vec3(.75,.5,.35))),0.),5.)*.75;
    k+=vec3(.85,.93,1.)*exp(-pow(d*S/1.5,2.))*1.2+vec3(.6,.8,1.)*exp(-pow((d-.026)*S/1.,2.))*.6;
    float ln=step(.965,fract(q.y*26.))*smoothstep(.03,.05,d);k+=vec3(.5,.65,.85)*ln*.22;
    float lv=mix(.5,-.5,fill);k+=vec3(1.,.50,.20)*step(lv,q.y)*(.10+.5*step(.5,fract(q.y*52.))*smoothstep(.034,.045,d))*.75;
    float b=mod(t*.22,1.5)-.75;k+=vec3(.85,.95,1.)*(exp(-abs(q.y-b)*160.)*.85+exp(-max(b-q.y,0.)*14.)*step(q.y,b)*.10);
    float tr=step(h2(vec2(floor(q.y*60.),2.)),1.05);col=col*(1.-m)+k*m;al=m;}
  col+=(c1*a1*step(0.,f1)*1.15+c2*a2*step(0.,f2)*.75)*A;
  if(P.y>C.y+.46*S){float D=P.y-C.y-.46*S;float d2=lg(vec2(P.x+(ns(vec2(P.x*.03,P.y*.3-t))-.5)*(4.+D*.3),C.y+.452*S-D*1.8)).r;col+=(vec3(.5,.75,1.)*exp(-pow(d2*S/4.,2.))*.35+vec3(1.,.45,.18)*smoothstep(0.,.02,d2)*.12)*exp(-D/70.)*A;}
  sale(vec4(col,al),P);}
