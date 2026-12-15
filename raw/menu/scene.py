"""scene.py <name> : builds the layers of one background from scenes/<name>.json into layers/<name>/"""
import sys,json,os,subprocess,hashlib,numpy as np; HERE=os.path.dirname(os.path.abspath(__file__)); T=os.environ.get('MENU_WORK',HERE+'/work'); sys.path.insert(0,HERE); import bh,grade
from PIL import Image
from scipy.ndimage import gaussian_filter,zoom
def cached(key,fn):
    h=hashlib.md5(json.dumps(key,sort_keys=True).encode()).hexdigest()[:12]; p=f'{T}/cache/{h}.npy'; os.makedirs(T+'/cache',exist_ok=True)
    if not os.path.exists(p): np.save(p,fn().astype('f4'))
    return np.load(p)
def stars(w,h,n,seed,gain,big=.004,clear=None):
    """Crisp unlensed stars: few, uneven in brightness, drawn as tiny soft discs"""
    r=np.random.default_rng(seed); a=np.zeros((h,w,3),'f4'); k=h/1440
    x=r.random(n)*w; y=r.random(n)*h; m=gain*(.02+.5*r.random(n)**9+ (r.random(n)<big)*r.random(n)*1.6); t=r.random(n)
    for X,Y,M,t_ in zip(x,y,m,t):
        s=(.62+.5*min(M,1.6))*k; R=int(4*s+2); x0,y0=int(X),int(Y); ys,xs=np.mgrid[max(0,y0-R):min(h,y0+R+1),max(0,x0-R):min(w,x0+R+1)]
        c=np.array([1.,.86,.72])*(1-t_)+np.array([.74,.86,1.])*t_; a[ys,xs]+=(M*np.exp(-((xs-X)**2+(ys-Y)**2)/(2*s*s)))[...,None]*c
    return a
def ship(sc,w,h,env=None):
    s={**sc,'w':w,'h':h}; 
    if env is not None: p=f'{T}/cache/env.npy'; np.save(p,env); s['env']=p
    key=['ship5',s,None if env is None else float(env.sum())]; hh=hashlib.md5(json.dumps(key,sort_keys=True).encode()).hexdigest()[:12]; o=f'{T}/cache/s{hh}'
    if not os.path.exists(o+'_flame.npy'):
        json.dump(s,open(o+'.json','w')); r=subprocess.run([os.environ.get('BLENDER_PYTHON','python3'),HERE+'/ship.py',o+'.json',o],capture_output=True,text=True)
        if not os.path.exists(o+'_flame.npy'): print(r.stdout[-1500:],r.stderr[-3000:]); sys.exit(1)
    return np.load(o+'_ship.npy'),np.load(o+'_flame.npy')
def put_ship(name,base,flame,g):
    """8-bit layers the menu blends: the hull with alpha, the engine light to add"""
    a=base[...,3:4]; rgb=base[...,:3]/np.maximum(a,1e-4); rgb=grade.srgb(grade.curve(rgb,g['exp'],g['desat'],g.get('toe',1.)))
    # colour runs on past the edge so filtering never picks up black
    k=gaussian_filter(a[...,0],3)[...,None]; bl=np.stack([gaussian_filter((rgb*a)[...,c],3) for c in range(3)],-1)/np.maximum(k,1e-4); rgb=np.where(a>.02,rgb,np.clip(bl,0,1))
    Image.fromarray(np.round(np.concatenate([rgb,a],-1).clip(0,1)*255).astype('u1'),'RGBA').save(f'{T}/layers/{name}/ship.png')
    f=grade.bloom(flame,.35,(3,9,28,60,110),(.3,.3,.2,.12,.08)); f=grade.srgb(grade.curve(f,g['exp']*g.get('flame_exp',1.),g['desat'],1.)); h,w=f.shape[:2]
    # fades to nothing before the sprite's edge
    y,x=np.mgrid[0:h,0:w]; e=np.minimum.reduce([x/(w*.08),(w-1-x)/(w*.08),y/(h*.1),(h-1-y)/(h*.1)]).clip(0,1); e=e*e*(3-2*e); f=np.clip(f*e[...,None]-.004,0,1)
    Image.fromarray(np.round(f*255).astype('u1')).save(f'{T}/layers/{name}/flame.png')
def preview(name,meta,out,w=1920,h=1080):
    d=f'{T}/layers/{name}'; bg=Image.open(d+'/bg.png').convert('RGB').resize((w,h),Image.LANCZOS); a=np.asarray(bg,float)/255
    s=meta['ship']; sw=int(s['w']*w); im=Image.open(d+'/ship.png'); sh=int(sw*im.height/im.width); x0=int(s['x']*w-sw/2); y0=int(s['y']*h-sh/2)
    S=np.zeros((h,w,4)); F=np.zeros((h,w,3)); 
    def paste(dst,src): 
        X0,Y0=max(0,x0),max(0,y0); X1,Y1=min(w,x0+sw),min(h,y0+sh); dst[Y0:Y1,X0:X1]=src[Y0-y0:Y1-y0,X0-x0:X1-x0]
    paste(S,np.asarray(im.resize((sw,sh),Image.LANCZOS),float)/255); paste(F,np.asarray(Image.open(d+'/flame.png').resize((sw,sh),Image.LANCZOS),float)/255)
    a=a*(1-S[...,3:])+S[...,:3]*S[...,3:]; a=np.clip(a+F,0,1); Image.fromarray((a*255).astype('u1')).save(out,quality=92)
