import os
import bpy, bmesh, math, random
from mathutils import Vector, Matrix
W,H,F=1428.0,862.0,930.0
FV=F*(1920/1428)/(1080/862)   # rows: circles come out round on a 16:9 window
def P(u,v,d): return Vector(((u-W/2)/F*d, d, (H/2-v)/FV*d))
def mir(pts): return [(W-p[0],)+tuple(p[1:]) for p in pts]
coll=None
def link(o):
    bpy.context.scene.collection.objects.link(o); return o
def mk(name,verts,faces,mat,bevel=0,seg=3,smooth=True,angle=35):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts],[],faces); me.validate()
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    o=link(bpy.data.objects.new(name,me)); me.materials.append(mat)
    if bevel>0:
        m=o.modifiers.new('b','BEVEL'); m.width=bevel; m.segments=seg; m.limit_method='ANGLE'; m.angle_limit=math.radians(28); m.harden_normals=True
    if smooth:
        for p in me.polygons: p.use_smooth=True
        me.set_sharp_from_angle(angle=math.radians(angle)) if hasattr(me,'set_sharp_from_angle') else None
    return o
class Plane:
    def __init__(s,a,b,c):
        s.o=P(*a); pb=P(*b); pc=P(*c); s.x=(pb-s.o).normalized(); n=s.x.cross(pc-s.o).normalized()
        if n.dot(-s.o)<0: n=-n
        s.n=n; s.y=n.cross(s.x).normalized()
    def w(s,x,y,h=0): return s.o+s.x*x+s.y*y+s.n*h
    def l(s,u,v,h=0):
        r=P(u,v,1.0); t=((s.o+s.n*h).dot(s.n))/r.dot(s.n); q=r*t-s.o; return (q.dot(s.x),q.dot(s.y))
    def ls(s,uv,h=0): return [s.l(u,v,h) for u,v in uv]
def prism(pl,xy,h0,h1,mat,bevel=.003,name='prism',seg=3,taper=0):
    n=len(xy); cx=sum(p[0] for p in xy)/n; cy=sum(p[1] for p in xy)/n
    top=[(cx+(x-cx)*(1-taper),cy+(y-cy)*(1-taper)) for x,y in xy]
    V=[pl.w(x,y,h0) for x,y in xy]+[pl.w(x,y,h1) for x,y in top]
    Fc=[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    return mk(name,V,Fc,mat,bevel,seg)
def offs(xy,d):
    # miter offset of a closed polygon, outwards for d>0
    n=len(xy); A=sum(xy[i][0]*xy[(i+1)%n][1]-xy[(i+1)%n][0]*xy[i][1] for i in range(n)); s=1 if A>0 else -1
    out=[]
    for i in range(n):
        p0,p1,p2=Vector(xy[i-1][:2]),Vector(xy[i][:2]),Vector(xy[(i+1)%n][:2])
        e1=(p1-p0).normalized(); e2=(p2-p1).normalized()
        n1=Vector((e1.y,-e1.x))*s; n2=Vector((e2.y,-e2.x))*s; b=(n1+n2); b.normalize(); k=d/max(.35,b.dot(n1)); q=p1+b*k
        out.append((q.x,q.y))
    return out
def ringprism(pl,outer,inner,h0,h1,mat,bevel=.002,name='ring'):
    n=len(outer); V=[pl.w(x,y,h0) for x,y in outer]+[pl.w(x,y,h1) for x,y in outer]+[pl.w(x,y,h1) for x,y in inner]+[pl.w(x,y,h0) for x,y in inner]
    Fc=[]
    for i in range(n):
        j=(i+1)%n
        for a,b in ((0,1),(1,2),(2,3),(3,0)): Fc.append((a*n+i,a*n+j,b*n+j,b*n+i))
    return mk(name,V,Fc,mat,bevel)
def loft(rings,mat,bevel=.002,name='loft',closed=True):
    n=len(rings[0]); V=[P(*p) for r in rings for p in r]; Fc=[]
    for k in range(len(rings)-1):
        for i in range(n if closed else n-1):
            j=(i+1)%n; Fc.append((k*n+i,k*n+j,(k+1)*n+j,(k+1)*n+i))
    o=mk(name,V,Fc,mat,bevel,2); return o
def circ(cx,cy,r,n=64): return [(cx+r*math.cos(2*math.pi*i/n),cy+r*math.sin(2*math.pi*i/n)) for i in range(n)]
def rect(cx,cy,w,h): return [(cx-w/2,cy-h/2),(cx+w/2,cy-h/2),(cx+w/2,cy+h/2),(cx-w/2,cy+h/2)]
def chamf(cx,cy,w,h,c):
    a,b=w/2,h/2; return [(cx-a+c,cy-b),(cx+a-c,cy-b),(cx+a,cy-b+c),(cx+a,cy+b-c),(cx+a-c,cy+b),(cx-a+c,cy+b),(cx-a,cy+b-c),(cx-a,cy-b+c)]
def quadtex(pl,xy4,h,mat,name='scr'):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(pl.w(x,y,h)) for x,y in xy4],[],[(0,1,2,3)])
    uv=me.uv_layers.new(); 
    for i,c in enumerate(((0,0),(1,0),(1,1),(0,1))): uv.data[i].uv=c
    me.materials.append(mat); o=link(bpy.data.objects.new(name,me)); return o
def disctex(pl,cx,cy,r,h,mat,n=96):
    me=bpy.data.meshes.new('disc'); pts=circ(cx,cy,r,n); me.from_pydata([tuple(pl.w(x,y,h)) for x,y in pts],[],[tuple(range(n))])
    uv=me.uv_layers.new()
    for i in range(n): a=2*math.pi*i/n; uv.data[i].uv=(.5+.5*math.cos(a),.5+.5*math.sin(a))
    me.materials.append(mat); return link(bpy.data.objects.new('disc',me))
def tube(pts,r,mat,name='tube',res=8):
    cu=bpy.data.curves.new(name,'CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=res
    sp=cu.splines.new('NURBS'); sp.points.add(len(pts)-1)
    for i,p in enumerate(pts): sp.points[i].co=(*p,1)
    sp.use_endpoint_u=True; sp.order_u=min(4,len(pts)); cu.resolution_u=16; cu.use_fill_caps=True; cu.materials.append(mat)
    return link(bpy.data.objects.new(name,cu))
def cyl(a,b,r,mat,n=48,bevel=.002,name='cyl',r2=None):
    a=Vector(a);b=Vector(b);z=(b-a).normalized(); x=z.orthogonal().normalized(); y=z.cross(x); r2=r if r2 is None else r2
    V=[a+(x*math.cos(2*math.pi*i/n)+y*math.sin(2*math.pi*i/n))*r for i in range(n)]+[b+(x*math.cos(2*math.pi*i/n)+y*math.sin(2*math.pi*i/n))*r2 for i in range(n)]
    Fc=[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    return mk(name,V,Fc,mat,bevel)
def label(pl,x,y,s,size,mat,h=.0006,align='CENTER'):
    cu=bpy.data.curves.new('t','FONT'); cu.body=s; cu.size=size; cu.align_x=align; cu.align_y='CENTER'; cu.materials.append(mat)
    o=link(bpy.data.objects.new('t',cu)); k=-1 if pl.x.x<0 else 1; M=Matrix((pl.x*k,pl.y*k,pl.n)).transposed().to_4x4(); M.translation=pl.w(x,y,h); o.matrix_world=M; return o
def screw(pl,x,y,h,r,mat,dark):
    n=20; prism(pl,circ(x,y,r,n),h-.001,h+r*.45,mat,r*.25,'screw',2)
    a=random.random()*3; ca,sa=math.cos(a),math.sin(a); q=[(-r*.7,-r*.14),(r*.7,-r*.14),(r*.7,r*.14),(-r*.7,r*.14)]
    prism(pl,[(x+X*ca-Y*sa,y+X*sa+Y*ca) for X,Y in q],h+r*.30,h+r*.47,dark,0,'slot')
# ---------- materials
def nodes(name):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); return m,nt
def N(nt,t,**k):
    n=nt.nodes.new(t)
    for a,b in k.items():
        if a.startswith('i_'): n.inputs[a[2:].replace('_',' ')].default_value=b
        else: setattr(n,a,b)
    return n
def hull(name,col,wear=(.55,.58,.62),rough=.42,metal=.75,grime=.6,wearamt=.8,scale=1.0,paint=False,bump=.10,wr_=.006,lo=.42,hi=.56,vlo=.62,vhi=1.22,streak=0):
    m,nt=nodes(name); L=nt.links.new
    tc=N(nt,'ShaderNodeNewGeometry'); pos=tc.outputs['Position']
    n1=N(nt,'ShaderNodeTexNoise',i_Scale=9*scale,i_Detail=8.0,i_Roughness=.62); L(pos,n1.inputs['Vector'])
    n2=N(nt,'ShaderNodeTexNoise',i_Scale=46*scale,i_Detail=8.0,i_Roughness=.72); L(pos,n2.inputs['Vector'])
    mp=N(nt,'ShaderNodeMapping'); mp.inputs['Scale'].default_value=(14,14,260); mp.inputs['Rotation'].default_value=(.2,1.1,.5); L(pos,mp.inputs['Vector'])
    ns=N(nt,'ShaderNodeTexNoise',i_Scale=1.6,i_Detail=3.0); L(mp.outputs[0],ns.inputs['Vector'])
    # edges: bevelled normal against true normal
    bv=N(nt,'ShaderNodeBevel',samples=6); bv.inputs['Radius'].default_value=wr_
    dt=N(nt,'ShaderNodeVectorMath',operation='DOT_PRODUCT'); L(bv.outputs[0],dt.inputs[0]); L(tc.outputs['Normal'],dt.inputs[1])
    er=N(nt,'ShaderNodeMapRange'); er.inputs['From Min'].default_value=.995; er.inputs['From Max'].default_value=.86; L(dt.outputs['Value'],er.inputs['Value'])
    wr=N(nt,'ShaderNodeMapRange'); wr.inputs['From Min'].default_value=lo; wr.inputs['From Max'].default_value=hi; L(n2.outputs['Fac'],wr.inputs['Value'])
    em=N(nt,'ShaderNodeMath',operation='MULTIPLY'); L(er.outputs[0],em.inputs[0]); L(wr.outputs[0],em.inputs[1])
    em2=N(nt,'ShaderNodeMath',operation='MULTIPLY',use_clamp=True); L(em.outputs[0],em2.inputs[0]); em2.inputs[1].default_value=wearamt
    if streak>0:
        n3=N(nt,'ShaderNodeTexNoise',i_Scale=17*scale,i_Detail=10.0,i_Roughness=.78); L(pos,n3.inputs['Vector'])
        ch=N(nt,'ShaderNodeMapRange'); ch.inputs['From Min'].default_value=.655-.03*streak; ch.inputs['From Max'].default_value=.675-.03*streak; L(n3.outputs['Fac'],ch.inputs['Value'])
        mx=N(nt,'ShaderNodeMath',operation='MAXIMUM',use_clamp=True); L(em2.outputs[0],mx.inputs[0]); L(ch.outputs[0],mx.inputs[1]); em2=mx
    # grime in corners
    ao=N(nt,'ShaderNodeAmbientOcclusion',samples=6); ao.inputs['Distance'].default_value=.05
    aor=N(nt,'ShaderNodeMapRange'); aor.inputs['From Min'].default_value=.25; aor.inputs['From Max'].default_value=.85; aor.inputs['To Min'].default_value=1-grime; L(ao.outputs['AO'],aor.inputs['Value'])
    var=N(nt,'ShaderNodeMapRange'); var.inputs['From Min'].default_value=.3; var.inputs['From Max'].default_value=.72; var.inputs['To Min'].default_value=vlo; var.inputs['To Max'].default_value=vhi; L(n1.outputs['Fac'],var.inputs['Value'])
    mu=N(nt,'ShaderNodeMath',operation='MULTIPLY'); L(aor.outputs[0],mu.inputs[0]); L(var.outputs[0],mu.inputs[1])
    if streak>0:
        m2=N(nt,'ShaderNodeMapping'); m2.inputs['Scale'].default_value=(34,34,3.2); L(pos,m2.inputs['Vector']); n4=N(nt,'ShaderNodeTexNoise',i_Scale=1.0,i_Detail=5.0,i_Roughness=.6); L(m2.outputs[0],n4.inputs['Vector'])
        st=N(nt,'ShaderNodeMapRange'); st.inputs['From Min'].default_value=.50; st.inputs['From Max'].default_value=.74; st.inputs['To Min'].default_value=1; st.inputs['To Max'].default_value=1-.6*streak; L(n4.outputs['Fac'],st.inputs['Value'])
        m3=N(nt,'ShaderNodeMath',operation='MULTIPLY'); L(mu.outputs[0],m3.inputs[0]); L(st.outputs[0],m3.inputs[1]); mu=m3
    base=N(nt,'ShaderNodeMix',data_type='RGBA',blend_type='MULTIPLY'); base.inputs['Factor'].default_value=1; base.inputs['A'].default_value=(*col,1) if False else (0,0,0,1)
    base.inputs[6].default_value=(*col,1); L(mu.outputs[0],base.inputs[7])
    mix=N(nt,'ShaderNodeMix',data_type='RGBA'); L(em2.outputs[0],mix.inputs[0]); L(base.outputs[2],mix.inputs[6]); mix.inputs[7].default_value=(*wear,1)
    b=N(nt,'ShaderNodeBsdfPrincipled'); L(mix.outputs[2],b.inputs['Base Color'])
    rr=N(nt,'ShaderNodeMapRange'); rr.inputs['From Min'].default_value=.3; rr.inputs['From Max'].default_value=.7; rr.inputs['To Min'].default_value=max(.08,rough-.16); rr.inputs['To Max'].default_value=min(1,rough+.2); L(n1.outputs['Fac'],rr.inputs['Value'])
    sr=N(nt,'ShaderNodeMapRange'); sr.inputs['From Min'].default_value=.66; sr.inputs['From Max'].default_value=.74; sr.inputs['To Max'].default_value=-.15; L(ns.outputs['Fac'],sr.inputs['Value'])
    ad=N(nt,'ShaderNodeMath',operation='ADD',use_clamp=True); L(rr.outputs[0],ad.inputs[0]); L(sr.outputs[0],ad.inputs[1]); L(ad.outputs[0],b.inputs['Roughness'])
    if paint:
        mm=N(nt,'ShaderNodeMapRange'); mm.inputs['To Min'].default_value=metal; mm.inputs['To Max'].default_value=.95; L(em2.outputs[0],mm.inputs['Value']); L(mm.outputs[0],b.inputs['Metallic'])
    else: b.inputs['Metallic'].default_value=metal
    bp=N(nt,'ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.002; L(n2.outputs['Fac'],bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
    o=N(nt,'ShaderNodeOutputMaterial'); L(b.outputs[0],o.inputs[0]); return m
def plain(name,col,rough=.5,metal=0,coat=0):
    m,nt=nodes(name); b=N(nt,'ShaderNodeBsdfPrincipled'); b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.05
    o=N(nt,'ShaderNodeOutputMaterial'); nt.links.new(b.outputs[0],o.inputs[0]); return m
def glow(name,col,e):
    m,nt=nodes(name); b=N(nt,'ShaderNodeEmission'); b.inputs[0].default_value=(*col,1); b.inputs[1].default_value=e
    o=N(nt,'ShaderNodeOutputMaterial'); nt.links.new(b.outputs[0],o.inputs[0]); return m
def glow2(name,col,ecam,elight):
    m,nt=nodes(name); L=nt.links.new; lp=N(nt,'ShaderNodeLightPath'); mr=N(nt,'ShaderNodeMapRange'); mr.inputs['To Min'].default_value=elight; mr.inputs['To Max'].default_value=ecam; L(lp.outputs['Is Camera Ray'],mr.inputs['Value'])
    b=N(nt,'ShaderNodeEmission'); b.inputs[0].default_value=(*col,1); L(mr.outputs[0],b.inputs[1]); o=N(nt,'ShaderNodeOutputMaterial'); L(b.outputs[0],o.inputs[0]); return m
def lamp(name,col,e):
    # lit plastic cap: glows, brighter in its middle, still catches a highlight
    m,nt=nodes(name); b=N(nt,'ShaderNodeBsdfPrincipled'); b.inputs['Base Color'].default_value=(*[c*.22 for c in col],1); b.inputs['Roughness'].default_value=.28
    b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=e
    o=N(nt,'ShaderNodeOutputMaterial'); nt.links.new(b.outputs[0],o.inputs[0]); return m
_tex={}
def screenmat(f,e=1.6):
    if (f,e) in _tex: return _tex[(f,e)]
    m,nt=nodes('scr_'+f); L=nt.links.new; t=N(nt,'ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.join(os.path.dirname(os.path.abspath(__file__)),'tex',f))
    b=N(nt,'ShaderNodeBsdfPrincipled'); b.inputs['Base Color'].default_value=(.004,.005,.007,1); b.inputs['Roughness'].default_value=.12; b.inputs['Emission Strength'].default_value=e; L(t.outputs[0],b.inputs['Emission Color'])
    o=N(nt,'ShaderNodeOutputMaterial'); L(b.outputs[0],o.inputs[0]); _tex[(f,e)]=m; return m
