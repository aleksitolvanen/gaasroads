import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from scene import *
HI='hi' in sys.argv; W,H=(2560,1440) if HI else (1280,720); spp=48 if HI else 10
name='b'; os.makedirs(f'{T}/layers/{name}',exist_ok=True)
sc={"centre":[0.655,0.365],"half_tan":0.215,"dist":30,"elev":0.50,"roll":-0.30,"azim":1.0,"r_in":2.9,"r_out":10.5,"t_in":10500,"gain":.60,"opac":0.8,"thick":0.020,"contrast":2.6,"stars_gain":0.04,"outer_fade":1.7,"temp_shift":.5,"sat":.75,"wind":3.2,"seed0":4.2}
hdr=cached(['bhA',sc,W,H,spp],lambda:bh.render(sc,W,H,spp)); a=hdr[...,:3]
env=cached(['envA',sc],lambda:bh.render({**sc,"stars_gain":0.},2048,1024,12,1))[...,:3]
L=gaussian_filter(a.max(-1),H/200); yy=np.linspace(0,1,H)[:,None]-sc['centre'][1]; xx=(np.linspace(0,1,W)[None,:]-sc['centre'][0])*W/H; rad=np.hypot(xx,yy)
lum_=a.max(-1,keepdims=True); a=a*(1+lum_*.9)*np.array([.50,.84,1.42])*1.45
a=a+stars(W,H,1100,8,.8)*np.exp(-L*9)[...,None]*np.clip((rad-.23)/.02,0,1)[...,None]
g={'exp':.9,'desat':.30,'toe':1.2,'bloom':.20}
grade.save(grade.curve(grade.bloom(a,g['bloom']),g['exp'],g['desat'],g['toe']),f'{T}/layers/{name}/bg.png')
s=dict(spp=256 if HI else 64,cam_az=148,cam_el=9,cam_dist=4.6,lens=50,roll=17,pitch=-3,throttle=.8,flame=.5,flame_w=.036,flame_len=1.0,glow=2.0,cockpit=2.5,env_gain=3.,target=[0,-.25,0.02],
  lights=[dict(dir=[-.55,.75,-.75],e=5.,col=[.72,.86,1],sun=1,angle=14),dict(dir=[.9,-.1,.5],e=.22,col=[1,.75,.55],sun=1,angle=25),dict(dir=[-.9,-.35,.6],e=.30,col=[.6,.75,1],sun=1,angle=30)])
from flow import flow; flow(sc,name)
sw,sh=(1600,1000) if HI else (800,500)
b,f=ship(s,sw,sh,env); put_ship(name,b,f,g)
meta=dict(ship=dict(x=.765,y=.70,w=.46),focus=[.70,.42]); json.dump(meta,open(f'{T}/layers/{name}/meta.json','w')); preview(name,meta,f'{T}/shots/{name}.jpg')
