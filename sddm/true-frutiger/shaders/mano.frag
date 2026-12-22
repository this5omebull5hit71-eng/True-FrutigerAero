#version 440
#extension GL_GOOGLE_include_directive : require
// Una mano de Darwin. w = estilo de cada mundo: cristal, letras, pixeles, metal
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 reg;
    vec4 gir;
    vec4 w;
    vec3 tono;
    vec2 cen;
    float t;
    float op;
    float tam;
    float lado;
    float cierra;
};
layout(binding = 1) uniform sampler2D letras;
#include "comun.glsl"

float glifo(vec2 f,vec2 id,float r){float g=floor(h2(id+floor(t*r+h2(id)*7.)*.37)*64.);return texture(letras,(vec2(mod(g,8.),floor(g/8.))+f)/8.).r;}
mat2 ro(float a){float s=sin(a),c=cos(a);return mat2(c,-s,s,c);}
float cap(vec3 p,vec3 a,vec3 b,float r,float q){vec3 u=p-a,v=b-a;float h=clamp(dot(u,v)/dot(v,v),0.,1.);return length(u-v*h)-mix(r,q,h);}
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float dedo(vec3 p,vec3 b,float ab,float l,float do_,float g){vec3 d1=vec3(sin(ab)*cos(do_),cos(ab)*cos(do_),sin(do_));float e=do_*2.1+.10;vec3 d2=vec3(sin(ab)*cos(e),cos(ab)*cos(e),sin(e));e=do_*3.0+.18;vec3 d3=vec3(sin(ab)*cos(e),cos(ab)*cos(e),sin(e));
  vec3 a=b+d1*l*.46,c=a+d2*l*.31,f=c+d3*l*.22;float d=cap(p,b,a,g*.92,g*.72);d=smin(d,length(p-a)-g*.90,.035);d=smin(d,cap(p,a,c,g*.76,g*.62),.02);d=smin(d,length(p-c)-g*.76,.03);return smin(d,cap(p,c,f,g*.64,g*.34),.02);}
float mapa(vec3 p){vec3 q=p-vec3(0.,-.36,0.);float w=.30+.10*(q.y+.3);vec3 k=vec3(abs(q.x)-w,abs(q.y)-.30,abs(q.z+.10*q.x*q.x)-.045);float d=length(max(k,0.))+min(max(k.x,max(k.y,k.z)),0.)-.085;
  d=smin(d,cap(p,vec3(-.20,-.62,.07),vec3(-.33,-.36,.09),.13,.09),.12);d-=.012*cos(p.x*17.)*smoothstep(-.5,-.05,p.y);                 // base del pulgar y tendones
  d=smin(d,cap(p,vec3(0.,-.66,0.),vec3(0.,-1.05,-.04),.20,.16),.16);
  float c=cierra,o=.035*sin(t*1.1);
  d=smin(d,dedo(p,vec3(-.29,-.03,0.),-.24*(1.+.55*c)-o,.98,.10+.18*c+o,.088),.045);d=smin(d,dedo(p,vec3(-.10,.02,0.),-.06,1.08,.12+.34*c-o,.090),.045);
  d=smin(d,dedo(p,vec3(.10,.00,0.),.11*(1.+.8*c)+o,1.00,.15+.42*c+o,.086),.045);d=smin(d,dedo(p,vec3(.29,-.08,0.),.30*(1.+.55*c),.80,.20+.46*c-o,.076),.045);
  vec3 b=vec3(-.34,-.40,.06);d=smin(d,dedo(p,b,-.95+.25*c,.74,.22+.30*c+o,.098),.07);
  float h=length(p.xy-vec2(.0,-.36))-.140;return -smin(-d,h,.045);}
void main(){// cada trocito pasa al estilo del mundo por su cuenta: 1 cristal, 2 letras, 3 pixeles, 4 metal
  float az=h2(floor(P0/12.)+3.);vec4 q4=smoothstep(.30,.72,w);int mo=q4.x>az?1:q4.y>az?2:q4.z>az?3:q4.w>az?4:0;float T=mo==3?4.:1.;vec2 P=(floor(P0/T)+.5)*T;vec2 u=(P-C)/S*vec2(1.,-1.);u=ro(gir.z)*u;u.x*=lado;vec3 O=vec3(u,1.5),R=vec3(0.,0.,-1.);mat2 a=ro(gir.x),b=ro(gir.y);O.yz=b*O.yz;R.yz=b*R.yz;O.xz=a*O.xz;R.xz=a*R.xz;
  float z=.2,zc=0.,ce=9.;bool dio=false;for(int i=0;i<38;i++){float d=mapa(O+R*z);if(d<ce){ce=d;zc=z;}if(d<.004){dio=true;break;}z+=d*.95;if(z>3.)break;}
  float co=1.;if(!dio&&ce<.016){dio=true;z=zc;co=1.-ce/.016;}
  vec4 c=vec4(0);if(dio){vec3 p=O+R*z;vec2 e=vec2(.005,-.005);vec3 n=normalize(e.xyy*mapa(p+e.xyy)+e.yyx*mapa(p+e.yyx)+e.yxy*mapa(p+e.yxy)+e.xxx*mapa(p+e.xxx));
    vec3 ns2=n;ns2.x*=1.;vec3 L=normalize(vec3(-.55,.62,.62)),U=vec3(0.,-1.,0.);L.xy=ro(gir.z)*L.xy;L.x*=lado;L.yz=b*L.yz;L.xz=a*L.xz;U.xy=ro(gir.z)*U.xy;U.x*=lado;U.yz=b*U.yz;U.xz=a*U.xz;float df=pow(max(dot(n,L),0.),1.2),ri=pow(1.-max(dot(n,-R),0.),2.8),ao=clamp(mapa(p+n*.09)/.09,0.,1.)*.7+.3;ao*=clamp(mapa(p+n*.28)/.28,0.,1.)*.5+.5;
    float so=1.,q=.05;for(int i=0;i<7;i++){float m=mapa(p+n*.02+L*q);so=min(so,8.*m/q);q+=clamp(m,.04,.15);}so=clamp(so,0.,1.);
    vec3 k=vec3(.92,.95,.93)*(.84+.22*ns(p.xy*9.))*(vec3(.86,.97,.95)*df*so*1.15+vec3(.05,.065,.07)*ao+tono*max(dot(n,normalize(U*.9+vec3(0.,0.,.4))),0.)*.34*ao)+tono*ri*.40+vec3(.8,.9,.9)*pow(max(dot(reflect(R,n),L),0.),24.)*.16*so;
    float es=pow(max(dot(reflect(R,n),L),0.),30.)*so,l0=dot(k,vec3(.3,.5,.2)),hq=length(p.xy-vec2(0.,-.36));
    if(mo==1){vec3 ir=.5+.5*cos(6.283*(vec3(0.,.33,.67)+ri*1.1+p.y*.55+n.x*.3));float ca=pow(1.-abs(ns(p.xy*6.+vec2(t*.35,-t*.25))-.5)*2.,7.);k=vec3(.03,.24,.34)*(.55+.9*df*so)*ao+k*vec3(.30,.52,.60)+vec3(.35,.95,1.)*ca*.22+ir*ri*.85+vec3(1.)*es*.9;co*=mix(.80,1.,clamp(ri*1.5+es,0.,1.));}
    if(mo==2){vec2 ce2=vec2(6.,9.);float g=glifo(fract(P0/ce2),floor(P0/ce2)+400.,2.5);k=mix(vec3(.05,.95,.35),vec3(.80,1.,.88),smoothstep(.35,1.,l0))*(g*(.20+l0*1.9)+l0*.30+ri*.25);}
    if(mo==4){float se=0.;for(int i=0;i<3;i++){float yy=float[3](.02,.44,.72)[i];se+=smoothstep(.030,.008,abs(p.y-yy+.10*p.x*p.x));}se+=smoothstep(.030,.006,abs(hq-.205));float pu=.65+.35*sin(t*2.2-p.y*5.);k=vec3(.060,.075,.092)*(.6+3.2*df*so)*ao+vec3(.55,.72,.85)*(es*1.3+ri*.28)+vec3(1.,.50,.16)*(se*pu*1.15+exp(-abs(hq-.205)*16.)*.28);}
    if(T>3.){float l=pow(clamp(dot(k,vec3(.34,.5,.16))*1.2,0.,1.),.72)*5.;float by=mod(floor(P.x/4.)+floor(P.y/4.),2.)*.45+.15;l=floor(l+by);k=l<1.?vec3(.055,.035,.13):l<2.?vec3(.20,.10,.34):l<3.?vec3(.47,.25,.52):l<4.?vec3(.86,.60,.68):vec3(1.,.90,.84);if(co<.6)co=0.;else co=1.;}
    float mu=smoothstep(-.70,-1.02,p.y+.10*(ns(p.xy*8.+t*.3)-.5));k=mix(k,vec3(.008,.012,.016),mu*(mo==0||mo==4?1.:.0));co*=1.-smoothstep(-.86,-1.16,p.y+.24*(ns(p.xy*6.-t*.4)-.5));c=vec4(k,1.)*co;}
  c.rgb+=tono*exp(-max(ce,0.)*10.)*.055*(1.-c.a)*smoothstep(-1.1,-.6,u.y);c.a=max(c.a,.38*exp(-max(ce,0.)*13.)*smoothstep(-1.1,-.6,u.y));fragColor=c*op;}
