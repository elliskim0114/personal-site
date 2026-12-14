#version 300 es
precision highp float;precision highp sampler3D;
out vec4 O;
uniform vec2 uR;uniform float uF,uT,uLand,uNight,uMist,uFogD,uMoss,uAur,uSkyCl,uPS;uniform int uSteps,uScene,uNP;
uniform vec3 uCam,uSun,uSunC,uTop,uHor,uPP,uCP,uFogC,uDeep;uniform mat3 uCM,uPM;
uniform vec4 uPil[12];uniform vec4 uArch;
uniform sampler3D uN;
#define PC vec3(1.75,.1,0.)
const float SIG=9.;
vec3 pal(float id){int i=int(id+.5);
 if(i==1)return vec3(.93,.75,.63);if(i==2)return vec3(.78,.06,.08);if(i==3)return vec3(.97,.97,.95);if(i==4)return vec3(.04,.05,.09);
 if(i==5)return vec3(1.,.79,.29);if(i==6)return vec3(.1,.11,.16);if(i==7)return vec3(.2,.27,.44);if(i==8)return vec3(.97,.97,.98);
 if(i==9)return vec3(.045,.04,.05);if(i==10)return vec3(.86,.74,.55);if(i==14)return vec3(.8,.45,.45);if(i==17)return vec3(.52,.52,.55);if(i==15)return vec3(.95,.93,.91);if(i==16)return vec3(.96,.62,.75);if(i==11)return vec3(.75,.76,.8);if(i==12)return vec3(.74,.66,.9);return vec3(.1,.35,.85);}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n3(vec3 p){return texture(uN,p*.0625).r;}
float fbm(vec3 p,int o){float a=.5,s=0.,w=0.;for(int i=0;i<5;i++){if(i>=o)break;s+=a*n3(p);w+=a;p=p*2.07+vec3(.93,2.19,.51);a*=.5;}return s/w;}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
vec3 finish(vec3 c,vec2 uv,float j){
 if(uMist>0.){float m=clamp(uMist*1.9-fbm(vec3(uv*1.6+vec2(uT*.05,uT*.3),uT*.2),3)*.9,0.,1.);
  vec3 mc=mix(vec3(1.),uHor*1.4+uSunC*.15,.35)*mix(1.,.18,uNight);
  c=mix(c,mc*(.85+.3*fbm(vec3(uv*3.,uT*.3),2)),m);}
 c=max(c,0.)*.92;c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);
 c=pow(clamp(c,0.,1.),vec3(1./2.2));
 float v=uv.x*uv.x*.3+uv.y*uv.y*.45;c*=1.-v*.25;
 return c+(j-.5)/255.;}
/* ---- sky ---- */
vec3 aurora(vec3 rd){if(uAur<=0.||rd.y<.03)return vec3(0);vec3 acc=vec3(0);
 for(int i=0;i<9;i++){float fi=float(i);float h=1.+fi*.09;vec2 pp=rd.xz/(rd.y+.05)*h;
  float w=n3(vec3(pp.x*.35+uT*.02,pp.y*.12,fi*.07+uT*.015));
  float band=smoothstep(.5,.62,n3(vec3(pp.x*.08+w*.9,pp.y*.9,3.+uT*.01)));
  band*=smoothstep(.3,.7,w);
  acc+=mix(vec3(.15,1.,.55),vec3(.6,.25,1.),fi/9.)*band*(1.-fi/11.)*.16;}
 return acc*uAur*smoothstep(.03,.25,rd.y);}
vec3 sky(vec3 rd){float y=max(rd.y,0.);vec3 c=mix(uHor,uTop,pow(y,.42));
 if(rd.y<0.)c=uHor*mix(1.,.7,min(-rd.y*3.,1.));
 float sd=max(dot(rd,uSun),0.);
 c+=uSunC*(pow(sd,2600.)*45.*(1.-uNight*.8)+pow(sd,60.)*.35+pow(sd,5.)*.07);
 c+=uNight*smoothstep(.9993,.9996,sd)*vec3(1.6,1.55,1.4);
 if(uNight>0.&&rd.y>0.){vec2 sp=rd.xz/(rd.y+.12)*110.;vec2 id=floor(sp);float h=hash(id);
  c+=uNight*step(.982,h)*smoothstep(.32,0.,length(fract(sp)-.5))*(.55+.45*sin(uT*2.+h*60.))*vec3(.9,.95,1.)*1.2;}
 if(uSkyCl>0.&&rd.y>0.){vec2 cp=rd.xz/(rd.y+.07)*.8+vec2(uT*.008,uT*.003);
  float d=fbm(vec3(cp,1.7),5);float cov=smoothstep(.47,.7,d)*uSkyCl;
  float l=fbm(vec3(cp+uSun.xz*.06,1.7),3);float lit=clamp(.7+(d-l)*6.,.2,1.4);
  vec3 cc=mix(uHor*.55+uTop*.35,uSunC*.75+uHor*.35,lit*.75)+uSunC*pow(sd,6.)*.5*(1.-cov);
  c=mix(c,cc,cov*smoothstep(0.,.12,rd.y));}
 c+=aurora(rd);
 return c;}
float hg(float m,float g){float g2=g*g;return (1.-g2)/pow(1.+g2-2.*g*m,1.5);}
/* ---- solids: paper plane + Ellis ---- */
float dot2(vec3 v){return dot(v,v);}
float udTri(vec3 p,vec3 a,vec3 b,vec3 c){vec3 ba=b-a,pa=p-a,cb=c-b,pb=p-b,ac=a-c,pc=p-c,nor=cross(ba,ac);
 return sqrt((sign(dot(cross(ba,nor),pa))+sign(dot(cross(cb,nor),pb))+sign(dot(cross(ac,nor),pc))<2.)
 ?min(min(dot2(ba*clamp(dot(ba,pa)/dot2(ba),0.,1.)-pa),dot2(cb*clamp(dot(cb,pb)/dot2(cb),0.,1.)-pb)),dot2(ac*clamp(dot(ac,pc)/dot2(ac),0.,1.)-pc))
 :dot(nor,pa)*dot(nor,pa)/dot2(nor));}
float sdCap(vec3 p,vec3 a,vec3 b,float r){vec3 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.);return length(pa-ba*h)-r;}
float sdBox(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float sdEll(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0*(k0-1.)/k1;}
float smin(float a,float b,float k){float h=clamp(.5+.5*(b-a)/k,0.,1.);return mix(b,a,h)-k*h*(1.-h);}
vec2 U(vec2 a,vec2 b){return a.x<b.x?a:b;}
float plane(vec3 p){vec3 q=vec3(abs(p.x),p.y,p.z);
 float w=udTri(q,vec3(0,0,.5),vec3(.36,.07,-.5),vec3(.0,0,-.5));
 float k=udTri(p,vec3(0,0,.5),vec3(0,0,-.5),vec3(0,-.13,-.44));
 return min(w,k)-.005;}
vec2 me(vec3 p){float t=uT;vec2 r=vec2(1e3,0.);
 vec3 a=vec3(abs(p.x),p.yz);
 /* sweater: torso, shoulders, arms */
 float bd=sdCap(p,vec3(0,.05,0),vec3(0,.2,-.005),.076);
 bd=smin(bd,sdCap(a,vec3(0,.205,-.005),vec3(.068,.198,-.005),.04),.03);
 vec3 tip=vec3(.02+sin(t*4.)*.022,.12+.75*.0075+.66*cos(t*4.)*.006,.135-.66*.0075+.75*cos(t*4.)*.006);
 vec3 grip=tip+vec3(.011,.026,-.013);
 vec3 elL=vec3(-.098,.115,.035),hL=vec3(-.058,.113,.118),elR=vec3(.102,.122,.03);
 bd=smin(bd,sdCap(p,vec3(-.082,.195,-.005),elL,.029),.02);
 bd=min(bd,sdCap(p,elL,hL-vec3(0,0,.016),.025));
 bd=smin(bd,sdCap(p,vec3(.082,.195,-.005),elR,.029),.02);
 bd=min(bd,sdCap(p,elR,grip+vec3(.008,-.002,-.014),.024));
 r=U(r,vec2(bd,2.));
 r=U(r,vec2(min(length(p-hL)-.021,length(p-grip-vec3(.006,0,-.004))-.018),1.));
 r=U(r,vec2(sdCap(a,vec3(.034,.232,.03),vec3(0,.17,.081),.0017),11.));
 r=U(r,vec2(sdBox(p-vec3(0,.158,.083),vec3(.009,.012,.003))-.002,13.));
 vec3 sq=p-vec3(0,.226,.004);sq.yz=rot(-.1)*sq.yz;
 float sf=length(vec2(length(sq.xz*vec2(1.,.95))-.052,sq.y)*vec2(1.,.8))-.022;
 vec3 sq2=p-vec3(.004,.248,.0);sq2.xy=rot(.08)*sq2.xy;
 sf=smin(sf,length(vec2(length(sq2.xz*vec2(1.,.95))-.05,sq2.y)*vec2(1.,.85))-.019,.012);
 sf=smin(sf,sdEll(p-vec3(-.03,.215,.062),vec3(.022,.02,.016)),.01);
 vec3 t1=p-vec3(-.036,.15,.074);t1.yz=rot(-.18+sin(t*2.1)*.05)*t1.yz;t1.xy=rot(-.1+sin(t*1.7)*.04)*t1.xy;
 float tl1=sdBox(t1,vec3(.019,.065,.005))-.006;
 vec3 t2=p-vec3(-.012,.165,.082);t2.yz=rot(-.22+sin(t*1.9+1.)*.05)*t2.yz;t2.xy=rot(.12+sin(t*1.5+2.)*.04)*t2.xy;
 float tl2=sdBox(t2,vec3(.018,.05,.005))-.006;
 float fr=1e3;for(int k=0;k<5;k++){float fx=-.016+.008*float(k);fr=min(fr,sdCap(t1,vec3(fx,-.07,0),vec3(fx,-.085,.002),.0022));}
 sf=min(sf,min(tl1,tl2));
 r=U(r,vec2(sf,15.));
 r=U(r,vec2(fr,16.));
 /* head (nods gently around the neck) */
 vec3 h=p-vec3(0,.29,0);h.yz=rot(sin(t*1.7)*.05-.08)*h.yz;h.xy=rot(sin(t*.9)*.035)*h.xy;h+=vec3(0,.29,0);
 vec3 ha=vec3(abs(h.x),h.y,h.z);
 float sk=sdCap(p,vec3(0,.21,0),vec3(0,.29,.005),.029);
 float hs=sdEll(h-vec3(0,.36,.005),vec3(.085,.096,.088));
 hs=smin(hs,sdEll(h-vec3(0,.318,.032),vec3(.064,.05,.058)),.03);
 hs=smin(hs,length(h-vec3(0,.352,.092))-.01,.012);
 hs=smin(hs,sdEll(ha-vec3(.079,.355,.0),vec3(.01,.018,.012)),.006);
 r=U(r,vec2(min(sk,hs),1.));
 r=U(r,vec2(min(length(h-vec3(-.02,.3,.083))-.0028,length(h-vec3(.055,.33,.071))-.0026),4.));
 vec3 m=vec3(abs(h.x),h.y,h.z);
 r=U(r,vec2(min(sdCap(m,vec3(0,.321,.091),vec3(.012,.322,.09),.0035),sdCap(m,vec3(.012,.322,.09),vec3(.02,.327,.086),.003)),14.));
 float bl=max(.12,step(.06,fract(t*.23+.3)));vec3 e=ha-vec3(.031,.364,.081);e.y/=bl;
 r=U(r,vec2((length(e*vec3(1.,1.15,1.))-.0125)*bl,4.));
 /* shoulder-length straight hair: one smooth shape, flat and sleek */
 float hr=sdEll(h-vec3(0,.366,-.006),vec3(.09,.104,.096));
 hr=smin(hr,sdEll(h-vec3(0,.3,-.016),vec3(.088,.15,.088)),.03);
 hr=max(hr,-(sdBox(h-vec3(0,.3,.09),vec3(.06,.08,.07))-.008));
 hr=-smin(-hr,(h.y-.205),.012);
 hr+=.0025*smoothstep(.01,0.,abs(h.x))*step(.39,h.y)*step(-.02,h.z);
 r=U(r,vec2(hr*.85,9.));
 /* sketchbook + pencil */
 vec3 b=p-vec3(0,.12,.135);b.yz=rot(.85)*b.yz;r=U(r,vec2(sdBox(b,vec3(.068,.048,.004))-.002,3.));
 r=U(r,vec2(sdCap(p,tip,tip+vec3(.026,.062,-.03),.0042),5.));
 /* legs, swinging */
 for(int i=0;i<2;i++){float sx=i==0?-1.:1.;float sw=sin(t*2.2+float(i)*3.14)*.1;
  vec3 hip=vec3(.043*sx,.045,.02),kn=vec3(.048*sx,.05,.175),ft=kn+vec3(0,-.16*cos(sw),.16*sin(sw));
  r=U(r,vec2(sdCap(p,kn,ft,.029),1.));
  r=U(r,vec2(sdEll(p-ft-vec3(0,-.012,.022),vec3(.028,.02,.045)),6.));}
 float sk2=sdBox(p-vec3(0,.055,.085),vec3(.078,.032,.098))-.02;
 sk2=smin(sk2,sdCap(p,vec3(-.06,.04,.185),vec3(.06,.04,.185),.028),.02);
 sk2=smin(sk2,sdCap(p,vec3(0,.04,0),vec3(0,.09,0),.082),.03);
 vec3 dq=p-vec3(0,.005,.19);dq.yz=rot(sin(t*2.2)*.03)*dq.yz;
 sk2=smin(sk2,sdBox(dq,vec3(.078,.05,.022))-.024,.03);
 r=U(r,vec2(sk2,17.));
 return r;}
vec2 map(vec3 p){vec2 r=vec2(1e3,0.);
 vec3 q=(p-uPP)*uPM;r=U(r,vec2(plane(q/uPS)*uPS,8.));
 if(uLand>.01){float k=1.5*uLand;vec3 c=(p-uCP)/k;c.y+=(1.-uLand)*.2;c.xz=rot(-.38)*c.xz;vec2 m=me(c);m.x*=k;r=U(r,m);}
 return r;}
vec3 nrm(vec3 p){vec2 e=vec2(.0006,-.0006);return normalize(e.xyy*map(p+e.xyy).x+e.yyx*map(p+e.yyx).x+e.yxy*map(p+e.yxy).x+e.xxx*map(p+e.xxx).x);}
vec2 sph(vec3 ro,vec3 rd,vec3 c,float r){vec3 oc=ro-c;float b=dot(oc,rd),h=b*b-dot(oc,oc)+r*r;if(h<0.)return vec2(-1);h=sqrt(h);return vec2(-b-h,-b+h);}
float shadowS(vec3 ro,vec3 rd){float r=1.,t=.01;for(int i=0;i<14;i++){float h=map(ro+rd*t).x;r=min(r,12.*h/t);if(r<.04||t>1.2)break;t+=clamp(h,.008,.1);}return clamp(r,0.,1.);}
float solids(vec3 ro,vec3 rd,out vec3 sc){
 float tHit=1e4;sc=vec3(0);
 vec2 b1=sph(ro,rd,uPP,uPS*.7),b2=uLand>.01?sph(ro,rd,uCP+vec3(0,.36,0),.42*1.5*uLand+.05):vec2(-1);
 float t0=1e4,t1=-1.;
 if(b1.y>0.){t0=min(t0,max(b1.x,0.));t1=max(t1,b1.y);}
 if(b2.y>0.){t0=min(t0,max(b2.x,0.));t1=max(t1,b2.y);}
 if(t1<0.)return tHit;
 float t=t0;
 for(int i=0;i<110;i++){vec3 p=ro+rd*t;vec2 h=map(p);if(h.x<.0004*t+.0002){tHit=t;
   float id=h.y;vec3 n=nrm(p);if(id>7.5&&id<8.5&&dot(n,rd)>0.)n=-n;
   float d=dot(n,uSun);
   float sh=shadowS(p+n*.004,uSun);
   float ao=clamp(map(p+n*.015).x/.015,0.,1.)*.55+.45;
   vec3 a=pow(pal(id),vec3(2.2));
   if(id>1.5&&id<2.5)a*=.82+.32*n3(p*320.);
   if(id>14.5&&id<15.5){float lp=(p-uCP).y/1.5;a*=.88+.16*abs(sin((p.x+p.z)*900.))*(.8+.4*n3(p*260.));if(lp<.2&&lp>.0){float band=step(.5,fract(lp*42.));a=mix(a,pow(vec3(.96,.62,.75),vec3(2.2)),band*step(lp,.165));}}
   if(id>15.5&&id<16.5)a=pow(vec3(.96,.62,.75),vec3(2.2));
   
   float wr=clamp((d+.2)/1.2,0.,1.);
   vec3 amb=mix(uHor*.45+vec3(.03),uTop*1.1+uHor*.2,n.y*.5+.5)*ao;
   vec3 bounce=(uHor*.4+uSunC*.12)*.45*clamp(-n.y*.5+.5,0.,1.)*ao;
   float rim=pow(1.-max(dot(n,-rd),0.),4.);
   sc=a*(uSunC*wr*sh*.95+amb*.8+bounce)+rim*(uHor*.25+uSunC*.06)*ao;
   vec3 hv=normalize(uSun-rd);
   if(id<1.5)sc+=a*vec3(1.,.4,.3)*uSunC*.14*clamp(1.-abs(d),0.,1.)*(.4+.6*sh);
   if(id>8.5&&id<10.5)sc+=uSunC*pow(max(dot(n,hv),0.),18.)*.07*sh;
   if(id>10.5&&id<11.5)sc+=uSunC*pow(max(dot(n,hv),0.),60.)*1.2*sh;
   if(id>3.5&&id<4.5)sc+=uSunC*pow(max(dot(n,hv),0.),80.)*.5;
   if(id>7.5&&id<8.5)sc+=a*uSunC*.25*max(-d,0.);
   vec3 lp=uCP+vec3(-.03,.2,.3)*1.5;vec3 lv=lp-p;float ll=dot(lv,lv);
   sc+=uNight*a*vec3(1.,.62,.3)*(max(dot(n,normalize(lv)),0.)*.05/ll);
   if(id>2.5&&id<3.5)sc+=uNight*vec3(1.,.78,.5)*.55;
   break;}
  t+=h.x*.9;if(t>t1)break;}
 return tHit;}
/* ---- a spring lane of favourite places, on a floating island ---- */
float bh(int i){return i==0?4.3:i==1?2.9:i==2?3.7:i==3?3.:i==4?3.9:i==5?3.1:i==6?3.5:2.8;}
vec3 wallC(int i){return i==0?vec3(.93,.74,.72):i==1?vec3(.96,.88,.62):i==2?vec3(.66,.78,.68):i==3?vec3(.95,.92,.85):i==4?vec3(.78,.74,.88):i==5?vec3(.96,.78,.64):i==6?vec3(.72,.86,.8):vec3(.97,.95,.92);}
vec3 roofC(int i){return mod(float(i),2.)<.5?vec3(.36,.4,.48):vec3(.66,.38,.3);return i==0?vec3(.18,.14,.2):i==1?vec3(.9,.42,.52):i==2?vec3(.16,.2,.34):i==3?vec3(.78,.24,.18):i==4?vec3(.42,.34,.66):i==5?vec3(.16,.16,.2):i==6?vec3(.16,.48,.46):vec3(.3,.42,.6);}
float prism(vec3 q,float w,float k){return max(abs(q.x)-w,max(abs(q.z)*.75+q.y*.66-k,-q.y));}
vec3 loc(vec3 p,float a){vec3 c=vec3(sin(a)*11.,0.,-cos(a)*11.);vec3 q=p-c;return vec3(cos(a)*q.x+sin(a)*q.z,q.y,-sin(a)*q.x+cos(a)*q.z);}
vec2 bldg(vec3 q,int i){
 float h=bh(i),hw=1.2,hd=1.1;vec2 r=vec2(1e3,0.);
 float body=sdBox(q-vec3(0,h*.5,0),vec3(hw,h*.5,hd))-.03;
 body=max(body,-sdBox(q-vec3(0,.62,hd),vec3(.34,.62,.1)));
 r=U(r,vec2(body,20.+float(i)));
 vec3 rq=q-vec3(0,h,0);
 float roof=i==0?sdBox(rq-vec3(0,.12,0),vec3(hw+.08,.12,hd+.08)):prism(rq,hw+.16,.92);
 if(i==5){roof=min(roof,prism(rq-vec3(0,.55,0),hw*.7,.6));}
 r=U(r,vec2(roof,30.+float(i)));
 if(h>3.){r=U(r,vec2(sdBox(q-vec3(0,1.8,hd+.1),vec3(.98,.07,.1))-.01,61.));
  r=U(r,vec2(sdBox(q-vec3(0,1.92,hd+.1),vec3(.94,.06,.08))-.03-(n3(q*9.)-.5)*.05,62.));}
 vec3 aw=q-vec3(0,1.42,hd+.28);aw.yz=rot(-.38)*aw.yz;
 r=U(r,vec2(sdBox(aw,vec3(.62,.02,.3))-.01,45.));
 vec3 pr=rq;float pd=1e3;float pid=50.;
 if(i==0){pd=sdBox(q-vec3(0,h-.55,hd+.16),vec3(hw*.92,.34,.12))-.02;pid=60.;}
 else if(i==1){vec3 c=rq-vec3(0,1.35,0);float cup=max(length(c.xz)-(.42-c.y*.12),abs(c.y)-.6);cup=min(cup,length(c-vec3(0,.6,0))-.44);pd=max(cup,-(c.y-.85));pid=51.;
  r=U(r,vec2(sdCap(c,vec3(.05,.5,0),vec3(.2,1.3,.05),.06),52.));}
 else if(i==2){vec3 c=rq-vec3(0,1.25,0);c.xy=rot(.12)*c.xy;pd=sdBox(c,vec3(.55,.06,.38))-.02;pd=min(pd,sdBox(c-vec3(.05,.14,0),vec3(.5,.06,.34))-.02);pd=min(pd,sdBox(c-vec3(-.03,.28,0),vec3(.46,.06,.32))-.02);pid=53.;}
 else if(i==3){vec3 c=rq-vec3(0,1.3,0);pd=max(length(c)-.6,c.y);pd=max(pd,-(length(c)-.52));pid=54.;
  r=U(r,vec2(min(sdCap(c,vec3(-.1,-.1,0),vec3(.5,.7,.05),.03),sdCap(c,vec3(.05,-.1,0),vec3(.62,.6,-.05),.03)),55.));}
 else if(i==4){vec3 c=rq-vec3(0,1.1,0);pd=min(sdEll(c-vec3(-.12,0,0),vec3(.26,.2,.15)),sdCap(c,vec3(.1,.05,0),vec3(.1,.95,0),.05));pd=min(pd,sdBox(c-vec3(.28,.85,0),vec3(.2,.07,.05)));pid=56.;}
 else if(i==6){vec3 c=rq-vec3(0,.95,0);pd=max(length(c)-.75,-c.y);pid=57.;}
 else if(i==7){vec3 c=rq-vec3(0,1.2,0);pd=sdBox(c,vec3(.5,.32,.25))-.05;pd=min(pd,max(length(c.xy-vec2(0,0))-.22,abs(c.z-.3)-.12));pid=58.;}
 if(pd<1e3)r=U(r,vec2(pd,pid));
 return r;}
const float SX=2.62,SZ=-8.5;
int sty(int k){return k==0?2:k==1?1:k==2?4:k==3?0:5;}
vec3 sloc(vec3 p,out int k){float f=clamp(floor(p.x/SX+.5),-2.,2.);k=int(f)+2;return p-vec3(f*SX,0.,SZ);}
vec2 tree(vec3 tq,float s){vec2 r=vec2(sdCap(tq,vec3(0),vec3(0,1.3*s,0),.13*s),44.);vec3 c=tq-vec3(0,1.95*s,0);float k=.3*s;
 float cw=length(c)-.72*s;cw=smin(cw,length(c-vec3(.5,-.18,.15)*s)-.52*s,k);cw=smin(cw,length(c-vec3(-.45,-.15,-.25)*s)-.5*s,k);cw=smin(cw,length(c-vec3(.05,.42,-.1)*s)-.48*s,k);
 return U(r,vec2(cw+(n3(tq*6.)-.5)*.06,43.));}
vec2 town(vec3 p){
 float rr=length(p.xz);
 float isl=max(rr-(17.5+min(p.y,0.)*1.35),p.y);
 isl=max(isl,-p.y-11.);
 if(p.y<-.05&&rr<23.)isl+=(n3(p*.45)-.5)*1.4;
 vec2 r=vec2(isl,(rr<13.&&p.z<-1.6)?40.:(p.y<-.35?42.:41.));
 /* lamp posts along the lane, between the shops */
 if(p.z<-5.4&&p.z>-7.2&&p.y<2.8){float fx=(clamp(floor(p.x/SX),-2.,1.)+.5)*SX;vec3 lq=p-vec3(fx,0.,-6.3);
  r=U(r,vec2(min(sdCap(lq,vec3(0),vec3(0,2.1,0),.04),sdCap(lq,vec3(0,1.95,0),vec3(.16,2.1,0),.025)),56.));
  r=U(r,vec2(sdBox(lq-vec3(.2,2.,0),vec3(.09,.12,.09))-.02,47.));}
 if(p.y>8.)return r;
 /* the street: one row of shopfronts */
 if(p.z<-4.){float f=clamp(floor(p.x/SX+.5),-2.,2.);
  for(int j=-1;j<=1;j++){float g=f+float(j);if(abs(g)>2.)continue;int k=int(g)+2;r=U(r,bldg(p-vec3(g*SX,0.,SZ),sty(k)));}
  /* trees at the street ends */
  r=U(r,tree(p-vec3(-7.4,0.,-8.),1.1));r=U(r,tree(p-vec3(7.4,0.,-8.),1.1));
  r=U(r,tree(p-vec3(-8.8,0.,-4.4),.9));r=U(r,tree(p-vec3(8.8,0.,-4.4),.9));}
 else{
  /* the park */
  float ta=atan(p.x,p.z);float sc=clamp(floor(ta/.42+.5),-5.,5.);
  for(int j=-1;j<=1;j++){float s2=clamp(sc+float(j),-5.,5.);float a=s2*.42;float rad=10.6+.9*sin(s2*2.3);
   r=U(r,tree(p-vec3(sin(a)*rad,0.,cos(a)*rad),.95+.2*cos(s2*1.7)));}
  vec3 bq=p-vec3(-3.4,0.,4.6);bq.xz=rot(.5)*bq.xz;
  float bn=min(sdBox(bq-vec3(0,.42,0),vec3(.7,.04,.2)),sdBox(bq-vec3(0,.7,-.18),vec3(.7,.14,.03)));
  bn=min(bn,sdBox(vec3(abs(bq.x)-.6,bq.y-.2,bq.z),vec3(.04,.2,.18)));
  vec3 cq=p-vec3(3.4,0.,4.6);cq.xz=rot(-.5)*cq.xz;
  float bn2=min(sdBox(cq-vec3(0,.42,0),vec3(.7,.04,.2)),sdBox(cq-vec3(0,.7,-.18),vec3(.7,.14,.03)));
  bn2=min(bn2,sdBox(vec3(abs(cq.x)-.6,cq.y-.2,cq.z),vec3(.04,.2,.18)));
  r=U(r,vec2(min(bn,bn2)-.01,55.));
  vec3 pq=p-vec3(0.,0.,7.2);
  r=U(r,vec2(max(abs(length(pq.xz*vec2(1.,1.35))-2.4)-.12,abs(pq.y-.06)-.08),40.));}
 return r;}
vec3 nrmT(vec3 p){vec2 e=vec2(.003,-.003);return normalize(e.xyy*town(p+e.xyy).x+e.yyx*town(p+e.yyx).x+e.yxy*town(p+e.yxy).x+e.xxx*town(p+e.xxx).x);}
float shadowT(vec3 ro,vec3 rd){float r=1.,t=.06;for(int i=0;i<22;i++){float h=town(ro+rd*t).x;r=min(r,9.*h/t);if(r<.03||t>25.)break;t+=clamp(h,.05,1.2);}return clamp(r,0.,1.);}
vec3 shadeT(vec3 p,vec3 rd,float id){
 vec3 n=nrmT(p);float sh=shadowT(p+n*.02,uSun);
 float ao=clamp(town(p+n*.25).x/.25,0.,1.)*.5+.5;
 vec3 a=vec3(.8);vec3 em=vec3(0);vec3 c0=vec3(0);float isW=0.;
 int kk;vec3 q=sloc(p,kk);int bi=sty(kk);
 if(id<40.5&&id>39.5){vec2 g=p.xz*1.7;vec2 f=abs(fract(g+vec2(floor(g.y)*.5,0.))-.5);a=vec3(.82,.74,.66)*(.82+.18*n3(p*3.))*mix(.78,1.,smoothstep(.0,.06,min(f.x,f.y)));vec2 pc=floor(p.xz*9.),po=fract(p.xz*9.)-.5;a=mix(a,vec3(.98,.76,.85),step(.9,hash(pc))*step(.4,n3(p*.8))*smoothstep(.2,.1,length(po*vec2(1.,1.7))));}
 else if(id<41.5&&id>40.5){a=vec3(.42,.64,.3)*(.8+.35*n3(p*2.));vec2 fc=floor(p.xz*6.),fo=fract(p.xz*6.)-.5;a=mix(a,mix(vec3(.98,.76,.86),vec3(1.,.97,.86),hash(fc+.5)),step(.93,hash(fc))*smoothstep(.2,.1,length(fo))); float pd=length((p.xz-vec2(0.,7.2))*vec2(1.,1.35));if(pd<2.32&&p.y>-.05){vec3 rf=reflect(rd,vec3(0,1,0));c0=mix(vec3(.08,.2,.26),sky(rf),.55+.2*sin(p.x*3.+uT));isW=1.;}}
 else if(id<42.5&&id>41.5)a=vec3(.47,.42,.37)*(.7+.45*n3(p*vec3(.8,2.5,.8)));
 else if(id>42.5&&id<43.5)a=mix(vec3(.93,.6,.74),vec3(1.,.88,.92),n3(p*4.))*(.9+.15*n3(p*9.))*(.62+.38*smoothstep(-.7,.7,n.y));
 else if(id>60.5&&id<61.5)a=vec3(.45,.3,.2);
 else if(id>61.5&&id<62.5){vec2 fc=floor(p.xy*16.),fo=fract(p.xy*16.)-.5;a=mix(vec3(.3,.5,.26),mix(vec3(.94,.46,.6),vec3(.99,.93,.94),step(.55,hash(fc))),smoothstep(.42,.25,length(fo))*step(.3,hash(fc+3.)));}
 else if(id>43.5&&id<44.5)a=vec3(.36,.24,.16);
 else if(id>44.5&&id<45.5){a=mix(vec3(.97),wallC(bi)*.78,step(.5,fract(q.x*2.6)));}
 else if(id>45.5&&id<46.5)a=vec3(.15,.15,.18);
 else if(id>46.5&&id<47.5){a=vec3(1.,.92,.7);em=vec3(1.,.85,.55)*.35;}
 else if(id<52.5&&id>50.5){a=id<51.5?vec3(.98,.9,.82):vec3(.95,.4,.55);if(id<51.5&&q.y<bh(bi)+1.)a=mix(a,vec3(.25,.15,.1),.0);}
 else if(id>52.5&&id<53.5)a=mix(vec3(.85,.3,.3),vec3(.3,.5,.85),step(.5,fract(q.y*3.6)));
 else if(id>53.5&&id<54.5)a=vec3(.96,.93,.88);
 else if(id>54.5&&id<55.5)a=vec3(.55,.36,.2);
 else if(id>55.5&&id<56.5)a=vec3(.15,.13,.22);
 else if(id>56.5&&id<57.5)a=vec3(.85,.8,.55);
 else if(id>57.5&&id<58.5)a=mix(vec3(.15,.15,.18),vec3(.6,.75,.95),step(length(q.xy-vec2(0,bh(bi)+1.2)),.18));
 else if(id>58.5&&id<60.5){a=vec3(1.,.95,.8);vec2 b=fract(vec2(q.x*5.,q.y*5.))-.5;float bulb=step(length(b),.28)*step(.25,abs(q.y-(bh(bi)-.55)));em=vec3(1.,.82,.45)*(1.2*bulb+.35);a=mix(vec3(.12,.08,.1),a,bulb);}
 else if(id>=30.&&id<38.)a=roofC(bi)*(.85+.15*step(.5,fract((q.y)*9.)));
 else if(id>=20.&&id<28.){
  a=wallC(bi)*(.92+.1*n3(p*6.));
  float h=bh(bi);
  bool front=q.z>1.06,side=abs(q.x)>1.17;
  if(front&&abs(q.x)<.34&&q.y<1.24){a=vec3(.32,.2,.13);}
  vec2 wq=vec2(front?q.x:q.z,q.y);
  vec2 cell=vec2(.72,1.1);vec2 wi=floor((wq+vec2(1.08,-.3))/cell);vec2 wf=fract((wq+vec2(1.08,-.3))/cell)-.5;
  bool win=(front||side)&&abs(wf.x)<.28&&abs(wf.y)<.3&&q.y>1.8&&q.y<h-.35&&wi.x>=0.&&wi.x<=2.;
  if(front&&q.y<1.75&&abs(q.x)>.52&&abs(q.x)<1.0&&q.y>.55){win=true;wf=vec2((abs(q.x)-.76)/.6,(q.y-1.15)/1.3)*.5;}
  if(win){float lit=step(.45,hash(wi+float(bi)*7.));a=vec3(.1,.13,.18);em=vec3(1.,.8,.5)*(.05+.22*lit)+sky(reflect(rd,n))*.1;
   vec2 fr=abs(wf)-vec2(.24,.26);if(max(fr.x,fr.y)>0.){a=vec3(.96,.94,.9);em=vec3(0);}}
 }
 if(isW>.5)return c0*(.75+.25*sh);
 float dif=max(dot(n,uSun),0.)*sh;
 vec3 amb=mix(uHor*.45,uTop*1.1,n.y*.5+.5)*ao+vec3(.06)*ao;
 vec3 bounce=vec3(.9,.85,.8)*.12*clamp(-n.y,0.,1.)*ao;
 vec3 c=pow(a,vec3(2.2))*(uSunC*dif+amb+bounce)+em;
 c+=uSunC*pow(max(dot(reflect(rd,n),uSun),0.),40.)*.08*sh;
 return c;}
vec3 seaOfClouds(vec3 rd,vec3 ro){
 vec3 c=sky(rd);
 if(rd.y<-.005){float tc=(-17.-ro.y)/rd.y;vec2 xz=ro.xz+rd.xz*tc;
  float f=fbm(vec3(xz*.035+vec2(uT*.006,0.),uT*.01),5);float cov=smoothstep(.3,.62,f);
  float l=fbm(vec3((xz+uSun.xz*6.)*.035+vec2(uT*.006,0.),uT*.01),3);
  vec3 cc=mix(uHor*.55+uTop*.25,vec3(1.05,1.03,1.)*(uSunC*.42+.2),clamp(.55+(f-l)*4.,0.,1.2));
  c=mix(c,cc,cov*exp(-tc*.004));c=mix(c,uHor*1.05,1.-exp(-tc*.003));}
 return c;}
void main(){
 vec2 uv=(gl_FragCoord.xy-.5*uR)/uR.y;
 vec3 ro=uCam,rd=normalize(uCM*vec3(uv,-uF));
 float j=hash(gl_FragCoord.xy+fract(uT*7.)*91.);
 float t=.1,id=-1.;
 for(int i=0;i<150;i++){vec3 p=ro+rd*t;vec2 h=town(p);if(abs(h.x)<.0015*t){id=h.y;break;}t+=h.x*.8;if(t>140.)break;}
 vec3 c;
 if(false){}
 else if(id>0.){vec3 p=ro+rd*t;c=shadeT(p,rd,id);c=mix(c,uHor*1.02+uSunC*pow(max(dot(rd,uSun),0.),6.)*.2,1.-exp(-t*.007));}
 else c=seaOfClouds(rd,ro);
 vec3 sc;float tH=solids(ro,rd,sc);if(tH<min(t,1e3)&&(id<0.||tH<t))c=sc;
 /* cherry petals drifting down the lane */
 vec2 sp=vec2(atan(rd.x,-rd.z),asin(clamp(rd.y,-1.,1.)));vec3 lit=uSunC*.55+uHor*.7+uTop*.3;
 for(int k=0;k<3;k++){float fk=float(k),s2=12.+fk*8.;vec2 g=sp*s2+vec2(uT*.35*(1.+fk*.2),uT*.22*s2*.1);
  vec2 cid=floor(g),f=fract(g)-.5;float h=hash(cid+fk*17.);if(h<.6)continue;
  vec2 o=(vec2(hash(cid+1.3),hash(cid+2.9))-.5)*.55;o.x+=sin(uT*2.+h*40.)*.12;
  float an=uT*(1.5+h*3.)+h*6.;vec2 d=mat2(cos(an),-sin(an),sin(an),cos(an))*(f-o);float sz=(.07+.04*h)/(1.+fk*.35);
  c=mix(c,pow(vec3(1.,.68,.8),vec3(2.2))*lit,smoothstep(sz,sz*.35,length(d*vec2(1.,2.2)))*(.85-fk*.2));}
 O=vec4(finish(c,uv,j),1);}