#version 300 es
precision highp float;precision highp sampler3D;
out vec4 O;
uniform vec2 uR;uniform float uRide,uRK,uF,uT,uLand,uNight,uMist,uFogD,uMoss,uAur,uSkyCl,uPS;uniform int uSteps,uScene,uNP;
uniform vec3 uCam,uSun,uSunC,uTop,uHor,uPP,uCP,uFogC,uDeep;uniform mat3 uCM,uPM;
uniform vec4 uPil[12];uniform vec4 uArch;uniform float uSeason;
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
 if(uRide>.5){vec3 c=((p-uPP)*uPM-vec3(0.,.07*uPS,-.08*uPS))/(uPS*uRK);vec2 m=me(c);m.x*=uPS*uRK;r=U(r,m);}
 if(uLand>.01){float k=1.5*uLand;vec3 c=(p-uCP)/k;c.y+=(1.-uLand)*.2;c.xz=rot(-.38)*c.xz;vec2 m=me(c);m.x*=k;r=U(r,m);}
 return r;}
vec3 nrm(vec3 p){vec2 e=vec2(.0006,-.0006);return normalize(e.xyy*map(p+e.xyy).x+e.yyx*map(p+e.yyx).x+e.yxy*map(p+e.yxy).x+e.xxx*map(p+e.xxx).x);}
vec2 sph(vec3 ro,vec3 rd,vec3 c,float r){vec3 oc=ro-c;float b=dot(oc,rd),h=b*b-dot(oc,oc)+r*r;if(h<0.)return vec2(-1);h=sqrt(h);return vec2(-b-h,-b+h);}
float shadowS(vec3 ro,vec3 rd){float r=1.,t=.01;for(int i=0;i<14;i++){float h=map(ro+rd*t).x;r=min(r,12.*h/t);if(r<.04||t>1.2)break;t+=clamp(h,.008,.1);}return clamp(r,0.,1.);}
float solids(vec3 ro,vec3 rd,out vec3 sc){
 float tHit=1e4;sc=vec3(0);
 vec2 b1=sph(ro,rd,uPP,uPS*.75),b2=uLand>.01?sph(ro,rd,uCP+vec3(0,.36,0),.42*1.5*uLand+.05):vec2(-1);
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
   if(id>14.5&&id<15.5){float lp=(p-uCP).y/1.5;if(uRide>.5&&length(p-uPP)<uPS*.8)lp=(dot(p-uPP,uPM[1])-.07*uPS)/(uPS*uRK);a*=.88+.16*abs(sin((p.x+p.z)*900.))*(.8+.4*n3(p*260.));if(lp<.2&&lp>.0){float band=step(.5,fract(lp*42.));a=mix(a,pow(vec3(.96,.62,.75),vec3(2.2)),band*step(lp,.165));}}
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
/* ---- the four seasons: one landscape Ellis flies across, and the season turns as she goes ----
   stops (uPil[0..3].xy): I spring (who I am), II summer in Toronto (work), III autumn (goals), IV winter night (what's next) */
#define BASE 1.5
vec4 sw(){return clamp(1.-abs(vec4(uSeason)-vec4(0,1,2,3)),0.,1.);}
float leaf(){vec4 w=sw();return w.x+w.y+w.z*.9;}
float segD(vec2 p,vec2 a,vec2 b){vec2 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.);return length(pa-ba*h);}
float corr(vec2 p){vec2 a=uPil[0].xy,b=uPil[1].xy,c=uPil[2].xy,d=uPil[3].xy;
 return min(min(segD(p,a+vec2(4.,44.),a),segD(p,a,b)),min(segD(p,b,c),segD(p,c,d)));}
float stopD(vec2 p){return min(min(length(p-uPil[0].xy),length(p-uPil[1].xy)),min(length(p-uPil[2].xy),length(p-uPil[3].xy)));}
/* mirrored in world.js (ground) to keep the camera and plane above it: change both together */
float ground(vec2 p){
 float h=(fbm(vec3(p*.045,3.1),2)-.5)*9.+1.2;
 float c=corr(p);
 if(c>22.)h+=smoothstep(22.,64.,c)*(fbm(vec3(p*.02,7.3),3)*34.-6.);
 return mix(h,BASE,smoothstep(12.,6.5,stopD(p)));}
float prismI(vec3 q,float w,float k){return max(abs(q.x)-w,max(abs(q.z)*.75+q.y*.66-k,-q.y));}
/* forest: one tree per 4-unit cell, never crossing its cell; conifers stay green, the rest follow the season */
vec2 trees(vec3 p,out float cap){
 vec2 cid=floor(p.xz/4.),f=p.xz-cid*4.;
 cap=min(min(f.x,4.-f.x),min(f.y,4.-f.y))+.05;
 float h1=hash(cid);
 vec2 jp=(cid+.5)*4.+(vec2(hash(cid+3.1),hash(cid+7.7))-.5)*.8;
 if(h1<.3)return vec2(1e3,0.);
 float hb=ground(jp);
 if(hb<.35||hb>8.||stopD(jp)<7.5)return vec2(1e3,0.);
 vec3 q=p-vec3(jp.x,hb-.4,jp.y);
 float th=1.1+h1;
 if(hash(cid+5.3)>.62){
  float ch=th*2.,cr=.8+.25*hash(cid+1.3),k=cr/ch;
  float tr=sdCap(q,vec3(0),vec3(0,ch*.4,0),.1);
  vec3 c=q-vec3(0,ch*.2,0);
  float cone=max((length(c.xz)-cr*(1.-c.y/ch))*inversesqrt(1.+k*k),max(-c.y,c.y-ch))+(n3(q*4.)-.5)*.12;
  return U(vec2(tr,91.),vec2(cone,93.));}
 float cr=.8+.4*hash(cid+1.3),lf=leaf();
 float tr=sdCap(q,vec3(0),vec3(0,th+cr*.5,0),.12);
 tr=min(tr,sdCap(q,vec3(0,th*.7,0),vec3(.5,th+.6,.2),.05));
 tr=min(tr,sdCap(q,vec3(0,th*.8,0),vec3(-.45,th+.7,-.25),.05));
 if(lf<.6){vec3 bq=q;bq.xz=rot(h1*31.)*bq.xz;float ht=th+cr*.5;
  tr=min(tr,sdCap(bq,vec3(0,th*.6,0),vec3(.75,ht+.3,-.3),.045));tr=min(tr,sdCap(bq,vec3(0,th*.9,0),vec3(-.7,ht+.5,.35),.04));
  tr=min(tr,sdCap(bq,vec3(0,ht-.2,0),vec3(.2,ht+1.,.15),.035));tr=min(tr,sdCap(bq,vec3(.4,ht,-.1),vec3(.85,ht+.75,.2),.025));
  tr=min(tr,sdCap(bq,vec3(-.35,ht+.1,.2),vec3(-.55,ht+.95,-.2),.025));tr=min(tr,sdCap(bq,vec3(.1,ht+.4,0),vec3(-.3,ht+1.2,-.35),.022));}
 vec2 r=vec2(tr,91.);
 if(lf>.02){vec3 c=q-vec3(0,th+cr*.45,0);c.xz=rot(h1*40.)*c.xz;float s=cr*lf,k=.32*s;
  float cw=length(c*vec3(1.,.92,1.))-s;
  cw=smin(cw,length(c-vec3(.62,-.22,.18)*cr)-s*.68,k);cw=smin(cw,length(c-vec3(-.55,-.18,-.32)*cr)-s*.66,k);
  cw=smin(cw,length(c-vec3(.08,.5,-.12)*cr)-s*.64,k);cw=smin(cw,length(c-vec3(-.15,-.3,.6)*cr)-s*.6,k);
  r=U(r,vec2(cw+(n3(q*6.)-.5)*.08*lf,92.));}
 return r;}
/* landmarks: a cottage under a cherry tree, Toronto, a glass pavilion in the woods, a lighthouse by the frozen lake */
vec2 deco(vec3 p){
 vec2 r=vec2(1e3,0.);float lf=leaf();
 vec4 I=uPil[0];vec3 q=p-vec3(I.x,BASE,I.y);
 if(dot(q.xz,q.xz)<100.&&q.y<10.){
  float tk=sdCap(q,vec3(0,-.3,0),vec3(.1,3.,0),.42-max(q.y,0.)*.05);
  tk=smin(tk,sdCap(q,vec3(.1,2.6,0),vec3(1.7,4.4,.4),.2),.3);
  tk=smin(tk,sdCap(q,vec3(.1,2.8,0),vec3(-1.5,4.3,-.5),.2),.3);
  tk=smin(tk,sdCap(q,vec3(.1,3.,0),vec3(.2,4.8,-1.4),.18),.3);
  r=U(r,vec2(tk,91.));
  if(lf>.02){float cw=length(q-vec3(1.7,4.9,.4))-1.7*lf;cw=smin(cw,length(q-vec3(-1.5,4.8,-.5))-1.6*lf,.8);
   cw=smin(cw,length(q-vec3(.2,5.4,-1.4))-1.6*lf,.8);cw=smin(cw,length(q-vec3(0,5.9,.3))-2.*lf,.8);
   r=U(r,vec2(cw+(n3(q*2.2)-.5)*.25*lf+(n3(q*7.)-.5)*.06,92.));}
  vec3 hq=q-vec3(-3.6,0,-2.8);
  r=U(r,vec2(sdBox(hq-vec3(0,.75,0),vec3(1.1,.75,.9))-.02,72.));r=U(r,vec2(prismI(hq-vec3(0,1.5,0),1.2,.62),71.));
  r=U(r,vec2(sdBox(q-vec3(2.3,.42,1.9),vec3(.6,.05,.2)),74.));
 }
 I=uPil[1];q=p-vec3(I.x,BASE,I.y);
 if(dot(q.xz,q.xz)<64.&&q.y<10.){
  vec3 c=q-vec3(-.9,0.,.2);
  float sh=sdCap(c,vec3(0),vec3(0,6.8,0),.24-c.y*.018);
  sh=min(sh,max(length(c.xz)-.5+c.y*.2,c.y-1.4));
  r=U(r,vec2(sh,81.));
  r=U(r,vec2(sdEll(c-vec3(0,5.1,0),vec3(.62,.3,.62)),82.));
  r=U(r,vec2(sdEll(c-vec3(0,6.5,0),vec3(.3,.14,.3)),82.));
  r=U(r,vec2(sdCap(c,vec3(0,6.7,0),vec3(0,9.,0),.05),81.));
  for(int k=0;k<7;k++){vec3 tp=k==0?vec3(1.8,4.2,-1.2):k==1?vec3(3.,3.,.4):k==2?vec3(.4,3.4,-2.5):k==3?vec3(-2.7,2.4,-1.6):k==4?vec3(1.3,2.1,1.7):k==5?vec3(2.6,2.6,-2.9):vec3(.6,1.6,2.9);
   vec3 b=q-vec3(tp.x,0.,tp.z);float w=k<3?.55:.45;
   r=U(r,vec2(sdBox(b-vec3(0,tp.y*.5,0),vec3(w,tp.y*.5,w))-.02,80.+(k==1||k==4?.5:0.)));}
  vec3 d=q-vec3(-3.,0.,2.);
  r=U(r,vec2(max(sdEll(d,vec3(1.4,.9,1.4)),-d.y),72.));
 }
 I=uPil[2];q=p-vec3(I.x,BASE,I.y);
 if(dot(q.xz,q.xz)<64.&&q.y<6.){
  for(int k=0;k<7;k++){float a=float(k)*.9+.3,rad=2.6+mod(float(k),3.)*1.2;vec3 b=q-vec3(sin(a)*rad,0.,cos(a)*rad);float h=1.2+mod(float(k)*1.7,1.3);
   vec3 sw2=vec3(sin(uT*1.1+float(k)*1.7)*.07,0.,cos(uT*.9+float(k))*.05)*h*.6;
   r=U(r,vec2(sdCap(b,vec3(0,-.3,0),vec3(0,h,0),.12),91.));
   if(lf>.02){vec3 c=b-vec3(0,h+.55,0)-sw2;float cw=smin(length(c)-.62*lf,length(c-vec3(.32,-.12,.1))-.45*lf,.2);cw=smin(cw,length(c-vec3(-.3,-.1,-.15))-.44*lf,.2);r=U(r,vec2(cw+(n3(b*6.)-.5)*.06,92.));}}
  r=U(r,vec2(sdBox(q-vec3(-.4,.7,-.6),vec3(1.1,.7,.8))-.01,77.));
  r=U(r,vec2(sdBox(q-vec3(-.4,1.47,-.6),vec3(1.32,.045,1.02))-.01,75.5));
 }
 I=uPil[3];q=p-vec3(I.x,BASE,I.y);
 if(dot(q.xz,q.xz)<64.&&q.y<9.){
  vec3 l=q-vec3(1.2,0,-.8);float rr=.75-l.y*.06;
  r=U(r,vec2(max(length(l.xz)-rr,abs(l.y-2.6)-2.6),75.));
  r=U(r,vec2(max(length(l.xz)-.55,abs(l.y-5.6)-.4),76.));
  r=U(r,vec2(max(length(l.xz)-.7,abs(l.y-6.15)-.12),75.5));
  r=U(r,vec2(sdBox(q-vec3(-1.2,.45,.6),vec3(.9,.45,.7)),72.));r=U(r,vec2(prismI(q-vec3(-1.2,.9,.6),1.,.5),71.));
 }
 return r;}
vec2 world(vec3 p,out float cap){
 float hg=ground(p.xz);
 vec2 r=vec2((p.y-hg)*.5,90.);cap=1e3;
 if(p.y-hg<6.){r=U(r,trees(p,cap));}
 if(stopD(p.xz)<10.)r=U(r,deco(p));
 return r;}
float shadowW(vec3 ro,vec3 rd){float r=1.,t=.2,cp;for(int i=0;i<14;i++){float h=world(ro+rd*t,cp).x;r=min(r,8.*h/t);if(r<.02||t>40.)break;t+=clamp(min(h,cp),.2,5.);}return clamp(r,0.,1.);}
vec3 nrmW(vec3 p){vec2 e=vec2(.01,-.01);float c;return normalize(e.xyy*world(p+e.xyy,c).x+e.yyx*world(p+e.yyx,c).x+e.yxy*world(p+e.yxy,c).x+e.xxx*world(p+e.xxx,c).x);}
vec3 fogCol(vec3 rd){return uFogC+uSunC*pow(max(dot(rd,uSun),0.),6.)*.35;}
vec3 shadeW(vec3 p,vec3 rd,float id){
 vec4 w=sw();vec3 n,a=vec3(.9),em=vec3(0);
 if(id<90.5&&id>89.5){float e=.1;n=normalize(vec3(ground(p.xz-vec2(e,0))-ground(p.xz+vec2(e,0)),2.*e,ground(p.xz-vec2(0,e))-ground(p.xz+vec2(0,e))));
  n=normalize(n+(vec3(n3(p*1.7),0.,n3(p*1.7+5.))-.5)*.25);}
 else n=nrmW(p);
 vec2 cell=floor(p.xz/4.);
 if(id>89.5&&id<90.5){
  vec3 g=w.x*vec3(.4,.6,.26)+w.y*vec3(.26,.46,.17)+w.z*vec3(.64,.5,.22)+w.w*vec3(.93,.95,.98);
  g*=.85+.3*n3(p*vec3(.8,.3,.8));
  vec2 fc=floor(p.xz*5.),fo=fract(p.xz*5.)-.5-(vec2(hash(fc+1.1),hash(fc+2.3))-.5)*.5;
  if(w.x>0.)g=mix(g,mix(vec3(.98,.74,.84),vec3(1.,.96,.97),hash(fc+.7)),step(.93,hash(fc+.3))*smoothstep(.17,.09,length(fo*vec2(1.,1.6)))*w.x);
  if(w.z>0.)g=mix(g,vec3(.74,.3,.1),smoothstep(.52,.7,n3(p*1.3))*w.z*.7);
  vec3 rk=vec3(.44,.42,.4)*(.8+.3*n3(p*2.));
  a=mix(g,rk,smoothstep(.8,.6,n.y));
  float snow=max(smoothstep(12.,15.,p.y+(n3(p*.5)-.5)*4.)*smoothstep(.45,.7,n.y),w.w*smoothstep(.45,.7,n.y));
  a=mix(a,vec3(.95,.96,.99),snow);
 }else if(id<91.5&&id>90.5)a=mix(vec3(.3,.22,.16),vec3(.92,.94,.97),w.w*smoothstep(.3,.8,n.y));
 else if(id<92.5&&id>91.5){float v=n3(p*2.)+hash(cell)*.5;
  vec3 aut=mix(vec3(.86,.34,.07),vec3(.96,.7,.16),clamp(v,0.,1.));aut=mix(aut,vec3(.72,.14,.07),step(.78,hash(cell+.7)));
  a=w.x*mix(vec3(.93,.58,.72),vec3(1.,.86,.91),v*.5)+w.y*vec3(.2,.42,.15)*(.8+.4*v)+w.z*aut+w.w*vec3(.9);
  a*=.62+.38*smoothstep(-.7,.7,n.y);}
 else if(id<93.5&&id>92.5){a=vec3(.12,.27,.15)*(.85+.3*n3(p*3.));a=mix(a,vec3(.93,.95,.98),w.w*smoothstep(.0,.5,n.y));}
 else if(id<72.)a=vec3(.62,.28,.22);
 else if(id<73.){a=vec3(.95,.94,.9);em=w.w*vec3(1.,.7,.35)*.25*step(.5,fract(p.y*1.4))*step(abs(n.y),.3);}
 else if(id<75.)a=vec3(.36,.24,.16);
 else if(id<75.4)a=mix(vec3(.96),vec3(.75,.18,.18),step(.5,fract(p.y*.8)));
 else if(id<76.)a=vec3(.2,.22,.26);
 else if(id<77.){a=vec3(1.,.95,.8);em=vec3(1.,.9,.6)*(1.4+uNight*3.);}
 else if(id<78.){vec3 lq=p-vec3(uPil[2].x-.4,BASE+.7,uPil[2].y-.6);vec2 fc=vec2(abs(n.x)>.5?lq.z:lq.x,lq.y+.7);
  vec2 g=abs(fract(fc*vec2(2.4,2.1))-.5);float fr=max(step(.45,max(g.x,g.y)),step(lq.y,-.62));
  float fres=pow(1.-max(dot(-rd,n),0.),3.);
  a=mix(vec3(.04,.06,.06),vec3(.15,.22,.19),fr);em=(1.-fr)*(sky(reflect(rd,n))*(.12+.5*fres)+vec3(1.,.76,.46)*(.22+w.z*.4)*(.6+.4*n3(lq*3.)));}
 else if(id<81.){float lit=step(.5,fract(p.y*3.2));a=fract(id)>.3?mix(vec3(.62,.68,.72),vec3(.82,.86,.88),lit):mix(vec3(.18,.3,.42),vec3(.3,.46,.6),lit);em=sky(reflect(rd,n))*.25;}
 else if(id<82.)a=vec3(.8,.79,.76);
 else a=vec3(.38,.4,.44);
 float sh=shadowW(p+n*.06,uSun);
 float dif=max(dot(n,uSun),0.)*sh;
 vec3 amb=mix(uHor*.35,uTop*.9,n.y*.5+.5)*(.75+.25*clamp(world(p+n*.6,dif).x/.6,0.,1.));
 dif=max(dot(n,uSun),0.)*sh;
 vec3 c=pow(a,vec3(2.2))*(uSunC*dif*1.1+amb);
 if(id>91.5&&id<92.5)c+=pow(a,vec3(2.2))*uSunC*.18*pow(max(dot(rd,uSun),0.),3.)*(w.x+w.z);
 return c+em;}
float wave(vec2 x){return n3(vec3(x*.45,uT*.22))*.6+n3(vec3(x*1.2+7.,uT*.4))*.3+n3(vec3(x*3.+3.,uT*.6))*.1;}
vec3 scene(vec3 ro,vec3 rd,out float tOut){
 float tw=rd.y<-.002?-ro.y/rd.y:1e4;if(tw>900.)tw=1e4;
 float t=.3,tr=1e4,did=0.,last=1e3,cp;
 vec2 rq=vec2(abs(rd.x)<1e-4?1e-4:rd.x,abs(rd.z)<1e-4?1e-4:rd.z),side=step(0.,rq)*4.;
 for(int i=0;i<150;i++){vec3 p=ro+rd*t;if(p.y>50.&&rd.y>0.)break;vec2 h=world(p,cp);last=h.x;
  if(h.x<.002*t){tr=t;did=h.y;break;}
  /* stop at the next tree cell's wall, measured along the ray, so rays that run beside a wall don't stall */
  if(cp<1e3){vec2 ct=(side-mod(p.xz,4.))/rq;cp=min(ct.x,ct.y)+.03;}
  t+=clamp(min(h.x,cp),.004*t+.01,12.);if(t>min(tw,360.))break;}
 if(tr>1e3&&last<.6&&t<min(tw,360.)){tr=t;did=90.;}
 vec4 w=sw();vec3 c;float tt;
 if(tr<tw){tt=tr;c=shadeW(ro+rd*tr,rd,did);}
 else if(tw<1e4){tt=tw;vec3 p=ro+rd*tw;float e=.06,amp=.5/(1.+tw*.06)*(1.-w.w);
  float h0=wave(p.xz),hx=wave(p.xz+vec2(e,0)),hz=wave(p.xz+vec2(0,e));
  vec3 n=normalize(vec3(-(hx-h0)/e*amp,1.,-(hz-h0)/e*amp));
  float wk=0.,lo=exp(-max(uPP.y-.5,0.)*.5)*(1.-w.w);
  if(lo>.03){vec2 d=p.xz-uPP.xz;float rr0=length(d);vec2 fw=normalize(uPM[2].xz+vec2(1e-4));
   float al=-dot(d,fw),sd=abs(dot(d,vec2(-fw.y,fw.x)));
   float ring=sin(rr0*5.-uT*10.)*exp(-rr0*.6)*lo;
   float vv=al>0.?exp(-abs(sd-al*.36)*3.)*exp(-al*.1)*lo:0.;
   n=normalize(n+vec3(d.x,0.,d.y)/(rr0+.1)*ring*.18);wk=vv*.7+exp(-rr0*rr0*.4)*lo*.45;}
  vec3 rr=reflect(rd,n);rr.y=max(rr.y,.015);
  float fr=.02+.98*pow(1.-max(dot(n,-rd),0.),5.);
  vec3 deep=uDeep*(uHor*.5+uSunC*.12+.05);
  c=mix(deep,mix(sky(rr),fogCol(rr),.35),fr)+uSunC*pow(max(dot(rr,uSun),0.),350.)*4.*(1.-uNight*.5);
  float gs=ground(p.xz),fm=smoothstep(-.45,0.,gs+(n3(vec3(p.xz*1.5,uT*.4))-.5)*.3)*(.6+.4*sin(gs*12.-uT*2.));
  vec3 foamC=pow(vec3(.93),vec3(2.2))*(uSunC*max(uSun.y,.2)*.7+uHor*.55);
  c=mix(c,foamC,clamp((fm*.55+wk*.6)*(1.-w.w),0.,.9));
  /* winter: the lake freezes */
  vec3 ice=pow(vec3(.74,.84,.92),vec3(2.2))*(uSunC*max(uSun.y,0.)*.9+uHor*.7+uTop*.5)*(.85+.25*n3(p*vec3(.6,0.,.6)))+sky(reflect(rd,vec3(0,1,0)))*.12;
  c=mix(c,ice,w.w);
 }else{tt=1e4;c=sky(rd);}
 if(tt<1e4){vec3 p=ro+rd*tt;float fa=1.-exp(-tt*uFogD*(1.+1.1*exp(-max(p.y,0.)*.3)));c=mix(c,fogCol(rd),fa);}
 tOut=tt;return c;}
/* lights that read as alive: the lighthouse's turning beam and the CN Tower's blinking beacon */
vec3 glowAt(vec3 ro,vec3 rd,vec3 L,float tMax,float k){float tl=dot(L-ro,rd);if(tl<0.||tl>tMax+1.)return vec3(0);float a=length(ro+rd*tl-L)/tl;return vec3(exp(-a*a*k));}
vec3 lights(vec3 ro,vec3 rd,float tMax){vec3 c=vec3(0);
 vec4 I=uPil[3];vec3 L=vec3(I.x+1.2,BASE+5.6,I.y-.8);vec3 bc=vec3(1.,.84,.58);float bs=1.+uNight*2.5;
 for(int k=0;k<2;k++){float a=uT*.8+float(k)*3.14159;vec3 bd=normalize(vec3(cos(a),-.035,sin(a)));
  vec3 w=ro-L;float b=dot(rd,bd),d=dot(rd,w),e=dot(bd,w),den=1.-b*b;
  if(den>1e-4){float t=(b*e-d)/den,s=(e-b*d)/den;
   if(t>0.&&t<tMax&&s>.3){float dd=length(w+rd*t-bd*s),wd=.22+s*.05;c+=bc*exp(-dd*dd/(wd*wd))*exp(-s*.022)*.3*bs;}}
  float face=pow(max(dot(normalize(ro-L),bd),0.),24.);c+=bc*glowAt(ro,rd,L,tMax,9000.)*(.6+face*6.)+bc*glowAt(ro,rd,L,tMax,500.)*face*.8*bs;}
 I=uPil[1];vec3 B=vec3(I.x-.9,BASE+9.05,I.y+.2);float bl=smoothstep(.6,1.,sin(uT*2.6));
 c+=vec3(1.,.12,.08)*glowAt(ro,rd,B,tMax,20000.)*bl*2.5;
 return c;}
/* weather: petals in spring, leaves in autumn, snow in winter, drifting past at different depths */
vec3 weather(vec3 c,vec3 rd,float tm){
 if(tm<5.)return c;
 vec4 w=sw();float amt=w.x*.8+w.z+w.w;if(amt<.02)return c;
 vec2 sp=vec2(atan(rd.x,-rd.z),asin(clamp(rd.y,-1.,1.)));
 vec3 lit=uSunC*.55+uHor*.7+uTop*.3;
 for(int k=0;k<3;k++){float fk=float(k),sc=10.+fk*8.;
  float fall=w.w*(.5+.1*fk)+w.x*(.22)+w.z*(.3+.05*fk);
  vec2 g=sp*sc+vec2(uT*(.15+w.x*.25+w.z*.3)*(1.+fk*.2),uT*fall*sc*.1);
  vec2 id=floor(g),f=fract(g)-.5;float h=hash(id+fk*17.);
  if(h<.45)continue;
  vec2 o=(vec2(hash(id+1.3),hash(id+2.9))-.5)*.55;o.x+=sin(uT*2.+h*40.)*.12*(w.x+w.z);
  float an=uT*(1.5+h*3.)*(w.x+w.z)+h*6.;vec2 d=f-o;d=mat2(cos(an),-sin(an),sin(an),cos(an))*d;
  float el=1.+1.4*(w.x+w.z);float sz=(.07+.05*h)/(1.+fk*.35);
  float m=smoothstep(sz,sz*.35,length(d*vec2(1.,el)));
  vec3 pc=w.x*vec3(1.,.78,.86)+w.z*mix(vec3(.9,.42,.1),vec3(.8,.2,.08),hash(id+4.))+w.w*vec3(1.);
  c=mix(c,pow(pc,vec3(2.2))*lit,m*clamp(amt,0.,1.)*(.9-fk*.2));}
 return c;}
void main(){
 vec2 uv=(gl_FragCoord.xy-.5*uR)/uR.y;
 vec3 ro=uCam,rd=normalize(uCM*vec3(uv,-uF));
 float j=hash(gl_FragCoord.xy+fract(uT*7.)*91.);
 vec3 sc;float tHit=solids(ro,rd,sc);
 float tw;vec3 c=scene(ro,rd,tw);if(tHit<tw)c=mix(sc,fogCol(rd),1.-exp(-tHit*uFogD));
 float tm=min(tw,tHit);
 c+=lights(ro,rd,tm)*exp(-tm*uFogD*.35);
 c=weather(c,rd,tm);
 O=vec4(finish(c,uv,j),1);}
