#version 440
#extension GL_GOOGLE_include_directive : require
// Logo de Frutiger Aero: cristal con agua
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
vec3 iris(float a){return .5+.5*cos(6.2832*(a+vec3(0.,.33,.67)));}
vec4 cristal(vec2 P){
  vec2 v=lg(P);float d=v.r;float a=smoothstep(-.0025,.0025,d);if(a<=0.)return vec4(0);
  float e=.006;vec2 g=vec2(lg(P+vec2(e*S,0)).g-lg(P-vec2(e*S,0)).g,lg(P+vec2(0,e*S)).g-lg(P-vec2(0,e*S)).g);
  vec3 n=normalize(vec3(-g*2.6,1.));vec2 q=(P-C)/S;
  vec3 r=vec3(B(P+n.xy*46.).r,B(P+n.xy*52.).g,B(P+n.xy*58.).b);
  float lv=mix(.5,-.5,fill)+.007*sin(q.x*26.+t*2.6)+.005*sin(q.x*41.-t*3.7);
  float w=smoothstep(-.003,.003,q.y-lv);
  float hondo=clamp((q.y-lv)*1.6,0.,1.);
  vec3 agua=mix(vec3(.10,.78,.95),vec3(.01,.20,.48),hondo);
  float ca=pow(1.-abs(sin(ns(q*17.+vec2(t*.5,t*.25))*5.+t*.7)),5.);
  agua+=vec3(.35,.9,.9)*ca*.38*(1.-hondo*.6);
  vec3 col=mix(r*1.12+vec3(.02,.07,.1),mix(r,agua,.74),w);
  col+=vec3(.75,1.,1.)*exp(-abs(q.y-lv)*190.)*.8*step(.02,fill);
  for(int i=0;i<9;i++){float f=float(i);float k=fract(h2(vec2(f,3.))+t*(.09+.07*h2(vec2(f,8.))));vec2 c=vec2((h2(vec2(f,1.))-.5)*.72+.012*sin(t*2.+f*3.),.46-k*.9);float R=.006+.011*h2(vec2(f,5.));float l=length(q-c)/R;if(c.y>lv)col+=vec3(.75,1.,1.)*(smoothstep(1.,.86,l)*smoothstep(.5,1.,l)*.75+smoothstep(.45,.0,length((q-c)/R+vec2(.35,.4)))*.8);}
  float rim=1.-clamp(d/.05,0.,1.);
  col=mix(col,col+iris(q.x*1.3+q.y*.9+t*.03)*vec3(.55,.9,1.),rim*rim*.42);
  col+=vec3(.7,1.,1.)*pow(rim,7.)*.95;
  float sp=max(dot(n,normalize(vec3(.42,-.62,.66))),0.);col+=vec3(.9,1.,1.)*pow(sp,26.)*1.1;
  float cut=smoothstep(.012,-.012,q.y+.06+.55*pow(q.x+.1,2.));
  col+=vec3(.75,.95,1.)*cut*mix(.05,.23,clamp(.5-q.y,0.,1.))*smoothstep(.012,.03,d);
  float pasa=exp(-pow((q.x+q.y*.45-mod(t*.28,3.2)+1.1)*11.,2.));col+=vec3(.8,1.,1.)*pasa*.3;
  return vec4(col*a,a);}
void main(){vec2 P=P0;float pie=C.y+.452*S;float d=lg(P).r;
  vec3 g=vec3(.1,.62,.85)*exp(min(d,0.)*13.)*(.10+.24*viva)*smoothstep(1.,.75,length((P-C)/S));
  g+=vec3(.12,.75,.85)*exp(-length((P-vec2(C.x,pie+4.))/vec2(S*.42,S*.04))*1.5)*.55*viva;vec4 c=vec4(g,0.);
  if(P.y>pie){float D=P.y-pie;vec2 q=vec2(P.x+(ns(vec2(P.x*.02,P.y*.24-t*1.8))-.5)*(6.+D*.35),pie-D*1.9-2.);vec4 m=cristal(q);m*=.5*viva*exp(-D/90.);c=c*(1.-m.a)+m*vec4(.55,.8,.95,1.);}
  vec4 k=cristal(P);c=c*(1.-k.a)+k;sale(c,P);}
