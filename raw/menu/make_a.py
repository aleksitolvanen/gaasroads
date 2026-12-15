import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from scene import *
W,H=(2560,1440) if 'hi' in sys.argv else (1280,720); spp=48 if 'hi' in sys.argv else 10
name='a'; os.makedirs(f'{T}/layers/{name}',exist_ok=True)
sc={"centre":[0.70,0.455],"half_tan":0.160,"dist":30,"elev":0.066,"roll":0.16,"r_in":2.9,"r_out":12.5,"t_in":4700,"gain":1.15,"opac":0.55,"thick":0.0085,"contrast":3.2,"stars_gain":0.05,"outer_fade":1.5,"temp_shift":.8}
hdr=cached(['bhA',sc,W,H,spp],lambda:bh.render(sc,W,H,spp)); a=hdr[...,:3]
env=cached(['envA',sc],lambda:bh.render({**sc,"stars_gain":0.},2048,1024,12,1))[...,:3]
clear=hdr[...,3:4]; L=gaussian_filter(a.max(-1),H/200)
a=a+stars(W,H,1500,5,.9)*np.exp(-L*9)[...,None]*np.clip((np.hypot((np.linspace(0,1,W)[None,:]-.70)*W/H,np.linspace(0,1,H)[:,None]-.455)-.40)/.06,0,1)[...,None]
g={'exp':.85,'desat':.30,'toe':1.15,'bloom':.16}
grade.save(grade.curve(grade.bloom(a,g['bloom']),g['exp'],g['desat'],g['toe']),f'{T}/layers/{name}/bg.png')
s=dict(spp=64 if 'hi' not in sys.argv else 256,cam_az=-32,cam_el=14,cam_dist=9,lens=62,roll=-14,pitch=4,throttle=.75,flame=.55,flame_w=.036,flame_len=1.15,glow=2.2,env_gain=2.2,target=[0,-.75,0],
  lights=[dict(dir=[.35,.65,-.60],e=6.,col=[1,.72,.42],sun=1,angle=12),dict(dir=[-.9,.2,.35],e=.35,col=[.55,.65,1],sun=1,angle=20)])
from flow import flow; flow(sc,name)
sw,sh=(1024,640) if 'hi' in sys.argv else (640,400)
b,f=ship(s,sw,sh,env); put_ship(name,b,f,g)
meta=dict(ship=dict(x=.795,y=.735,w=.30),focus=[.70,.455]); json.dump(meta,open(f'{T}/layers/{name}/meta.json','w')); preview(name,meta,f'{T}/shots/{name}.jpg')
