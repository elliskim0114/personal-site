#version 300 es
precision highp float;precision highp sampler3D;
out vec4 O;
uniform vec2 uR;uniform float uRide,uRK,uF,uT,uLand,uNight,uMist,uFogD,uMoss,uAur,uSkyCl,uPS;uniform int uSteps,uScene,uNP;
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
/* ---- cloud scene density ---- */
float sea(vec3 p,int o){float h=(p.y+2.4)/2.7;if(h<0.||h>1.)return 0.;
 float f=fbm(p*vec3(.2,.28,.2)+vec3(uT*.012,0.,uT*.005),o);
 return clamp((f-mix(.26,.74,h))*6.,0.,1.)*smoothstep(0.,.15,h);}
float blob(vec3 q,vec3 c,float r){return 1.-length(q-c)/r;}
float perch(vec3 p,int o){vec3 q=p-PC;if(dot(q,q)>6.)return 0.;
 float s=blob(q,vec3(0),1.1);s=max(s,blob(q,vec3(-1.,-.3,.2),.85));s=max(s,blob(q,vec3(1.,-.25,-.1),.9));
 s=max(s,blob(q,vec3(.3,.4,-.45),.8));s=max(s,blob(q,vec3(-.55,.2,.35),.72));s=max(s,blob(q,vec3(-.2,-.45,.7),.7));
 if(s<=-.05)return 0.;
 float f=fbm(p*1.35+vec3(uT*.03,uT*.01,0.),o);
 return clamp((s*1.85-(1.-f)*.6)*5.,0.,1.);}
float dens(vec3 p,int o){return max(sea(p,o),perch(p,o));}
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
/* ---- cloud scene ---- */
vec3 cloudsScene(vec3 ro,vec3 rd,float j,float tHit,vec3 sc){
 vec3 col=vec3(0);float T=1.;
 float ta=(-2.45-ro.y)/rd.y,tb=(1.75-ro.y)/rd.y;float cs=max(min(ta,tb),0.),ce=min(max(ta,tb),60.);
 if(abs(rd.y)<1e-4){cs=0.;ce=60.;}
 ce=min(ce,tHit);
 float mu=dot(rd,uSun);float ph=mix(hg(mu,-.15),hg(mu,.72),.45)*.85+.2;
 vec3 skyH=uHor+uSunC*pow(max(mu,0.),5.)*.25;
 float t=cs+j*.06;
 for(int i=0;i<140;i++){if(i>=uSteps||t>ce||T<.02)break;
  vec3 p=ro+rd*t;float st=.035+t*.021;float d=dens(p,4);
  if(d>.003){
   float ld=0.;for(int k=0;k<4;k++)ld+=dens(p+uSun*(.1+.24*float(k)),2);ld*=.24;
   float sunT=max(exp(-ld*SIG),exp(-ld*SIG*.25)*.22);
   float pw=1.-exp(-d*SIG*1.8);
   float hh=clamp((p.y+2.4)/4.,0.,1.);
   vec3 amb=mix(uHor*.16+uTop*.1,uTop*.7+uHor*.2,hh);
   vec3 S=uSunC*ph*sunT*mix(1.,pw,.55)*1.25+amb;
   float hz=1.-exp(-max(t-8.,0.)*.022);S=mix(S,skyH,hz);
   float ex=exp(-d*SIG*st);col+=T*S*(1.-ex);T*=ex;
  }else st*=1.8;
  t+=st;}
 return col+T*(tHit<1e3?sc:sky(rd));}
void main(){
 vec2 uv=(gl_FragCoord.xy-.5*uR)/uR.y;
 vec3 ro=uCam,rd=normalize(uCM*vec3(uv,-uF));
 float j=hash(gl_FragCoord.xy+fract(uT*7.)*91.);
 vec3 sc;float tHit=solids(ro,rd,sc);
 O=vec4(finish(cloudsScene(ro,rd,j,tHit,sc),uv,j),1);}