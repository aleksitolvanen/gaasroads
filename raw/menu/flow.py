"""Which way, and how fast, the gas drifts across the picture: red and green hold the screen direction (0.5 = still)"""
import numpy as np, bh, os; from PIL import Image; from scipy.ndimage import gaussian_filter
def flow(sc,name,w=1280,h=720):
    a=bh.render({**sc},w,h,1,2); c,s,r,hit=[a[...,i] for i in range(4)]; hit=hit>.5
    def gx(f): g=np.zeros_like(f); g[:,1:-1]=(f[:,2:]-f[:,:-2])/2; return g
    def gy(f): g=np.zeros_like(f); g[1:-1]=(f[2:]-f[:-2])/2; return g
    px,py=c*gx(s)-s*gx(c),c*gy(s)-s*gy(c); rx,ry=gx(r),gy(r); det=px*ry-py*rx; ok=hit&(np.abs(det)>1e-9)
    for ax in (0,1):
        for d in (1,-1): ok&=np.roll(hit,d,ax)
    om=1/np.maximum(r,1)**1.5; vx=np.where(ok,om*ry/np.where(ok,det,1),0); vy=np.where(ok,-om*rx/np.where(ok,det,1),0)
    m=np.hypot(vx,vy); lim=np.percentile(m[ok],80); k=np.minimum(1,lim/np.maximum(m,1e-9)); vx*=k/lim; vy*=k/lim
    W=gaussian_filter(ok.astype(float),5); vx=gaussian_filter(vx,5)/np.maximum(W,.15)*np.clip(W*1.2,0,1); vy=gaussian_filter(vy,5)/np.maximum(W,.15)*np.clip(W*1.2,0,1)
    im=np.stack([vx*.5+.5,vy*.5+.5,np.zeros_like(vx)+.5],-1).clip(0,1); Image.fromarray((im*255+.5).astype('u1')).resize((320,180),Image.BOX).save(f'{os.environ.get("MENU_WORK",os.path.dirname(os.path.abspath(__file__))+"/work")}/layers/{name}/flow.png')
