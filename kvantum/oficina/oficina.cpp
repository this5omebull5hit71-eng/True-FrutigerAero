// OFICINA FRUTIGER AERO DE NOCHE: el fondo de Dolphin. Trazador de caminos pequeño (la luz se
// calcula rebotando de verdad), sin dependencias. Solo se usa para crear la imagen:
//   g++ -O3 -march=native -ffast-math -pthread oficina.cpp -o oficina
//   ./oficina ancho alto muestras salida.ppm
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <thread>
#include <atomic>
#include <algorithm>
using namespace std;
typedef float F;
struct V { F x, y, z; V(F a=0):x(a),y(a),z(a){} V(F a,F b,F c):x(a),y(b),z(c){} };
V operator+(V a,V b){return V(a.x+b.x,a.y+b.y,a.z+b.z);} V operator-(V a,V b){return V(a.x-b.x,a.y-b.y,a.z-b.z);}
V operator*(V a,V b){return V(a.x*b.x,a.y*b.y,a.z*b.z);} V operator*(V a,F s){return V(a.x*s,a.y*s,a.z*s);}
F dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} F len(V a){return sqrtf(dot(a,a));} V norm(V a){return a*(1/len(a));}
V cross(V a,V b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
F clamp(F x,F a,F b){return x<a?a:x>b?b:x;} F mix(F a,F b,F t){return a+(b-a)*t;} V mix(V a,V b,F t){return a+(b-a)*t;}
F sm(F a,F b,F x){x=clamp((x-a)/(b-a),0,1);return x*x*(3-2*x);}
F smin(F a,F b,F k){F h=clamp(.5f+.5f*(b-a)/k,0,1);return mix(b,a,h)-k*h*(1-h);}
F len2(F a,F b){return sqrtf(a*a+b*b);}
F box(V p,V b){V q(fabsf(p.x)-b.x,fabsf(p.y)-b.y,fabsf(p.z)-b.z);return len(V(max(q.x,0.f),max(q.y,0.f),max(q.z,0.f)))+min(max(q.x,max(q.y,q.z)),0.f);}
F rbox(V p,V b,F r){return box(p,b-V(r))-r;}
F ext(F d2,F dy){return min(max(d2,dy),0.f)+len2(max(d2,0.f),max(dy,0.f));}   // silueta 2D con grosor
F ell(V p,V r){F a=len(V(p.x/r.x,p.y/r.y,p.z/r.z)),b=len(V(p.x/r.x/r.x,p.y/r.y/r.y,p.z/r.z/r.z));return a*(a-1)/max(b,1e-4f);}
F caps(V p,V a,V b,F r){V pa=p-a,ba=b-a;F h=clamp(dot(pa,ba)/dot(ba,ba),0,1);return len(pa-ba*h)-r;}
F rnd(int x,int y){unsigned n=x*374761393u+y*668265263u;n=(n^(n>>13))*1274126177u;return ((n^(n>>16))&0xffffff)/16777215.f;}
F noise(F x,F y){int i=floorf(x),j=floorf(y);x-=i;y-=j;x=x*x*(3-2*x);y=y*y*(3-2*y);return mix(mix(rnd(i,j),rnd(i+1,j),x),mix(rnd(i,j+1),rnd(i+1,j+1),x),y);}
F fbm(F x,F y){F s=0,a=.5;for(int i=0;i<5;i++){s+=a*noise(x,y);x=x*2+7;y=y*2+3;a*=.5;}return s;}

// ---- Materiales ----
enum { FLOOR, CEIL, WALL, CLOUD, NBLUE, NLIME, SCREEN, CHROME, GLASSB, GLASSG, POD, SOFA, DESK, MONITOR, CHAIR, PLAT, SHELF, BINDER };
// Nubes del techo: grupos de círculos unidos (x, z, radio) y color de su luz
struct Cl { F c[3][3]; int n, neon; };
const Cl cl[] = {
 {{{-.75,3.1,.62},{0,0,0}},1,NBLUE}, {{{1.75,3.9,1.15},{2.9,4.5,.8}},2,NBLUE}, {{{-2.9,3.5,.85},{-1.95,4.05,.55}},2,NBLUE},
 {{{-.95,4.9,.6},{-.5,5.75,.5}},2,NLIME}, {{{-2.6,5.5,.6}},1,NLIME}, {{{.75,6.3,.75},{-.35,6.9,.4}},2,NBLUE}, {{{-1.75,6.9,.62},{-2.5,7.5,.5}},2,NLIME},
 {{{2.5,6.6,.6},{3.2,7.2,.5}},2,NLIME}, {{{-.6,8.4,.6},{.3,8.8,.5}},2,NLIME}, {{{1.7,8.2,.62}},1,NBLUE}, {{{-3.6,8.4,.6}},1,NBLUE}, {{{3.3,9.1,.5}},1,NBLUE},
 {{{.6,1.7,.5}},1,NLIME}, {{{-2.2,1.6,.7}},1,NLIME} };
F waveA(F z){return 1.15f+.75f*sinf((z-3.2f)*.95f);} F waveB(F z){return 2.0f+.55f*sinf((z-2.1f)*.8f);}
V S0(2.15,0,4.7);     // la escultura
int M;                // (solo lo usa map con want = true, por hilo)
thread_local int mat;
F map(V p){
  F d=1e9; auto U=[&](F v,int m){ if(v<d){d=v;mat=m;} };
  U(p.y,FLOOR); U(3.25f-p.y,CEIL); U(p.x+4.6f,WALL); U(10.2f-p.z,WALL); U(p.z+2.5f,WALL);
  // pared derecha con dos olas en relieve y su filo de luz
  { F w=5.2f-p.x; if(w>1.0f) U(w-.75f,WALL); else { U(w,WALL);
    F a=(p.y-waveA(p.z))*.72f, b=(p.y-waveB(p.z))*.8f;
    U(ext(b,4.85f-p.x<0?-(p.x-4.85f):4.85f-p.x),WALL); U(ext(fabsf(b-.03f)-.028f,fabsf(p.x-4.9f)-.06f),NBLUE);
    U(ext(a,4.5f-p.x),WALL); U(ext(fabsf(a-.03f)-.03f,fabsf(p.x-4.56f)-.06f),NLIME); } }
  // techo de nubes
  if(p.y<2.45f) U(2.78f-p.y,CLOUD); else for(const Cl&c:cl){
    F q=len2(p.x-c.c[0][0],p.z-c.c[0][1])-c.c[0][2]; if(c.n>1) q=smin(q,len2(p.x-c.c[1][0],p.z-c.c[1][1])-c.c[1][2],.35f);
    U(ext(q+.02f,fabsf(p.y-2.86f)-.06f)-.02f,CLOUD); U(ext(q,fabsf(p.y-2.965f)-.02f),c.neon); }
  // pantallas del fondo, con su marco
  if(p.z>9.0f){ for(int i=0;i<3;i++){ F cx=i==0?-3.35f:i==1?.1f:3.6f, hw=i==1?1.75f:1.0f; V q=p-V(cx,1.42f,10.15f);
    U(rbox(q,V(hw,.72f,.07f),.05f),SCREEN);} } else U(9.8f-p.z+.2f,WALL);
  // estantería con archivadores en la pared izquierda
  { V q=p-V(-4.45f,1.15f,6.2f); F b=box(q,V(.28f,1.15f,2.3f)); if(b>.25f) U(b,SHELF); else {
    F yy=q.y+1.15f, cell=.575f; int k=clamp(floorf(yy/cell),0,3); F ly=yy-k*cell;
    U(box(V(q.x,ly-.0f,q.z),V(.28f,.02f,2.3f)),SHELF); U(box(V(q.x,ly-cell,q.z),V(.28f,.02f,2.3f)),SHELF); U(box(q-V(-.2f,0,0),V(.05f,1.15f,2.3f)),SHELF);
    U(box(V(q.x,q.y,fabsf(q.z)-2.3f),V(.28f,1.15f,.03f)),SHELF);
    F cz=.115f; int j=clamp(roundf(q.z/cz),-19,19); for(int e=-1;e<=1;e++){int jj=clamp(j+e,-19,19); F h=rnd(jj+50,k*7+3); if(h>.16f) U(rbox(V(q.x-.02f,ly-.02f-.2f-.02f*h,q.z-jj*cz),V(.2f,.18f+.03f*h,.05f),.015f),BINDER);} 
    U(box(V(q.x-.26f,ly-cell+.03f,q.z),V(.012f,.012f,2.25f)),k==1||k==3?NLIME:NBLUE); } }
  // columna cromada
  U(ext(len2(p.x+2.55f,p.z-5.6f)-.3f,-1),CHROME); U(ext(len2(p.x+2.55f,p.z-5.6f)-.36f,fabsf(p.y-.05f)-.03f),NBLUE);
  // escultura de cristal sobre su tarima
  { V q=p-S0; F b=len(q-V(0,1.0f,.15f))-2.1f; if(b>.4f) U(b,PLAT); else {
    F r=len2(q.x,q.z); U(ext(r-1.42f,fabsf(q.y-.31f)-.05f)-.02f,PLAT); U(ext(r-1.36f,fabsf(q.y-.19f)-.05f),NBLUE); U(ext(r-1.3f,fabsf(q.y-.05f)-.05f),PLAT);
    U(len(q-V(0,1.93f,0))-.43f,GLASSB);
    F body=max(ell(q-V(0,.42f,0),V(.82f,1.1f,.78f)),.4f-q.y); U(body,GLASSB);
    V g=q-V(-.95f,0,.75f); U(len(g-V(0,1.32f,0))-.28f,GLASSG); U(max(ell(g-V(0,.42f,0),V(.45f,.64f,.42f)),.4f-g.y),GLASSG); } }
  // puf azul, sofá verde
  { V q=p-V(-1.35f,.33f,2.75f); F c=.94f,s=.34f; V r(c*q.x-s*q.z,q.y,s*q.x+c*q.z); U(ell(r,V(.82f,.31f,.4f))*.8f,POD); }
  { V q=p-V(-1.05f,0,5.1f); F a=rbox(q-V(0,.25f,0),V(.85f,.2f,.42f),.18f); a=smin(a,rbox(q-V(.18f,.55f,.3f),V(.66f,.26f,.17f),.15f),.1f); U(a,SOFA); }
  // mesa de trabajo con monitores y sillas
  { V q=p-V(.15f,0,7.9f); F b=box(q-V(0,.65f,-.2f),V(1.75f,.7f,.95f)); if(b>.3f) U(b,DESK); else {
    U(ext(len2(max(fabsf(q.x)-1.1f,0.f),q.z)-.42f,fabsf(q.y-.74f)-.03f)-.01f,DESK); U(ext(len2(max(fabsf(q.x)-1.1f,0.f),q.z)-.4f,fabsf(q.y-.69f)-.012f),NBLUE);
    U(ext(len2(fabsf(q.x)-.95f,q.z)-.09f-.12f*sm(.25f,0,q.y),q.y-.7f),CHROME);
    V m(fabsf(q.x)-.62f,q.y-1.12f,q.z-.08f); U(rbox(m,V(.33f,.21f,.025f),.02f),MONITOR); U(caps(m,V(0,-.36f,.03f),V(0,0,.03f),.025f),CHROME);
    V c(fabsf(q.x)-.62f,q.y,q.z+.75f); F seat=ell(c-V(0,.5f,0),V(.25f,.07f,.24f)); seat=smin(seat,ell(c-V(0,.78f,-.2f),V(.23f,.27f,.06f)),.1f); U(seat*.8f,CHAIR);
    U(caps(c,V(0,.04f,0),V(0,.5f,0),.025f),CHROME); U(ext(len2(c.x,c.z)-.2f,fabsf(c.y-.02f)-.015f),CHROME); } }
  // burbujas sueltas
  static const F bb[][4]={{.55,2.05,3.4,.06},{-.3,1.75,4.2,.045},{3.4,2.25,3.6,.07},{-2.1,2.2,4.1,.05},{1.0,1.3,3.3,.035},{.4,2.35,5.3,.06},{-3.2,1.5,3.6,.06}};
  for(auto&b:bb) U(len(p-V(b[0],b[1],b[2]))-b[3],GLASSB);
  return d; }

V aero(F u,F v){    // paisaje de las pantallas: cielo, nubes y loma verde
  V c=mix(V(.35,.8,1),V(.02,.22,.75),sm(.2,1,v)); F n=fbm(u*2.6f+3,v*4+1); c=mix(c,V(.9,.97,1),sm(.5,.78,n)*.8f);
  F h=.3f+.1f*sinf(u*2.1f+.6f), h2=.2f+.09f*sinf(u*2.7f+3.4f);
  if(v<h) c=mix(V(.12,.45,.1),V(.5,.9,.2),sm(h-.28f,h,v)); if(v<h2) c=mix(V(.1,.42,.05),V(.65,1,.15),sm(h2-.25f,h2,v));
  F s=len2((u-.8f)*1,v-.72f); return c+V(.8,.9,1)*expf(-s*s*30)*.7f; }

struct R { unsigned s; F f(){ s^=s<<13; s^=s>>17; s^=s<<5; return (s&0xffffff)/16777216.f; } };
V emis(int m,V p){
  if(m==NBLUE) return V(.012,.23,1.)*1.9f; if(m==NLIME) return V(.27,1.,.012)*1.15f;
  if(m==SCREEN){ if(p.z>10.1f) return V(0); F i=p.x<-1.9f?-3.35f:p.x<2.2f?.1f:3.6f; return aero((p.x-i)*.75f+(i+3.4f)*.5f,(p.y-.7f)/1.44f)*.42f; }
  if(m==MONITOR) return V(.08,.5,.95)*.5f; return V(0); }
void surf(int m,V p,V&alb,F&coat,F&rough){ coat=.04f; rough=.25f; switch(m){
  case FLOOR: alb=V(.035,.06,.08); coat=.07f; rough=.10f+.05f*noise(p.x*9,p.z*9); break; case CEIL: alb=V(.34,.44,.5); coat=0; break;
  case WALL: alb=V(.15,.24,.3); coat=.03f; break; case CLOUD: alb=V(.09,.15,.18); coat=.04f; break; case POD: alb=V(.05,.35,1.); rough=.03f; coat=.14f; break;
  case SOFA: alb=V(.14,.85,.22); coat=.05f; rough=.22f; break; case DESK: alb=V(.7,.8,.85); rough=.08f; break; case CHAIR: alb=V(.45,.85,.1); rough=.08f; break;
  case PLAT: alb=V(.12,.2,.24); rough=.1f; break; case SHELF: alb=V(.2,.28,.33); rough=.12f; break;
  case BINDER: { int j=roundf((p.z-6.2f)/.115f),k=floorf(p.y/.575f); F h=rnd(j+9,k+31); alb=h<.35f?V(.03,.35,.85):h<.6f?V(.05,.7,.8):h<.85f?V(.35,.8,.08):V(.8,.9,.95); rough=.1f; break; }
  default: alb=V(.5); } }
V nrm(V p){ F e=.0012f; V a(e,-e,-e),b(-e,-e,e),c(-e,e,-e),d(e,e,e); return norm(a*map(p+a)+b*map(p+b)+c*map(p+c)+d*map(p+d)); }
V hemi(V n,R&r){ F u=r.f()*2-1,t=r.f()*6.28318f,q=sqrtf(1-u*u); V v=n*1.001f+V(q*cosf(t),q*sinf(t),u); return norm(v); }
V sphere(R&r){ F u=r.f()*2-1,t=r.f()*6.28318f,q=sqrtf(1-u*u); return V(q*cosf(t),q*sinf(t),u)*cbrtf(r.f()); }

struct G { V n,a; F z; };
V trace(V o,V d,R&r,G&g){
  V col(0),thr(1); bool in=false; int tint=GLASSB;
  for(int b=0;b<9;b++){
    F t=.004f; int m=-1; for(int i=0;i<170;i++){ F h=fabsf(map(o+d*t)); if(h<.0006f*(1+t)){m=mat;break;} t+=h*.92f; if(t>30)break; }
    if(m<0) break; V p=o+d*t; V n=nrm(p); map(p); m=mat;
    if(b==0){ g.n=n; g.z=t; V a;F x,y; if(m==GLASSB||m==GLASSG||m==CHROME)a=V(.5+m*.01f); else surf(m,p,a,x,y); V e=emis(m,p); g.a=a+e; }
    if(in){ V ab=tint==GLASSB?V(1.5,.42,.10):V(1.3,.16,1.1), gl=tint==GLASSB?V(.006,.06,.15):V(.04,.11,.01);
      V tr(expf(-ab.x*t),expf(-ab.y*t),expf(-ab.z*t)); col=col+thr*gl*(1-expf(-.8f*t)); thr=thr*tr; }
    V e=emis(m,p); if(dot(e,e)>0){ col=col+thr*e; if(m!=SCREEN&&m!=MONITOR) break; thr=thr*.06f; d=d-n*(2*dot(d,n)); o=p+n*.004f; continue; }
    if(m==GLASSB||m==GLASSG){
      if(dot(d,n)>0) n=n*-1; F eta=in?1.22f:1/1.22f, c=-dot(d,n), k=1-eta*eta*(1-c*c); F f0=.03f, fr=k<0?1:f0+(1-f0)*powf(1-(in?sqrtf(max(k,0.f)):c),5);
      if(r.f()<fr){ d=d+n*(2*c); o=p+n*.005f; } else { d=norm(d*eta+n*(eta*c-sqrtf(k))); o=p-n*.005f; in=!in; tint=m; } continue; }
    if(m==CHROME){ d=norm(d-n*(2*dot(d,n))+sphere(r)*.02f); thr=thr*V(.8,.88,.92); o=p+n*.004f; continue; }
    V a; F co,ro; surf(m,p,a,co,ro); F c=clamp(-dot(d,n),0,1), fr=co>0?co+(1-co)*powf(1-c,5)*.8f:0;
    if(r.f()<fr){ d=norm(d-n*(2*dot(d,n))+sphere(r)*ro); if(dot(d,n)<0) d=d-n*(2*dot(d,n)); } else { thr=thr*a; d=hemi(n,r); }
    o=p+n*.004f; F q=max(thr.x,max(thr.y,thr.z)); if(b>3){ if(r.f()>q) break; thr=thr*(1/q); } }
  F l=max(col.x,max(col.y,col.z)); return l>3?col*(3/l):col; }

int main(int c,char**v){
  int W=atoi(v[1]),H=atoi(v[2]),N=atoi(v[3]); vector<V> I(W*H),B; vector<G> Q(W*H);
  V eye(-.35,1.5,-.35), at(.12,1.52,6); V f=norm(at-eye), rt=norm(cross(V(0,1,0),f)), up=cross(f,rt); atomic<int> row(0);
  auto work=[&]{ for(int y;(y=row++)<H;) for(int x=0;x<W;x++){ R r{(unsigned)(y*W+x)*2654435761u|1u}; for(int i=0;i<8;i++)r.f(); V s(0),n(0),a(0); F z=0;
    for(int i=0;i<N;i++){ F u=(2*(x+r.f())-W)/W*.98f, w=(H-2*(y+r.f()))/W*.98f; G g{V(0),V(0),30}; s=s+trace(eye,norm(f+rt*u+up*w),r,g); n=n+g.n; a=a+g.a; z+=g.z; }
    I[y*W+x]=s*(1.f/N); Q[y*W+x]={n*(1.f/N),a*(1.f/N),z/N}; } };
  int T=max(1u,thread::hardware_concurrency()-2); auto par=[&](auto fn){ row=0; vector<thread> t; for(int i=0;i<T;i++)t.emplace_back(fn); for(auto&x:t)x.join(); };
  par(work);
  // Limpia el grano sin tocar los bordes (filtro guiado por forma, color y distancia)
  for(int k=0;k<4;k++){ B=I; int st=1<<k; F sc=.55f/(1+k*.9f); par([&]{ for(int y;(y=row++)<H;) for(int x=0;x<W;x++){ int i=y*W+x; V s(0); F ws=0; V ci=B[i]; F li=log1pf(dot(ci,V(4)));
    for(int dy=-2;dy<=2;dy++)for(int dx=-2;dx<=2;dx++){ int X=x+dx*st,Y=y+dy*st; if(X<0||Y<0||X>=W||Y>=H)continue; int j=Y*W+X; V dn=Q[i].n-Q[j].n, da=Q[i].a-Q[j].a; F dz=fabsf(Q[i].z-Q[j].z)/Q[i].z, dl=log1pf(dot(B[j],V(4)))-li;
      F w=expf(-(dx*dx+dy*dy)*.3f-dot(dn,dn)*30-dot(da,da)*60-dz*25-dl*dl/(sc*sc)); s=s+B[j]*w; ws+=w; } I[i]=s*(1/ws); } }); }
  // Resplandor de los neones y revelado
  vector<V> L(W*H); for(int i=0;i<W*H;i++){ F l=max(I[i].x,max(I[i].y,I[i].z)); L[i]=I[i]*sm(.7,1.6,l); }
  for(int pass=0;pass<3;pass++){ int rad=max(2,W/110); for(int ax=0;ax<2;ax++){ B=L; par([&]{ for(int y;(y=row++)<H;)for(int x=0;x<W;x++){ V s(0); for(int k=-rad;k<=rad;k++){int X=ax?x:clamp(x+k,0,W-1),Y=ax?clamp(y+k,0,H-1):y; s=s+B[Y*W+X];} L[y*W+x]=s*(1.f/(2*rad+1)); } }); } }
  FILE*o=fopen(v[4],"wb"); fprintf(o,"P6 %d %d 255\n",W,H); for(int i=0;i<W*H;i++){ V a=(I[i]+L[i]*.5f)*1.15f; F q[3]={a.x,a.y,a.z}; for(F e:q){ e=e*(2.51f*e+.03f)/(e*(2.43f*e+.59f)+.14f); fputc((int)(255*powf(clamp(e,0,1),1/2.2f)+.5f),o);} } fclose(o); }
