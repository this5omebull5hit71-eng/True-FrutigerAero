// Piezas comunes de la pantalla de inicio. Todo se mide en una pantalla de 1366x768 (y hacia abajo).
// Cada shader define antes lo que usa: CON_LOGO (silueta de Arch), CON_MASCARA (reparto entre mundos).
#define P0 (reg.xy + qt_TexCoord0*reg.zw)
#define C cen
#define S tam
float h2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){float v=0.,a=.5;for(int i=0;i<4;i++){v+=a*ns(p);p=p*2.03+vec2(17.1,9.2);a*=.5;}return v;}
#ifdef CON_LOGO
// logo.png: r = distancia fina al borde, g = distancia larga, b = relieve
vec2 lg(vec2 P){vec2 q=(P-C)/S+.5,c=clamp(q,.01,.99);vec3 x=texture(logo,c).rgb;float f=(x.r-.5)*.12,g=x.g-.5;vec2 v=vec2(abs(f)<.056?f:g,x.b);v.r-=length(q-c);return v;}
// dormido: apagado y casi sin color, como un personaje bloqueado
void sale(vec4 c,vec2 P){float l=dot(c.rgb,vec3(.3,.55,.15));c.rgb=mix(c.rgb,mix(vec3(l)*vec3(.62,.74,.88),c.rgb,.22)*.62,dorm);fragColor=c*op;}
#endif
#ifdef CON_MASCARA
#define AX ax
#define AY ay
vec4 dist4(vec2 P){vec4 dx=(P.x-AX)/1366.,dy=(P.y-AY)/1366.;return sqrt(dx*dx+dy*dy);}
vec4 masc(vec2 P){vec4 d=dist4(P);float o=(ns(P*.0055+t*.13)-.5)*.26+(ns(P*.018-t*.2)-.5)*.07;vec4 s=w*2.4-d+vec4(o,-o,o,-o);s=mix(vec4(-99.),s,step(.004,w));float m=max(max(s.x,s.y),max(s.z,s.w));s=exp((s-m)/.05);return s/(s.x+s.y+s.z+s.w);}
#endif
