# scratch: small display pictures used as glowing textures
from PIL import Image, ImageDraw, ImageFont
import math, random, sys, os
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'tex')+'/'
F='/usr/share/fonts/TTF/DejaVuSansMono.ttf'
import os, glob
if not os.path.exists(F): F=glob.glob('/usr/share/fonts/**/DejaVuSansMono.ttf',recursive=True)[0]
def font(s): return ImageFont.truetype(F,s)
G=(90,255,120); A=(255,170,60); C=(120,215,255); R=(255,80,50)
def dim(c,k): return tuple(int(x*k) for x in c)
def new(w,h,c,bg=.05): return Image.new('RGB',(w,h),dim(c,bg))
def grid(d,w,h,c,n):
    for i in range(1,n): d.line([(w*i/n,0),(w*i/n,h)],fill=dim(c,.16),width=2)
    for i in range(1,max(2,int(n*h/w))): 
        y=h*i/max(2,int(n*h/w)); d.line([(0,y),(w,y)],fill=dim(c,.16),width=2)
random.seed(4)
# wave
def wave(name,c,w=512,h=256):
    im=new(w,h,c); d=ImageDraw.Draw(im); grid(d,w,h,c,8)
    for k,(a,f,p) in enumerate([(.3,2.1,0),(.18,4.3,1.1)]):
        pts=[(x,h*.5+h*a*math.sin(x/w*f*6.28+p)*math.exp(-((x/w-.5)**2)*3)) for x in range(0,w,4)]
        d.line(pts,fill=dim(c,1 if k==0 else .5),width=6 if k==0 else 3)
    d.text((12,8),'FLD 07',fill=dim(c,.8),font=font(30)); im.save(O+name)
def bars(name,c,w=512,h=256,n=14):
    im=new(w,h,c); d=ImageDraw.Draw(im); grid(d,w,h,c,8)
    for i in range(n):
        v=.25+.6*abs(math.sin(i*1.7+.4)); x=20+i*(w-40)/n; bw=(w-40)/n*.62
        s=int(v*9)
        for k in range(s): 
            y=h-18-k*22; d.rectangle([x,y-15,x+bw,y],fill=dim(c,.95 if k<6 else 1) if k<7 else A)
    im.save(O+name)
def text(name,c,lines,w=512,h=256,s=44):
    im=new(w,h,c); d=ImageDraw.Draw(im)
    for i,l in enumerate(lines): d.text((18,10+i*(s*1.18)),l,fill=dim(c,1 if i%2==0 else .6),font=font(s))
    im.save(O+name)
def terrain(name,c,w=512,h=320):
    im=new(w,h,c); d=ImageDraw.Draw(im)
    for k in range(12):
        y0=h*.3+(k/11)**1.7*h*.66
        pts=[]
        for x in range(0,w+8,8):
            n=math.sin(x*.021+k*.9)*math.sin(x*.0093+k*.5)
            pts.append((x,y0-abs(n)*(10+k*5)))
        d.line(pts,fill=dim(c,.3+.06*k),width=3)
    d.line([(w/2,h*.08),(w/2,h*.2)],fill=c,width=4); d.text((10,6),'TRK',fill=dim(c,.8),font=font(28)); im.save(O+name)
def dial(name,c,kind,s=768):
    im=Image.new('RGB',(s,s),(2,3,5)); d=ImageDraw.Draw(im); m=s/2
    a0,a1=135,405
    for i in range(0,31):
        a=math.radians(a0+(a1-a0)*i/30); big=i%5==0
        r0=m*(.70 if big else .77); r1=m*.86
        col=dim(R,.8) if (kind=='speed' and i>=26) else dim(c,.85 if big else .45)
        d.line([(m+r0*math.cos(a),m+r0*math.sin(a)),(m+r1*math.cos(a),m+r1*math.sin(a))],fill=col,width=11 if big else 6)
    d.arc([m*.08,m*.08,s-m*.08,s-m*.08],a0,a1,fill=dim(c,.35),width=5)
    d.arc([m*.36,m*.36,s-m*.36,s-m*.36],a0,a1,fill=dim(c,.14),width=4)
    im.save(O+name)
def radar(name,c,s=768):
    im=Image.new('RGB',(s,s),(1,4,6)); d=ImageDraw.Draw(im); m=s/2
    for r in (.28,.54,.8): d.ellipse([m-m*r,m-m*r,m+m*r,m+m*r],outline=dim(c,.34),width=5)
    for a in range(0,360,45):
        q=math.radians(a); d.line([(m,m),(m+m*.8*math.cos(q),m+m*.8*math.sin(q))],fill=dim(c,.14),width=3)
    for a in range(0,360,10):
        q=math.radians(a); d.line([(m+m*.82*math.cos(q),m+m*.82*math.sin(q)),(m+m*.88*math.cos(q),m+m*.88*math.sin(q))],fill=dim(c,.7),width=5)
    im.save(O+name)
wave('wave_g.png',G); wave('wave_c.png',C); bars('bars_g.png',G); bars('bars_c.png',C)
text('txt_a.png',A,['NAV  OK','DRV  OK','O2  98%','HUL 100%'])
text('txt_g.png',G,['> SYNC','LOCK 3','PWR 87','> IDLE'])
text('txt_a2.png',A,['GR-07 READY'],w=512,h=64,s=46)
text('txt_g2.png',G,['GAASROADS  ::  TRACK LOCK'],w=1024,h=64,s=46)
terrain('terr_g.png',G); terrain('terr_c.png',C)
dial('dial_l.png',C,'x'); dial('dial_r.png',C,'speed'); radar('dial_c.png',C)
dial('dial_lw.png',(255,214,150),'x'); dial('dial_rw.png',(255,214,150),'speed'); radar('dial_cw.png',(255,200,120))
