"""bones.py <w> <h> <spp> <out.npy> : the ribcage of something dead and enormous, in fog"""
import bpy,sys,math,random,numpy as np,os
from mathutils import Vector
w,h,spp,out=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]; random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'
pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='OPTIX'; pr.get_devices()
for d in pr.devices: d.use=d.type=='OPTIX'
c=sc.cycles; c.device='GPU'; c.samples=spp; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.max_bounces=4; c.volume_bounces=1; c.use_adaptive_sampling=True; c.adaptive_threshold=.02
sc.render.resolution_x=w; sc.render.resolution_y=h; sc.render.image_settings.file_format='OPEN_EXR'; sc.render.image_settings.color_depth='32'; sc.render.image_settings.color_mode='RGBA'; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
bone=bpy.data.materials.new('bone'); bone.use_nodes=True; n=bone.node_tree.nodes; l=bone.node_tree.links; b=n['Principled BSDF']; b.inputs['Roughness'].default_value=.62
tx=n.new('ShaderNodeTexNoise'); tx.inputs['Scale'].default_value=1.1; tx.inputs['Detail'].default_value=10; tx.inputs['Roughness'].default_value=.65; g=n.new('ShaderNodeTexCoord'); l.new(g.outputs['Object'],tx.inputs['Vector'])
cr=n.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.36; cr.color_ramp.elements[0].color=(.015,.017,.015,1); cr.color_ramp.elements[1].position=.68; cr.color_ramp.elements[1].color=(.20,.19,.155,1); l.new(tx.outputs['Fac'],cr.inputs[0]); l.new(cr.outputs[0],b.inputs['Base Color'])
tx2=n.new('ShaderNodeTexNoise'); tx2.inputs['Scale'].default_value=3.5; tx2.inputs['Detail'].default_value=8; l.new(g.outputs['Object'],tx2.inputs['Vector']); bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.55; bp.inputs['Distance'].default_value=.25; l.new(tx2.outputs['Fac'],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal'])
tex=bpy.data.textures.new('t','CLOUDS'); tex.noise_scale=.8; tex.noise_depth=4
def tube(pts,rad,name='rib',disp=.22):
    cu=bpy.data.curves.new(name,'CURVE'); cu.dimensions='3D'; cu.bevel_depth=1.; cu.bevel_resolution=6; cu.use_fill_caps=True; sp=cu.splines.new('NURBS'); sp.points.add(len(pts)-1); sp.use_endpoint_u=True; sp.order_u=4; sp.resolution_u=5
    for p,q,r in zip(sp.points,pts,rad): p.co=(*q,1); p.radius=r
    o=bpy.data.objects.new(name,cu); sc.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.convert(target='MESH'); o=bpy.context.object; o.select_set(False); o.data.materials.append(bone)
    for p in o.data.polygons: p.use_smooth=True
    s=o.modifiers.new('s','SUBSURF'); s.levels=1; s.render_levels=2; m=o.modifiers.new('d','DISPLACE'); m.texture=tex; m.strength=disp; m.texture_coords='GLOBAL'; return o
RX,RZ=9.5,10.5
def bend(y): return Vector((.010*(y-10)*abs(y-10)*.12, 0, .0)) 
for i in range(22):
    y=-4+i*4.6; k=1+.10*math.sin(i*.55); grow=.72+.28*math.sin(math.pi*min(1,(i+3)/20))
    for s in (-1,1):
        cut=1. if random.random()>.24 else random.uniform(.35,.7); pts=[];rad=[]; jit=[random.uniform(-.2,.2) for _ in range(12)]
        for j in range(12):
            t=j/11*cut; a=math.radians(6+158*t); p=Vector((s*math.sin(a)*RX*k*grow, y+3.4*math.sin(a*.8)+jit[j]*.5, math.cos(a)*RZ*k*grow+1.2)); pts.append(p+bend(y)); rad.append((.62-.42*t+.16*math.sin(math.pi*min(1,t*1.5)))*(1 if j<11 else .45)*(1 if cut==1 or j<11 else 1.4)*.78)
        tube(pts,rad)
    # vertebra with its spine
    z=RZ*k*grow+1.4; tube([Vector((0,y-1.5,z))+bend(y),Vector((0,y-.6,z+.25))+bend(y),Vector((0,y+.6,z+.25))+bend(y),Vector((0,y+1.5,z))+bend(y)],[.75,1.25,1.25,.75],'vert',.5)
    tube([Vector((0,y,z+.6))+bend(y),Vector((0,y+1.2,z+2.6))+bend(y),Vector((0,y+2.8,z+4.4))+bend(y)],[.5,.34,.08],'spike',.3)
# fog
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,55,0)); v=bpy.context.object; v.scale=(120,170,90); fm=bpy.data.materials.new('fog'); fm.use_nodes=True; n=fm.node_tree.nodes; l=fm.node_tree.links; n.clear(); o_=n.new('ShaderNodeOutputMaterial'); sv=n.new('ShaderNodeVolumeScatter'); sv.inputs['Anisotropy'].default_value=.45; sv.inputs['Color'].default_value=(.80,.95,.92,1); l.new(sv.outputs[0],o_.inputs['Volume'])
g=n.new('ShaderNodeTexCoord'); nz=n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=.085; nz.inputs['Detail'].default_value=5; nz.inputs['Distortion'].default_value=.8; l.new(g.outputs['Object'],nz.inputs['Vector'])
gm=n.new('ShaderNodeNewGeometry'); l.new(gm.outputs['Position'],nz.inputs['Vector']); mr=n.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=.40; mr.inputs['From Max'].default_value=.72; mr.inputs['To Min'].default_value=.0025; mr.inputs['To Max'].default_value=.050; l.new(nz.outputs['Fac'],mr.inputs['Value'])
sx=n.new('ShaderNodeSeparateXYZ'); l.new(gm.outputs['Position'],sx.inputs[0])
def M(op,a,b=None):
    x=n.new('ShaderNodeMath'); x.operation=op
    for i,v_ in enumerate((a,b)):
        if v_ is None: continue
        if isinstance(v_,(int,float)): x.inputs[i].default_value=v_
        else: l.new(v_,x.inputs[i])
    return x.outputs[0]
rr=M('ADD',M('POWER',M('DIVIDE',sx.outputs['X'],10.5),2.),M('POWER',M('DIVIDE',sx.outputs['Z'],11.5),2.))
fall=M('EXPONENT',M('MULTIPLY',M('POWER',rr,1.5),-1.))
l.new(M('MULTIPLY',mr.outputs[0],fall),sv.inputs['Density']); v.data.materials.append(fm)
w_=bpy.data.worlds.new('w'); sc.world=w_; w_.use_nodes=True; w_.node_tree.nodes['Background'].inputs['Color'].default_value=(.0012,.002,.0022,1)
def area(loc,to,e,col,size):
    d=bpy.data.lights.new('a','AREA'); d.energy=e; d.color=col; d.size=size; o=bpy.data.objects.new('a',d); sc.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(to)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
area((5,118,7),(0,0,0),40000,(.50,.88,.80),9).visible_camera=False
area((-30,30,44),(0,34,0),15000,(.38,.62,.80),8).visible_camera=False
SHIP=Vector((1.9,11.5,-3.9))
for sx in (-.35,.35):
    d=bpy.data.lights.new('s','SPOT'); d.energy=42000; d.color=(1,.90,.74); d.spot_size=math.radians(30); d.spot_blend=.55; d.shadow_soft_size=.05; o=bpy.data.objects.new('s',d); sc.collection.objects.link(o); o.location=SHIP+Vector((sx,.9,0)); o.rotation_euler=(Vector((sx*9-5.5,26,9.0))).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.lens=24; cam.sensor_width=36; co.location=(-.6,-5.,-3.6); co.rotation_euler=(Vector((0.4,60,1.5))-co.location).to_track_quat('-Z','Y').to_euler(); cam.shift_x=-.185; cam.shift_y=.055
# where the ship sits in the picture
from bpy_extras.object_utils import world_to_camera_view as wc
bpy.context.view_layer.update(); p=wc(sc,co,SHIP); print('SHIPPOS',p.x,1-p.y,p.z)
sc.render.filepath=out+'.exr'; bpy.ops.render.render(write_still=True); im=bpy.data.images.load(out+'.exr'); a=np.empty(w*h*4,'f4'); im.pixels.foreach_get(a); np.save(out,a.reshape(h,w,4)[::-1]); os.remove(out+'.exr')
