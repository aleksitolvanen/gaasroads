"""Path-traces the game's own Kestrel mesh (kestrel.json, dumped from ShipDesigns.build) with Cycles.
ship.py <shot.json> <out_prefix> -> <out>_ship.npy (RGBA linear, premultiplied), <out>_flame.npy (flame + its light only)"""
import bpy, json, sys, math, numpy as np, os
from mathutils import Matrix, Vector, Euler
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
S=dict(w=1280,h=720,spp=96,yaw=0.,pitch=0.,roll=0.,cam_az=35.,cam_el=18.,cam_dist=9.,lens=50.,shift=[0,0],env=None,env_gain=1.,env_rot=0.,lights=[],throttle=.8,glow=3.,flame=1.,flame_w=.045,flame_len=1.,beams=0.,wear=.35,ribbons=0.,cockpit=.6)
S.update(json.load(open(args[0]))); out=args[1]
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='OPTIX'; pr.get_devices()
for d in pr.devices: d.use=d.type=='OPTIX'
sc.cycles.device='GPU'; sc.cycles.samples=S['spp']; sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'; sc.cycles.max_bounces=8; sc.cycles.volume_step_rate=.5 if hasattr(sc.cycles,'volume_step_rate') else 1
sc.render.film_transparent=True; sc.render.resolution_x=S['w']; sc.render.resolution_y=S['h']; sc.render.resolution_percentage=100
sc.view_settings.view_transform='Standard'; sc.render.image_settings.file_format='OPEN_EXR'; sc.render.image_settings.color_mode='RGBA'; sc.render.image_settings.color_depth='32'
C=lambda p:(p[0],-p[2],p[1])
K=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/kestrel.json'))
root=bpy.data.objects.new('ship',None); sc.collection.objects.link(root)
def nodes(m):
    m.use_nodes=True; return m.node_tree.nodes,m.node_tree.links
def link(t,a,b): t.links.new(a,b)
def paint():
    m=bpy.data.materials.new('paint'); n,l=nodes(m); b=n['Principled BSDF']
    c=n.new('ShaderNodeVertexColor'); c.layer_name='Col'
    tc=n.new('ShaderNodeTexCoord'); ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=9; ns.inputs['Detail'].default_value=8; ns.inputs['Roughness'].default_value=.7
    l.new(tc.outputs['Object'],ns.inputs['Vector'])
    st=n.new('ShaderNodeMapping'); st.inputs['Scale'].default_value=(26,9,26); l.new(tc.outputs['Object'],st.inputs['Vector'])
    n2=n.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=1.6; n2.inputs['Detail'].default_value=6; l.new(st.outputs['Vector'],n2.inputs['Vector'])
    r=n.new('ShaderNodeMapRange'); r.inputs['From Min'].default_value=.35; r.inputs['From Max'].default_value=.75; r.inputs['To Min'].default_value=1.0; r.inputs['To Max'].default_value=1-.42*S['wear']; l.new(n2.outputs['Fac'],r.inputs['Value'])
    mx=n.new('ShaderNodeVectorMath'); mx.operation='SCALE'; l.new(c.outputs['Color'],mx.inputs[0]); l.new(r.outputs['Result'],mx.inputs['Scale']); l.new(mx.outputs['Vector'],b.inputs['Base Color'])
    rr=n.new('ShaderNodeMapRange'); rr.inputs['From Min'].default_value=.3; rr.inputs['From Max'].default_value=.7; rr.inputs['To Min'].default_value=.22; rr.inputs['To Max'].default_value=.46; l.new(ns.outputs['Fac'],rr.inputs['Value']); l.new(rr.outputs['Result'],b.inputs['Roughness'])
    b.inputs['Metallic'].default_value=.05; b.inputs['Coat Weight'].default_value=.35; b.inputs['Coat Roughness'].default_value=.12
    bv=n.new('ShaderNodeBevel'); bv.inputs['Radius'].default_value=.006; bv.samples=6; l.new(bv.outputs['Normal'],b.inputs['Normal']); return m
def glass():
    m=bpy.data.materials.new('glass'); n,l=nodes(m); b=n['Principled BSDF']; b.inputs['Base Color'].default_value=(.004,.008,.014,1); b.inputs['Roughness'].default_value=.05; b.inputs['Metallic'].default_value=.1; b.inputs['Coat Weight'].default_value=1; b.inputs['Coat Roughness'].default_value=.02
    b.inputs['Emission Color'].default_value=(.1,.4,.6,1); b.inputs['Emission Strength'].default_value=.06*S['cockpit']; return m
def emit(name,col,k,vc=False):
    m=bpy.data.materials.new(name); n,l=nodes(m); n.clear(); o=n.new('ShaderNodeOutputMaterial'); e=n.new('ShaderNodeEmission'); e.inputs['Strength'].default_value=k
    if vc: c=n.new('ShaderNodeVertexColor'); c.layer_name='Col'; l.new(c.outputs['Color'],e.inputs['Color'])
    else: e.inputs['Color'].default_value=(*col,1)
    l.new(e.outputs[0],o.inputs['Surface']); return m
t=S['throttle']
mats=[paint(),glass(),emit('glow',(.17,.89,1),S['glow'],True),emit('engine',(.45,.75,1.),9*t*(S['flame']>0))]
for k,s in enumerate(K['surfaces']):
    me=bpy.data.meshes.new('s%d'%k); idx=np.array(s['i'],int).reshape(-1,3); me.from_pydata([C(v) for v in s['v']],[],idx[:,::-1].tolist()); me.update()
    if s['c']:
        ca=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); cc=np.array(s['c'],float); cl=np.where(cc<=.04045,cc/12.92,((cc+.055)/1.055)**2.4)
        ca.data.foreach_set('color',np.c_[cl,np.ones(len(cl))].astype('f4').ravel())
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.normals_split_custom_set_from_vertices([C(v) for v in s['n']])
    me.materials.append(mats[k]); ob=bpy.data.objects.new('s%d'%k,me); sc.collection.objects.link(ob); ob.parent=root
flames=[]
def flame(p):
    L=(.45+2.15*t)*S['flame_len']; bpy.ops.mesh.primitive_cylinder_add(radius=.20,depth=L*1.25,vertices=32); o=bpy.context.object; o.parent=root
    o.rotation_euler=(math.pi/2,0,0); q=C(p); o.location=(q[0],q[1]-L*1.25/2-.0,q[2])
    m=bpy.data.materials.new('flame'); n,l=nodes(m); n.clear(); out_=n.new('ShaderNodeOutputMaterial'); em=n.new('ShaderNodeEmission'); l.new(em.outputs[0],out_.inputs['Volume'])
    g=n.new('ShaderNodeTexCoord'); sp=n.new('ShaderNodeSeparateXYZ'); l.new(g.outputs['Object'],sp.inputs[0])
    def M(op,a,b=None,c=None):
        x=n.new('ShaderNodeMath'); x.operation=op
        for i,v in enumerate((a,b,c)):
            if v is None: continue
            if isinstance(v,(int,float)): x.inputs[i].default_value=v
            else: l.new(v,x.inputs[i])
        return x.outputs[0]
    # along the plume, 0 at the nozzle, 1 at the tip
    half=L*1.25/2
    a=M('DIVIDE',M('ADD',M('MULTIPLY',sp.outputs['Z'],SG),half),L*1.25)
    rr=M('SQRT',M('ADD',M('MULTIPLY',sp.outputs['X'],sp.outputs['X']),M('MULTIPLY',sp.outputs['Y'],sp.outputs['Y'])))
    wid=M('MULTIPLY',M('POWER',M('SUBTRACT',1.,a),.8),S['flame_w'])
    core=M('EXPONENT',M('MULTIPLY',M('POWER',M('DIVIDE',rr,M('ADD',M('MULTIPLY',wid,.55),.004)),2.),-1.))
    halo=M('EXPONENT',M('MULTIPLY',M('POWER',M('DIVIDE',rr,M('ADD',M('MULTIPLY',wid,1.35),.006)),2.),-1.))
    fall=M('POWER',M('SUBTRACT',1.,a),S.get('flame_fall',2.6))
    dia=M('ADD',.78,M('MULTIPLY',.22,M('COSINE',M('MULTIPLY',a,42.))))
    c=n.new('ShaderNodeCombineXYZ')
    kc=M('MULTIPLY',M('MULTIPLY',M('MULTIPLY',core,fall),dia),70.); kh=M('MULTIPLY',M('MULTIPLY',halo,fall),16.)
    l.new(M('ADD',M('MULTIPLY',kc,.55),M('MULTIPLY',kh,.10)),c.inputs[0]); l.new(M('ADD',M('MULTIPLY',kc,.82),M('MULTIPLY',kh,.38)),c.inputs[1]); l.new(M('ADD',kc,M('MULTIPLY',kh,1.)),c.inputs[2])
    l.new(c.outputs[0],em.inputs['Color']); em.inputs['Strength'].default_value=S['flame']; o.data.materials.append(m); flames.append(o)
SG=1.
for p in K['nozzles']: flame(p)
root.rotation_euler=Euler((math.radians(S['pitch']),math.radians(S['roll']),math.radians(S['yaw'])),'YXZ')
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.lens=S['lens']; cam.shift_x,cam.shift_y=S['shift']
az,el=math.radians(S['cam_az']),math.radians(S['cam_el']); d=S['cam_dist']; tgt=Vector(S.get('target',(0,0,0)))
# azimuth 0 looks from straight behind the tail, 180 at the nose
co.location=tgt+Vector((math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el)))*d
look=(tgt-co.location).to_track_quat('-Z','Y'); co.rotation_mode='QUATERNION'; co.rotation_quaternion=look
cm=look.to_matrix()
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; n=w.node_tree.nodes; l=w.node_tree.links; bg=n['Background']
if S['env']:
    a=np.load(S['env'])[...,:3]; hh,ww=a.shape[:2]; im=bpy.data.images.new('env',ww,hh,alpha=False,float_buffer=True); im.colorspace_settings.name='Linear Rec.709'
    im.pixels.foreach_set(np.concatenate([a[::-1],np.ones((hh,ww,1))],-1).astype('f4').ravel()); 
    e=n.new('ShaderNodeTexEnvironment'); e.image=im; tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeVectorRotate'); mp.rotation_type='EULER_XYZ'
    # world direction -> camera frame: x right, y into the picture, z up
    R=Matrix((cm.col[0],-cm.col[2],cm.col[1])).to_3x3(); eu=R.to_euler('XYZ'); mp.inputs['Rotation'].default_value=eu
    mp2=n.new('ShaderNodeVectorRotate'); mp2.rotation_type='Z_AXIS'; mp2.inputs['Angle'].default_value=math.radians(S['env_rot'])
    l.new(tc.outputs['Generated'],mp.inputs['Vector']); l.new(mp.outputs[0],mp2.inputs['Vector']); l.new(mp2.outputs[0],e.inputs['Vector']); l.new(e.outputs['Color'],bg.inputs['Color'])
    w.cycles.sampling_method='MANUAL'; w.cycles.sample_map_resolution=1024
else: bg.inputs['Color'].default_value=(0,0,0,1)
bg.inputs['Strength'].default_value=S['env_gain']
for li in S['lights']:
    # direction given in the picture: right, up, towards the viewer
    ld=bpy.data.lights.new('l','SUN' if li.get('sun') else 'AREA'); lo=bpy.data.objects.new('l',ld); sc.collection.objects.link(lo); v=(cm.col[0]*li['dir'][0]+cm.col[1]*li['dir'][1]+cm.col[2]*li['dir'][2]).normalized()
    ld.energy=li['e']; ld.color=li['col']
    if li.get('sun'): ld.angle=math.radians(li.get('angle',2))
    else: ld.shape='RECTANGLE'; ld.size=li.get('size',2); ld.size_y=li.get('size_y',li.get('size',2))
    lo.location=tgt+v*li.get('d',5); lo.rotation_mode='QUATERNION'; lo.rotation_quaternion=(-v).to_track_quat('-Z','Y'); lo.visible_camera=False
def go(path):
    sc.render.filepath=path; bpy.ops.render.render(write_still=True); im=bpy.data.images.load(path); a=np.empty(S['w']*S['h']*4,'f4'); im.pixels.foreach_get(a); os.remove(path); return a.reshape(S['h'],S['w'],4)[::-1].copy()
full=go(out+'_full.exr')
for o in flames: o.hide_render=True
mats[3].node_tree.nodes['Emission'].inputs['Strength'].default_value=.4*t
base=go(out+'_base.exr')
np.save(out+'_ship.npy',base); np.save(out+'_flame.npy',np.maximum(full[...,:3]-base[...,:3],0)); print('done',out,full.max())
