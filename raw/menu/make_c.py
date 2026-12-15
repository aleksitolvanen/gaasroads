import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from scene import *; import planet
HI='hi' in sys.argv; W,H=(2560,1440) if HI else (1280,720); spp=32 if HI else 8
name='c'; os.makedirs(f'{T}/layers/{name}',exist_ok=True)
sun=np.array([-.235,.165,.957]); sun/=np.linalg.norm(sun)
P=dict(c=[.90,.92],R=.98,sun=sun.tolist(),ray=[4.,9.,20.],mie=[7.,9.,11.],sung=11.,sunc=[1.,.31,.16],bolt=.26,boltc=[.62,.58,1.],seed=3.1)
hdr=cached(['plan4',P,W,H,spp],lambda:planet.render(W,H,spp,P)); a=hdr[...,:3].copy(); T_=hdr[...,3:4]
a+=stars(W,H,900,21,.8)*T_**6
g={'exp':1.,'desat':.30,'toe':1.15,'bloom':.18}
grade.save(grade.curve(grade.bloom(a,g['bloom']),g['exp'],g['desat'],g['toe']),f'{T}/layers/{name}/bg.png')
s=dict(spp=256 if HI else 64,cam_az=-62,cam_el=-7,cam_dist=9,lens=62,roll=-8,pitch=3,yaw=0,throttle=.9,flame=.5,flame_w=.034,flame_len=1.5,glow=2.,env_gain=0.,target=[0,-1.1,0],
  lights=[dict(dir=[-.55,.6,-.5],e=3.5,col=[1,.60,.42],sun=1,angle=6),dict(dir=[.3,-.7,.6],e=.10,col=[.6,.6,1],sun=1,angle=40)])
sw,sh=(1024,640) if HI else (640,400)
b,f=ship(s,sw,sh); put_ship(name,b,f,g)
meta=dict(ship=dict(x=.79,y=.60,w=.26),focus=[.70,.5]); json.dump(meta,open(f'{T}/layers/{name}/meta.json','w')); preview(name,meta,f'{T}/shots/{name}.jpg')
