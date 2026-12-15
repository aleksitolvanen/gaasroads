import numpy as np, moderngl, time
FS=r'''
#version 330
uniform vec2 res; uniform vec2 c; uniform float R; uniform vec3 sun; uniform float seed; uniform vec3 ray; uniform vec3 mie; uniform float sung; uniform vec3 sunc; uniform float bolt; uniform vec3 boltc; out vec4 O;
float h13(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float h12(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);
 return mix(mix(mix(h13(i),h13(i+vec3(1,0,0)),f.x),mix(h13(i+vec3(0,1,0)),h13(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h13(i+vec3(0,0,1)),h13(i+vec3(1,0,1)),f.x),mix(h13(i+vec3(0,1,1)),h13(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fbm(vec3 p,int o){float a=.5,s=0.,n=0.;for(int i=0;i<o;i++){s+=a*vn(p);n+=a;a*=.53;p=p*2.03+vec3(7.1,3.7,5.3);}return s/n;}
const float A=1.030; const float HR=.0040, HM=.0017;
vec2 sph(vec3 o,vec3 d,float r){float b=dot(o,d),q=b*b-dot(o,o)+r*r; if(q<0.)return vec2(1e9,-1e9); q=sqrt(q); return vec2(-b-q,-b+q);}
vec2 od(vec3 p){ // optical depth towards the sun
  vec2 g=sph(p,sun,1.); if(g.x>0.&&g.x<1e8) return vec2(1e6); float e=sph(p,sun,A).y; float ds=e/10.; vec2 s=vec2(0);
  for(int i=0;i<10;i++){float h=length(p+sun*ds*(float(i)+.5))-1.; s+=vec2(exp(-h/HR),exp(-h/HM))*ds;} return s;}
float clouds(vec3 n){ vec3 q=n*2.6+vec3(seed); float w=fbm(q*1.3,5); return smoothstep(.42,.74,fbm(vec3(q.x*1.2,q.y*3.2,q.z*1.2)+w*2.4,8)); }
float w2(vec3 n){return fbm(n*4.,4)*3.;}
void main(){
  vec2 uv=(gl_FragCoord.xy+vec2(h12(gl_FragCoord.xy+seed*9e4),h12(gl_FragCoord.yx+seed*7e4)))/res; vec2 s=vec2((uv.x-c.x)*res.x/res.y,uv.y-(1.-c.y))/R;
  vec3 o=vec3(s,-4.),d=vec3(0,0,1); vec2 a=sph(o,d,A),g=sph(o,d,1.); vec3 col=vec3(0); float T=1.;
  if(a.y>0.){ float t0=a.x,t1=g.x<1e8?g.x:a.y; float ds=(t1-t0)/40.; vec2 o2=vec2(0); vec3 sr=vec3(0),sm=vec3(0); float jj=h12(gl_FragCoord.xy*1.3+seed*5e4);
    for(int i=0;i<40;i++){vec3 p=o+d*(t0+ds*(float(i)+jj)); float h=length(p)-1.; vec2 den=vec2(exp(-h/HR),exp(-h/HM))*ds; o2+=den; vec2 l=od(p); if(l.x>1e5)continue; vec3 tau=ray*(o2.x+l.x)+mie*(o2.y+l.y); vec3 at=exp(-tau); sr+=at*den.x; sm+=at*den.y;}
    float mu=dot(d,sun); float gg=.80; float pr=.0597*(1.+mu*mu), pm=.119*(1.-gg*gg)*(1.+mu*mu)/((2.+gg*gg)*pow(1.+gg*gg-2.*gg*mu,1.5));
    col+=(sr*ray*pr+sm*mie*pm)*sung*sunc; vec3 ex=exp(-(ray*o2.x+mie*o2.y));
    if(g.x<1e8){ vec3 n=normalize(o+d*g.x); float cl=clouds(n); float nl=dot(n,sun); vec2 l=od(n*1.0005); vec3 lit=nl>0.?exp(-(ray*l.x+mie*l.y))*nl:vec3(0); float cr=fbm(n*9.+w2(n),7); float dn=clamp((clouds(normalize(n+sun*.012))-cl)*2.2,-1.,1.); vec3 alb=mix(vec3(.05,.04,.04)*(.5+cr),vec3(.60,.52,.47),cl)*(1.-.6*dn);
      col+=ex*alb*lit*sunc*sung*.55;
      // storms on the night side: light from under the cloud deck
      float st=0.; for(int k=0;k<11;k++){ float fk=float(k); vec3 b=normalize(vec3(h13(vec3(fk,1.,3.))*1.1-.75,h13(vec3(fk,2.,3.))*.95-.12,-.75)); float q=distance(n,b); st+=(.25+h13(vec3(fk,3.,3.)))*(exp(-q*q*2600.)*1.3+exp(-q*q*260.)*.20);} 
      col+=bolt*boltc*st*pow(.25+cl,2.)*ex; T=0.; }
    else T=dot(ex,vec3(.333)); }
  O=vec4(col,T);
}'''
def render(w,h,spp,P):
    ctx=moderngl.create_standalone_context(backend='egl'); pr=ctx.program(vertex_shader='#version 330\nin vec2 p;void main(){gl_Position=vec4(p,0,1);}',fragment_shader=FS)
    vao=ctx.vertex_array(pr,[(ctx.buffer(np.array([-1,-1,3,-1,-1,3],'f4').tobytes()),'2f','p')]); tex=ctx.texture((w,h),4,dtype='f4'); f=ctx.framebuffer([tex]); f.use(); f.clear()
    for k,v in P.items():
        if k in pr and k!='seed': pr[k].value=tuple(v) if isinstance(v,(list,tuple)) else v
    pr['res'].value=(w,h); ctx.enable(moderngl.BLEND); ctx.blend_func=(moderngl.ONE,moderngl.ONE)
    for s in range(spp):
        pr['seed'].value=P.get('seed',2.)+s*1.3e-5
        for y in range(0,h,256):
            for x in range(0,w,256): ctx.scissor=(x,y,256,256); vao.render(vertices=3)
            ctx.finish()
    return (np.frombuffer(tex.read(),'f4').reshape(h,w,4)[::-1]/spp).copy()
