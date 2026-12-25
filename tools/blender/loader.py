# memuat helper, material, dan mobil BARA dari car.py
src=open(HERE + '/base.py').read()
A,rest=src.split('# ---------- car ----------'); B,C=rest.split('# ---------- arena ----------')
A=A.replace("if ST:\n    BODY=paint(","exec(open(HERE + '/paint.py').read(),globals())\nif ST:\n    BODY=paint(",1)
B=B.replace('((.62,.105),(.40,.0))','((.50,.105),(.40,.0))').replace('(.10,1.02*k,.26),DARK','(.10,.74*k,.26),DARK').replace('(-.44+i*.11)*k','(-.31+i*.0775)*k')
exec(A,globals())
exec(B[B.index('def wheel'):B.index('for s in(1,-1): wheel(AX')],globals())
def pack(before,name):
    e=bpy.data.objects.new(name,None); col.objects.link(e)
    for o in list(bpy.data.objects):
        if o in before or o is e: continue
        if o.parent is None or o.parent is CAR: o.parent=e
    return e
def arches(ob,x,inner):
    for q in(1,-1):
        me=lathe([(inner,R*1.14),(2.4,R*1.14)],(x,0,R),(0,q,0),DARK,48,0,None,0); me.hide_render=True
        m=ob.modifiers.new('b','BOOLEAN'); m.operation='DIFFERENCE'; m.object=me; m.solver='EXACT'; ob.modifiers.move(len(ob.modifiers)-1,0)
def flares(x,mat,t0=-4,t1=184,th=.13,n=26,w0=.45,w1=.42):
    for s in(1,-1):
        V=[];F=[]; r0,r1=R*1.13,R*1.13+th; y0,y1=s*(TR-TW*w0),s*(TR+TW*w1)
        for i in range(n+1):
            t=math.radians(t0+(t1-t0)*i/n); c,q=math.cos(t),math.sin(t)
            for r,y in((r0,y0),(r1,y0),(r1*.985,y1),(r0,y1)): V.append((x+c*r,y,R+q*r))
        for i in range(n):
            for j in range(4): F.append((i*4+j,i*4+(j+1)%4,i*4+4+(j+1)%4,i*4+4+j))
        F+=[(0,1,2,3),(n*4+3,n*4+2,n*4+1,n*4)]; mk('flare',V,F,mat,.012)
def frustum(xb0,xb1,xt0,xt1,wb,wt,z0,z1,mat,bev=.035):
    P=[(xb0,-wb,z0),(xb1,-wb,z0),(xb1,wb,z0),(xb0,wb,z0),(xt0,-wt,z1),(xt1,-wt,z1),(xt1,wt,z1),(xt0,wt,z1)]
    mk('cab',P,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat,bev,3)
    return (P[1],P[2],P[6],P[5]),(P[0],P[1],P[5],P[4]),(P[2],P[3],P[7],P[6])
def curve(pts,rs,mat,n=22,ol=.016):
    # tabung melengkung dengan jari-jari berubah
    V=[];F=[];pts=[Vector(p) for p in pts]; u=None
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        u=(u-d*u.dot(d)).normalized() if u else d.orthogonal().normalized(); v=d.cross(u)
        for k_ in range(n): t=2*math.pi*k_/n; V.append(p+(u*math.cos(t)+v*math.sin(t))*rs[i])
    m=len(pts)
    for i in range(m-1):
        for k_ in range(n): F.append((i*n+k_,i*n+(k_+1)%n,(i+1)*n+(k_+1)%n,(i+1)*n+k_))
    F+=[tuple(range(n))[::-1],tuple(range((m-1)*n,m*n))]; return mk('curve',V,F,mat,0,1,CAR,ol)
def mgun(x,y,z,g=1):
    box((x,y,z+.12*g),(.40*g,.24*g,.20*g),METAL,(0,0,0),.02,taper=.88); cyl((x,y,z-.02),(x,y,z+.05*g),.17*g,DARK)
    for s in(1,-1):
        a=Vector((x+.18*g,y+s*.06*g,z+.13*g)); cyl(a,a+Vector((.55*g,0,.01)),.028*g,METAL); cyl(a+Vector((.5*g,0,.01)),a+Vector((.64*g,0,.012)),.042*g,DARK); cyl(a+Vector((.635*g,0,.012)),a+Vector((.645*g,0,.012)),.024*g,HOT,ol=0)

def bara():
    b=set(bpy.data.objects); exec(B,globals()); return pack(b,'BARA')

def badak():
    global R,TW,TR,RIM
    b=set(bpy.data.objects); body=paint('bd','2f7f9e','8fe6ff'); acc=paint('bdA','e9853a','ffd08a'); keep=RIM; RIM=acc
    R,TW,TR=.70,.58,1.06; AX=1.36
    box((-.1,0,.92),(4.3,1.3,.40),DARK,ol=0)
    cargo=loft([(-2.35,.98,1.10,.92,.88,1.35,2.10),(-2.15,1.04,1.18,1.0,.82,1.35,2.28),(-.05,1.04,1.18,1.0,.82,1.35,2.28),(.06,1.02,1.15,.98,.84,1.35,2.22)],body)
    nose=loft([(.10,1.02,1.14,1.0,.82,1.25,1.66),(1.35,1.02,1.14,1.0,.82,1.25,1.64),(2.15,.98,1.08,.90,.86,1.22,1.50),(2.28,.90,1.0,.82,.92,1.2,1.42)],body)
    arches(cargo,-AX,.72); arches(nose,AX,.72)
    for x in(AX,-AX):
        flares(x,acc,8,172,.16,5)
        for s in(1,-1): wheel(x,s,math.radians(-14) if x>0 else 0)
    w,r_,l_=frustum(.12,1.52,.20,1.14,.98,.84,1.60,2.42,body)
    panel(w,GLASS,(.07,.93,.16,.86)); panel(r_,GLASS,(.16,.86,.20,.82)); panel(l_,GLASS,(.14,.84,.20,.82))
    for i in range(3): v=.26+i*.20; panel(w,METAL,(.03,.97,v,v+.08),.014,.04,ol=.01)
    # pelat samping dan paku
    for s in(1,-1):
        for i in range(3):
            x=-1.92+i*.70; box((x,s*1.10,1.84),(.60,.06,.52),METAL,(s*.20,0,0),.014)
            for a in(-.22,.22):
                for c in(-.18,.18): cyl((x+a,s*(1.10-c*.2),1.84+c),(x+a,s*(1.155-c*.2),1.84+c),.026,BONE,n=10,ol=0)
        for i in range(3): cyl((-.50+i*.30,s*1.13,1.16),(-.50+i*.30,s*1.46,1.16),.075,BONE,.004,n=14)
        tube([(.02,s*1.06,1.5),(.02,s*1.10,2.75),(-.14,s*1.14,2.98)],.085,METAL); cyl((-.13,s*1.138,2.97),(-.146,s*1.142,2.99),.066,HOT,n=18,ol=0)
        cyl((2.18,s*.66,1.22),(2.32,s*.66,1.22),.155,METAL); cyl((2.31,s*.66,1.22),(2.335,s*.66,1.22),.118,HEAD,ol=0)
    box((2.27,0,1.18),(.10,.88,.36),DARK,bevel=.01)
    for i in range(7): box((2.33,-.36+i*.12,1.18),(.04,.045,.34),METAL,bevel=.006,ol=0)
    # pelat seruduk dan cula
    for s in(1,-1):
        mk('plow',[(2.78,0,.30),(2.46,s*1.26,.30),(2.36,s*1.26,1.0),(2.60,0,.98),(2.66,0,.30),(2.34,s*1.26,.30),(2.24,s*1.26,1.0),(2.48,0,.98)],[(0,1,2,3),(4,7,6,5),(0,4,5,1),(3,2,6,7),(1,5,6,2),(0,3,7,4)],acc,.016)
        for y in(.45,.90): tube([(2.0,s*y,.92),(2.45,s*y,.80)],.05,DARK)
        curve([(2.40,s*1.02,.62),(2.66,s*1.10,.66),(2.86,s*1.12,.80),(2.96,s*1.10,.99)],[.13,.10,.06,.006],BONE)
    curve([(2.42,0,.84),(2.72,0,.88),(2.98,0,1.04),(3.14,0,1.30),(3.20,0,1.62)],[.30,.25,.18,.10,.008],BONE)
    cyl((2.44,0,.84),(2.58,0,.85),.36,METAL)
    box((1.10,0,2.47),(.10,1.3,.10),DARK)
    for i in range(4): cyl((1.14,-.45+i*.30,2.47),(1.165,-.45+i*.30,2.47),.045,NEON,n=18,ol=0)
    mgun(.50,0,2.42,1.15); box((-1.1,0,2.32),(1.6,1.1,.10),DARK); 
    for i in range(3): box((-1.6+i*.5,0,2.38),(.26,1.2,.06),acc,ol=.01)
    RIM=keep; return pack(b,'BADAK')

def sengat():
    global R,TW,TR,RIM
    b=set(bpy.data.objects); body=paint('sg','8fc31f','e6ff8a'); acc=paint('sgA','39305e','8d7fd6'); el=emis('el','5ff0ff',3.2); keep=RIM; RIM=body
    loft([(-1.35,.34,.48,.38,.50,.72,.98),(-.9,.40,.56,.46,.42,.72,1.08),(.35,.40,.56,.46,.40,.68,1.02),(1.35,.28,.38,.28,.40,.58,.78),(1.86,.16,.22,.14,.44,.54,.62)],body)
    w,r_,l_=frustum(-.72,.62,-.48,.12,.44,.32,1.0,1.42,acc,.05)
    panel(w,GLASS,(.08,.92,.12,.90)); panel(r_,GLASS,(.14,.88,.18,.84)); panel(l_,GLASS,(.12,.86,.18,.84))
    R,TW,TR=.60,.52,1.0
    for s in(1,-1): wheel(-1.18,s,0)
    flares(-1.18,acc,30,150,.08,14)
    R,TW,TR=.46,.34,.94
    for s in(1,-1): wheel(1.38,s,math.radians(-16))
    flares(1.38,acc,30,150,.07,12)
    for s in(1,-1):
        for z,d in((.46,0),(.66,.12)): tube([(1.25-d,s*.28,z),(1.38,s*.80,z)],.034,METAL); tube([(-1.0+d,s*.42,z+.08),(-1.18,s*.78,z+.08)],.045,METAL)
        # rangka luar
        tube([(1.0,s*.34,.86),(.30,s*.60,1.16),(-.05,s*.44,1.56),(-.62,s*.44,1.56),(-1.25,s*.52,1.04)],.036,acc)
        tube([(.30,s*.60,1.16),(.25,s*.66,.62),(-.62,s*.66,.62),(-.62,s*.44,1.56)],.036,acc)
        # capit depan
        curve([(1.62,s*.20,.52),(1.86,s*.48,.50),(2.20,s*.58,.50),(2.46,s*.46,.50),(2.62,s*.22,.50)],[.08,.11,.10,.065,.005],body)
        curve([(2.02,s*.50,.50),(2.24,s*.34,.50),(2.40,s*.16,.50)],[.05,.045,.004],BONE)
        cyl((1.50,s*.24,.72),(1.62,s*.25,.70),.085,METAL); cyl((1.61,s*.25,.70),(1.635,s*.25,.70),.066,HEAD,ol=0)
        box((-.10,s*.585,.72),(.70,.05,.20),METAL,bevel=.012); box((-.10,s*.615,.72),(.56,.01,.05),el,bevel=0,ol=0)
        tube([(-1.2,s*.22,.70),(-1.70,s*.26,.72),(-1.95,s*.28,.90)],.06,METAL)
    tube([(-.05,-.44,1.56),(-.05,.44,1.56)],.036,acc); tube([(-.62,-.44,1.56),(-.62,.44,1.56)],.036,acc)
    box((-1.35,0,1.0),(.55,.56,.36),METAL,bevel=.02)
    for s in(1,-1):
        for i in range(3): cyl((-1.52+i*.16,s*.24,1.08),(-1.52+i*.16,s*.40,1.26),.045,BONE,n=14)
    # ekor kalajengking
    global TAIL_PARTS; _tail=set(bpy.data.objects)
    P=[(-1.50,1.20),(-1.88,1.50),(-2.02,1.92),(-1.88,2.32),(-1.52,2.60),(-1.06,2.68)]
    for i,(x,z) in enumerate(P):
        r=.235-.022*i
        x2,z2=P[min(i+1,5)] if i<5 else (x+.4,z-.02); a=math.atan2(z2-z,x2-x)
        box((x,0,z),(.40,r*1.9,r*1.75),body if i%2==0 else acc,(0,-a,0),.05,taper=.80)
        if i<5: tube([(x,0,z),(x2,0,z2)],r*.50,DARK)
    cyl((-.92,0,2.67),(-.62,0,2.62),.13,METAL,.10); lathe([(0,.17),(.05,.19),(.10,.17)],(-.80,0,2.65),(1,0,-.16),el,28,0,CAR,0)
    curve([(-.62,0,2.62),(-.36,0,2.56),(-.16,0,2.40),(-.08,0,2.20)],[.11,.085,.05,.005],el,ol=0)
    TAIL_PARTS=set(bpy.data.objects)-_tail
    mgun(.98,0,.86,.72)
    RIM=keep; return pack(b,'SENGAT')

def seg(a,b): i=C.index(a); return C[i:C.index(b,i)]
exec(seg('gm,nt,b=newmat','for i in range(7)'),globals())
exec(seg('def barrier','for x,y,r in'),globals()); exec(seg('def cont','cont(-14.5'),globals())
exec(seg('def tower','tower(-25'),globals()); exec(seg('def flame','if ST: flame'),globals())
def world(strength=.75):
    w=bpy.data.worlds.new('w'); w.use_nodes=True; sc.world=w; nt=w.node_tree; bg=nt.nodes['Background']
    tc=nt.nodes.new('ShaderNodeTexCoord'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'],s.inputs[0])
    r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=0.0; e[0].color=hexc('ff8a3c'); e[1].position=.62; e[1].color=hexc('1a1440')
    for p,c in((.10,'f0457a'),(.26,'7a2f9c')): q=e.new(p); q.color=hexc(c)
    nt.links.new(s.outputs['Z'],r.inputs[0]); nt.links.new(r.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=strength
def shoot(loc,tgt,lens=46,ortho=None):
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); col.objects.link(co); sc.camera=co; cam.clip_end=900
    co.location=loc; co.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); cam.lens=lens
    if ortho: cam.type='ORTHO'; cam.ortho_scale=ortho
    sc.render.engine='CYCLES'; cy=sc.cycles; cy.samples=SPP; cy.use_denoising=True; cy.denoiser='OPENIMAGEDENOISE'; cy.max_bounces=6; cy.adaptive_threshold=.02
    cy.sample_clamp_indirect=6; cy.caustics_reflective=False; cy.caustics_refractive=False; cy.transparent_max_bounces=12
    sc.view_settings.view_transform='Standard'; sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.filepath=OUT; sc.render.image_settings.file_format='PNG'
    bpy.context.view_layer.update(); return co
