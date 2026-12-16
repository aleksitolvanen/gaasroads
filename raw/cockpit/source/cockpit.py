import sys,math,random
import os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy
from lib import *
import lib
from mathutils import Vector
argv=sys.argv[sys.argv.index('--')+1:]
STYLE=argv[0]; OUT=argv[1]; RX=int(argv[2]); SPP=int(argv[3])
bpy.ops.wm.read_factory_settings(use_empty=True)
lib._tex.clear(); random.seed(11)
sc=bpy.context.scene
# ---------- look
if STYLE=='steel':
    M=dict(hull=hull('hull',(.060,.074,.098),metal=.82,rough=.40,wear=(.62,.69,.78),wearamt=1.0,lo=.36,hi=.52),
      hull2=hull('hull2',(.034,.042,.058),metal=.80,rough=.46,wear=(.42,.48,.56)),
      light=hull('light',(.125,.145,.178),metal=.85,rough=.42,wear=(.66,.72,.80),vlo=.85,vhi=1.1,bump=.05),
      accent=hull('accent',(.030,.075,.13),metal=.35,rough=.42,wear=(.50,.56,.64),paint=True),
      black=hull('black',(.010,.012,.016),metal=.2,rough=.55,wear=(.12,.13,.15),wearamt=.5),
      lampc=(.45,.80,1.0), lampg=(.30,.70,1.0), dials=('dial_l.png','dial_c.png','dial_r.png'), fill=.62, key=.42, keycol=(.74,.85,1.0), fillcol=(.86,.92,1.0))
else:
    M=dict(hull=hull('hull',(.40,.365,.30),metal=.0,rough=.50,wear=(.085,.085,.09),paint=True,wearamt=1.0,grime=.85,bump=.14,lo=.36,hi=.46,streak=.8,wr_=.008,vlo=.55,vhi=1.12),
      hull2=hull('hull2',(.060,.062,.068),metal=.55,rough=.48,wear=(.36,.36,.37)),
      light=hull('light',(.48,.44,.365),metal=.0,rough=.44,wear=(.10,.10,.105),paint=True,wearamt=1.0,grime=.8,lo=.36,hi=.46,streak=.7,wr_=.008,vlo=.6,vhi=1.1),
      accent=hull('accent',(.62,.105,.018),metal=.0,rough=.42,wear=(.16,.15,.14),paint=True,wearamt=1.0,grime=.7,lo=.34,hi=.44,streak=.9,wr_=.008),
      black=hull('black',(.016,.016,.018),metal=.2,rough=.55,wear=(.15,.15,.15),wearamt=.5),
      lampc=(1.0,.86,.66), lampg=(1.0,.74,.42), dials=('dial_lw.png','dial_cw.png','dial_rw.png'), fill=.34, key=.62, keycol=(.80,.86,1.0), fillcol=(1.0,.93,.84))
HUL,HU2,LIT,ACC,BLK=M['hull'],M['hull2'],M['light'],M['accent'],M['black']
STEEL=hull('steel',(.32,.34,.37),metal=1,rough=.28,wear=(.7,.72,.75),grime=.5)
RUB=plain('rub',(.008,.008,.009),.62); GLS=plain('gls',(.003,.004,.006),.07,0,1.0); DARK=plain('dark',(.004,.004,.005),.8)
STRIP=glow2('strip',M['lampg'],2.2,(12 if STYLE=='steel' else 18))
AMB=lamp('amb',(1.0,.36,.03),.85); GRN=lamp('grn',(.10,1.0,.16),.50); RED=lamp('red',(1.0,.06,.02),.95); CYA=lamp('cya',(.12,.62,1.0),.75); WHT=lamp('wht',(.9,.95,1),.6); OFF=plain('off',(.03,.035,.04),.35); OFF2=plain('off2',(.10,.11,.12),.4)
INK=plain('ink',(.42,.45,.48),.6) if STYLE=='steel' else plain('ink',(.03,.03,.032),.6)
INKL=plain('inkl',(.45,.48,.52),.6)
def both(fn):
    fn(lambda p:p, 1); fn(lambda p:(W-p[0],)+tuple(p[1:]), -1)
def PL(m,a,b,c): return Plane(m(a),m(b),m(c))
def U(m,pts): return [m(p) for p in pts]
# ---------- window opening, centred (today's is 10 px left of centre)
def O2(c): return [(W/2+s*x,y) for s,x,y in c]
OPEN=[(-1,430,97),(1,430,97),(1,467,123),(1,563,541),(1,552,554),(1,558,598),(1,537,632),(-1,537,632),(-1,558,598),(-1,552,554),(-1,563,541),(-1,467,123)]
OPEN=O2(OPEN)
SIDE_T=[(-70,60),(0,85),(95,122),(104,141),(72,271),(0,252),(-70,232)]
SIDE_B=[(-70,277),(0,295),(62,311),(8,525),(0,528),(-70,560)]
def sided(u): return 0.86+ (u+70)/174*0.36        # side wall comes towards the pilot
# backing sheet with the window holes
def backing():
    d=2.35; cu=bpy.data.curves.new('back','CURVE'); cu.dimensions='2D'; cu.fill_mode='BOTH'
    def sp(pts):
        s=cu.splines.new('POLY'); s.points.add(len(pts)-1)
        for i,(u,v) in enumerate(pts): s.points[i].co=((u-W/2)/F*d,(H/2-v)/FV*d,0,1)
        s.use_cyclic_u=True
    sp([(-60,-60),(W+60,-60),(W+60,H+60),(-60,H+60)]); sp(offs(OPEN,5))
    for m in (lambda p:p, lambda p:(W-p[0],p[1])):
        for s in (SIDE_T,SIDE_B): sp([m(p) for p in [(max(-59,q[0]),q[1]) for q in offs(s,5)]])
    cu.materials.append(DARK); o=link(bpy.data.objects.new('back',cu)); o.rotation_euler=(math.pi/2,0,0); o.location=(0,d,0)
backing()
# ---------- main window frame: stepped gasket and rim
def rings(poly,steps,depth):
    return [[(u,v,depth(u,v)+dz) for u,v in offs(poly,o)] for o,dz in steps]
loft(rings(OPEN,[(0,.34),(0,.30),(5,.17),(6,.165)],lambda u,v:1.58),BLK,.0)
loft(rings(OPEN,[(5.5,.18),(6,.160),(9,.155),(10,.168),(12,.168),(13,.15)],lambda u,v:1.58),RUB,.001)
loft(rings(OPEN,[(12,.18),(12.5,.13),(15,.118),(24,.112),(26,.125),(28,.125),(29,.10),(40,.09),(41,.14)],lambda u,v:1.58),HUL,.002)
# bolts round the rim
fp=Plane((0,0,1.694),(W,0,1.694),(0,H,1.694))
for (a,b) in zip(offs(OPEN,19.5),offs(OPEN,19.5)[1:]+offs(OPEN,19.5)[:1]):
    L=math.dist(a,b); n=int(L//62)
    for i in range(n):
        t=(i+.5)/n; x,y=fp.l(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); screw(fp,x,y,.0,.0052,STEEL,DARK)
# ---------- side windows
def side(m,s):
    for poly in (SIDE_T,SIDE_B):
        dp=lambda u,v: sided(u)
        R=lambda steps:[[ (W-p[0],p[1],p[2]) if s<0 else p for p in r] for r in rings(poly,steps,dp)]
        loft(R([(0,.22),(0,.17),(3,.06),(4,.055)]),BLK,0); loft(R([(3.5,.07),(4,.05),(6,.047),(7,.06)]),RUB,.0008)
        loft(R([(6.5,.07),(7,.035),(9,.030),(15,.026),(16,.040),(19,.040)]),HUL,.0016)
    # ribs that run beside both panes, stepping towards the pillar
    for k,(o,w,dz,mt) in enumerate([(19,7,.03,HU2),(28,9,.005,HUL),(39,5,.02,BLK),(46,11,-.015,HUL)]):
        a=[(104+o,141,0),(104+o-6,128,0)]; 
        path=[(88+o*.9,96-o*.55),(108+o,134-o*.3),(72+o*.98,284),(15+o*.95,520),(4+o*.8,548+o*.25),(-70,585+o*.9)]
        p2=[(88+(o+w)*.9,96-(o+w)*.55),(108+o+w,134-(o+w)*.3),(72+(o+w)*.98,284),(15+(o+w)*.95,520),(4+(o+w)*.8,548+(o+w)*.25),(-70,585+(o+w)*.9)]
        z=lambda p:sided(p[0])+dz
        mm=lambda p:(W-p[0],p[1],p[2]) if s<0 else p
        loft([[mm((*p,z(p)+.06)) for p in path],[mm((*p,z(p))) for p in path],[mm((*p,z(p))) for p in p2],[mm((*p,z(p)+.06)) for p in p2]],mt,.0015,closed=False)
    # bar between the panes
    bp=PL(m,(-70,232,.80),(84,276,1.19),(-70,277,.80))
    prism(bp,bp.ls(U(m,[(-75,239),(0,259),(80,278),(72,304),(0,288),(-75,270)])),.0,.018,LIT,.004)
    for u,v in ((66,289),(18,276)): x,y=bp.l(*m((u,v))); screw(bp,x,y,.018,.006,STEEL,DARK)
both(side)
# ---------- pillars
def pillar(m,s):
    pl=PL(m,(228,118,1.50),(138,600,1.36),(176,100,1.40))
    def q(pts,h0,h1,mat,b=.004): return prism(pl,pl.ls(U(m,pts)),h0,h1,mat,b)
    q([(160,78),(250,78),(232,130),(128,612),(84,612),(150,130)],-.06,-.012,HU2)
    q([(214,110),(236,122),(148,536),(136,526)],-.014,.004,BLK,.002)
    # stacked armour plates
    segs=[(.0,.20),(.215,.40),(.415,.62),(.635,.80),(.815,1.0)]
    A0,A1=(176,96),(99,606); B0,B1=(222,112),(140,606)
    L=lambda a,b,t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
    for i,(a,b) in enumerate(segs):
        ht=[.018,.026,.020,.030,.022][i]; mt=[HUL,HUL,LIT,HUL,HUL][i]
        p=[L(A0,A1,a),L(B0,B1,a),L(B0,B1,b),L(A0,A1,b)]
        c=.12; pts=[L(p[0],p[1],c),L(p[0],p[1],1-c*.6),L(p[1],p[2],.06),L(p[1],p[2],.94),L(p[2],p[3],c*.6),L(p[2],p[3],1-c),L(p[3],p[0],.06),L(p[3],p[0],.94)]
        q(pts,-.02,ht,mt,.004)
        for e in (.10,.90):
            for f in (.2,.8):
                w=L(L(p[0],p[3],e),L(p[1],p[2],e),f); x,y=pl.l(*m(w)); screw(pl,x,y,ht,.0048,STEEL,DARK)
        if i==2:
            w=[L(L(p[0],p[3],e),L(p[1],p[2],e),f) for e,f in ((.22,.30),(.22,.72),(.78,.72),(.78,.30))]; q(w,ht-.004,ht+.003,ACC,.0015)
        if i==3:
            for k in range(5):
                e=.25+k*.1; w=[L(L(p[0],p[3],e+g),L(p[1],p[2],e+g),f) for g,f in ((0,.25),(0,.75),(.045,.75),(.045,.25))]; q(w,ht-.002,ht+.0015,DARK,0)
    # light strut near the top: housing, caps, glowing tube
    a,b=pl.w(*pl.l(*m((206,92))),.052),pl.w(*pl.l(*m((170,232))),.050); ax=(b-a)
    cyl(a,a+ax*.14,.034,LIT,bevel=.003); cyl(a+ax*.15,a+ax*.21,.028,STEEL); cyl(a+ax*.20,a+ax*.84,.0235,HU2); cyl(a+ax*.83,a+ax*1.0,.031,HUL,bevel=.003)
    cyl(a+ax*.30,a+ax*.74,.0110,STRIP,24,.001).location=(-a.normalized()*.0165)
    for t in (.27,.77): cyl(a+ax*(t-.015),a+ax*(t+.015),.0265,STEEL)
    # cables beside the pillar
    for k,(du,r,mt) in enumerate([(-7,.0085,RUB),(-15,.006,ACC),(-1.5,.005,RUB)]):
        pts=[]
        for i in range(9):
            t=i/8; w=L((168,150),(92,612),t); wob=3.0*math.sin(t*9+k*2); pts.append(pl.w(*pl.l(*m((w[0]+du+wob,w[1]))),.006+.004*math.sin(t*7+k)))
        tube(pts,r,mt)
        for t in (.2,.5,.8):
            i=int(t*8); c=pts[i]; dr=(pts[i+1]-pts[i-1]).normalized(); 
            if k==0: cyl(c-dr*.010,c+dr*.010,.0135,STEEL,24)
both(pillar)
# ---------- overhead beam
ov=Plane((W/2,60,1.46),(W/2+300,60,1.46),(W/2,20,1.43))
def oq(pts,h0,h1,mat,b=.003): return prism(ov,ov.ls(pts),h0,h1,mat,b)
oq([(214,22),(1214,22),(1190,90),(238,90)],-.06,-.02,HU2)
oq([(566,28),(862,28),(846,84),(582,84)],-.03,.012,HUL,.005)
oq([(600,40),(828,40),(822,62),(606,62)],.006,.0145,BLK,.002)
x0,y0=ov.l(606,44); x1,y1=ov.l(822,58); quadtex(ov,rect((x0+x1)/2,(y0+y1)/2,abs(x1-x0),abs(y1-y0)),.0150,screenmat('txt_g2.png',.75 if STYLE=='steel' else .6))
for u in (590,838): x,y=ov.l(u,36); screw(ov,x,y,.012,.0055,STEEL,DARK)
for i in range(9):
    u=654+i*15; x,y=ov.l(u,73); prism(ov,rect(x,y,.014,.0085),.010,.0165,[AMB,OFF,OFF,GRN,GRN,GRN,OFF,OFF,AMB][i],.0015)
def over(m,s):
    q=lambda pts,h0,h1,mat,b=.003: oq(U(m,pts),h0,h1,mat,b)
    q([(368,26),(556,26),(572,84),(384,86)],-.03,.010,HUL,.005)
    q([(380,34),(548,34),(560,78),(392,79)],.004,.013,BLK,.002)
    def scr(a,b,f,e):
        p=ov.ls(U(m,[(a[0],b[1]),(b[0],b[1]),(b[0],a[1]),(a[0],a[1])])); 
        if s<0: p=[p[1],p[0],p[3],p[2]]
        cx=sum(i[0] for i in p)/4; cy=sum(i[1] for i in p)/4; w=abs(p[1][0]-p[0][0]); h=abs(p[2][1]-p[1][1])
        ringprism(ov,rect(cx,cy,w+.014,h+.014),rect(cx,cy,w,h),.011,.0185,HU2,.0015); quadtex(ov,rect(cx,cy,w,h),.0140,screenmat(f,e))
    scr((396,42),(448,72),'wave_g.png' if s>0 else 'bars_g.png',.9)
    x,y=ov.l(*m((500,45))); prism(ov,rect(x,y,.060,.0105),.011,.017,AMB,.002)
    for i in range(6):
        for j in range(2):
            x,y=ov.l(*m((468+i*14,58+j*12))); prism(ov,rect(x,y,.0155,.012),.011,.0185,random.choice([OFF,OFF,OFF2,OFF,AMB,GRN,OFF]),.0018)
    # end plates, light bar between them
    q([(246,26),(304,26),(322,86),(268,88)],-.03,.008,HUL,.004); q([(344,26),(362,26),(378,86),(356,87)],-.03,.008,HUL,.004)
    q([(308,24),(340,24),(352,88),(326,88)],-.02,-.006,BLK,.002)
    a=ov.w(*ov.l(*m((319,34))),.006); b=ov.w(*ov.l(*m((333,76))),.006); cyl(a,b,.0105,STRIP,24,.002)
    for t in (-.12,1.12): c=a+(b-a)*t; cyl(c-(b-a)*.07,c+(b-a)*.07,.0150,STEEL)
    for k in range(4): q([(258+k*9,40),(262+k*9,40),(274+k*9,74),(270+k*9,74)],.004,.0086,DARK,0)
both(over)
# ceiling above the beam, coming back over the pilot
ce=Plane((W/2,24,1.50),(W/2+200,24,1.50),(W/2,-40,1.22))
for i in range(-4,5):
    c=W/2+i*150; prism(ce,ce.ls([(c-70,22),(c+70,22),(c+70+i*6,-60),(c-70+i*6,-60)]),-.02,.012+.006*(i%2),HU2 if i%2 else HUL,.005)
for k in range(3):
    tube([ce.w(*ce.l(150+i*(W-300)/10,5+k*7),.028) for i in range(11)],.0075-.0015*k,[RUB,STEEL,RUB][k])
# corner plates between ceiling, pillar and side windows
def corner(m,s):
    cp=PL(m,(236,20,1.46),(168,92,1.36),(0,40,.98))
    q=lambda pts,h0,h1,mat,b=.005: prism(cp,cp.ls(U(m,pts)),h0,h1,mat,b)
    q([(-60,-60),(250,-60),(250,30),(168,104),(-60,60)],-.05,-.012,HU2)
    q([(120,-40),(238,-40),(238,22),(176,84),(128,62)],-.02,.014,HUL); q([(40,-40),(114,-40),(120,58),(46,30)],-.02,.020,HUL); q([(-60,-40),(34,-40),(38,26),(-60,-6)],-.02,.014,HUL)
    q([(-60,4),(40,36),(124,68),(160,90),(150,97),(90,82),(-60,30)],-.02,.028,LIT,.005)
    q([(60,-12),(102,-12),(106,34),(64,20)],.016,.026,ACC,.002)
    for u,v in ((136,-8),(230,6),(182,70),(134,54),(50,22),(108,42)): x,y=cp.l(*m((u,v))); screw(cp,x,y,.018,.006,STEEL,DARK)
    tube([cp.w(*cp.l(*m(p)),.03) for p in ((246,14),(214,34),(188,60),(160,74),(110,56),(40,28),(-60,-8))],.010,RUB)
both(corner)
# ---------- sill: bright ledge under the glass
zs=-(634-H/2)/FV*1.74
def hz(u,v,z): d=-z*FV/(v-H/2); return (u,v,d)
si=Plane(hz(300,636,zs),hz(1100,636,zs),hz(300,660,zs))
prism(si,si.ls([(150,636),(W-150,636),(W-118,662),(118,662)]),-.02,.0,LIT,.004)
for i in range(7):
    a=196+i*150; prism(si,si.ls([(a,642),(a+138,642),(a+138+(i-3)*1.5,657),(a+(i-3)*1.5,657)]),-.002,.005,LIT,.002)
d0=hz(0,662,zs)[2]
lip=Plane((200,662,d0),(1200,662,d0),(200,676,d0+.01)); prism(lip,lip.ls([(110,661),(W-110,661),(W-120,674),(120,674)]),-.03,.004,HUL,.003)
for u in range(150,int(W)-100,47):
    if abs(u-W/2)>180: x,y=lip.l(u,668); screw(lip,x,y,.004,.0038,STEEL,DARK)
def knee(m,s):
    # blocks where pillar meets dash
    k=PL(m,(150,602,1.40),(70,612,1.18),(150,655,1.36)); prism(k,k.ls(U(m,[(60,596),(118,604),(152,606),(172,640),(150,664),(60,664),(20,640)])),-.05,.012,HUL,.006)
    prism(k,k.ls(U(m,[(74,612),(112,616),(112,648),(70,648)])),.008,.018,HU2,.003)
    for i in range(4): prism(k,k.ls(U(m,[(78+i*8,618),(82+i*8,618),(82+i*8,642),(78+i*8,642)])),.016,.0185,DARK,0)
both(knee)
# ---------- dash: calm panels either side of the centre console
def flat(m,s):
    f=PL(m,(365,676,1.46),(540,676,1.46),(500,800,1.27))
    q=lambda pts,h0,h1,mat,b=.004: prism(f,f.ls(U(m,pts)),h0,h1,mat,b)
    q([(330,674),(560,674),(560,812),(330,812)],-.05,-.016,HU2)
    q([(352,680),(528,680),(543,694),(543,764),(505,796),(372,796),(352,776)],-.02,.010,HUL,.006)
    q([(366,690),(440,690),(440,752),(366,752)],.006,.0125,HU2,.002)
    q([(452,690),(520,690),(531,700),(531,752),(452,752)],.006,.0135,LIT if STYLE!='steel' else HUL,.002)
    # louvres in the outer part
    for i in range(6): q([(374,697+i*9),(432,697+i*9),(432,701.5+i*9),(374,701.5+i*9)],.010,.0165,BLK,.0015)
    # switches in the inner part
    for i in range(4):
        x,y=f.l(*m((466+i*15,712))); prism(f,chamf(x,y,.017,.030,.004),.012,.0165,BLK,.0012); up=(i+(s>0))%3!=0; dy=.0075 if up else -.0075
        cyl(f.w(x,y,.016),f.w(x,y+dy,.034),.0034,STEEL,20,.001); x2,y2=f.l(*m((466+i*15,728))); prism(f,circ(x2,y2,.0032,20),.013,.0155,[GRN,GRN,AMB,GRN][i] if up else OFF,.0008)
    q([(462,735),(514,735),(514,749),(462,749)],.010,.0150,BLK,.0012); x,y=f.l(*m((488,742))); label(f,x,y,'AUX BUS' if s>0 else 'DRIVE',.0120,INKL,.0156)
    q([(380,764),(498,764),(490,786),(388,786)],.008,.013,ACC,.002)
    x,y=f.l(*m((438,775))); label(f,x,y,'GR-07' if s>0 else 'NO STEP',.019,INKL if STYLE=='steel' else plain('cream',(.6,.55,.46),.6),.0136)
    for u,v in ((360,688),(360,772),(536,698),(536,760),(502,789),(376,789)): x,y=f.l(*m((u,v))); screw(f,x,y,.010,.005,STEEL,DARK)
both(flat)
# ---------- speed meter slot on the ledge, above the middle dial: the game lights it
# Its windows sit where Scripts/cockpit_meters.gd draws the lamps and number.
PIT=plain('pit',(.003,.003,.004),.95)
def slot():
    # the slot's screws take random turns; restoring the state keeps everything after it as it was
    st=random.getstate()
    sp=Plane((W/2,646,1.47),(W/2+100,646,1.47),(W/2,660,1.462))
    def ch(u0,v0,u1,v1,c): return [(u0+c,v0),(u1-c,v0),(u1,v0+c),(u1,v1-c),(u1-c,v1),(u0+c,v1),(u0,v1-c),(u0,v0+c)]
    def glass(u0,v0,u1,v1,c=2.2,b=2.6):
        o=sp.ls(ch(u0-b,v0-b,u1+b,v1+b,c+1)); i=sp.ls(ch(u0,v0,u1,v1,c)); ringprism(sp,o,i,.010,.0205,STEEL,.0016)
        prism(sp,i,.004,.0152,PIT,0)
    prism(sp,sp.ls([(530,639),(676,639),(684,625.5),(744,625.5),(752,639),(898,639),(902,643),(902,663),(526,663),(526,643)]),-.05,.013,LIT,.004)
    glass(566,642.5,675,655.5); glass(753,642.5,862,655.5); glass(687,629.5,741,657)
    x,y=sp.l(545.5,649.5); label(sp,x,y,'SPEED',.0125,INK,.0134)
    x,y=sp.l(883,649.5); screw(sp,x,y,.013,.0060,STEEL,DARK)
    random.setstate(st)
slot()
# ---------- centre console with three dials
cc=Plane((W/2,664,1.36),(W/2+100,664,1.36),(W/2,756,1.25))
Q=lambda pts,h0,h1,mat,b=.004: prism(cc,cc.ls(pts),h0,h1,mat,b)
Q([(546,660),(882,660),(875,751),(553,751)],-.06,.016,HUL,.007)
Q([(560,665),(868,665),(863,745),(565,745)],.012,.0195,HU2,.003)
for u in (553,875):
    for v in (668,743): x,y=cc.l(u+(2 if u<700 else -2)*(v>700),v); screw(cc,x,y,.016,.0055,STEEL,DARK)
for i,u in enumerate((614,714,814)):
    x,y=cc.l(u,703); r=.0500
    n=96; ro=circ(x,y,r*1.10,n); ri=circ(x,y,r*.93,n); ringprism(cc,ro,ri,.016,.034,LIT if STYLE=='steel' else STEEL,.0045)
    ringprism(cc,circ(x,y,r*.95,n),circ(x,y,r*.87,n),.014,.029,BLK,.002)
    disctex(cc,x,y,r*.90,.0205,screenmat(M['dials'][i],[1.0,.30,1.0][i]))
    for k in range(8): a=k*math.pi/4+.39; screw(cc,x+r*1.015*math.cos(a),y+r*1.015*math.sin(a),.0325,.0026,STEEL,DARK)
for u in (664,764):
    x,y=cc.l(u,677); prism(cc,rect(x,y,.022,.009),.018,.0245,AMB,.0018); x,y=cc.l(u,690); label(cc,x,y,'TRIM' if u<700 else 'BIAS',.0115,INKL,.0200)
    x,y=cc.l(u,733); prism(cc,rect(x,y,.022,.015),.018,.0245,GRN,.0022); x,y=cc.l(u,719); label(cc,x,y,'SYNC',.0095,INKL,.0200)
# lit key strip, then the dark readout the game prints its timer and speed on
rd=Plane((W/2,754,1.235),(W/2+100,754,1.235),(W/2,858,1.10))
R=lambda pts,h0,h1,mat,b=.004: prism(rd,rd.ls(pts),h0,h1,mat,b)
R([(540,752),(888,752),(914,880),(514,880)],-.06,.014,HUL,.006)
cols=[GRN,OFF,AMB,AMB,OFF,None,None,None,None,None,None,OFF,GRN,AMB,OFF,GRN]
for i in range(16):
    if cols[i] is None: continue
    u=564+i*20; x,y=rd.l(u,758.3); prism(rd,rect(x,y,.0205,.0068),.012,.0185,cols[i],.0016)
xa,ya=rd.l(W/2,768); xb,yb=rd.l(W/2,884); hw=rd.l(W/2+140,768)[0]-xa
ring_o=chamf(xa,(ya+yb)/2,2*hw+.026,abs(yb-ya)+.006,.012); ring_i=chamf(xa,(ya+yb)/2,2*hw,abs(yb-ya)-.012,.008)
ringprism(rd,ring_o,ring_i,.010,.024,LIT if STYLE=='steel' else HU2,.004)
prism(rd,ring_i,.006,.0155,GLS,0)
for sgn in (-1,1):
    for j in range(3):
        x,y=rd.l(W/2+sgn*(164+j*5),788+j*24); prism(rd,chamf(x,y,.026,.018,.004),.012,.021,[CYA,OFF2,AMB][j] if sgn<0 else [GRN,AMB,OFF2][j],.0025)
# ---------- angled side pods with keys
def pod(m,s):
    p=PL(m,(176,716,1.04),(300,680,1.20),(214,824,.95))
    q=lambda pts,h0,h1,mat,b=.004: prism(p,p.ls(U(m,pts)),h0,h1,mat,b)
    q([(160,706),(308,664),(344,688),(364,778),(352,800),(212,846),(196,836)],-.06,-.004,HU2,.006)
    q([(168,712),(304,671),(350,782),(214,834)],-.02,.012,HUL,.006)
    q([(184,719),(297,685),(337,775),(221,818)],.008,.0145,BLK,.002)
    # local grid on the pod face
    o=p.l(*m((189,723))); ex=p.l(*m((294,691))); ey=p.l(*m((224,811)))
    X=Vector((ex[0]-o[0],ex[1]-o[1])); Y=Vector((ey[0]-o[0],ey[1]-o[1])); g=lambda a,b:(o[0]+X.x*a+Y.x*b,o[1]+X.y*a+Y.y*b)
    def key(a,b,w,h,mat,ht=.0225): prism(p,[g(a,b),g(a+w,b),g(a+w,b+h),g(a,b+h)],.012,ht-.002,mat,.0011)
    def scr(a,b,w,h,f,e):
        c=[g(a,b+h),g(a+w,b+h),g(a+w,b),g(a,b)]; 
        if s<0: c=[c[1],c[0],c[3],c[2]]
        out=[g(a-.02,b-.03),g(a+w+.02,b-.03),g(a+w+.02,b+h+.03),g(a-.02,b+h+.03)]; inn=[g(a,b),g(a+w,b),g(a+w,b+h),g(a,b+h)]
        ringprism(p,out,inn,.012,.0215,HU2,.0015); quadtex(p,c,.0158,screenmat(f,e))
    scr(.05,.06,.52,.17,'txt_a2.png',1.6); scr(.05,.33,.46,.40,'terr_g.png' if s>0 else 'bars_g.png',1.05)
    for i in range(3):
        for j in range(5): key(.625+i*.125,.07+j*.135,.088,.082,random.choice([AMB,GRN,GRN,OFF,OFF2,OFF,OFF2,AMB if s>0 else CYA]))
    for i in range(4): key(.05+i*.125,.82,.10,.12,[RED,OFF2,AMB,OFF2][i] if s>0 else [GRN,OFF2,OFF2,RED][i])
    for i in range(2):
        a,b=g(.68+i*.19,.87); cyl(p.w(a,b,.012),p.w(a,b,.030),.0125,BLK,32,.002); cyl(p.w(a,b,.029),p.w(a,b,.033),.0085,STEEL,32,.001)
    for w in ((173,716),(300,676),(344,779),(216,827)): x,y=p.l(*m(w)); screw(p,x*1,y,.010,.0045,STEEL,DARK)
both(pod)
# ---------- wing tops and fronts beside the pilot
def wing(m,s):
    zt=-(655-H/2)/FV*1.30; t=PL(m,hz(60,690,zt),hz(220,690,zt),hz(60,720,zt))
    q=lambda pts,h0,h1,mat,b=.005: prism(t,t.ls(U(m,pts)),h0,h1,mat,b)
    q([(-40,656),(200,656),(312,668),(166,712),(-40,800)],-.05,-.012,HU2)
    q([(-40,660),(112,660),(92,692),(-40,722)],-.02,.006,HUL); q([(120,660),(198,660),(290,669),(168,705),(100,692)],-.02,.010,HUL)
    q([(-40,732),(90,700),(154,711),(60,752),(-40,792)],-.02,.008,HUL)
    for i in range(6): q([(16+i*11,727-i*3.0),(22+i*11,725.5-i*3.0),(2+i*12,748-i*4.2),(-6+i*12,750.5-i*4.2)],.004,.0095,DARK,0)
    q([(128,666),(186,666),(212,672),(150,690),(118,684)],.008,.013,ACC,.002)
    x,y=t.l(*m((104,664))); prism(t,rect(x,y,.016,.016),.005,.012,RED,.002)
    # grab rail
    tube([t.w(*t.l(*m(w)),h) for w,h in (((30,672),.004),((34,671),.030),((60,670),.034),((84,669),.034),((92,668),.004))],.0062,STEEL)
    f=PL(m,(30,790,.80),(160,722,1.02),(90,862,.80)); r=lambda pts,h0,h1,mat,b=.005: prism(f,f.ls(U(m,pts)),h0,h1,mat,b)
    r([(-50,815),(164,714),(214,842),(190,900),(-50,900)],-.05,-.012,HU2); r([(84,764),(160,728),(184,790),(112,828)],-.02,.010,HUL); r([(-50,828),(74,769),(102,834),(40,900),(-50,900)],-.02,.014,HUL); r([(116,836),(188,799),(206,842),(176,900),(90,900)],-.02,.008,HUL)
    r([(98,770),(152,744),(170,786),(118,813)],.006,.013,BLK,.002)
    x,y=f.l(*m((133,762)));
    for i in range(3):
        w=(110+i*17,783-i*8.2); x,y=f.l(*m(w)); cyl(f.w(x,y,.012),f.w(x,y,.028),.0125,HU2,32,.002); prism(f,circ(x,y,.0065,24),.026,.0295,[AMB,OFF,GRN][i],.001)
        w=(117+i*17,799-i*8.2); x,y=f.l(*m(w)); prism(f,rect(x,y,.016,.010),.011,.018,[OFF2,AMB,OFF2][i],.0015)
    for w in ((92,768),(156,735),(180,788),(114,820),(66,780),(94,832)): x,y=f.l(*m(w)); screw(f,x,y,.011,.0052,STEEL,DARK)
both(wing)
# ---------- padded knee edge and the dark below
def low(m,s):
    l=PL(m,(370,806,1.22),(520,806,1.22),(370,862,1.26)); prism(l,l.ls(U(m,[(340,806),(548,806),(530,900),(220,900),(230,846)])),-.06,-.02,BLK,.005)
    tube([P(*m(w)) for w in ((196,866,.96),(236,845,1.0),(300,824,1.10),(352,808,1.18),(384,803,1.21),(440,803,1.22),(496,803,1.22),(520,795,1.20),(542,778,1.20))],.0165,HU2)
    prism(l,l.ls(U(m,[(300,842),(508,820),(500,856),(300,880)])),-.03,-.008,HU2,.004)
both(low)
# ---------- light
def area(loc,target,size,energy,col,sy=None):
    la=bpy.data.lights.new('a','AREA'); la.energy=energy; la.color=col; la.size=size
    if sy: la.shape='RECTANGLE'; la.size_y=sy
    o=link(bpy.data.objects.new('a',la)); o.location=loc; o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); o.visible_camera=False; return o
k=M['key']; fl=M['fill']
area((0,3.6,1.5),(0,1.2,-.4),2.6,95*k,M['keycol'],1.2)           # starlight in through the glass, grazing the sill
area((-2.6,2.6,.8),(.3,1.2,-.1),1.2,48*k,M['keycol']); area((2.6,2.6,.8),(-.3,1.2,-.1),1.2,48*k,M['keycol'])
area((0,-.35,1.15),(0,1.4,-.35),1.1,15*fl,M['fillcol'],.35)     # soft cabin light above the pilot
area((0,-.7,-.1),(0,1.4,.15),2.4,6*fl,(.70,.80,1.0))
area((0,.75,-.62),(0,1.5,.62),.9,3.2*fl,M['fillcol'],.2)           # glow of the dash on the beam overhead
for s in (-1,1):
    area((s*.15,.35,.45),(s*1.05,1.45,.0),.30,3.6*fl,M['fillcol'],.9)  # raking light on the pillars
    area((s*.75,.55,.75),(s*.35,1.25,-.35),.30,4.0*fl,M['keycol'],.3)  # and on the side pods
    area((s*.30,1.0,-.18),(s*.0,1.15,-.45),.16,.55*fl,M['fillcol'])    # centre console
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.02,.028,.045,1); w.node_tree.nodes['Background'].inputs[1].default_value=.5
# ---------- camera and render
ca=bpy.data.cameras.new('c'); ca.sensor_width=36; ca.sensor_fit='HORIZONTAL'; ca.lens=F/W*36; ca.clip_start=.01; co=link(bpy.data.objects.new('c',ca)); co.rotation_euler=(math.pi/2,0,0); sc.camera=co
r=sc.render; r.resolution_x=RX; r.resolution_y=round(RX*9/16); r.film_transparent=True; r.engine='CYCLES'; r.image_settings.file_format='PNG'; r.image_settings.color_mode='RGBA'; r.filepath=OUT
pr=bpy.context.preferences.addons['cycles'].preferences if 'cycles' in bpy.context.preferences.addons else None
if pr is None: bpy.ops.preferences.addon_enable(module='cycles'); pr=bpy.context.preferences.addons['cycles'].preferences
pr.compute_device_type='OPTIX'; pr.get_devices()
for d in pr.devices: d.use=(d.type=='OPTIX')
c=sc.cycles; c.device='GPU'; c.samples=SPP; c.use_adaptive_sampling=True; c.adaptive_threshold=.01; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.max_bounces=6; c.film_exposure=1.0; c.sample_clamp_indirect=4
sc.view_settings.view_transform='Khronos PBR Neutral'; sc.view_settings.exposure=(.50 if STYLE=='steel' else .20)
bpy.ops.render.render(write_still=True)
print('DONE',OUT)
if len(argv)>4: bpy.ops.wm.save_as_mainfile(filepath=argv[4])
