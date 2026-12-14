#version 300 es
precision highp float;precision highp sampler3D;
out vec4 O;
uniform vec2 uR;uniform float uF,uT,uLand,uNight,uMist,uFogD,uMoss,uAur,uSkyCl,uPS;uniform int uSteps,uScene,uNP;
uniform vec3 uCam,uSun,uSunC,uTop,uHor,uPP,uCP,uFogC,uDeep;uniform mat3 uCM,uPM;
uniform vec4 uPil[12];uniform vec4 uArch;
uniform sampler3D uN;uniform sampler2D uAt;uniform int uKind;uniform float uRad;uniform vec4 uItem[24];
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
/* ---- the halls: Toronto museum rotunda (uKind 0) and garden gallery (uKind 1) ---- */
const float TAU=6.2831853,NS=24.;
float sdCyl(vec3 p,float r,float h){vec2 d=vec2(length(p.xz)-r,abs(p.y)-h);return min(max(d.x,d.y),0.)+length(max(d,0.));}
vec3 slotLoc(vec3 p,float k){float a=k*TAU/NS;vec3 o=vec3(sin(a),0.,-cos(a)),r=vec3(cos(a),0.,sin(a));vec3 q=p-o*uRad;return vec3(dot(q,r),q.y,-dot(q,o));}
vec2 easel(vec3 q,float pw,float ph,float cy,float fid){
 vec2 r=vec2(sdCap(q,vec3(-.34,0.,.1),vec3(-.05,cy+ph+.12,-.04),.022),115.);
 r=U(r,vec2(sdCap(q,vec3(.34,0.,.1),vec3(.05,cy+ph+.12,-.04),.022),115.));
 r=U(r,vec2(sdCap(q,vec3(0.,0.,-.42),vec3(0.,cy+ph,-.06),.02),115.));
 r=U(r,vec2(sdBox(q-vec3(0.,cy-ph-.03,.04),vec3(pw+.06,.025,.06)),115.));
 r=U(r,vec2(sdBox(q-vec3(0.,cy,.02),vec3(pw+.035,ph+.035,.025))-.004,fid));
 r=U(r,vec2(sdBox(q-vec3(0.,cy,.048),vec3(pw,ph,.003)),119.));
 return r;}
vec2 piece(vec3 b,float s){
 int k=int(s+.01);float v=fract(s)*10.;vec2 r=vec2(1e3,0.);
 float met=v>.5?111.:110.;
 if(k==0){vec3 h=b-vec3(0,.44,0);float cup=max(length(h)-.17,h.y-.06);cup=max(cup,-(length(h-vec3(0,.04,0))-.14));
  r=U(r,vec2(cup,met));r=U(r,vec2(sdCap(b,vec3(0,.09,0),vec3(0,.28,0),.024),met));
  vec3 hh=vec3(abs(h.x)-.18,h.y,h.z);r=U(r,vec2(length(vec2(length(hh.xy)-.06,hh.z))-.012,met));
  r=U(r,vec2(sdBox(b-vec3(0,.045,0),vec3(.1,.045,.1))-.005,112.));}
 else if(k==1){vec3 m=b-vec3(0,.32,.02);r=U(r,vec2(sdCyl(m.xzy,.15,.016)-.004,met));
  r=U(r,vec2(sdCyl(m.xzy-vec3(0,.02,0),.11,.004),v>.5?110.:123.));
  vec3 rb=vec3(abs(b.x),b.y,b.z)-vec3(.06,.6,-.01);rb.xy=rot(.32)*rb.xy;r=U(r,vec2(sdBox(rb,vec3(.03,.14,.004)),v>.5?122.:118.));
  r=U(r,vec2(sdCap(b,vec3(0,.02,-.06),vec3(0,.3,-.02),.012),112.));r=U(r,vec2(sdBox(b-vec3(0,.015,-.04),vec3(.09,.015,.07)),112.));}
 else if(k==2){r=U(r,vec2(sdBox(b-vec3(0,.012,.02),vec3(.26,.012,.18))-.004,111.));
  vec3 sc=b-vec3(0,.02,-.16);sc.yz=rot(.28)*sc.yz;r=U(r,vec2(sdBox(sc-vec3(0,.17,0),vec3(.26,.17,.008))-.004,111.));
  r=U(r,vec2(sdBox(sc-vec3(0,.17,.011),vec3(.235,.15,.002)),113.));}
 else if(k==3){for(int i=0;i<3;i++){vec3 c=b-vec3(0,.012+float(i)*.022,0);c.xz=rot(float(i)*.17-.1)*c.xz;r=U(r,vec2(sdBox(c,vec3(.23,.009,.3))-.002,114.));}}
 else if(k==4){r=U(r,vec2(sdBox(b-vec3(0,.07,0),vec3(.2,.065,.13))-.012,117.));
  float tr=sdCap(b,vec3(0,.12,0),vec3(.03,.32,0),.035);tr=min(tr,sdCap(b,vec3(.02,.27,0),vec3(-.13,.36,0),.02));tr=min(tr,sdCap(b,vec3(.03,.3,0),vec3(.13,.43,.01),.02));
  r=U(r,vec2(tr,115.));
  vec3 fq=b+(vec3(n3(b*60.),n3(b*60.+7.),n3(b*60.+3.))-.5)*.03;
  float fo=sdEll(fq-vec3(-.15,.4,0),vec3(.14,.07,.12));fo=min(fo,sdEll(fq-vec3(.14,.47,.01),vec3(.15,.08,.12)));fo=min(fo,sdEll(fq-vec3(0,.53,0),vec3(.13,.08,.11)));
  r=U(r,vec2(fo,116.));}
 else if(k==5){r=U(r,vec2(sdCyl(b-vec3(0,.012,0),.12,.012)-.003,112.));r=U(r,vec2(sdCap(b,vec3(0,.02,0),vec3(0,.5,0),.012),111.));
  vec3 mh=b-vec3(0,.52,.02);mh.yz=rot(-.35)*mh.yz;r=U(r,vec2(sdCap(mh,vec3(0),vec3(0,.08,0),.028),112.));r=U(r,vec2(length(mh-vec3(0,.12,0))-.05,111.));}
 else if(k==6){r=U(r,vec2(sdCyl(b-vec3(0,.07,0),.12,.07)-.01,112.));vec3 bd=b-vec3(0,.15,0);bd.xz=rot(.785)*bd.xz;
  r=U(r,vec2(sdBox(bd,vec3(.2,.008,.2)),112.));r=U(r,vec2(sdCap(b,vec3(0,.16,0),vec3(.2,.14,.02),.006),123.));r=U(r,vec2(sdCap(b,vec3(.2,.14,.02),vec3(.2,.03,.02),.012),123.));}
 else if(k==7){r=U(r,vec2(sdCap(b,vec3(0,.12,0),vec3(0,.46,0),.07),121.));r=U(r,vec2(sdEll(b-vec3(0,.5,0),vec3(.07,.12,.07)),118.));
  vec3 f=b-vec3(0,.16,0);f.xz=abs(f.xz);r=U(r,vec2(min(sdBox(vec3(f.x-.08,f.y,b.z),vec3(.045,.07,.006)),sdBox(vec3(b.x,f.y,f.z-.08),vec3(.006,.07,.045))),118.));
  r=U(r,vec2(length(b-vec3(0,.36,.065))-.026,122.));r=U(r,vec2(sdCyl(b-vec3(0,.05,0),.05,.05),112.));}
 else if(k==8){r=U(r,vec2(sdCyl(b-vec3(0,.015,0),.11,.015),123.));r=U(r,vec2(sdCap(b,vec3(0,.02,0),vec3(0,.56,0),.012),123.));
  r=U(r,vec2(sdBox(b-vec3(0,.52,0),vec3(.22,.008,.008)),123.));vec3 pn=vec3(abs(b.x)-.2,b.y,b.z);
  r=U(r,vec2(min(sdCyl(pn-vec3(0,.32,0),.08,.006),sdCap(pn,vec3(0,.33,0),vec3(0,.52,0),.003)),123.));}
 else if(k==9){vec3 c=b-vec3(0,.035,0);c.xz=rot(.12)*c.xz;r=U(r,vec2(sdBox(c,vec3(.22,.033,.15))-.004,118.));
  c=b-vec3(.01,.105,0);c.xz=rot(-.1)*c.xz;r=U(r,vec2(sdBox(c,vec3(.2,.033,.14))-.004,122.));
  c=b-vec3(-.01,.172,0);c.xz=rot(.25)*c.xz;r=U(r,vec2(sdBox(c,vec3(.18,.03,.13))-.004,116.));}
 else if(k==10){vec3 c=b-vec3(0,.2,0);c.yz=rot(-.25)*c.yz;r=U(r,vec2(sdBox(c,vec3(.24,.16,.01))-.004,124.));
  r=U(r,vec2(sdBox(b-vec3(0,.015,-.06),vec3(.12,.015,.06)),112.));}
 else if(k==11){r=U(r,vec2(sdBox(b-vec3(0,.12,0),vec3(.09,.09,.17))-.015,112.));
  vec3 rl=b-vec3(0,.28,0);rl.z=abs(rl.z+.02)-.08;r=U(r,vec2(sdCyl(rl.yxz,.07,.014),112.));
  vec3 l=b-vec3(0,.12,.2);r=U(r,vec2(sdCyl(l.xzy,.045,.04),111.));r=U(r,vec2(length(b-vec3(.07,.22,.1))-.014,118.));}
 else if(k==12){vec3 c=b-vec3(0,.27,0);c.yz=rot(.18)*c.yz;r=U(r,vec2(sdBox(c,vec3(.18,.24,.012))-.008,122.));
  r=U(r,vec2(sdBox(c-vec3(0,0,.014),vec3(.16,.21,.002)),113.));r=U(r,vec2(sdBox(b-vec3(0,.015,-.08),vec3(.1,.015,.08)),112.));}
 else if(k==13){vec3 c=b-vec3(0,.27,0);c.yz=rot(.12)*c.yz;r=U(r,vec2(sdBox(c,vec3(.2,.26,.018))-.006,115.));
  r=U(r,vec2(sdBox(c-vec3(0,.02,.02),vec3(.13,.17,.004)),110.));r=U(r,vec2(sdBox(b-vec3(0,.015,-.08),vec3(.1,.015,.08)),112.));}
 return r;}
vec2 slot(vec3 q,vec4 it){
 vec2 r=vec2(1e3,0.);
 if(it.x>14.5)return easel(q,.5,.62,1.38,121.);
 if(it.x>13.5)return easel(q,.37,.5,1.36,120.);
 if(uKind==0){r=U(r,vec2(sdBox(q-vec3(0,.5,0),vec3(.36,.5,.36))-.02,103.));
  r=U(r,vec2(sdBox(q-vec3(0,1.,0),vec3(.385,.022,.385)),104.));
  if(it.x>-.5)r=U(r,piece(q-vec3(0,1.04,0),it.x));}
 return r;}
vec2 hall(vec3 p){
 float rr=length(p.xz);
 vec2 r=vec2(p.y,uKind==0?100.:(rr<8.45?131.:130.));
 if(uKind==0){
  vec3 w=p;w.y=max(p.y-6.4,0.);float wd=11.6-length(w);wd=max(wd,-(rr-2.1));r=U(r,vec2(wd,101.));
  float ca=atan(p.x,-p.z),st=TAU/16.,a=floor(ca/st+.5)*st;vec3 q=p-vec3(sin(a),0.,-cos(a))*10.7;
  float co=sdCyl(q-vec3(0,3.2,0),.3+.02*cos(atan(q.x,q.z)*20.),3.2);co=min(co,sdBox(q-vec3(0,.13,0),vec3(.44,.13,.44)));co=min(co,sdBox(q-vec3(0,6.32,0),vec3(.44,.1,.44)));
  r=U(r,vec2(co,102.));
  r=U(r,vec2(max(sdCyl(p-vec3(0,.04,0),1.05,.04),-(rr-.75)),103.));
 }else{
  float ca=atan(p.x,-p.z),st=TAU/8.,a=floor(ca/st+.5)*st;vec3 q=p-vec3(sin(a),0.,-cos(a))*8.6;
  float pv=sdCyl(q-vec3(0,2.05,0),.07,2.05);
  vec3 tq=p-vec3(0,4.12,0);pv=min(pv,length(vec2(length(tq.xz)-8.6,tq.y))-.08);
  pv=min(pv,sdCap(p,vec3(sin(a)*8.6,4.12,-cos(a)*8.6),vec3(0,5.4,0),.05));
  r=U(r,vec2(pv,121.));
  float ta=atan(p.x,-p.z),ts=TAU/11.,tb=floor(ta/ts+.5)*ts+.14;float trad=14.5+1.2*sin(tb*3.);vec3 t2=p-vec3(sin(tb),0.,-cos(tb))*trad;
  r=U(r,vec2(sdCap(t2,vec3(0),vec3(0,1.8,0),.17),115.));
  r=U(r,vec2(length(t2-vec3(0,2.7,0))-1.25-(n3(t2*2.5)-.5)*.35,116.));
  if(rr>8.6&&rr<10.)r=U(r,vec2(length(vec2(rr-9.25,p.y))-.32-(n3(p*4.)-.5)*.12,132.));
 }
 if(abs(rr-uRad)<1.35&&p.y<2.7){
  float sa=atan(p.x,-p.z),k0=floor(sa/(TAU/NS)+.5);
  for(int j=-1;j<=1;j++){float k=mod(k0+float(j)+NS,NS);vec4 it=uItem[int(k)];if(uKind==1&&it.x<-.5)continue;r=U(r,slot(slotLoc(p,k),it));}
 }
 return r;}
vec3 nrmH(vec3 p){vec2 e=vec2(.0015,-.0015);return normalize(e.xyy*hall(p+e.xyy).x+e.yyx*hall(p+e.yyx).x+e.yxy*hall(p+e.yxy).x+e.xxx*hall(p+e.xxx).x);}
float shadowH(vec3 ro,vec3 rd){float r=1.,t=.03;for(int i=0;i<26;i++){float h=hall(ro+rd*t).x;r=min(r,10.*h/t);if(r<.03||t>14.)break;t+=clamp(h,.03,.8);}return clamp(r,0.,1.);}
vec3 groupC(float g){return g<.5?vec3(.36,.56,.43):g<1.5?vec3(.32,.46,.72):g<2.5?vec3(.8,.45,.33):vec3(.86,.68,.32);}
vec3 shadeH(vec3 p,vec3 rd,float id){
 vec3 n=nrmH(p);
 float sa=atan(p.x,-p.z),k=mod(floor(sa/(TAU/NS)+.5),NS);vec4 it=uItem[int(k)];vec3 q=slotLoc(p,k);
 vec3 a=vec3(.9),em=vec3(0);float metal=0.,gloss=0.;
 if(id<100.5){float vn=fbm(p*vec3(1.1,0.,1.1)+vec3(0,3.,0),4);a=vec3(.93,.91,.87)*(.94+.08*n3(p*3.));a*=1.-.35*smoothstep(.035,0.,abs(vn-.52));
  float rr=length(p.xz);float ring=min(abs(rr-4.2),min(abs(rr-8.4),abs(rr-1.3)));a=mix(vec3(.42,.38,.34),a,smoothstep(.04,.07,ring));
  float sp=abs(fract(atan(p.x,p.z)/TAU*16.)-.5);if(rr<4.2&&rr>1.3)a=mix(a,vec3(.86,.8,.7),.5*smoothstep(.06,0.,abs(sp*rr*.39-.0)));gloss=.12;}
 else if(id<101.5){a=vec3(.94,.91,.86);if(p.y>6.4){float az=atan(p.x,p.z)/TAU*32.,el=asin(clamp((p.y-6.4)/11.6,0.,1.))*9.;vec2 g=abs(fract(vec2(az,el))-.5);a*=.86+.14*smoothstep(.42,.36,max(g.x,g.y));}
  else if(abs(p.y-6.3)<.12)a*=.85;}
 else if(id<102.5)a=vec3(.95,.94,.9);
 else if(id<103.5)a=vec3(.97,.96,.94);
 else if(id<104.5)a=groupC(it.w);
 else if(id<110.5){a=vec3(1.,.77,.34);metal=1.;}
 else if(id<111.5){a=vec3(.86,.87,.9);metal=1.;}
 else if(id<112.5){a=vec3(.05,.05,.06);gloss=.25;}
 else if(id<113.5){a=vec3(.06,.08,.14);vec2 g=fract(vec2(q.x*9.,q.y*14.));em=vec3(.45,.62,1.)*(.25+.5*step(.82,g.x)*step(.3,g.y)+.35*step(.9,g.y));}
 else if(id<114.5){a=vec3(.95,.93,.88);if(n.y>.8)a*=.82+.18*step(.35,fract(q.z*26.));}
 else if(id<115.5)a=vec3(.46,.31,.2)*(.85+.25*n3(p*vec3(30.,4.,30.)));
 else if(id<116.5)a=vec3(.27,.5,.25)*(.75+.45*n3(p*9.));
 else if(id<117.5)a=vec3(.68,.36,.25);
 else if(id<118.5){a=vec3(.8,.18,.2);gloss=.2;}
 else if(id<119.5){float pw=it.x>14.5?.5:.37,ph=it.x>14.5?.62:.5,cy=it.x>14.5?1.38:1.36;
  vec2 uv=clamp(vec2(q.x/pw,(q.y-cy)/ph)*.5+.5,0.,1.);float cell=it.z;vec2 cc=vec2(mod(cell,4.),floor(cell/4.));
  vec3 col=texture(uAt,(cc+vec2(uv.x,1.-uv.y))/vec2(4.,3.)).rgb;col=pow(col,vec3(2.2));
  if(it.x>14.5){float l=dot(col,vec3(.3,.59,.11));float lg=pow(l,1./2.2);vec3 sk=vec3(pow(.3+.62*lg,2.2))*vec3(1.,.99,.96);float h=it.y*1.25;a=mix(col,sk,smoothstep(h-.12,h,uv.x));}
  else a=col;
  vec3 L0=uKind==0?normalize(vec3(.2,1.,.25)):uSun;return a*(1.2+.5*max(dot(n,L0),0.))+a*.15;}
 else if(id<120.5)a=vec3(.16,.11,.08);
 else if(id<121.5)a=vec3(.96,.96,.95);
 else if(id<122.5){a=vec3(.22,.36,.68);gloss=.2;}
 else if(id<123.5){a=vec3(.84,.63,.3);metal=1.;}
 else if(id<124.5)a=vec3(.78,.5,.55);
 else if(id<130.5){a=vec3(.36,.58,.26)*(.8+.35*n3(p*2.));vec2 g=floor(p.xz*3.);float f=step(.93,hash(g));if(f>0.&&length(fract(p.xz*3.)-.5)<.18)a=mix(vec3(.98,.75,.8),vec3(1.,.9,.45),step(.5,hash(g+3.)));}
 else if(id<131.5){a=vec3(.66,.5,.35)*(.88+.16*n3(p*vec3(.6,1.,6.)));a*=.8+.2*smoothstep(.0,.03,abs(fract(p.z*3.)-.5)-.02);gloss=.06;}
 else {a=vec3(.24,.45,.22)*(.8+.4*n3(p*5.));}
 a=pow(a,vec3(2.2));
 vec3 L,LC,amb;
 float ao=clamp(hall(p+n*.18).x/.18,0.,1.)*.55+.45;
 if(uKind==0){L=normalize(vec3(.2,1.,.25));LC=vec3(1.,.96,.9)*1.9;amb=mix(vec3(.62,.58,.54),vec3(.85,.84,.82),n.y*.5+.5)*.75;}
 else{L=uSun;LC=uSunC;amb=mix(uHor*.45,uTop*1.1,n.y*.5+.5)+vec3(.06);}
 float sh=shadowH(p+n*.01,L);
 vec3 c=a*(LC*max(dot(n,L),0.)*sh+amb*ao);
 if(uKind==0&&length(q.xz)<.9&&q.y>.95&&q.y<1.9){vec3 tc=normalize(vec3(-p.x,0.,-p.z));vec3 L2=normalize(tc*.8+vec3(0,1.2,0));c+=a*vec3(1.,.93,.82)*1.1*max(dot(n,L2),0.)*ao;}
 vec3 rf=reflect(rd,n);
 vec3 env=uKind==0?mix(vec3(.8,.76,.7),vec3(1.4,1.38,1.3),smoothstep(.2,.9,rf.y)):sky(rf);
 float fr=pow(1.-max(dot(-rd,n),0.),5.);
 if(metal>.5){c=a*env*(.55+.45*ao)+a*LC*pow(max(dot(rf,L),0.),30.)*.6*sh;if(uKind==0){vec3 L2=normalize(vec3(-p.x,2.,-p.z));c+=a*pow(max(dot(rf,L2),0.),24.)*.8;}}
 else c+=env*(gloss+fr*.08)*ao;
 return c+em;}
void main(){
 vec2 uv=(gl_FragCoord.xy-.5*uR)/uR.y;
 vec3 ro=uCam,rd=normalize(uCM*vec3(uv,-uF));
 float j=hash(gl_FragCoord.xy+fract(uT*7.)*91.);
 float t=.05,id=-1.;
 for(int i=0;i<170;i++){vec3 p=ro+rd*t;vec2 h=hall(p);if(abs(h.x)<.0011*t){id=h.y;break;}t+=h.x*.85;if(t>70.)break;}
 vec3 c;
 if(id>0.){c=shadeH(ro+rd*t,rd,id);if(uKind==1)c=mix(c,uHor*1.02,1.-exp(-t*.012));}
 else c=sky(rd);
 O=vec4(finish(c,uv,j),1);}
