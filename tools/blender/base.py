import bpy, sys, math, random
from mathutils import Vector, Matrix
import addon_utils
bpy.ops.wm.read_factory_settings(use_empty=True)
addon_utils.enable('cycles', default_set=True)
STYLE, W, H, SPP, OUT = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
ST = STYLE == 'stylized'
random.seed(7)
sc = bpy.context.scene
col = sc.collection

# ---------- materials ----------
def hexc(h, a=1):
    c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)+(a,)
def newmat(name):
    m=bpy.data.materials.new(name); m.use_nodes=True
    nt=m.node_tree; return m,nt,nt.nodes['Principled BSDF']
def N(nt,t,**k):
    n=nt.nodes.new(t)
    for a,v in k.items():
        if isinstance(v,(int,float,tuple)) and a in n.inputs: n.inputs[a].default_value=v
        else: setattr(n,a,v)
    return n
def ramp(nt,src,a,b,c0=(0,0,0,1),c1=(1,1,1,1)):
    r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements
    e[0].position=a;e[1].position=b;e[0].color=c0;e[1].color=c1
    nt.links.new(src,r.inputs[0]); return r.outputs[0]
def mix(nt,f,a,b,mode='MIX'):
    n=nt.nodes.new('ShaderNodeMix'); n.data_type='RGBA'; n.blend_type=mode
    for s,v in ((n.inputs[0],f),(n.inputs[6],a),(n.inputs[7],b)):
        if isinstance(v,(tuple,float,int)): s.default_value=v
        else: nt.links.new(v,s)
    return n.outputs[2]
def edge(nt,rad):
    b=nt.nodes.new('ShaderNodeBevel'); b.samples=6; b.inputs['Radius'].default_value=rad
    g=nt.nodes.new('ShaderNodeNewGeometry'); d=nt.nodes.new('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'
    nt.links.new(b.outputs[0],d.inputs[0]); nt.links.new(g.outputs['Normal'],d.inputs[1])
    return ramp(nt,d.outputs['Value'],.90,.985,(1,1,1,1),(0,0,0,1))
def noise(nt,scale,detail=8,rough=.6):
    tc=nt.nodes.new('ShaderNodeTexCoord'); n=nt.nodes.new('ShaderNodeTexNoise')
    n.inputs['Scale'].default_value=scale;n.inputs['Detail'].default_value=detail;n.inputs['Roughness'].default_value=rough
    nt.links.new(tc.outputs['Object'],n.inputs['Vector']); return n.outputs[0]
def paint(name,c,light,metal=0.0,rough=.4,coat=0,wear=1.0,rust=.5):
    m,nt,b=newmat(name); L=nt.links.new; base=hexc(c)
    if ST:
        g=nt.nodes.new('ShaderNodeNewGeometry'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); L(g.outputs['Position'],s.inputs[0])
        dark=tuple(x*.42 for x in base[:3])+(1,)
        gr=ramp(nt,s.outputs['Z'],.25,1.35,dark,base)
        br=ramp(nt,noise(nt,2.2,2,.4),.47,.53,(.80,.80,.80,1),(1,1,1,1))
        cc=mix(nt,1.0,gr,br,'MULTIPLY')
        cc=mix(nt,edge(nt,.035),cc,hexc(light))
        L(cc,b.inputs['Base Color']); b.inputs['Roughness'].default_value=.55; b.inputs['Metallic'].default_value=0
        b.inputs['Specular IOR Level'].default_value=.3
    else:
        n1=noise(nt,3.1,10,.68); n2=noise(nt,38,6,.7); n3=noise(nt,9,12,.75)
        rm=ramp(nt,n3,.60-.06*rust,.66-.04*rust)
        rustc=mix(nt,n2,hexc('2a1009'),hexc('8a4218'))
        dirt=ramp(nt,n1,.38,.72)
        cc=mix(nt,dirt,base,mix(nt,.42,base,hexc('5d5042')))
        cc=mix(nt,rm if rust else 0.0,cc,rustc)
        e=edge(nt,.014); em=mix(nt,1.0,e,ramp(nt,n2,.40,.56),'MULTIPLY')
        cc=mix(nt,em,cc,hexc('8d8a86')); L(cc,b.inputs['Base Color'])
        b.inputs['Metallic'].default_value=metal
        rr=ramp(nt,n1,.3,.75,(rough,)*3+(1,),(min(1,rough+.35),)*3+(1,))
        L(mix(nt,rm if rust else 0.0,rr,(.9,.9,.9,1)),b.inputs['Roughness'])
        b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.12
        bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.12; bp.inputs['Distance'].default_value=.01
        L(n2,bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
    return m
def emis(name,c,s):
    m,nt,b=newmat(name); b.inputs['Base Color'].default_value=hexc(c)
    b.inputs['Emission Color'].default_value=hexc(c); b.inputs['Emission Strength'].default_value=s; return m
if ST:
    BODY=paint('body','e2401c','ffb347'); ACC=paint('acc','f7c21a','fff3a6'); METAL=paint('metal','5c6690','b9c8ff')
    DARK=paint('dark','2c2a48','6f6cb0'); TIRE=paint('tire','2b2740','5a5488'); RIM=paint('rim','f7c21a','fff3a6')
    GLASS=paint('glass','173a5e','4fd8ff'); BONE=paint('bone','f3e6c8','ffffff'); CONC=paint('conc','6d5a93','a992d6')
    BOX1=paint('b1','1f8a8c','58e0d0'); BOX2=paint('b2','9c2f6b','ff7ab8'); BOX3=paint('b3','c9782a','ffc46b')
    HEAD=emis('head','ffe98a',1.25); TAIL=emis('tail','ff2d55',5); HOT=emis('hot','ff8a1f',5); NEON=emis('neon','27e6ff',5)
else:
    BODY=paint('body','6e1410','',0.25,.28,.7,rust=.55); ACC=paint('acc','a8801f','',0.0,.5,0,rust=.8); METAL=paint('metal','6c6a68','',1.0,.38,0,rust=.7)
    DARK=paint('dark','1d1c1b','',.7,.5,0,rust=.6); TIRE=paint('tire','131313','',0,.82,0,rust=0); RIM=paint('rim','58565a','',1.0,.34,0,rust=.4)
    GLASS=paint('glass','0a0d10','',0,.06,1,rust=0); BONE=paint('bone','8d8a86','',1.0,.3,0,rust=.6); CONC=paint('conc','77726a','',0,.9,0,rust=.1)
    BOX1=paint('b1','2c4a50','',.1,.6,0,rust=.9); BOX2=paint('b2','5a2a22','',.1,.6,0,rust=.9); BOX3=paint('b3','7a5a2c','',.1,.6,0,rust=.9)
    HEAD=emis('head','ffd79a',5); TAIL=emis('tail','ff2010',6); HOT=emis('hot','ff7a20',14); NEON=emis('neon','ffd9a0',7)
# outline
OL,nt,_=newmat('outline'); nt.nodes.clear()
o=N(nt,'ShaderNodeOutputMaterial'); mx=N(nt,'ShaderNodeMixShader'); tr=N(nt,'ShaderNodeBsdfTransparent'); em=N(nt,'ShaderNodeEmission'); em.inputs[0].default_value=hexc('120b22')
g=N(nt,'ShaderNodeNewGeometry'); lp=N(nt,'ShaderNodeLightPath'); mt=N(nt,'ShaderNodeMath'); mt.operation='MULTIPLY'
inv=N(nt,'ShaderNodeMath'); inv.operation='SUBTRACT'; inv.inputs[0].default_value=1
nt.links.new(g.outputs['Backfacing'],inv.inputs[1]); nt.links.new(inv.outputs[0],mt.inputs[0]); nt.links.new(lp.outputs['Is Camera Ray'],mt.inputs[1])
nt.links.new(mt.outputs[0],mx.inputs[0]); nt.links.new(tr.outputs[0],mx.inputs[1]); nt.links.new(em.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],o.inputs[0])

# ---------- mesh helpers ----------
CAR=bpy.data.objects.new('CAR',None); col.objects.link(CAR)
def mk(name,verts,faces,mat,bevel=.012,seg=2,parent=CAR,ol=.016,smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts],[],faces); me.update()
    ob=bpy.data.objects.new(name,me); col.objects.link(ob); me.materials.append(mat); ob.parent=parent
    import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    if smooth:
        for p in me.polygons: p.use_smooth=True
    finish(ob,bevel,seg,ol); return ob
def finish(ob,bevel,seg,ol):
    if bevel:
        b=ob.modifiers.new('bev','BEVEL'); b.width=bevel*(1.9 if ST else 1); b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=math.radians(32); b.harden_normals=False
        ob.modifiers.new('wn','WEIGHTED_NORMAL').keep_sharp=True
    if ST and ol:
        ob.data.materials.append(OL); s=ob.modifiers.new('ol','SOLIDIFY'); s.thickness=ol; s.offset=1; s.use_flip_normals=True; s.material_offset=1; s.use_rim=False
def box(c,s,mat,rot=(0,0,0),bevel=.012,parent=CAR,ol=.016,taper=1.0):
    x,y,z=[a/2 for a in s]; V=[]
    from mathutils import Euler
    R=Euler(rot).to_matrix()
    for zz in(-z,z):
        t=taper if zz>0 else 1
        for xx,yy in((-x,-y),(x,-y),(x,y),(-x,y)): V.append(R@Vector((xx*t,yy*t,zz))+Vector(c))
    return mk('box',V,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat,bevel,2,parent,ol)
def lathe(prof,c,axis,mat,n=48,bevel=0,parent=CAR,ol=.012,closed=False):
    a=Vector(axis).normalized(); u=a.orthogonal().normalized(); v=a.cross(u); V=[];F=[]
    for h,r in prof:
        for i in range(n):
            t=2*math.pi*i/n; V.append(Vector(c)+a*h+(u*math.cos(t)+v*math.sin(t))*r)
    k=len(prof)
    for j in range(k if closed else k-1):
        for i in range(n):
            j2=(j+1)%k; F.append((j*n+i,j*n+(i+1)%n,j2*n+(i+1)%n,j2*n+i))
    if not closed: F+= [tuple(range(n))[::-1],tuple(range((k-1)*n,k*n))]
    return mk('lathe',V,F,mat,bevel,2,parent,ol)
def cyl(a,b,r,mat,r2=None,n=28,bevel=.006,parent=CAR,ol=.012):
    a,b=Vector(a),Vector(b); d=b-a; return lathe([(0,r),(d.length,r if r2 is None else r2)],a,d,mat,n,bevel,parent,ol)
def tube(pts,r,mat,parent=CAR):
    for a,b in zip(pts,pts[1:]): cyl(a,b,r,mat,bevel=0,parent=parent)
    for p in pts[1:-1]:
        lathe([(-r+1e-3+2*r*i/8*.998, math.sqrt(max(1e-6,r*r-(-r+2*r*i/8*.998)**2))) for i in range(9)],p,(0,0,1),mat,20,0,parent,.012)
def loft(secs,mat,bevel=.03,seg=3,ol=.02):
    V=[];F=[];n=6
    for x,wb,wm,wt,zb,zm,zt in secs: V+=[(x,-wb,zb),(x,-wm,zm),(x,-wt,zt),(x,wt,zt),(x,wm,zm),(x,wb,zb)]
    for j in range(len(secs)-1):
        for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    F+=[tuple(range(n)),tuple(range((len(secs)-1)*n,len(secs)*n))[::-1]]
    return mk('loft',V,F,mat,bevel,seg,CAR,ol)
def panel(q,mat,ins=(.08,.92,.1,.9),t=.012,off=.0,bevel=.004,ol=.0):
    q=[Vector(p) for p in q]; nrm=(q[1]-q[0]).cross(q[3]-q[0]).normalized()
    P=lambda u,v:(q[0]*(1-u)+q[1]*u)*(1-v)+(q[3]*(1-u)+q[2]*u)*v
    a,b,c,d=ins; f=[P(a,c),P(b,c),P(b,d),P(a,d)]
    V=[p+nrm*(off-t) for p in f]+[p+nrm*(off+t) for p in f]
    return mk('panel',V,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat,bevel,2,CAR,ol)

# ---------- car ----------
if ST: R,TW,AX,TR,LIFT,SX=.62,.50,1.28,.98,.10,.88
else:  R,TW,AX,TR,LIFT,SX=.47,.34,1.42,.86,.02,1.0
Z=lambda z:z+LIFT
k=1.12 if ST else 1.0
B=[(-2.30,.70,.84,.76,.52,.74,.98),(-2.08,.80,.93,.86,.42,.76,1.05),(-.85,.82,.95,.88,.38,.76,1.06),(.72,.82,.95,.88,.38,.76,1.08),(1.85,.80,.93,.82,.42,.74,1.00),(2.26,.70,.84,.72,.52,.72,.88)]
B=[(x*SX,a*k,b*k,c*k,Z(d),Z(e),Z(f)*(1.05 if ST else 1)) for x,a,b,c,d,e,f in B]
body=loft(B,BODY)
def boolcyl(x):
  for q in(1,-1):
    me=lathe([(.74 if ST else .60,R*1.16),(2.0,R*1.16)],(x,0,R),(0,q,0),DARK,56,0,None,0)
    me.hide_render=True; me.display_type='BOUNDS'
    m=body.modifiers.new('b','BOOLEAN'); m.operation='DIFFERENCE'; m.object=me; m.solver='EXACT'
    body.modifiers.move(len(body.modifiers)-1,0)
boolcyl(AX); boolcyl(-AX)
box((0,0,Z(.62)),(4.1*SX,1.02*k,.34),DARK,ol=0)
# flares
for sx in(AX,-AX):
    for s in(1,-1):
        V=[];F=[];n=26; r0,r1=R*1.13,R*1.13+(.13 if ST else .07); y0,y1=s*(TR-TW*.45),s*(TR+TW*(.42 if ST else .36))
        for i in range(n+1):
            t=math.radians(-4+188*i/n); c,q=math.cos(t),math.sin(t)
            for r,y in((r0,y0),(r1,y0),(r1*.985,y1),(r0,y1)): V.append((sx+c*r,y,R+q*r))
        for i in range(n):
            for j in range(4): F.append((i*4+j,i*4+(j+1)%4,i*4+4+(j+1)%4,i*4+4+j))
        F+=[(0,1,2,3),(n*4+3,n*4+2,n*4+1,n*4)]
        mk('flare',V,F,ACC if ST else DARK,.012)
        for i in range(2,n,4):
            t=math.radians(-4+188*i/n); rr=(r0+r1)/2; cyl((sx+math.cos(t)*rr,y1-s*.01,R+math.sin(t)*rr),(sx+math.cos(t)*rr,y1+s*.014,R+math.sin(t)*rr),.017 if not ST else .026,METAL,n=10,ol=0)
# wheels
def wheel(x,s,steer):
    e=bpy.data.objects.new('w',None); col.objects.link(e); e.parent=CAR; e.location=(x,s*TR,R); e.rotation_euler=(0,0,steer)
    h=TW/2; ri=R*.60
    lathe([(-h*.92,ri),(-h,R*.72),(-h*.98,R*.88),(-h*.74,R*.965),(0,R*.975),(h*.74,R*.965),(h*.98,R*.88),(h,R*.72),(h*.92,ri),(h*.55,ri*.97),(-h*.55,ri*.97)],(0,0,0),(0,1,0),TIRE,72,0,e,.02,True)
    nt_=16 if ST else 30
    for i in range(nt_):
        for q in(-1,1):
            t=2*math.pi*(i+(.5 if q>0 else 0))/nt_; r=R*.975
            box((math.cos(t)*r,q*h*.50,math.sin(t)*r),(R*.07,h*.86,2*math.pi*R/nt_*.60),TIRE,(0,-t,0),.006,e,0)
    f=s*h
    lathe([(-h*.8,ri*.99),(h*.80,ri*.99),(h*.96,ri*1.02),(h*.96,ri*.90),(h*.5,ri*.84),(-h*.8,ri*.80)],(0,0,0),(0,s,0),RIM,56,0,e,0,True)
    cyl((0,f*.05,0),(0,f*.30,0),ri*.84,DARK,parent=e,ol=0)
    sp=5 if ST else 6
    for i in range(sp):
        t=2*math.pi*i/sp+.3; box((math.cos(t)*ri*.5,f*.62,math.sin(t)*ri*.5),(ri*.86,h*.26,ri*(.30 if ST else .22)),RIM,(0,-t,0),.012,e,.01)
    cyl((0,f*.4,0),(0,f*.86,0),ri*.30,METAL,ri*.24,parent=e)
    cyl((0,f*.86,0),(0,f*1.45,0),ri*.13,BONE,.004,parent=e)
    for i in range(5):
        t=2*math.pi*i/5; p=(math.cos(t)*ri*.42,0,math.sin(t)*ri*.42)
    return e
for s in(1,-1): wheel(AX,s,math.radians(-17)); wheel(-AX,s,0)
# cabin
zr=1.06*(1.05 if ST else 1); z0=Z(zr); z1=z0+(.40 if ST else .47); wb,wt=.80*k,(.60 if not ST else .70)
xb0,xb1,xt0,xt1=[v*SX for v in(-1.05,.82,-.72,.16)]
C=[(xb0,-wb,z0-.05),(xb1,-wb,z0-.05),(xb1,wb,z0-.05),(xb0,wb,z0-.05),(xt0,-wt,z1),(xt1,-wt,z1),(xt1,wt,z1),(xt0,wt,z1)]
mk('cab',C,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],BODY,.035,3)
wind=(C[1],C[2],C[6],C[5]); right=(C[0],C[1],C[5],C[4]); left=(C[2],C[3],C[7],C[6]); 
panel(wind,GLASS,(.08,.92,.16,.88)); panel(right,GLASS,(.12,.90,.18,.84)); panel(left,GLASS,(.10,.88,.18,.84))
for i in range(4): v=.24+i*.165; panel(wind,METAL,(.05,.95,v,v+.065),.012,.035,ol=.008)
for sd in(right,left):
    for u in(.30,.48,.66): panel(sd,METAL,(u,u+.05,.12,.90),.012,.03,ol=.008)
# hood: stripe, scoop, louvres
hz=lambda x: B[3][6]+(B[4][6]-B[3][6])*(x-B[3][0])/(B[4][0]-B[3][0])
hr=math.atan2(B[3][6]-B[4][6],B[4][0]-B[3][0])
xm=(B[3][0]+B[4][0])/2
for y in(-.42*k,.42*k): box((xm+.02,y,hz(xm)+.004),(1.05*SX,.15,.014),ACC,(0,hr,0),.004,ol=0)
sxx=1.22*SX; box((sxx,0,hz(sxx)+.09),(.66,.46,.24),METAL,(0,hr,0),.02,taper=.9)
box((sxx+.10,0,hz(sxx)+.27),(.44,.36,.16),DARK,(0,hr,0),.02)
for y in(-.11,0,.11): cyl((sxx+.30,y,hz(sxx)+.265),(sxx+.345,y,hz(sxx)+.262),.045,HOT if ST else METAL,n=20,ol=0)
for s in(1,-1):
    for i in range(4): cyl((sxx-.24+i*.15,s*.22,hz(sxx)+.08),(sxx-.28+i*.15,s*.40,hz(sxx)+.24),.034,BONE,n=16)
# front: grille, lights, ram plough
fx=B[-1][0]; fz=Z(.72)
box((fx-.02,0,fz),(.10,1.02*k,.26),DARK,(0,0,0),.01)
for i in range(9): box((fx+.045,(-.44+i*.11)*k,fz),(.03,.035,.24),METAL,bevel=.005,ol=0)
for s in(1,-1):
    for q,rr in((.62,.105),(.40,.0)):
        if rr: cyl((fx-.08,s*q*k,fz+.05),(fx+.05,s*q*k,fz+.05),rr*1.25*(1.15 if ST else 1),METAL); cyl((fx+.04,s*q*k,fz+.05),(fx+.062,s*q*k,fz+.05),rr*(1.15 if ST else 1),HEAD,ol=0)
px=fx+.30
for s in(1,-1):
    V=[(px+.16,0,Z(.24)),(px-.10,s*1.06*k,Z(.24)),(px-.16,s*1.06*k,Z(.62)),(px+.02,0,Z(.60)),(px+.10,0,Z(.24)),(px-.16,s*1.06*k,Z(.24)),(px-.22,s*1.06*k,Z(.62)),(px-.04,0,Z(.60))]
    mk('plow',V,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(3,2,6,7),(1,5,6,2),(0,3,7,4)],ACC if ST else METAL,.012)
    for i in range(4):
        y=s*(.16+i*.27)*k; t=abs(y)/(1.06*k); bx=px+.09-.24*t
        cyl((bx-.03,y,Z(.43)),(bx+(.36 if ST else .25),y,Z(.41)),.075 if ST else .048,BONE,.003,n=16)
    for i in range(3):
        y=s*(.29+i*.27)*k; t=abs(y)/(1.06*k); 
        if not ST: cyl((px+.075-.25*t,y,Z(.545)),(px+.105-.25*t,y,Z(.545)),.02,DARK,n=10)
    tube([(fx-.15,s*.45,Z(.52)),(px-.02,s*.45,Z(.48))],.045,DARK)
    tube([(fx-.02,s*.78*k,Z(.60)),(fx+.12,s*.78*k,Z(.94)),(fx+.12,s*.02,Z(.98))],.032,METAL)
# door armour + side pipes
for s in(1,-1):
    y=s*(.955*k); box((-.02,y,Z(.80)),(1.05*SX,.05,.36),METAL if ST else DARK,(0,0,0),.012)
    for xx in(-.44,-.15,.15,.44):
        for zz in(-.13,.13): cyl((xx*SX-.02,y,Z(.80)+zz),(xx*SX-.02,y+s*.045,Z(.80)+zz),.024 if ST else .016,BONE if ST else METAL,n=10,ol=0)
    for q in(0,1):
        zz=Z(.40)+q*.11; r=.052 if ST else .042
        tube([(.62*SX,s*.80*k,zz),(.54*SX,s*1.0*k,zz),(-.50*SX,s*1.0*k,zz),(-.62*SX,s*1.0*k,zz+.05)],r,BONE if not ST else METAL)
    # rear stacks
    for q in(0,1):
        x=(-1.22-q*.17)*SX; tube([(x,s*.56*k,z0-.05),(x,s*.56*k,z0+.42),(x-.11,s*.60*k,z0+.60)],.055,METAL)
        cyl((x-.108,s*.60*k,z0+.595),(x-.116,s*.602*k,z0+.61),.043,HOT,n=18,ol=0)
# roof turret
g=1.25 if ST else 1.0; tx=-.30*SX; tz=z1; _seen=set(bpy.data.objects)
cyl((tx,0,tz-.01),(tx,0,tz+.09*g),.25*g,DARK,.22*g,bevel=.01)
box((tx+.02,0,tz+.22*g),(.52*g,.34*g,.25*g),METAL,(0,-.03,0),.02,taper=.86)
box((tx-.14*g,.26*g,tz+.21*g),(.30*g,.18*g,.22*g),ACC,(0,0,0),.012)
for s in(1,-1):
    a=Vector((tx+.24*g,s*.085*g,tz+.235*g)); d=Vector((1,0,.03))
    cyl(a,a+d*.34*g,.055*g,DARK); cyl(a+d*.3*g,a+d*.92*g,.032*g,METAL); cyl(a+d*.88*g,a+d*1.04*g,.05*g,DARK); cyl(a+d*1.035*g,a+d*1.045*g,.028*g,HOT if ST else DARK,ol=0)
    for i in range(4): cyl(a+d*(.40+i*.10)*g,a+d*(.43+i*.10)*g,.045*g,DARK,ol=0)
TURRET=set(bpy.data.objects)-_seen; TURRET_BASE=Vector((tx,0,tz))      # turns on its own in the game
# light bar on roof edge
box((xt1-.06,0,z1+.05),(.09,wt*1.5,.09),DARK)
for i in range(4): y=(-.375+i*.25)*wt*1.5/1.0; cyl((xt1-.02,y,z1+.05),(xt1+.005,y,z1+.05),.036,NEON,n=18,ol=0)
# missile pod rear + spoiler
box((-1.72*SX,0,z0+.10),(.62*SX,1.0*k,.20),DARK)
for s in(1,-1):
    P=(-1.66*SX,s*.36*k,z0+.34); box(P,(.62,.34,.30),ACC if ST else METAL,(0,-.14,0),.015)
    for a in(-.075,.075):
        for b in(-.068,.068): 
            c=Vector((P[0]+.31,P[1]+a,P[2]+.044+b)); cyl(c-Vector((.03,0,0)),c+Vector((.012,0,.002)),.057,DARK,n=18,ol=0); cyl(c,c+Vector((.05,0,.007)),.04,TAIL if ST else BODY,.004,n=16,ol=0)
if ST: # under-glow
    box((0,0,Z(.36)),(2.2,1.2,.03),NEON,ol=0)
CAR.rotation_euler=(0,0,0)

# ---------- arena ----------
def sbox(c,s,m,r=0,b=.04): return box(c,s,m,(0,0,r),b,None,.03)
gm,nt,b=newmat('ground'); L=nt.links.new
if ST:
    v=nt.nodes.new('ShaderNodeTexVoronoi'); tc=nt.nodes.new('ShaderNodeTexCoord'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=.55; L(tc.outputs['Object'],v.inputs['Vector'])
    crack=ramp(nt,v.outputs[0],.012,.02,hexc('221a3e'),hexc('4b3f78')); pat=ramp(nt,noise(nt,.7,1,.3),.49,.51,(.78,.78,.86,1),(1,1,1,1))
    L(mix(nt,1.0,crack,pat,'MULTIPLY'),b.inputs['Base Color']); b.inputs['Roughness'].default_value=.6; b.inputs['Specular IOR Level'].default_value=.25
else:
    n1=noise(nt,.55,8,.55); n2=noise(nt,60,6,.8); n3=noise(nt,3,10,.7)
    wet=ramp(nt,n1,.50,.57,(1,1,1,1),(0,0,0,1))
    asp=mix(nt,n3,hexc('34312e'),hexc('5b554d')); asp=mix(nt,ramp(nt,n2,.35,.7),mix(nt,.55,asp,hexc('151413')),asp)
    L(mix(nt,wet,asp,mix(nt,.72,asp,hexc('0b0a09'))),b.inputs['Base Color']); L(mix(nt,wet,(.88,.88,.88,1),(.05,.05,.05,1)),b.inputs['Roughness'])
    bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Distance'].default_value=.02; L(mix(nt,wet,(.55,.55,.55,1),(.0,.0,.0,1)),bp.inputs['Strength']); L(mix(nt,.35,n2,n3),bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
S=60; mk('ground',[(-S,-S,0),(S,-S,0),(S,S,0),(-S,S,0)],[(0,1,2,3)],gm,0,1,None,0)
pt=emis('hz','ffcf30',.55) if ST else paint('line','8f7a35','',0,.8,0,rust=.9)
for i in range(7): box((-4.4+i*1.25,2.55,.004),(.75,.16,.006),pt,(0,0,.35),0,None,0)
def barrier(x,y,r):
    pr=[(-.32,0),(-.32,.12),(-.13,.42),(-.10,.95),(.10,.95),(.13,.42),(.32,.12),(.32,0)]; V=[];c,s=math.cos(r),math.sin(r)
    for l in(-1.1,1.1):
        for a,z in pr: V.append((x+l*c-a*s,y+l*s+a*c,z))
    n=8; mk('bar',V,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))],CONC,.03,2,None,.025)
for x,y,r in((-5.2,1.9,.35),(-3.4,3.7,.12),(-1.0,4.1,.02),(1.4,4.2,-.05),(-6.6,-.6,1.2)): barrier(x,y,r)
def cont(x,y,z,r,m):
    e=bpy.data.objects.new('c',None); col.objects.link(e); e.location=(x,y,z); e.rotation_euler=(0,0,r)
    box((0,0,1.25),(6,2.4,2.5),m,parent=e,ol=.03)
    n=12 if ST else 26
    for i in range(n):
        for s in(1,-1): box((-2.8+5.6*i/(n-1),s*1.2,1.25),(5.6/n*.52,.12,2.2),m,parent=e,bevel=.015,ol=0)
    for s in(-1,1):
        for q in range(4): box((s*3.0,-.86+q*.57,1.25),(.1,.36,2.2),m,parent=e,ol=0)
cont(-14.5,3.4,0,1.15,BOX2); cont(-14.3,3.8,2.55,1.3,BOX1); cont(-.6,13.2,0,-.10,BOX1); cont(-8.5,14.5,0,.35,BOX3); cont(6,15,0,.1,BOX2)
# towers with flood lights
def tower(x,y,h,ax,ay):
    for a,bb in((-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)): cyl((x+a,y+bb,0),(x+a*.6,y+bb*.6,h),.06,DARK,parent=None,n=8)
    for i in range(int(h/1.2)):
        z=i*1.2; q=.5-.2*z/h; tube([(x-q,y-q,z),(x+q,y-q,z+1.2)],.03,DARK,None); tube([(x+q,y-q,z),(x+q,y+q,z+1.2)],.03,DARK,None)
    d=Vector((ax-x,ay-y,-h)).normalized(); rz=math.atan2(d.y,d.x)
    for j in(-1,0,1):
        p=Vector((x,y,h+.3))+Vector((-math.sin(rz),math.cos(rz),0))*j*.7
        box(p,(.3,.6,.45),DARK,(0,.35,rz),.02,None,.02); box(p+d*.17,(.02,.48,.34),NEON if ST else HEAD,(0,.35,rz),0,None,0)
tower(-25,17,5.2,0,0); tower(-15.7,26,5.0,0,0)
# skyline
for i in range(26):
    a=math.radians(62+i*5.2); d=46+random.random()*10; h=random.choice([3,5,7,9,12])*(1.1 if ST else 1)
    sm=paint('sky%d'%i,'3b2a66' if i%2 else '4d3180','7a4fb0') if ST else CONC
    box((math.cos(a)*d,math.sin(a)*d,h/2),(4+random.random()*3,4,h),sm,(0,0,a),.02,None,0)
# barrels & tyres
for x,y in((-4.7,-.75),(-5.35,-.1)):
    lathe([(0,.29),(.28,.29),(.30,.31),(.32,.29),(.58,.29),(.60,.31),(.62,.29),(.90,.29)],(x,y,0),(0,0,1),ACC if x<-5 else BOX2,36,0,None,.02)
for i in range(3): lathe([(-.12,.28),(-.14,.36),(-.10,.44),(0,.46),(.10,.44),(.14,.36),(.12,.28)],(3.0+.05*i,3.5,.14+i*.27),(0,0,1),TIRE,40,0,None,.02,True)
# fire
def flame(x,y,z,s):
    for rr,hh,c,e_ in((.24,.95,'ff4a12',3.2),(.16,.66,'ff9a1f',4.5),(.09,.40,'ffe27a',6)):
        lathe([(0,rr*.7*s),(hh*.18*s,rr*s),(hh*.5*s,rr*.62*s),(hh*.8*s,rr*.22*s),(hh*s,.004)],(x,y-(.24-rr)*1.1*s,z),(.08,0,1),emis('f',c,e_),14,0,None,0)
def light(t,loc,e,c,size=1,tgt=(0,0,.7),ang=None):
    l=bpy.data.lights.new('l',t); l.energy=e; l.color=hexc(c)[:3]; o=bpy.data.objects.new('l',l); col.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    if t=='AREA': l.size=size
    elif t=='SUN': l.angle=size
    else: l.shadow_soft_size=size
    return o
if ST: flame(-4.7,-.75,.85,1.1)
# ---------- light / world / camera ----------
w=bpy.data.worlds.new('w'); w.use_nodes=True; sc.world=w; nt=w.node_tree; bg=nt.nodes['Background']
if ST:
    tc=nt.nodes.new('ShaderNodeTexCoord'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'],s.inputs[0])
    r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=0.0; e[0].color=hexc('ff8a3c'); e[1].position=.62; e[1].color=hexc('1a1440')
    for p,c in((.10,'f0457a'),(.26,'7a2f9c')): q=e.new(p); q.color=hexc(c)
    nt.links.new(s.outputs['Z'],r.inputs[0]); nt.links.new(r.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.75
    light('SUN',(6,-7,7),3.4,'ffe0b8',.02); light('AREA',(-4.5,4,3.2),420,'ff3d8b',2.5); light('AREA',(3,5,3),260,'27c8ff',2.5); light('POINT',(-4.5,-.95,1.7),110,'ff7a20',.2)
else:
    sk=nt.nodes.new('ShaderNodeTexSky'); sk.sky_type='MULTIPLE_SCATTERING'; sk.sun_disc=False; sk.sun_elevation=math.radians(7); sk.sun_rotation=math.radians(200); sk.aerosol_density=2.5
    nt.links.new(sk.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.30
    light('SUN',(-7,7.5,3.0),3.2,'ffc48a',.03); light('AREA',(4,-7,4.5),620,'dfe6ff',4); light('AREA',(-3,-6,2.4),220,'ffd0a0',3)
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); col.objects.link(co); sc.camera=co
co.location=(6.1,-4.9,1.45); tgt=Vector((.10,.10,.86 if not ST else .98)); co.rotation_euler=(tgt-co.location).to_track_quat('-Z','Y').to_euler(); cam.lens=46
if not ST: cam.dof.use_dof=True; cam.dof.focus_distance=(Vector((1.4,-.7,.8))-co.location).length; cam.dof.aperture_fstop=3.2
sc.render.engine='CYCLES'; cy=sc.cycles; cy.samples=SPP; cy.use_denoising=True; cy.denoiser='OPENIMAGEDENOISE'; cy.max_bounces=6; cy.use_adaptive_sampling=True; cy.adaptive_threshold=.02
cy.sample_clamp_indirect=6; cy.caustics_reflective=False; cy.caustics_refractive=False; cy.transparent_max_bounces=12
sc.view_settings.view_transform='Standard' if ST else 'AgX'
if not ST:
    try: sc.view_settings.look='AgX - Medium High Contrast'
    except Exception as x: print(x)
sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.filepath=OUT; sc.render.image_settings.file_format='PNG'
bpy.ops.render.render(write_still=True)
