exec(open(HERE + '/loader.py').read())
from mathutils import noise as mn, Euler
import bmesh, subprocess
FNT=bpy.data.fonts.load(subprocess.run("fc-match -f '%{file}' 'sans:bold'",shell=True,capture_output=True,text=True).stdout)
def flat(n,c,rough=.6,worn=0):
    m,nt,b=newmat(n); b.inputs['Base Color'].default_value=hexc(c); b.inputs['Roughness'].default_value=rough
    if worn: nt.links.new(ramp(nt,noise(nt,9,8,.7),.40+worn*.1,.44+worn*.1),b.inputs['Alpha'])
    return m
WHT=flat('wht','f3ecdc',worn=.2); BLK=flat('blk','17121f'); YEL=flat('yel','ffc526',worn=.15); REDD=flat('rdd','e0322f',worn=.15); INK=flat('ink','1d1730',worn=.1)
STEEL=paint('steel','6d7699','d5deff',rust=.8); CRN=paint('crn','e39a22','ffe39a',rust=.7); RUB=flat('rub','221d2e',.85); WOOD=paint('wood','a8713f','e8bd86',rust=.15); CNC=paint('cnc','8a7bab','cfc2ee',rust=.35)
LAMP=emis('lamp','ffe9b0',9); REDL=emis('redl','ff2a3a',8); CYN=emis('cyn','35e2ff',6); PNK=emis('pnk','ff5fb0',4)
def E_(loc,rz=0,name='e',parent=None):
    e=bpy.data.objects.new(name,None); col.objects.link(e); e.location=loc; e.rotation_euler=(0,0,rz); e.parent=parent; return e
def text(t,loc,size,mat,rot,par,align='CENTER',ext=.004):
    c=bpy.data.curves.new('t','FONT'); c.body=t; c.size=size; c.font=FNT; c.align_x=align; c.align_y='CENTER'; c.extrude=ext; c.materials.append(mat)
    o=bpy.data.objects.new('t',c); col.objects.link(o); o.location=loc; o.rotation_euler=rot; o.parent=par; return o
def b_(p,c,s,m,rot=(0,0,0),bev=.012,ol=.012,tp=1): return box(c,s,m,rot,bev,p,ol,tp)
def c_(p,a,b,r,m,r2=None,n=14,ol=.008,bev=0): return cyl(a,b,r,m,r2,n,bev,p,ol)
def chev(p,x0,x1,z0,z1,y,ax,m1,m2,n=8):          # garis peringatan miring pada bidang
    w=(x1-x0)/n
    for i in range(n):
        a=x0+i*w; sh=(z1-z0)*.5; q=[(a,z0),(a+w*.5,z0),(min(a+w*.5+sh,x1+0),z1),(min(a+sh,x1),z1)]
        V=[(u,y,z) if ax=='y' else (y,u,z) for u,z in q]; mk('ch',V,[(0,1,2,3)],m1,0,1,p,0)
NAMES=['SUNSET LINE','IRONWAVE','DOCK 7','KRAKEN CO','RED TIDE','NOVA FREIGHT']
def container(x,y,z,yaw,m,k=0,doors=True):
    p=E_((x,y,z),yaw,'cont'); Lx,Wy,Hz=6.0,2.44,2.6; fr=m
    b_(p,(0,0,1.32),(5.86,2.30,2.36),m,bev=.01,ol=0)
    n=30
    for i in range(n):                              # gelombang dinding
        u=-2.78+5.56*i/(n-1)
        for s in(1,-1): b_(p,(u,s*1.165,1.32),(.105,.075,2.18),m,bev=.02,ol=0,tp=1)
    for i in range(14): b_(p,(-2.7+5.4*i/13,0,2.515),(.16,2.2,.05),m,bev=.015,ol=0)
    for s in(1,-1):                                 # rangka
        b_(p,(0,s*1.17,.10),(5.9,.13,.20),fr,ol=.014); b_(p,(0,s*1.17,2.53),(5.9,.13,.15),fr,ol=.014)
        for u in(-2.93,2.93): b_(p,(u,s*1.15,1.3),(.16,.17,2.45),fr,ol=.014)
        for u in(-.9,.9): b_(p,(u,s*1.245,.10),(.42,.02,.10),BLK,ol=0)
    for u in(-2.93,2.93):
        b_(p,(u,0,.10),(.14,2.3,.20),fr,ol=.014); b_(p,(u,0,2.53),(.14,2.3,.15),fr,ol=.014)
        for s in(1,-1):
            for h in(.09,2.55):                      # siku pengunci
                b_(p,(u,s*1.15,h),(.24,.24,.19),STEEL,bev=.02,ol=.012)
                b_(p,(u+(.121 if u>0 else -.121),s*1.15,h),(.01,.12,.08),BLK,ol=0); b_(p,(u,s*1.271,h),(.12,.01,.08),BLK,ol=0)
    for e in(-1,1):                                 # pintu
        u=e*2.985
        for s in(1,-1):
            b_(p,(u,s*.55,1.32),(.05,1.04,2.2),fr,bev=.015,ol=.008)
            for h in(.62,1.32,2.02): b_(p,(u+e*.03,s*.55,h),(.03,.92,.44),m,bev=.02,ol=0)
            for q in(.26,.82):
                c_(p,(u+e*.085,s*q,.25),(u+e*.085,s*q,2.42),.026,STEEL)
                for h in(.32,.95,1.7,2.34): b_(p,(u+e*.08,s*q,h),(.07,.12,.07),STEEL,ol=0)
                b_(p,(u+e*.115,s*(q-.12 if q<.5 else q-.14),1.08),(.03,.30,.05),STEEL,ol=.006)
            for h in(.35,1.0,1.65,2.3): b_(p,(u+e*.045,s*1.07,h),(.06,.10,.13),STEEL,ol=0)
        r_=(math.pi/2,0,e*math.pi/2)
        text(f'RB {2047+k*131}',(u+e*.062,e*.54,2.02),.17,WHT,r_,p); text('MAX 30480 KG',(u+e*.062,e*.54,1.80),.085,WHT,r_,p); text('TARE 2200 KG',(u+e*.062,e*.54,1.68),.085,WHT,r_,p)
        b_(p,(u+e*.06,-e*.54,1.92),(.006,.30,.30),YEL,(math.pi/4,0,0),0,0); text('!',(u+e*.07,-e*.54,1.92),.26,BLK,r_,p)
    for s in(1,-1):
        r_=(math.pi/2,0,0 if s<0 else math.pi)
        text(NAMES[k%6],(s*.3*-1,s*1.215,1.55),.62,WHT,r_,p); text(f'RB {2047+k*131} 0',(-s*2.1*-1,s*1.215,2.2),.20,WHT,r_,p); b_(p,(0,s*1.212,1.12),(3.6,.006,.06),WHT,ol=0)
    return p
def barrier2(x,y,yaw,k=0):
    p=E_((x,y,0),yaw); pr=[(-.33,0),(-.33,.10),(-.15,.36),(-.11,.92),(.11,.92),(.15,.36),(.33,.10),(.33,0)]; n=8
    V=[(l,a,z) for l in(-1.1,1.1) for a,z in pr]; mk('bar',V,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))],CNC,.022,2,p,.016)
    for s in(1,-1):
        b_(p,(0,s*.135,.66),(1.9,.03,.24),WHT,(s*.07,0,0),.006,.008)
        for i in range(5): mk('r',[(-.95+i*.4,s*.156,.55),(-.78+i*.4,s*.156,.55),(-.62+i*.4,s*.150,.77),(-.79+i*.4,s*.150,.77)],[(0,1,2,3)],REDD,0,1,p,0)
        for u in(-1.0,1.0): c_(p,(u,s*.13,.84),(u,s*.17,.84),.055,emis('rf','ffb52a',2.5),n=16,ol=0)
        for u in(-.55,.55): b_(p,(u,s*.31,.07),(.34,.06,.10),BLK,ol=0)
    for u in(-.6,.6): b_(p,(u,0,.94),(.10,.05,.10),STEEL,ol=.006)
    for u in(-1.12,1.12): c_(p,(u,0,.2),(u,0,.8),.035,STEEL)
def barrel2(x,y,m,lab='!',yaw=0,tilt=None):
    p=E_((x,y,0),yaw)
    if tilt: p.rotation_euler=(math.pi/2,0,yaw); p.location.z=.31
    lathe([(0,.28),(.015,.305),(.04,.305),(.055,.285),(.27,.285),(.285,.31),(.315,.31),(.33,.285),(.57,.285),(.585,.31),(.615,.31),(.63,.285),(.85,.285),(.865,.305),(.89,.305),(.90,.285),(.90,.26),(.875,.255)],(0,0,0),(0,0,1),m,48,0,p,.012)
    c_(p,(.13,.05,.87),(.13,.05,.905),.045,STEEL); c_(p,(-.14,-.04,.87),(-.14,-.04,.895),.028,STEEL)
    for a in(-1.57,.6):
        d=Vector((math.cos(a),math.sin(a),0)); o=d*.289+Vector((0,0,.45)); r_=(math.pi/2,0,a+math.pi/2)
        q=box(o,(.22,.22,.006),YEL,(0,0,0),0,p,0); q.data.transform(Matrix.Translation(-o)); q.data.transform(Euler((0,0,math.pi/4)).to_matrix().to_4x4()); q.data.transform(Euler(r_).to_matrix().to_4x4()); q.data.transform(Matrix.Translation(o))
        text(lab,o+d*.008,.18,BLK,r_,p)
def tyres(x,y,n=3,yaw=0):
    for i in range(n):
        p=E_((x+.05*math.sin(i*2.1),y+.05*math.cos(i*1.7),.15+i*.27),yaw+i)
        lathe([(-.10,.24),(-.13,.28),(-.135,.36),(-.10,.43),(-.05,.455),(.05,.455),(.10,.43),(.135,.36),(.13,.28),(.10,.24)],(0,0,0),(0,0,1),RUB,44,0,p,.012,True)
        for j in range(22): t=2*math.pi*j/22; b_(p,(math.cos(t)*.455,math.sin(t)*.455,0),(.03,.075,.17),RUB,(0,0,t+.25*(j%2)),.006,0)
        lathe([(-.137,.30),(-.139,.325),(-.137,.33)],(0,0,0),(0,0,1),STEEL,40,0,p,0); lathe([(.136,.30),(.139,.31),(.136,.32)],(0,0,0),(0,0,1),STEEL,40,0,p,0)
def crate(x,y,z,yaw,s=1.0,lab='FRAGILE'):
    p=E_((x,y,z),yaw); h=s/2; b_(p,(0,0,h),(s*.92,)*3,WOOD,bev=.01,ol=0)
    for e in(-1,1):
        for q in range(5):
            u=(-.4+q*.2)*s; b_(p,(u,e*h*.94,h),(.18*s,.035,s*.86),WOOD,bev=.008,ol=0); b_(p,(e*h*.94,u,h),(.035,.18*s,s*.86),WOOD,bev=.008,ol=0)
        for z_ in(.07*s,.93*s): b_(p,(0,e*h*.99,z_),(s,.05,.13*s),WOOD,ol=.012); b_(p,(e*h*.99,0,z_),(.05,s,.13*s),WOOD,ol=.012)
        for u in(-1,1): b_(p,(u*h*.93,e*h*1.0,h),(.13*s,.05,s*.76),WOOD,ol=.01); b_(p,(e*h*1.0,u*h*.93,h),(.05,.13*s,s*.76),WOOD,ol=.01)
        b_(p,(0,e*h*.985,h),(.11*s,.03,s*1.0),WOOD,(0,math.pi/4,0),.008,.008)
        for u in(-1,1):
            for z_ in(.07*s,.93*s): c_(p,(u*h*.93,e*h*.99,z_),(u*h*.93,e*h*1.07,z_),.02*s,STEEL,n=8,ol=0)
    for q in range(5): b_(p,((-.4+q*.2)*s,0,s*.965),(.18*s,s*.92,.03),WOOD,bev=.008,ol=0)
    text(lab,(0,-h*1.055,h*.62),.13*s,INK,(math.pi/2,0,0),p)
def pallet(x,y,yaw):
    p=E_((x,y,0),yaw)
    for i in range(6): b_(p,(-.5+i*.2,0,.135),(.15,1.0,.03),WOOD,bev=.006,ol=.008)
    for s in(-.44,0,.44): b_(p,(0,s,.07),(1.15,.10,.09),WOOD,ol=.008)
def ramp2(x,y,yaw,L=7,Wd=4.6,h=2.2):
    p=E_((x,y,0),yaw); a=math.atan2(h,L); D=math.hypot(L,h)
    q=E_((0,0,.03),0,'pl',p); q.rotation_euler=(0,-a,0)
    b_(q,(D/2,0,-.05),(D,Wd,.09),STEEL,bev=.015,ol=.018)
    n=int(D/.38)
    for i in range(1,n): b_(q,(i*.38,0,.006),(.07,Wd*.80,.022),STEEL,bev=.008,ol=0)
    for s in(1,-1):
        b_(q,(D/2,s*(Wd/2-.10),.015),(D,.24,.025),YEL,ol=0)
        for i in range(int(D/.55)): mk('c',[(i*.55,s*(Wd/2-.22),.031),(i*.55+.26,s*(Wd/2-.22),.031),(i*.55+.44,s*(Wd/2+.02),.031),(i*.55+.18,s*(Wd/2+.02),.031)],[(0,1,2,3)],BLK,0,1,q,0)
        for i in range(9): c_(q,(.3+i*(D-.6)/8,s*(Wd/2-.32),0),(.3+i*(D-.6)/8,s*(Wd/2-.32),.035),.03,CRN,n=8,ol=0)
        b_(p,(L/2,s*(Wd/2-.06),.06),(L,.12,.12),CRN,ol=.012)
        for i in range(1,5):
            u=L*i/4; z_=h*i/4; b_(p,(u-.06,s*(Wd/2-.06),z_/2),(.12,.12,max(.05,z_-.08)),CRN,ol=.012)
            if i>1:
                A_=Vector((L*(i-1)/4,s*(Wd/2-.06),.1)); B_=Vector((u-.05,s*(Wd/2-.06),z_-.14)); c_(p,A_,B_,.045,CRN)
    b_(p,(L-.03,0,h/2-.05),(.05,Wd-.2,h-.2),STEEL,bev=.01,ol=.012)
    for i in range(6): mk('c',[(L+.001,-Wd/2+.2+i*.72,h*.30),(L+.001,-Wd/2+.52+i*.72,h*.30),(L+.001,-Wd/2+.84+i*.72,h*.62),(L+.001,-Wd/2+.52+i*.72,h*.62)],[(0,1,2,3)],YEL,0,1,p,0)
def missile(p,o,sc=1,rz=.6,tilt=.5):
    e=E_(o,rz,'ms',p); e.rotation_euler=(0,tilt,rz); e.scale=(sc,)*3
    lathe([(-.42,.09),(-.40,.12),(.22,.12),(.34,.10),(.46,.055),(.52,.004)],(0,0,0),(0,0,1),WHT_,36,0,e,.012); lathe([(.215,.124),(.34,.104),(.46,.059),(.525,.006)],(0,0,0),(0,0,1),PNKP,36,0,e,.0)
    for z_ in(-.05,-.30): lathe([(0,.123),(.05,.123)],(0,0,z_),(0,0,1),PNKP,36,0,e,0)
    for i in range(4):
        t=i*math.pi/2; d=Vector((math.cos(t),math.sin(t),0)); 
        mk('fin',[d*.11+Vector((0,0,-.40)),d*.30+Vector((0,0,-.48)),d*.30+Vector((0,0,-.32)),d*.11+Vector((0,0,-.12))]+[v+d.cross(Vector((0,0,1)))*.025 for v in(d*.11+Vector((0,0,-.40)),d*.30+Vector((0,0,-.48)),d*.30+Vector((0,0,-.32)),d*.11+Vector((0,0,-.12)))],[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],PNKP,.006,1,e,.01)
    c_(e,(0,0,-.47),(0,0,-.41),.07,BLK)
WHT_=paint('whp','ece8f4','ffffff',rust=.1); PNKP=paint('pkp','f0418f','ffc0e0',rust=.05)
def beam(nm,c,k):
    m,nt,b=newmat(nm); nt.nodes.clear(); o=N(nt,'ShaderNodeOutputMaterial'); mx=N(nt,'ShaderNodeMixShader'); tr=N(nt,'ShaderNodeBsdfTransparent'); em=N(nt,'ShaderNodeEmission'); em.inputs[0].default_value=hexc(c); em.inputs[1].default_value=k
    g=N(nt,'ShaderNodeNewGeometry'); s=N(nt,'ShaderNodeSeparateXYZ'); nt.links.new(g.outputs['Position'],s.inputs[0]); r=ramp(nt,s.outputs['Z'],.05,1.7,(.34,.34,.34,1),(0,0,0,1)); nt.links.new(r,mx.inputs[0]); nt.links.new(tr.outputs[0],mx.inputs[1]); nt.links.new(em.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],o.inputs[0]); return m
BM=beam('bm','ff6fc0',2.2)
def pickup(x,y):
    p=E_((x,y,0))
    lathe([(0,.86),(.06,.86),(.10,.78),(.10,.60),(.07,.58)],(0,0,0),(0,0,1),STEEL,48,0,p,.014); lathe([(.101,.75),(.106,.75),(.106,.66),(.101,.66)],(0,0,0),(0,0,1),PNK,48,0,p,0,True)
    for i in range(6): t=i*math.pi/3; b_(p,(math.cos(t)*.86,math.sin(t)*.86,.05),(.14,.20,.10),CRN,(0,0,t),.012,.01)
    lathe([(.1,.58),(1.75,.80)],(0,0,0),(0,0,1),BM,48,0,p,0)
    missile(p,(0,0,1.12),1.25,.9,.42)
def puff(o,r,mat,seed,amp=.32,sub=4,ol=0,sq=1):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1)
    for v in bm.verts:
        n=v.co.normalized(); d=1+amp*(abs(mn.noise(n*2.1+Vector((seed,0,0))))*1.5+.45*abs(mn.noise(n*5+Vector((0,seed,0))))-.3); v.co=n*d*r; v.co.z*=sq
    me=bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free(); ob=bpy.data.objects.new('p',me); col.objects.link(ob); me.materials.append(mat); ob.location=o
    for f in me.polygons: f.use_smooth=True
    if ol: me.materials.append(OL); s=ob.modifiers.new('ol','SOLIDIFY'); s.thickness=ol; s.offset=1; s.use_flip_normals=True; s.material_offset=1; s.use_rim=False
    return ob
def firem():
    m,nt,b=newmat('fire'); nt.nodes.clear(); o=N(nt,'ShaderNodeOutputMaterial'); em=N(nt,'ShaderNodeEmission'); lw=N(nt,'ShaderNodeLayerWeight'); lw.inputs[0].default_value=.42
    r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=0; e[0].color=hexc('fff3b0'); e[1].position=.95; e[1].color=hexc('a8210e')
    for p,c in((.22,'ffc93a'),(.45,'ff8a1c'),(.70,'f2481a')): q=e.new(p); q.color=hexc(c)
    nt.links.new(lw.outputs['Facing'],r.inputs[0]); nt.links.new(r.outputs[0],em.inputs[0]); em.inputs[1].default_value=1.35; nt.links.new(em.outputs[0],o.inputs[0]); return m
def groundmat():
    m,nt,b=newmat('gnd'); L=nt.links.new
    tc=nt.nodes.new('ShaderNodeTexCoord'); br=nt.nodes.new('ShaderNodeTexBrick'); br.offset=0; br.inputs['Scale'].default_value=1; br.inputs['Brick Width'].default_value=3.6; br.inputs['Row Height'].default_value=3.6; br.inputs['Mortar Size'].default_value=.035; br.inputs['Mortar Smooth'].default_value=.1; br.inputs['Bias'].default_value=0
    br.inputs['Color1'].default_value=hexc('5a4a86'); br.inputs['Color2'].default_value=hexc('70609c'); br.inputs['Mortar'].default_value=hexc('1c1633'); L(tc.outputs['Object'],br.inputs['Vector'])
    cc=br.outputs['Color']
    cc=mix(nt,1.0,cc,ramp(nt,noise(nt,.55,4,.5),.44,.52,(.72,.72,.80,1),(1.05,1.05,1.05,1)),'MULTIPLY')
    cc=mix(nt,1.0,cc,ramp(nt,noise(nt,4.5,6,.65),.40,.46,(.82,.82,.86,1),(1,1,1,1)),'MULTIPLY')
    cc=mix(nt,1.0,cc,ramp(nt,noise(nt,34,3,.7),.36,.44,(.78,.78,.82,1),(1,1,1,1)),'MULTIPLY')     # kerikil
    v=nt.nodes.new('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=.62
    mp=nt.nodes.new('ShaderNodeMixRGB') if False else None
    nv=nt.nodes.new('ShaderNodeTexNoise'); nv.inputs['Scale'].default_value=2.2; nv.inputs['Detail'].default_value=5; L(tc.outputs['Object'],nv.inputs['Vector'])
    va=nt.nodes.new('ShaderNodeVectorMath'); va.operation='MULTIPLY_ADD'; va.inputs[1].default_value=(.55,)*3; L(nv.outputs['Color'],va.inputs[0]); L(tc.outputs['Object'],va.inputs[2]); L(va.outputs[0],v.inputs['Vector'])
    cr=mix(nt,1.0,ramp(nt,v.outputs[0],.006,.013,(1,1,1,1),(0,0,0,1)),ramp(nt,noise(nt,.35,2,.5),.50,.56),'MULTIPLY')
    cc=mix(nt,cr,cc,hexc('1c1633'))
    cc=mix(nt,mix(nt,1.0,ramp(nt,noise(nt,.8,7,.6),.62,.67),(.7,.7,.7,1),'MULTIPLY'),cc,hexc('241c3c'))          # noda oli
    pud=ramp(nt,noise(nt,.42,3,.45),.585,.60); cc=mix(nt,mix(nt,1.0,pud,(.75,)*3+(1,),'MULTIPLY'),cc,hexc('2a2352'))
    L(cc,b.inputs['Base Color']); L(mix(nt,pud,ramp(nt,noise(nt,7,5,.6),.3,.7,(.5,.5,.5,1),(.8,.8,.8,1)),(.05,.05,.05,1)),b.inputs['Roughness']); b.inputs['Specular IOR Level'].default_value=.5
    bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Distance'].default_value=.03; L(mix(nt,ramp(nt,noise(nt,.42,3,.45),.54,.585),(.5,.5,.5,1),(0,0,0,1)),bp.inputs['Strength']); L(mix(nt,.4,noise(nt,30,5,.7),br.outputs['Color']),bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal']); return m
def skid(pts,w=.24):
    m=bpy.data.materials.get('skid')
    if not m:
        m,nt,b=newmat('skid'); b.inputs['Base Color'].default_value=hexc('120d1e'); b.inputs['Roughness'].default_value=.8; nt.links.new(mix(nt,1.0,ramp(nt,noise(nt,5,6,.7),.35,.6),(.8,.8,.8,1),'MULTIPLY'),b.inputs['Alpha'])
    for off in(-.62,.62):
        V=[]
        for i,(x,y) in enumerate(pts):
            a=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(0,i-1)]); n=Vector((-a.y,a.x)).normalized()
            for s in(-1,1): q=Vector((x,y))+n*(off+s*w/2); V.append((q.x,q.y,.007))
        mk('sk',V,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(pts)-1)],m,0,1,None,0)
def curvepts(a,b,c,n=16): return [tuple((Vector(a)*(1-t)**2+Vector(b)*2*t*(1-t)+Vector(c)*t*t)[:2]) for t in [i/n for i in range(n+1)]]
def winmat(c,on):
    m,nt,b=newmat('win'); L=nt.links.new; tc=nt.nodes.new('ShaderNodeTexCoord'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'],s.inputs[0]); cb=nt.nodes.new('ShaderNodeCombineXYZ'); L(s.outputs['X'],cb.inputs[0]); L(s.outputs['Z'],cb.inputs[1])
    br=nt.nodes.new('ShaderNodeTexBrick'); br.offset=0; br.inputs['Scale'].default_value=1; br.inputs['Brick Width'].default_value=1.5; br.inputs['Row Height'].default_value=1.7; br.inputs['Mortar Size'].default_value=.36; br.inputs['Mortar Smooth'].default_value=0
    br.inputs['Color1'].default_value=(0,0,0,1); br.inputs['Color2'].default_value=(1,1,1,1); br.inputs['Mortar'].default_value=(0,0,0,1); L(cb.outputs[0],br.inputs['Vector'])
    base=mix(nt,br.outputs['Fac'],hexc('231640'),hexc(c)); L(base,b.inputs['Base Color']); lit=ramp(nt,br.outputs['Color'],.72,.73); L(mix(nt,1.0,lit,hexc(on),'MULTIPLY'),b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=1.5; b.inputs['Roughness'].default_value=.6; return m
def lamp(x,y,yaw,h=6.2):
    p=E_((x,y,0),yaw); b_(p,(0,0,.22),(.5,.5,.44),CNC,ol=.014,tp=.8); c_(p,(0,0,.4),(0,0,h),.075,STEEL,.055); tube([(0,0,h-.05),(.5,0,h+.22),(1.3,0,h+.25)],.045,STEEL,p); b_(p,(1.55,0,h+.24),(.75,.30,.13),STEEL,ol=.012); b_(p,(1.55,0,h+.165),(.62,.22,.02),LAMP,ol=0)
    for z_ in(1.2,1.5): c_(p,(0,0,z_),(0,0,z_+.12),.082,YEL,n=20,ol=0)
    b_(p,(.10,0,1.9),(.12,.26,.36),STEEL,ol=.01)
