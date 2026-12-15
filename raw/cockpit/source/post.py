# scratch: soft halo round the lit parts, kept inside the cockpit's own outline
import sys, numpy as np
from PIL import Image, ImageFilter
src,dst,k=sys.argv[1],sys.argv[2],float(sys.argv[3])
a=np.array(Image.open(src).convert('RGBA')).astype(np.float32)/255; al=a[...,3:]; rgb=a[...,:3]
H,W=al.shape[:2]; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); yy=yy/H*862; xx=np.abs(xx/W*1428-714)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
# the footwell and the far corners fall into shadow: the status line and key hints print there
shade=1-(.80*ss(775,846,yy)*ss(185,330,xx)); shade*=1-.55*ss(40,0,yy)*ss(420,640,xx); shade=shade[...,None]
lin=np.where(rgb<=.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)*al*shade
mx=lin.max(2,keepdims=True); mn=lin.min(2,keepdims=True); m=np.clip((mx-.35)/.4,0,1)*np.clip(((mx-mn)/(mx+1e-5)-.42)/.15,0,1)
b=lin*m
def box(x,r,ax):
    n=2*r+1; q=np.pad(x,[(r+1,r) if i==ax else (0,0) for i in range(3)]).cumsum(ax,dtype=np.float64)
    L=x.shape[ax]; return ((np.take(q,range(n,n+L),ax)-np.take(q,range(0,L),ax))/n).astype(np.float32)
def blur(x,r):
    r=max(1,round(r*.6))
    for _ in range(3): x=box(box(x,r,0),r,1)
    return x
g=k*(.55*blur(b,6)+.45*blur(b,20)+.5*blur(b,55))
p=np.clip(lin+g*al,0,1); q=np.where(al>0,p/np.maximum(al,1e-4),0); q=np.clip(q,0,1)
s=np.where(q<=.0031308,q*12.92,1.055*q**(1/2.4)-.055)
o=np.concatenate([s,al],2); o[al[...,0]==0]=0
Image.fromarray((o*255+.5).astype(np.uint8),'RGBA').save(dst,optimize=True)
