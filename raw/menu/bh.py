"""Schwarzschild black hole with a volumetric gas disc, ray traced on the GPU to linear HDR (npy).
bh.py <scene.json> <out.npy> [w h spp]"""
import sys, json, time, numpy as np, moderngl
FS = r'''
#version 330
uniform vec2 res; uniform vec2 centre; uniform float half_tan; uniform float dist, elev, roll, azim; uniform int mode;
uniform float seed; uniform float r_in, r_out, t_in, gain, opac, thick, wind, beam, temp_shift, contrast, stars_gain, streak, outer_fade, haze;
uniform vec3 dust_col; uniform float dust_gain; uniform float sat;
uniform sampler2D bb;
out vec4 O;
float h13(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float h12(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec3 h33(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.xxy+p.yxx)*p.zyx);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);
 return mix(mix(mix(h13(i),h13(i+vec3(1,0,0)),f.x),mix(h13(i+vec3(0,1,0)),h13(i+vec3(1,1,0)),f.x),f.y),
            mix(mix(h13(i+vec3(0,0,1)),h13(i+vec3(1,0,1)),f.x),mix(h13(i+vec3(0,1,1)),h13(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fbm(vec3 p,int o){float a=.5,s=0.,n=0.;for(int i=0;i<o;i++){s+=a*vn(p);n+=a;a*=.52;p=p*2.03+vec3(7.1,3.7,5.3);}return s/n;}
vec3 black(float T){return texture(bb,vec2(clamp((T-800.)/(16000.-800.),0.,1.),.5)).rgb;}
float density(vec3 p,float r){
  float ph=atan(p.z,p.x)+wind*log(r)+seed;
  float H=thick*r*(.55+.45*smoothstep(r_in,r_in*2.5,r));
  float v=exp(-p.y*p.y/(H*H)*2.);
  if(v<.004) return 0.;
  vec2 c=vec2(cos(ph),sin(ph));
  float w=fbm(vec3(c*1.6,r*.7+seed),3)-.5;
  float rr=r+w*1.3;
  float a=fbm(vec3(c*1.1*streak,rr*2.2+p.y*3.),4);
  float b=fbm(vec3(c*3.2*streak,rr*7.5+p.y*9.),4);
  float d=fbm(vec3(c*7.*streak,rr*19.),3);
  float n=a*.55+b*.32+d*.13;
  n=pow(smoothstep(.22,.82,n),contrast)*2.2;
  float e=smoothstep(r_in*.96,r_in*1.12,r)*pow(clamp(1.-(r-r_in)/(r_out-r_in),0.,1.),outer_fade);
  return n*v*e;}
vec3 sky(vec3 d){
  vec3 c=vec3(0);
  for(int L=0;L<3;L++){
    float s=L==0?70.:(L==1?150.:300.);
    vec3 q=d*s; vec3 id=floor(q);
    for(int k=0;k<8;k++){vec3 o=vec3(k&1,(k>>1)&1,(k>>2)&1); vec3 ci=floor(q-.5)+o; vec3 h=h33(ci+float(L)*17.3);
      float keep=L==0?.10:(L==1?.07:.055); if(h13(ci+3.7)>keep) continue;
      vec3 sp=normalize(ci+h); float a=length(cross(sp,d)); if(dot(sp,d)<0.) continue;
      float sz=2.*half_tan/res.y*.62; if(mode==1) sz=.004;
      float m=pow(h13(ci+9.1),7.)*(L==0?26.:(L==1?7.:2.4))+.10;
      c+=m*exp(-a*a/(sz*sz))*mix(vec3(1.,.82,.66),vec3(.72,.84,1.),h13(ci+5.5));}
  }
  c*=stars_gain;
  float band=exp(-pow(dot(d,normalize(vec3(.25,.93,.28)))*2.6,2.));
  float n=fbm(d*3.+2.,6); float n2=fbm(d*7.+9.,5);
  c+=dust_gain*dust_col*band*pow(smoothstep(.35,.85,n),1.6)*(.35+n2);
  return c;}
void main(){
  vec2 uv=(gl_FragCoord.xy+vec2(h12(gl_FragCoord.xy+seed*91.),h12(gl_FragCoord.yx+seed*47.+3.)))/res; 
  vec3 f=-vec3(cos(elev)*cos(azim),sin(elev),cos(elev)*sin(azim)); vec3 rt=normalize(cross(f,vec3(0,1,0))); vec3 up=cross(rt,f);
  vec3 pos=-f*dist; vec3 d;
  if(mode==1){ float th=(uv.x-.5)*6.2831853, la=(uv.y-.5)*3.14159265; vec3 l=vec3(sin(th)*cos(la),sin(la),cos(th)*cos(la));
    d=l.x*rt+l.y*up+l.z*f; }
  else { vec2 s=vec2((uv.x-centre.x)*res.x/res.y,uv.y-(1.-centre.y))*2.*half_tan; float cr=cos(roll),sr=sin(roll); s=mat2(cr,-sr,sr,cr)*s; d=normalize(f+s.x*rt+s.y*up); }
  vec3 p=pos,v=d; vec3 hv=cross(p,v); float h2=dot(hv,hv);
  vec3 col=vec3(0); float T=1.; float j=h12(gl_FragCoord.xy*1.7+seed*13.7);
  bool fell=false;
  for(int i=0;i<900;i++){
    float r=length(p);
    if(r<1.01){fell=true;break;} if(r>dist*1.3&&dot(p,v)>0.) break; if(T<.004) break;
    float H=thick*r; float dt=.085*r*(r<4.?.55:1.);
    float ay=abs(p.y);
    if(r<r_out*1.1&&r>r_in*.8){ float near=max(ay-2.2*H,0.); dt=min(dt,near/max(abs(v.y),.02)*.9+.28*H); }
    dt*= (i==0? j:1.);
    vec3 a=-1.5*h2*p/pow(r,5.);
    vec3 v2=v+a*dt*.5; vec3 p2=p+v2*dt; float r2=length(p2); v=v2-1.5*h2*p2/pow(r2,5.)*dt*.5; 
    vec3 m=(p+p2)*.5; float rm=length(m.xz);
    if(mode==2&&p.y*p2.y<=0.){float k=p.y/(p.y-p2.y+1e-9);vec3 q=mix(p,p2,k);float rq=length(q.xz);if(rq>r_in*.9&&rq<r_out){O=vec4(q.x/rq,q.z/rq,rq,1.);return;}}
    if(rm>r_in*.9&&rm<r_out&&abs(m.y)<2.2*thick*rm){
      float den=density(m,rm);
      if(den>0.001){
        float vel=sqrt(.5/max(rm-1.,.3)); vec3 tang=normalize(vec3(-m.z,0,m.x));
        float g=sqrt(max(1.-1./rm,.02))*sqrt(1.-min(vel*vel,.9))/(1.-vel*dot(tang,-normalize(v))*-1.*-1.);
        g=mix(1.,g,beam);
        float x=r_in/rm; float Tm=t_in*pow(x,.75)*pow(max(1.-.92*sqrt(x),.02),.25)*1.55;
        vec3 c=black(Tm*mix(1.,g,temp_shift)); float lum=pow(Tm/t_in,3.2)*pow(g,3.5);
        c=mix(vec3(dot(c,vec3(.2126,.7152,.0722))),c,sat);
        float ds=length(p2-p); float k=den*opac*ds/(thick*rm);
        float ab=1.-exp(-k); col+=T*ab*c*lum*gain; T*=1.-ab;
      }
    }
    if(haze>0.){ float q=exp(-abs(m.y)/(.5+.12*rm))*exp(-rm/5.)*smoothstep(1.5,3.,rm); col+=T*haze*q*length(p2-p)*black(t_in*.55)*.02; }
    p=p2;
  }
  if(!fell&&length(p)>1.01) col+=T*sky(normalize(v));
  O=vec4(min(col,vec3(400.)),1.-T*(fell?0.:1.));
}'''
def bb_lut(n=1024):
    lam=np.arange(380,781,5.); T=np.linspace(800,16000,n)[:,None]
    g=lambda x,m,s1,s2: np.exp(-.5*((x-m)*np.where(x<m,s1,s2))**2)
    X=1.056*g(lam,599.8,.0264,.0323)+.362*g(lam,442.,.0624,.0374)-.065*g(lam,501.1,.0490,.0382)
    Y=.821*g(lam,568.8,.0213,.0247)+.286*g(lam,530.9,.0613,.0322); Z=1.217*g(lam,437.,.0845,.0278)+.681*g(lam,459.,.0385,.0725)
    L=lam*1e-9; B=1/L**5/(np.exp(.014388/(L*T))-1); XYZ=np.stack([(B*c).sum(1) for c in (X,Y,Z)],1); XYZ/=XYZ[:,1:2]
    M=np.array([[3.2406,-1.5372,-.4986],[-.9689,1.8758,.0415],[.0557,-.2040,1.0570]]); rgb=np.clip(XYZ@M.T,0,None)
    return (rgb/ (rgb@np.array([.2126,.7152,.0722]))[:,None]).astype('f4')
DEF=dict(centre=[.7,.47],half_tan=.142,dist=30.,elev=.085,roll=0.,azim=0.,r_in=3.,r_out=13.,t_in=6500.,gain=6.,opac=1.6,thick=.03,wind=2.2,beam=1.,temp_shift=.6,contrast=1.5,stars_gain=1.,streak=1.,outer_fade=1.2,dust_col=[.5,.6,1.],dust_gain=.0,sat=1.,haze=0.,seed0=1.)
def render(sc,w,h,spp,mode=0,tile=256):
    ctx=moderngl.create_standalone_context(backend='egl'); prog=ctx.program(vertex_shader='#version 330\nin vec2 p;void main(){gl_Position=vec4(p,0,1);}',fragment_shader=FS)
    lut=ctx.texture((1024,1),3,bb_lut().tobytes(),dtype='f4'); lut.use(0)
    vao=ctx.vertex_array(prog,[(ctx.buffer(np.array([-1,-1,3,-1,-1,3],'f4').tobytes()),'2f','p')])
    tex=ctx.texture((w,h),4,dtype='f4'); fbo=ctx.framebuffer([tex]); fbo.use(); fbo.clear()
    P={**DEF,**sc}; s0=P.pop('seed0')
    def put(k,v):
        if k in prog: prog[k].value=tuple(v) if isinstance(v,(list,tuple)) else v
    for k,v in P.items(): put(k,v)
    put('res',(w,h)); put('mode',mode); ctx.enable(moderngl.BLEND); ctx.blend_func=(moderngl.ONE,moderngl.ONE)
    # seed moves the sub-pixel jitter only a hair, so the gas keeps its shape
    for s in range(spp):
        put('seed',s0+s*1e-5*1.37)
        for y in range(0,h,tile):
            for x in range(0,w,tile):
                ctx.scissor=(x,y,tile,tile); vao.render(vertices=3)
            ctx.finish()
        time.sleep(.004)
    a=np.frombuffer(tex.read(),'f4').reshape(h,w,4)[::-1]/spp
    return a.copy()
if __name__=='__main__':
    sc=json.load(open(sys.argv[1])); out=sys.argv[2]; w,h,spp=(int(x) for x in (sys.argv[3:6] or (1280,720,12)))
    mode=1 if 'env' in sys.argv else 0
    t=time.time(); a=render(sc,w,h,spp,mode); np.save(out,a.astype('f4')); print(out,a.shape,'%.1fs'%(time.time()-t),'max',a[...,:3].max())
