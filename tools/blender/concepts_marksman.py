"""Concept models of the three Marksman ideas: TALON (chosen for v0.5.0), VOLTFIN and MIRAGE (kept for later).

They use the helpers of base.py, like cars.py, and are not baked for the game yet.
Pictures: docs/images/concept-talon.jpg, concept-voltfin.jpg and concept-mirage.jpg.
"""
P=math.pi
def setw(r,tw,tr,rim):
    global R,TW,TR,RIM; R,TW,TR,RIM=r,tw,tr,rim
def hub(x,m):
    for s in(1,-1): cyl((x,s*(TR+TW/2-.10),R),(x,s*(TR+TW/2+.06),R),.12,METAL); cyl((x,s*(TR+TW/2+.05),R),(x,s*(TR+TW/2+.20),R),.07,m,.004,n=14)
def plate(pts,th,mat,ol=.014,bev=.01):
    """a flat plate from a polygon, with thickness along its normal"""
    pts=[Vector(p) for p in pts]; n=(pts[1]-pts[0]).cross(pts[2]-pts[0]).normalized()*th/2; k=len(pts)
    return mk('pl',[p-n for p in pts]+[p+n for p in pts],[tuple(range(k))[::-1],tuple(range(k,2*k))]+[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)],mat,bev,2,CAR,ol)

def talon():
    b=set(bpy.data.objects); body=paint('ta','eee6d6','ffffff',rust=.35); navy=paint('tn','2b3f7c','7f9cf0'); gold=paint('tg','f4b126','fff0a0'); feath=paint('tf','6a4030','c99a72'); eye=emis('te','ffd21a',7); rail=emis('tr','ff4fa8',6)
    # low wedge body
    setw(.60,.50,1.02,gold); AXF,AXR=1.42,-1.34
    box((0,0,.62),(4.0,1.2,.34),DARK,ol=0)
    shell=loft([(-2.10,.62,.78,.60,.52,.80,1.02),(-1.6,.84,.98,.74,.48,.80,1.14),(-.4,.86,1.0,.74,.44,.76,1.12),(.8,.80,.96,.64,.44,.72,1.00),(1.7,.62,.78,.42,.46,.68,.86),(2.15,.40,.50,.26,.48,.64,.76)],body)
    arches(shell,AXF,.60); arches(shell,AXR,.60)
    flares(AXF,navy,12,168,.11,20); 
    for s in(1,-1): wheel(AXF,s,math.radians(-14))
    hub(AXF,BONE)
    setw(.68,.60,1.04,gold); flares(AXR,navy,8,172,.12,20)
    for s in(1,-1): wheel(AXR,s,0)
    hub(AXR,BONE)
    # cockpit: a dark visor far back
    w,r_,l_=frustum(-1.15,.72,-.92,-.10,.66,.46,1.06,1.50,navy,.05); panel(w,GLASS,(.06,.94,.10,.92)); panel(r_,GLASS,(.12,.86,.18,.84)); panel(l_,GLASS,(.14,.88,.18,.84))
    for v in(.40,.68): panel(w,METAL,(.03,.97,v,v+.06),.014,.03,ol=.008)
    # eagle head: brow, eyes, hooked beak
    mk('beak',[(2.00,-.34,.92),(2.00,.34,.92),(2.00,.36,.60),(2.00,-.36,.60),(2.52,-.20,.88),(2.52,.20,.88),(2.52,.20,.56),(2.52,-.20,.56),(2.84,-.09,.70),(2.84,.09,.70),(2.80,.07,.42),(2.80,-.07,.42),(2.88,0,.22)],
       [(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,9,8),(5,6,10,9),(6,7,11,10),(7,4,8,11),(8,9,12),(9,10,12),(10,11,12),(11,8,12),(0,3,2,1)],gold,.02,3,CAR,.018)
    mk('jaw',[(1.98,-.30,.52),(1.98,.30,.52),(1.98,.26,.38),(1.98,-.26,.38),(2.56,-.10,.44),(2.56,.10,.44),(2.56,.08,.36),(2.56,-.08,.36)],[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7),(0,3,2,1)],feath,.015,2)
    for s in(1,-1):
        plate([(2.34,s*.215,.80),(2.46,s*.200,.81),(2.42,s*.205,.77)],.02,BLK,0,0)
        # slanted headlight eyes below angry brows
        q=[(2.05,s*.40,.74),(1.96,s*.70,.84),(1.88,s*.74,.72),(2.02,s*.46,.64)]
        plate([(x+.035,y,z) for x,y,z in q],.03,BLK,.012); plate([(x*.97+.105,y*.92+s*.045,z*.90+.074) for x,y,z in q],.03,eye,0,.004)
        plate([(2.20,s*.28,.90),(1.86,s*.84,1.04),(1.66,s*.84,1.06),(1.92,s*.28,.97)],.07,gold,.014)
        # crest feathers over the brow
        for i in range(4): plate([(1.62-i*.20,s*(.52+.05*i),1.00+.03*i),(1.40-i*.20,s*(.66+.05*i),1.00+.03*i),(1.06-i*.20,s*(.76+.05*i),1.16+.045*i)],.035,feath if i%2 else body,.010)
        # talons on the front corners
        tube([(1.70,s*.60,.46),(2.18,s*.84,.40)],.06,DARK); lathe([(-.09,.09),(-.05,.13),(.05,.13),(.09,.09)],(2.18,s*.84,.40),(0,1,0),METAL,22)
        for i in(-1,0,1): curve([(2.20,s*(.84+i*.11),.42),(2.42,s*(.86+i*.17),.46),(2.60,s*(.87+i*.20),.36),(2.66,s*(.87+i*.20),.18)],[.075,.065,.042,.004],BONE)
        # wings: seven steel feathers each side
        root=Vector((-1.10,s*.66,1.16)); tube([tuple(root),(-1.28,s*.98,1.36)],.09,METAL); lathe([(-.08,.13),(-.04,.17),(.04,.17),(.08,.13)],(-1.30,s*.98,1.36),(0,1,.4),gold,28)
        for i in range(7):
            t=i/6; a=math.radians(6+80*t); A_=Vector((-1,s*.16,.05)); B_=Vector((-.30,s*.58,.76)); d=(A_*math.cos(a)+B_*math.sin(a)).normalized(); up=(B_*math.cos(a)-A_*math.sin(a)).normalized()*.165; o=Vector((-1.30,s*.98,1.36))+d*.10+d.cross(up).normalized()*.03*i*s; L=1.10+.45*math.sin(P*(.15+.55*t))
            plate([o-up,o+d*L*.72-up*1.15,o+d*L+up*.1,o+d*L*.78+up*.95,o+up],.035,(navy if i<2 else feath if i%2 else body),.012)
            plate([o+d*L*.74-up*1.05,o+d*L*.985+up*.05,o+d*L*.80+up*.85],.042,gold,0,.003)
            cyl(o+d*.10+Vector((.0,s*-.02,0))-up*.0,o+d*.10+Vector((.03,0,.05)),.03,BONE,n=10,ol=0)
        # intakes, side numbers, exhausts
        box((-.30,s*.985,.80),(.80,.05,.24),navy,bevel=.012); 
        for i in range(4): box((-.56+i*.17,s*1.015,.80),(.05,.03,.17),DARK,(0,.4,0),.004,ol=0)
        text('21',(.52,s*.955,.80),.30,INK,(P/2+.05,0,0 if s<0 else P),CAR)
        tube([(-1.95,s*.30,.66),(-2.34,s*.32,.70)],.095,METAL); cyl((-2.33,s*.32,.70),(-2.35,s*.32,.70),.07,HOT,ol=0)
        box((-2.12,s*.60,.92),(.06,.34,.09),TAIL,(0,0,0),.01,ol=.01)
    # tail feathers
    for i in range(5): a=(i-2)*.34; plate([(-2.02,math.sin(a)*.10-.07,1.04),(-2.02,math.sin(a)*.10+.07,1.04),(-2.66,math.sin(a)*.86+.11,1.12),(-2.80,math.sin(a)*.90,1.13),(-2.66,math.sin(a)*.86-.11,1.12)],.04,(feath,body,navy,body,feath)[i],.012)
    # railgun on the roof
    lathe([(0,.30),(.14,.27),(.16,.18)],(-.52,0,1.48),(0,0,1),METAL,36)
    box((-.62,0,1.80),(.86,.36,.30),navy,bevel=.03,taper=.86); box((-1.02,0,1.80),(.20,.30,.22),METAL)
    for s in(1,-1):
        box((.92,s*.105,1.80),(2.50,.075,.20),METAL,bevel=.012); box((.92,s*.060,1.80),(2.46,.012,.07),rail,bevel=0,ol=0)
        for i in range(6): box((-.02+i*.34,s*.155,1.80),(.07,.05,.27),gold,bevel=.008,ol=.008)
        box((2.10,s*.13,1.80),(.24,.10,.28),navy,bevel=.015)
    for i in range(3): lathe([(-.05,.20),(-.05,.245),(.05,.245),(.05,.20)],(.28+i*.55,0,1.80),(1,0,0),DARK,32,0,CAR,.010,True)
    cyl((-.70,0,2.04),(-.10,0,2.04),.075,DARK); cyl((-.10,0,2.04),(-.08,0,2.04),.06,CYN,ol=0); box((-.45,0,1.97),(.20,.06,.08),METAL)
    for i in range(3): text('TALON',(-2.14,0,.92),.13,INK,(P/2,0,-P/2),CAR) if i==0 else None
    return pack(b,'TALON')

def voltfin():
    b=set(bpy.data.objects); body=paint('va','147a86','7ff2ff',rust=.4); belly=paint('vb','e8d44a','fff7b0',rust=.4); dk=paint('vd','23325e','7c96e0'); el=emis('ve','7dfff0',7); fin=emis('vf','1fa9b8',.55); eye=emis('vy','f6ff5a',8)
    setw(.54,.48,.98,belly); XS=(1.62,-.55,-1.66)
    box((-.1,0,.60),(4.8,1.1,.30),DARK,ol=0)
    # a long low body that narrows to the tail
    shell=loft([(-2.95,.10,.16,.08,.62,.80,.98),(-2.35,.40,.52,.32,.52,.78,1.06),(-1.6,.70,.88,.56,.48,.76,1.14),(-.5,.78,.96,.62,.46,.76,1.18),(.6,.76,.94,.62,.46,.76,1.16),(1.5,.80,.98,.66,.46,.78,1.10),(2.15,.76,.92,.58,.50,.80,1.02),(2.45,.62,.76,.44,.56,.80,.94)],body)
    for x in XS: arches(shell,x,.60)
    for x in XS:
        flares(x,dk,18,162,.10,18)
        for s in(1,-1): wheel(x,s,math.radians(-13) if x>1 else 0)
    hub(-.55,belly)
    # jaws: glowing throat, teeth above and below
    mk('lip',[(2.36,-.80,.76),(2.36,.80,.76),(2.74,.52,.70),(2.86,0,.68),(2.74,-.52,.70),(2.30,-.72,.98),(2.30,.72,.98),(2.62,.46,.90),(2.72,0,.88),(2.62,-.46,.90)],[(0,1,2,3,4),(9,8,7,6,5),(1,6,7,2),(2,7,8,3),(3,8,9,4),(4,9,5,0),(0,5,6,1)],body,.03,3)
    mk('jaw',[(2.20,-.76,.44),(2.20,.76,.44),(2.70,.50,.36),(2.84,0,.34),(2.70,-.50,.36),(2.20,-.70,.26),(2.20,.70,.26),(2.60,.44,.22),(2.72,0,.20),(2.60,-.44,.22)],[(0,1,2,3,4)[::-1],(9,8,7,6,5),(1,6,7,2),(2,7,8,3),(3,8,9,4),(4,9,5,0),(0,5,6,1)],belly,.03,3)
    box((2.22,0,.58),(.10,1.30,.34),BLK,bevel=.01,ol=0); lathe([(0,.16),(.10,.13),(.14,.06)],(2.24,0,.58),(1,0,0),el,28,0,CAR,0)
    for i in range(9):
        t=(i-4)/4; x=2.80-.42*abs(t)**1.7; y=t*.72
        cyl((x-.03,y,.70),(x+.03,y,.50+.02*(i%2)),.052,BONE,.004,n=12); 
        if i<8: y2=y+.09; cyl((x-.05,y2,.38),(x,y2,.54),.045,BONE,.004,n=12)
    for s in(1,-1):
        lathe([(-.05,.15),(.03,.15),(.07,.11)],(2.26,s*.56,1.04),(.75,s*.45,.35),dk,28); lathe([(0,.105),(.05,.09),(.08,.04)],(2.295,s*.585,1.06),(.75,s*.45,.35),eye,24,0,CAR,0)
        # gills that glow
        for i in range(4): box((.98-i*.17,s*.955,.82),(.05,.05,.30),el,(0,.45,0),.004,ol=0); box((1.04-i*.17,s*.965,.82),(.06,.05,.36),dk,(0,.45,0),.008,ol=.008)
        # side stripe and spots
        for i in range(7): lathe([(0,.05+.012*(i%3)),(.012,.045)],(-.20-i*.30,s*(.915-.004*i-.028*max(0,i-3)),.98),(0,s,.45),belly,18,0,CAR,0)
        text('88',(.22,s*.955,.80),.28,WHT,(P/2,0,0 if s<0 else P),CAR)
        # pectoral fins
        plate([(.30,s*.94,.62),(-.10,s*.94,.60),(-.62,s*1.52,.52),(-.18,s*1.44,.55)],.045,dk,.012); 
        for k in range(3): cyl((.18-k*.12,s*.96,.62),(-.24-k*.14,s*(1.42+.03*k),.56),.02,el,n=8,ol=0)
        # coils on the back
        c=Vector((-1.62,s*.38,1.12)); cyl(c,c+Vector((-.10,s*.05,.18)),.13,METAL); d=Vector((-.16,s*.10,1)).normalized()
        for i in range(6): lathe([(-.03,.075),(-.03,.125-.006*i),(.03,.125-.006*i),(.03,.075)],c+d*(.22+i*.085),d,(belly if i%2 else METAL),24,0,CAR,.008,True)
        cyl(c+d*.1,c+d*.80,.07,DARK); lathe([(-.13,.02),(-.10,.09),(0,.14),(.10,.09),(.13,.02)],c+d*.90,d,el,28,0,CAR,0)
        tube([(-2.2,s*.30,.60),(-2.62,s*.34,.62)],.085,METAL); cyl((-2.61,s*.34,.62),(-2.63,s*.34,.62),.062,HOT,ol=0)
    # cabin: one long bubble
    w,r_,l_=frustum(-.85,1.30,-.45,.55,.58,.38,1.12,1.54,dk,.06); panel(w,GLASS,(.05,.95,.08,.94)); panel(r_,GLASS,(.12,.88,.16,.84)); panel(l_,GLASS,(.12,.88,.16,.84))
    # dorsal fin from the cabin to the tail
    N_=11; top=[]; base=[]
    for i in range(N_):
        t=i/(N_-1); x=-.55-2.55*t; h=(.62*math.sin(P*(.16+.80*t))+.12)*(1+.10*(i%2)); base.append((x,0,1.48-.55*t**1.3)); top.append((x-.34,0,1.48-.55*t**1.3+h))
    plate_v=[]; 
    for i in range(N_-1): mk('fin',[(p[0],s_*.018,p[2]) for s_ in(-1,1) for p in(base[i],base[i+1],top[i+1],top[i])],[(0,1,2,3),(7,6,5,4),(3,2,6,7)],fin,0,1,CAR,0)
    for i in range(N_): cyl(base[i],top[i],.045,dk,.016,n=12); cyl(top[i],(top[i][0]-.05,0,top[i][2]+.09),.03,el,.004,n=10,ol=0)
    # arc cannon in the nose
    lathe([(0,.24),(.10,.22),(.12,.14)],(1.62,0,1.06),(0,0,1),METAL,32); box((1.62,0,1.28),(.46,.34,.22),belly,bevel=.03,taper=.86)
    for s in(1,-1): curve([(1.80,s*.13,1.30),(2.10,s*.20,1.32),(2.36,s*.17,1.32),(2.50,s*.08,1.31)],[.045,.045,.035,.02],METAL)
    for i in range(4): lathe([(-.025,.05),(-.025,.10),(.025,.10),(.025,.05)],(1.90+i*.09,0,1.30),(1,0,0),(METAL,belly)[i%2],22,0,CAR,.006,True)
    cyl((1.8,0,1.30),(2.24,0,1.30),.05,DARK); lathe([(-.09,.02),(-.06,.075),(0,.095),(.06,.075),(.09,.02)],(2.40,0,1.31),(1,0,0),el,24,0,CAR,0)
    # small lightning between the coils
    def bolt(a,b_,seed,r=.018):
        rr=random.Random(seed); a,b_=Vector(a),Vector(b_); pts=[a+(b_-a)*(i/7)+Vector((rr.uniform(-.09,.09),rr.uniform(-.05,.05),rr.uniform(-.09,.09)))*(0 if i in(0,7) else 1) for i in range(8)]
        for p,q in zip(pts,pts[1:]): cyl(p,q,r,el,n=6,bevel=0,ol=0)
    bolt((-1.77,-.47,2.00),(-1.77,.47,2.00),3); bolt((-1.77,.47,2.00),(-2.05,.05,1.80),5,.012); bolt((2.40,0,1.31),(2.50,.17,1.30),8,.010)
    text('VOLTFIN',(-2.62,0,.86),.10,WHT,(P/2,0,-P/2),CAR)
    return pack(b,'VOLTFIN')

def mirage():
    b=set(bpy.data.objects); g1=paint('ma','2fa866','b6ffb0'); g2=paint('mb','f0862c','ffd79a'); g3=paint('mc','d8408c','ffb3dc'); sand=paint('md','d9b36a','fff0c0'); dk=paint('me','3a2f57','9384d0'); eye=emis('my','ffcf33',4); lens=emis('ml','ff3b6b',6)
    setw(.70,.52,1.06,sand); AX=1.40
    box((0,0,.88),(4.0,1.1,.30),DARK,ol=0)
    cab=loft([(-2.10,.72,.90,.74,.80,1.12,1.44),(-1.5,.80,1.0,.82,.74,1.10,1.50),(-.2,.82,1.02,.82,.72,1.08,1.46),(1.1,.78,.98,.74,.74,1.06,1.36),(1.95,.62,.80,.54,.82,1.04,1.24),(2.30,.42,.56,.34,.88,1.04,1.14)],g1)
    arches(cab,AX,.62); arches(cab,-AX,.62)
    for x in(AX,-AX):
        flares(x,(g2 if x>0 else g3),10,170,.12,18)
        for s in(1,-1): wheel(x,s,math.radians(-14) if x>0 else 0)
    hub(AX,sand); hub(-AX,sand)
    # suspension that shows how high it stands
    for x in(AX,-AX):
        for s in(1,-1): tube([(x+.10,s*.44,.62),(x,s*.86,.70)],.05,METAL); cyl((x-.12,s*.52,1.02),(x-.12,s*.78,.66),.075,g2); 
    # cabin
    w,r_,l_=frustum(-1.35,.92,-1.05,.18,.80,.60,1.42,2.06,g1,.06); panel(w,GLASS,(.07,.93,.12,.90)); panel(r_,GLASS,(.44,.90,.18,.84)); panel(l_,GLASS,(.10,.56,.18,.84))
    # scales that change colour from nose to tail
    rr=random.Random(4); fade=[g2,g2,g1,g1,g3,g3]
    for s in(1,-1):
        for i in range(12):
            for j in range(2):
                x=.62-i*.185-(j%2)*.09; m=fade[min(5,max(0,int(i/2.2+rr.uniform(-.8,.8))))]
                if abs(x+AX)<.86: continue
                lathe([(0,.115),(.03,.10)],(x,s*(1.005-.03*abs(j-.5)),.98+j*.17),(0,s,.10 if j else -.12),m,6,0,CAR,.008)
        # ball turret eyes: they look in different directions
        look=Vector((.86,s*.30,.18)) if s>0 else Vector((.55,s*.80,.05)); c=Vector((1.72,s*.56,1.40)); look.normalize()
        lathe([(-.24,.05),(-.20,.17),(-.10,.255),(.02,.27),(.12,.235),(.20,.16)],c,look,g1,40); lathe([(.10,.245),(.14,.245),(.20,.17),(.16,.17)],c,look,g2,40,0,CAR,.006,True)
        lathe([(.19,.155),(.235,.12),(.25,.05)],c,look,eye,28,0,CAR,0); lathe([(.245,.055),(.262,.035)],c,look,BLK,20,0,CAR,0)
        cyl((1.60,s*.52,1.16),(1.70,s*.55,1.28),.16,dk)
        text('13',(.02,s*1.045,.80),.01,WHT,(P/2,0,0),CAR)
        # rock sliders, jerry can, spare smoke pots
        tube([(.62,s*1.06,.66),(-.62,s*1.06,.66)],.065,METAL)
        for i in range(3): c0=Vector((-1.16-.21*i,s*.86,1.56)); cyl(c0,c0+Vector((-.05,s*.17,.27)),.085,dk); cyl(c0+Vector((-.05,s*.17,.27)),c0+Vector((-.053,s*.18,.285)),.062,HOT if i==9 else g3,ol=0)
        tube([(-1.95,s*.40,.86),(-2.36,s*.46,.90)],.085,METAL); cyl((-2.35,s*.46,.90),(-2.37,s*.46,.90),.062,HOT,ol=0); box((-2.12,s*.66,1.22),(.06,.24,.14),TAIL,bevel=.01)
        # mouth line and nostrils
        curve([(2.34,s*.02,.93),(2.24,s*.38,.94),(2.00,s*.68,.98),(1.76,s*.82,1.03)],[.028]*4,BLK,n=10,ol=0); cyl((2.27,s*.14,1.10),(2.30,s*.15,1.115),.035,BLK,ol=0)
        box((2.10,s*.60,.72),(.34,.10,.12),METAL)
    # crest along the roof
    for i in range(8): x=.02-i*.21; h=.13+.17*math.sin(P*(i+1)/9); plate([(x+.11,0,2.04),(x-.11,0,2.04),(x-.17,0,2.06+h)],.07,fade[min(5,i*6//8)],.010)
    # tongue winch
    cyl((2.20,-.26,.72),(2.20,.26,.72),.12,dk); curve([(2.26,0,.76),(2.55,0,.80),(2.78,0,.70),(2.95,0,.74)],[.055,.05,.05,.06],g3); lathe([(-.09,.03),(-.05,.10),(.05,.11),(.09,.05)],(3.0,0,.76),(1,0,.2),g3,24)
    box((2.22,0,.60),(.12,1.3,.10),METAL)
    # curled tail
    pts=[];rs=[]
    pts+=[Vector((-1.95,0,1.28)),Vector((-2.35,0,1.36))]; rs+=[.24,.215]
    for i in range(26): t=i/25; a=-P/2+t*P*2*1.42; r=.62*(1-t)**.8+.10; pts.append(Vector((-2.62-math.cos(a)*r,0,2.02+math.sin(a)*r))); rs.append(.20*(1-t)+.055)
    curve(pts,rs,g3,n=20)
    for i in range(2,24,3): p=pts[i]; q=(p-Vector((-2.62,0,2.02))).normalized(); d=(pts[i+1]-pts[i-1]).normalized(); lathe([(-.035,rs[i]+.004),(-.035,rs[i]+.026),(.035,rs[i]+.026),(.035,rs[i]+.004)],p,d,(g2 if i%2 else sand),22,0,CAR,.006,True)
    # sniper rifle on the roof, beside the crest
    y=-.30; lathe([(0,.22),(.10,.20),(.12,.12)],(-.45,y,2.04),(0,0,1),METAL,30); box((-.55,y,2.26),(.80,.20,.22),dk,bevel=.025,taper=.9); cyl((-.15,y,2.27),(2.30,y,2.27),.055,METAL,.042); cyl((-.15,y,2.27),(.62,y,2.27),.082,DARK)
    for i in range(6): lathe([(-.014,.082),(-.014,.102),(.014,.102),(.014,.082)],(-.02+i*.11,y,2.27),(1,0,0),METAL,20,0,CAR,0,True)
    box((2.40,y,2.27),(.30,.15,.15),dk,bevel=.02)
    for i in(-.07,.06): box((2.40+i,y,2.27),(.05,.17,.06),BLK,bevel=0,ol=0)
    cyl((-.80,y,2.50),(-.10,y,2.50),.08,dk); cyl((-.12,y,2.50),(.02,y,2.50),.11,dk); cyl((.02,y,2.50),(.035,y,2.50),.09,lens,ol=0); box((-.42,y,2.41),(.24,.06,.10),METAL); box((-.98,y,2.24),(.16,.14,.26),METAL)
    # camouflage net and spare wheel on the back
    cyl((-1.72,.26,1.56),(-1.72,-.62,1.56),.15,sand); 
    for q in(.0,-.38): lathe([(-.03,.152),(-.03,.172),(.03,.172),(.03,.152)],(-1.72,q,1.56),(0,1,0),dk,20,0,CAR,0,True)
    text('MIRAGE',(-2.125,0,1.20),.15,WHT,(P/2,0,-P/2),CAR)
    return pack(b,'MIRAGE')
