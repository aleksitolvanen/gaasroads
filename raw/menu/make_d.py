import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from scene import *
HI='hi' in sys.argv; W,H=(2560,1440) if HI else (1280,720); spp=256 if HI else 64
name='d'; os.makedirs(f'{T}/layers/{name}',exist_ok=True)
def bones():
    o=T+'/cache/_b.npy'; r=subprocess.run([os.environ.get('BLENDER_PYTHON','python3'),os.path.dirname(os.path.abspath(__file__))+'/bones.py',str(W),str(H),str(spp),o],capture_output=True,text=True); print([x for x in r.stdout.split('\n') if 'SHIPPOS' in x],r.stderr[-300:] if not os.path.exists(o) else ''); return np.load(o)
hdr=cached(['bones',open(os.path.dirname(os.path.abspath(__file__))+'/bones.py').read(),W,H,spp],bones); a=hdr[...,:3]+stars(W,H,1100,31,.55)*np.clip(1-hdr[...,3:4],0,1)**2
g={'exp':1.,'desat':.30,'toe':1.28,'bloom':.15}
grade.save(grade.curve(grade.bloom(a,g['bloom']),g['exp'],g['desat'],g['toe']),f'{T}/layers/{name}/bg.png')
s=dict(spp=256 if HI else 64,cam_az=-22,cam_el=11,cam_dist=8,lens=62,roll=-16,pitch=5,throttle=.45,flame=.45,flame_w=.034,flame_len=.9,glow=2.,env_gain=0.,target=[0,-.35,0],
  lights=[dict(dir=[.15,.35,-.9],e=3.,col=[.62,1.,.92],sun=1,angle=16),dict(dir=[-.3,.9,.2],e=.35,col=[.5,.72,.85],sun=1,angle=40)])
sw,sh=(1024,640) if HI else (640,400)
b,f=ship(s,sw,sh); put_ship(name,b,f,g)
meta=dict(ship=dict(x=.789,y=.735,w=.26),focus=[.72,.5]); json.dump(meta,open(f'{T}/layers/{name}/meta.json','w')); preview(name,meta,f'{T}/shots/{name}.jpg')
