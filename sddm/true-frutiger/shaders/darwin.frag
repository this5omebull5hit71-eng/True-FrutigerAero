#version 440
#extension GL_GOOGLE_include_directive : require
// Darwin: cabeza, cuello y abrigo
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
    float luz;
};
#include "comun.glsl"

// Darwin con la cara de Gaster (sprite "mysteryman"): ojo caido con grieta hacia arriba, ojo ovalado con
// grieta hasta la boca, sonrisa negra. Gigante, saliendo de la oscuridad. C = centro de la cabeza, S = medio alto
mat2 ro(float a){float s=sin(a),c=cos(a);return mat2(c,-s,s,c);}
float elip(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0*(k0-1.)/max(k1,.001);}
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float smax(float a,float b,float k){return -smin(-a,-b,k);}
float segm(vec2 p,vec2 a,vec2 b){vec2 q=p-a,r=b-a;return length(q-r*clamp(dot(q,r)/dot(r,r),0.,1.));}
vec3 cab(vec3 p){p.y+=.55;p.xy=ro(gir.z)*p.xy;p.yz=ro(-gir.y)*p.yz;p.xz=ro(gir.x)*p.xz;p.y-=.55;return p;}
// ojos en 2D: x<0 el caido (parpado inclinado), x>0 el ovalado. <1 = dentro
float ojoI(vec2 h){vec2 q=ro(.30)*(h-vec2(-.285,.055));float r=length(q/vec2(.215,.170));return max(r,1.+(q.y-.035)*7.);}
float ojoD(vec2 h){return length((h-vec2(.275,.10))/vec2(.185,.255));}
// boca abierta: el borde de arriba casi recto y el de abajo cae en punta
float boca(vec2 h){float x=h.x-.01,a=sqrt(x*x+.0012)/.415;float u=-.435+.225*a*a,l=-.835+.625*pow(a,1.95);return max(max((h.y-u)*.85,(l-h.y)*.48),(abs(x)-.415)*.8);}
float cara(vec3 h){float d=elip(h-vec3(0.,.27,-.06),vec3(.675,.800,.76));d=smin(d,elip(h-vec3(0.,-.33,.04),vec3(.500,.700,.500)),.30);
  vec3 a=vec3(sqrt(h.x*h.x+.012),h.yz);d=smin(d,elip(a-vec3(.34,-.15,.44),vec3(.17,.11,.15)),.26);                // pomulos
  d=smin(d,elip(a-vec3(.23,.37,.58),vec3(.20,.07,.10)),.26);                                             // arco de las cejas
  d=smax(d,-elip(a-vec3(.55,-.66,.34),vec3(.10,.26,.15)),.24);                                            // mejillas hundidas
  if(h.z>.15){float e=min(ojoI(h.xy),ojoD(h.xy));d=smax(d,-max((e-1.)*.17,.50-h.z+.10*e),.075);d=smax(d,-max(boca(h.xy),.33-h.z),.035);}
  return d;}
float tela(vec3 p){p.y+=.05;float y=p.y+1.18;float an=atan(p.x,p.z);float r=.335+.11*y*y+.16*smoothstep(-.10,-.55,y);
  float pl=.030*sin(y*21.+an*1.6+sin(an*2.+1.)*1.5)+.014*sin(y*39.-an*2.3);float d=(length(p.xz*vec2(1.,1.06)+vec2(0.,.05))-r-pl)*.62;return max(d,abs(y+.10)-.52);}
float ropa(vec3 p){p.y+=.05;float y=-(p.y+1.42)-.012*sin(t*.9);float ax=abs(p.x);float hom=.30*smoothstep(.2,1.5,ax)+.34*max(ax-1.25,0.);float r=1.62;
  float d=length(vec2(p.x*.42,p.z*1.25+.12))-.70-.05*y;d=smax(d,-(y-hom),.30)*.72;d+=.020*sin(p.x*7.+sin(p.y*3.)*1.5);
  vec3 u=vec3(ax,p.yz)-vec3(.42,-1.46,.42);u.xy=ro(-.55)*u.xy;float so=max(max(abs(u.x)-.12,abs(u.y)-.40),abs(u.z+.25*u.y)-.05);return smin(d,so*.8,.08);}
float mapa(vec3 p){float d=min(tela(p),ropa(p));if(p.y>-1.45)d=min(d,cara(cab(p)));return d;}
void main(){vec2 P=P0;vec2 u=(P-C)/S*vec2(1.,-1.);float per=.13;vec3 O=vec3(u,2.1),R=normalize(vec3(u*per,-1.));O.xy-=u*per*1.5;
  float z=.7,d=0.,zc=0.,cer=9.;bool dio=false;if(abs(u.x)<.95||u.y<-1.15)for(int i=0;i<44;i++){d=mapa(O+R*z);if(d<cer){cer=d;zc=z;}if(d<.003){dio=true;break;}z+=d*.93;if(z>3.2)break;}
  float cob=1.;if(!dio&&cer<.012){dio=true;z=zc;cob=1.-cer/.012;}
  float hu=fb(vec2(P.x*.0052-t*.035,P.y*.0065-t*.05));float baja=1.-smoothstep(-1.45,-2.35,u.y+(hu-.5)*1.3);baja*=1.-smoothstep(.85,1.75,abs(u.x)+(hu-.5)*.9);
  vec3 col=vec3(0);float al=0.,brillo=0.;
  if(dio){vec3 p=O+R*z,h=cab(p);vec2 e=vec2(.0045,-.0045);vec3 n=normalize(e.xyy*mapa(p+e.xyy)+e.yyx*mapa(p+e.yyx)+e.yxy*mapa(p+e.yxy)+e.xxx*mapa(p+e.xxx));
    float dc=p.y>-1.45?cara(h):9.,dt=tela(p),dr=ropa(p);
    // luz dura y fria de un lado, y desde abajo la luz del mundo que mira; el resto se pierde en lo negro
    vec3 L=normalize(vec3(-.86,.50,.27)),W=normalize(vec3(gir.x*-2.2,-.75,.62)),B=normalize(vec3(.92,.18,-.30));
    float df=pow(max(dot(n,L),0.),1.15),ao=clamp(mapa(p+n*.10)/.10,0.,1.)*clamp(mapa(p+n*.34)/.34*.6+.4,0.,1.);float ri=pow(1.-max(dot(n,-R),0.),3.2);
    float so=1.;float q=.05;for(int i=0;i<9;i++){float m=mapa(p+n*.02+L*q);so=min(so,4.5*m/q);q+=clamp(m,.04,.16);if(so<.02)break;}so=clamp(so,0.,1.);
    float te=.86+.16*fb(h.xy*7.+2.)+.10*(ns(h.xy*34.)-.5);vec3 lu=vec3(.86,.97,.95)*df*so*1.30;
    vec3 am=vec3(.017,.026,.031)+tono*max(dot(n,W),0.)*(.20+.34*luz)+tono*max(dot(n,B),0.)*(.22+.16*luz)+vec3(.55,.70,.72)*max(dot(n,B),0.)*.10;
    if(dc<min(dt,dr)){col=vec3(.93,.95,.93)*te*(lu+am*ao)+vec3(.8,.95,.95)*pow(max(dot(reflect(R,n),L),0.),22.)*.20*so+(tono*.5+.25)*ri*.22;
      float fre=pow(1.-max(dot(n,-R),0.),2.2),es=pow(max(dot(reflect(R,n),L),0.),34.)*so,vi=smoothstep(.15,.8,w.x),me=smoothstep(.15,.8,w.w);
      if(vi>0.){float ca=pow(1.-abs(ns(h.xy*4.5+vec2(t*.25,-t*.2))-.5)*2.,7.);vec3 ir=.5+.5*cos(6.283*(vec3(0.,.33,.67)+fre*1.1+h.y*.4));col=mix(col,vec3(.03,.22,.32)*(.45+1.*df*so)*ao+col*vec3(.42,.62,.68)+vec3(.35,.95,1.)*ca*.16+ir*fre*.55+vec3(1.)*es*.8,vi);}
      if(me>0.){col=mix(col,vec3(.13,.16,.19)*(.62+2.9*df*so)*ao+vec3(1.,.52,.20)*max(dot(n,B),0.)*.75*ao+vec3(.55,.72,.85)*(es*1.1+fre*.30),me);}
      if(h.z>.05){vec2 g2=h.xy+(vec2(ns(h.xy*17.),ns(h.xy*17.+5.))-.5)*.028;
        float g=min(min(segm(g2,vec2(-.27,.12),vec2(-.40,.26)),segm(g2,vec2(-.40,.26),vec2(-.29,.42))),min(segm(g2,vec2(-.29,.42),vec2(-.39,.60)),segm(g2,vec2(-.39,.60),vec2(-.25,.97))));
        g=min(g,min(segm(g2,vec2(-.40,.26),vec2(-.53,.33))+.006,segm(g2,vec2(-.39,.60),vec2(-.50,.68))+.008));
        g=min(g,min(segm(g2,vec2(.28,-.12),vec2(.31,-.24)),segm(g2,vec2(.31,-.24),vec2(.29,-.40))));g=min(g,min(segm(g2,vec2(-.385,-.24),vec2(-.455,-.13)),segm(g2,vec2(.40,-.24),vec2(.465,-.15)))+.006);
        float an=.020+.010*ns(h.xy*9.);col=mix(col,vec3(.004,.006,.008),smoothstep(an,an*.45,g));col+=vec3(.7,.85,.85)*smoothstep(.012,0.,abs(g-an-.008))*.16*lu;col+=vec3(1.,.50,.16)*me*(smoothstep(an,an*.3,g)*1.1+exp(-g*26.)*.30)*(.7+.3*sin(t*2.2-h.y*5.));
        float ei=ojoI(h.xy),ed=ojoD(h.xy);float en=max(smoothstep(1.03,.84,ei),smoothstep(1.03,.84,ed));en=max(en,smoothstep(.006,-.012,boca(h.xy)));col=mix(col,vec3(.002,.004,.006),en*.985);
        // las pupilas: dos puntos de luz
        vec2 mi=vec2(-gir.x*-.085,gir.y*-.10);float pi=length((h.xy-vec2(-.275,.035)-mi*.8)/vec2(1.,max(gir.w,.06))),pd=length((h.xy-vec2(.275,.09)-mi)/vec2(1.,max(gir.w,.06)));
        brillo=step(ei,1.)*(smoothstep(.034,.022,pi)*.85+exp(-pi*17.)*.34)+step(ed,1.)*(smoothstep(.052,.036,pd)*1.25+exp(-pd*11.)*.55);brillo*=step(.12,gir.w)*step(.1,h.z);}
      al=cob;}
    else if(dt<dr){col=vec3(.62,.67,.67)*(lu*.75+am*ao)*(.72+.35*ns(vec2(p.x*7.,p.y*40.)));al=cob*baja;}
    else{col=vec3(.016,.021,.026)*(1.+4.5*df*so)+tono*(max(dot(n,B),0.)*.05+ri*.10)*(.5+.5*luz);al=cob*baja;}
    col+=mix(tono,vec3(1.),.62)*brillo;}
  float hm=smoothstep(.40,.80,hu)*exp(-pow(u.x/1.5,2.)*1.6)*smoothstep(-.9,-1.6,u.y)*smoothstep(-3.0,-2.0,u.y)*.55;
  vec3 hc=vec3(.010,.016,.020)+tono*.05*smoothstep(.5,.85,hu);col=mix(hc,col,al/max(al+hm*(1.-al),.001));al=al+hm*(1.-al);
  fragColor=vec4(col*al,al)*op;}
