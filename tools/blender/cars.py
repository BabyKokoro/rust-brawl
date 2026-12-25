exec(open(HERE + '/props.py').read())
def ember(num='07',plate='EMBER'):
    P0=bara()
    for s_ in(1,-1):
        box((-2.05,s_*.64,1.0),(.07,.40,.15),TAIL,(0,0,0),.02,P0,.015)
        tube([(-1.9,s_*.55,.72),(-2.26,s_*.55,.70)],.05,DARK,P0)
        cyl((-2.0,s_*.24,.60),(-2.32,s_*.24,.58),.085,METAL,parent=P0); cyl((-2.315,s_*.24,.58),(-2.325,s_*.24,.58),.06,HOT,parent=P0,ol=0)
    box((-2.05,0,.98),(.06,.72,.26),METAL,(0,0,0),.02,P0,.015)
    for q_ in(-.28,.28):
        for z_ in(.90,1.06): cyl((-2.07,q_,z_),(-2.10,q_,z_),.022,BONE,parent=P0,n=10,ol=0)
    cyl((-2.26,-1.0,.70),(-2.26,1.0,.70),.075,METAL,parent=P0)
    for i_ in range(5): cyl((-2.30,-.8+i_*.4,.70),(-2.62,-.8+i_*.4,.70),.07,BONE,.004,parent=P0,n=14)
    b_(P0,(-2.08,0,.98),(.012,.60,.17),WHT,bev=0,ol=0); text(plate,(-2.092,0,.98),.15,INK,(math.pi/2,0,-math.pi/2),P0)
    for s_ in(1,-1):                                    # detail belakang tambahan
        for i_ in range(3): box((-1.30-.13*i_,s_*.02,1.20),(.05,.62,.03),METAL,(0,0,0),.008,P0,.008) if s_>0 else None
        text(num,(-.02,s_*1.10,.90),.34,WHT,(math.pi/2,0,0 if s_<0 else math.pi),P0)
    for s_ in(1,-1):                                    # pod, sambungan panel, baut, jerigen
        for a_ in(-.085,.085):
            for d_ in(-.075,.075): c_(P0,(-1.76,s_*.40+a_,1.53+d_),(-1.815,s_*.40+a_,1.52+d_),.055,DARK); c_(P0,(-1.80,s_*.40+a_,1.522+d_),(-1.82,s_*.40+a_,1.518+d_),.034,HOT,ol=0)
        b_(P0,(-1.79,s_*.40,1.70),(.03,.36,.03),BLK,bev=0,ol=0)
        for z_ in(.86,1.12): b_(P0,(-2.035,s_*.64,z_),(.012,.62,.012),BLK,bev=0,ol=0)
        b_(P0,(-2.035,s_*.40,.98),(.012,.012,.30),BLK,bev=0,ol=0)
        for y_ in(.36,.92):
            for z_ in(.82,1.10): c_(P0,(-2.02,s_*y_,z_),(-2.06,s_*y_,z_),.022,METAL,n=8,ol=0)
        b_(P0,(-1.42,s_*.92,1.36),(.10,.30,.05),BLK,bev=0,ol=0); b_(P0,(-1.0,s_*.95,1.42),(.10,.30,.05),BLK,bev=0,ol=0)
        b_(P0,(-.62,s_*.42,1.62),(.52,.09,.012),ACC,bev=0,ol=0)
        for x_ in(-.78,-.62,-.46): c_(P0,(x_,s_*.30,1.60),(x_,s_*.30,1.635),.02,METAL,n=8,ol=0)
    b_(P0,(-1.42,0,1.33),(.34,.30,.30),paint('jc','3f7f4a','a9e8b0'),ol=.012,bev=.03); b_(P0,(-1.42,0,1.52),(.20,.06,.05),METAL,ol=.008); b_(P0,(-1.595,0,1.33),(.01,.22,.03),BLK,bev=0,ol=0)
    c_(P0,(-1.15,.62,1.25),(-1.30,.64,2.75),.014,METAL,n=8,ol=.004); mk('fl',[(-1.27,.64,2.45),(-1.295,.64,2.70),(-1.80,.70,2.62),(-1.66,.68,2.55),(-1.76,.70,2.44)],[(0,1,2,3,4)],REDD,0,1,P0,.006)

    # depan: kap, lampu, atap, kaca, kait
    for s in(1,-1):
        for x_ in(.42,.75,1.62): c_(P0,(x_,s*.72,1.22 if x_<1 else 1.19),(x_,s*.72,1.26 if x_<1 else 1.23),.022,METAL,n=8,ol=0)
        b_(P0,(.78,s*.30,1.262),(.46,.012,.01),BLK,(0,.05,0),0,0)
        for i in range(4): b_(P0,(.55+i*.09,s*.62,1.262),(.035,.20,.022),BLK,(0,.05,0),.004,0)
        fx_=2.26*.88; c_(P0,(fx_+.045,s*.56,.87),(fx_+.075,s*.56,.87),.05,LAMP,n=20,ol=0)
        for a_ in(-.05,.05): b_(P0,(fx_+.085,s*.56+a_,.87),(.012,.014,.25),METAL,bev=0,ol=0)
        b_(P0,(fx_+.085,s*.56,.87),(.012,.25,.014),METAL,bev=0,ol=0)
        c_(P0,(2.24,s*.30,.50),(2.42,s*.30,.47),.035,REDD); lathe([(-.02,.05),(.02,.05),(.02,.085),(-.02,.085)],(2.46,s*.30,.46),(0,1,0),REDD,20,0,P0,.008,True)
        b_(P0,(-.02,s*1.099,.90),(1.30*.6,.004,.012),BLK,bev=0,ol=0)
        for z_ in(.55,): b_(P0,(.1,s*1.03,.44),(1.0,.18,.05),METAL,ol=.01)
        for i in range(6): b_(P0,(-.32+i*.17,s*1.03,.47),(.05,.17,.012),BLK,bev=0,ol=0)
        b_(P0,(.33,s*.97,1.40),(.10,.16,.12),DARK,ol=.01); b_(P0,(.275,s*.97,1.40),(.01,.13,.09),GLASS,bev=0,ol=0); c_(P0,(.33,s*.80,1.33),(.33,s*.92,1.38),.018,METAL,n=8)
    b_(P0,(2.03,0,1.09),(.014,.40,.13),BLK,ol=0); text(plate,(2.04,0,1.09),.105,WHT,(math.pi/2,0,math.pi/2),P0)
    text(num,(.62,0,1.275),.30,WHT,(0,.05,math.pi/2),P0) if False else None
    b_(P0,(-.62,0,1.625),(.34,.42,.03),METAL,ol=.01)
    return P0
def ironhorn():
    p=badak(); K=paint('ihA','e9853a','ffd08a'); B2=paint('ihB','2f7f9e','8fe6ff')
    for s in(1,-1):
        r_=(math.pi/2,0,0 if s<0 else math.pi)
        for x_ in(.30,1.22): b_(p,(x_,s*1.035,1.52),(.014,.02,.34),BLK,(s*.05,0,0),0,0)
        b_(p,(.76,s*1.04,1.36),(.94,.02,.014),BLK,bev=0,ol=0); b_(p,(.46,s*1.075,1.55),(.17,.05,.045),METAL,ol=.008)
        b_(p,(.52,s*1.18,.74),(.62,.26,.06),METAL,ol=.012); b_(p,(.52,s*1.16,.52),(.54,.22,.05),METAL,ol=.012)
        for u in(-.26,.26): b_(p,(.52+u,s*1.10,.66),(.05,.06,.32),METAL,ol=0)
        for i in range(5): b_(p,(.30+i*.11,s*1.18,.775),(.04,.24,.012),BLK,bev=0,ol=0)
        b_(p,(1.30,s*1.22,1.92),(.10,.24,.34),DARK,ol=.012); b_(p,(1.245,s*1.22,1.92),(.012,.19,.28),GLASS,bev=0,ol=0); c_(p,(1.30,s*.92,1.86),(1.30,s*1.14,1.90),.022,METAL,n=8); c_(p,(1.30,s*.95,2.05),(1.30,s*1.14,2.0),.018,METAL,n=8)
        text('02',(-1.20,s*1.150,1.86),.42,WHT,(math.pi/2-.20 if s<0 else math.pi/2-.20,0,0 if s<0 else math.pi),p)
        text('IRONHORN',(-1.28,s*1.188,1.33),.20,WHT,r_,p); b_(p,(-1.2,s*1.17,1.47),(2.1,.02,.014),BLK,bev=0,ol=0)
        for i in range(8): c_(p,(-2.05+i*.26,s*1.165,1.42),(-2.05+i*.26,s*1.195,1.42),.022,METAL,n=8,ol=0)
        for i in range(3): b_(p,(1.75+i*.10,s*.62,1.585-.02*i),(.04,.42,.03),BLK,(0,.13,0),.005,0)
        for x_ in(1.66,2.12): c_(p,(x_,s*.90,1.57-.09*(x_>2)),(x_,s*.90,1.61-.09*(x_>2)),.03,METAL,n=8,ol=0)
        for y_ in(.30,.62,.94):
            X=2.79-.32*(y_/1.26); c_(p,(X-.02,s*y_,.40),(X+.025,s*y_,.40),.035,METAL,n=10,ol=0); c_(p,(X-.16,s*y_,.90),(X-.10,s*y_,.90),.035,METAL,n=10,ol=0)
        for z_ in(1.62,1.78,1.94): c_(p,(.02,s*1.075,z_),(.02,s*1.075,z_+.05),.094,DARK,n=20,ol=0)
        b_(p,(-2.42,s*.78,1.55),(.06,.24,.34),DARK,ol=.01); b_(p,(-2.455,s*.78,1.62),(.02,.18,.14),TAIL,bev=0,ol=0); b_(p,(-2.455,s*.78,1.46),(.02,.18,.09),emis('amb','ffa62a',3),bev=0,ol=0)
        for x_ in(-1.36,1.36): b_(p,(x_-.82,s*1.10,.42),(.03,.50,.46),RUB,ol=.01)
        c_(p,(2.33,s*.66,1.22),(2.345,s*.66,1.22),.06,LAMP,n=20,ol=0)
        for a_ in(-.055,.055): b_(p,(2.36,s*.66+a_,1.22),(.012,.016,.27),METAL,bev=0,ol=0)
    for i,(x_,z_,r) in enumerate(((2.75,.90,.262),(2.95,1.02,.205),(3.08,1.20,.150))): lathe([(-.02,r),(.02,r*.96)],(x_,0,z_),((.95,0,.3),(.8,0,.6),(.5,0,.86))[i],K,30,0,p,.008)
    b_(p,(-.62,0,2.40),(.62,.62,.07),METAL,ol=.012); b_(p,(-.62,0,2.45),(.10,.34,.05),DARK,ol=.008); c_(p,(-1.95,.0,2.33),(-1.95,0,2.44),.20,METAL,n=28,bev=.01)
    for q in range(8): t=q*math.pi/4; c_(p,(-1.95+math.cos(t)*.15,math.sin(t)*.15,2.44),(-1.95+math.cos(t)*.15,math.sin(t)*.15,2.46),.018,DARK,n=8,ol=0)
    for q in range(7): b_(p,(-2.45,-.34,1.05+q*.18),(.03,.34,.03),METAL,bev=0,ol=0)
    for q in(-.17,.17): c_(p,(-2.45,-.34+q,.95),(-2.45,-.34+q,2.36),.022,METAL,n=8,ol=.006)
    lathe([(-.13,.26),(-.15,.34),(-.12,.44),(0,.47),(.12,.44),(.15,.34),(.13,.26)],(-2.52,.32,1.62),(1,0,0),RUB,36,0,p,.012,True); c_(p,(-2.60,.32,1.62),(-2.44,.32,1.62),.24,K)
    b_(p,(2.345,0,1.41),(.012,.44,.10),BLK,bev=0,ol=0)
    for i in range(3): b_(p,(1.50-.0,-.5+i*.5,1.665),(.012,.36,.02),BLK,(0,-.3,-.35),0,0)
    return p
def stinger():
    p=sengat(); LM=paint('sgL','8fc31f','e6ff8a'); PU=paint('sgP','4a3a86','a99bf2'); EL=emis('elx','5ff0ff',5)
    def coil(a,b,r,n=6,w=.018):
        a,b=Vector(a),Vector(b); d=b-a; u=d.normalized().orthogonal().normalized(); v=d.normalized().cross(u); m=n*10; curve([a+d*(i/m)+(u*math.cos(i*2*math.pi/10)+v*math.sin(i*2*math.pi/10))*r for i in range(m+1)],[w]*(m+1),YEL,n=6,ol=.004); c_(p_,a,b,w*1.6,METAL)
    b0=set(bpy.data.objects); global CAR
    p_=p
    for s in(1,-1):
        r_=(math.pi/2,0,0 if s<0 else math.pi)
        coil((1.18,s*.40,1.02),(1.36,s*.74,.62),.062); coil((-.92,s*.52,1.18),(-1.14,s*.76,.78),.078)
        text('09',(-.30,s*.614,.92),.26,WHT,(math.pi/2+ (.12),0,0 if s<0 else math.pi),p)
        for (x_,y_,z_) in((.30,.60,1.16),(-.05,.44,1.56),(-.62,.44,1.56),(.25,.66,.62),(-.62,.66,.62)): lathe([(-.05,.03),(-.03,.055),(.03,.055),(.05,.03)],(x_,s*y_,z_),(0,0,1),METAL,16,0,p,.006)
        for i in range(5): b_(p,(.66+i*.10,s*(.41-.022*i),.80-.022*i),(.045,.05,.10),BLK,(0,0,0),.006,0)
        for i in range(4):                            # gerigi capit
            x_=2.02+i*.13; c_(p,(x_,s*(.50-.03*abs(i-1)),.55),(x_+.02,s*(.40-.04*abs(i-1)),.60),.03,BONE,.003,n=10)
        c_(p,(1.625,s*.25,.70),(1.65,s*.25,.70),.032,LAMP,n=16,ol=0)
        for a_ in(-.035,.035): b_(p,(1.662,s*.25+a_,.70),(.01,.012,.16),METAL,bev=0,ol=0)
        for x_,R_,T_ in((-1.18,.60,1.0),(1.38,.46,.94)):
            for i in range(5): t=math.radians(40+i*25); rr=R_*1.13+.045; c_(p,(x_+math.cos(t)*rr,s*(T_+.13),R_+math.sin(t)*rr),(x_+math.cos(t)*rr,s*(T_+.165),R_+math.sin(t)*rr),.02,METAL,n=8,ol=0)
        c_(p,(-1.42,s*.30,.78),(-1.55,s*.62,.80),.04,RUB,n=10); b_(p,(-1.42,s*.42,1.22),(.22,.03,.12),BLK,ol=0); b_(p,(-1.60,s*.30,1.02),(.05,.16,.08),TAIL,ol=.008)
    lathe([(0,.15),(.03,.15),(.04,.05)],(-1.64,0,1.02),(-1,0,0),METAL,28,0,p,.01)
    for i in range(6): t=i*math.pi/3; b_(p,(-1.69,math.cos(t)*.085,1.02+math.sin(t)*.085),(.012,.11,.035),DARK,(t,0,0),0,0)
    for s in(-.045,.045): c_(p,(-1.62,s*1.6-.12*0,1.10),(-1.62,s*1.6,1.24),.02,REDD,n=8,ol=0)
    b_(p,(-.42,0,1.02),(.40,.40,.10),BLK,ol=0); b_(p,(.35,0,1.115),(.34,.10,.018),PU,(0,.12,0),.004,0); b_(p,(.92,0,.965),(.52,.12,.016),PU,(0,.24,0),.004,0)
    for x_ in(.48,.84,1.2): b_(p,(x_,0,1.0-.18*(x_-.35)),(.010,.60-.18*x_,.10),BLK,(0,.2,0),0,0) if False else None
    _tail=set(bpy.data.objects)
    P=[(-1.50,1.20),(-1.88,1.50),(-2.02,1.92),(-1.88,2.32),(-1.52,2.60),(-1.06,2.68)]
    for i in range(5):                                # kabel dan cincin ekor
        (x0,z0_),(x1,z1_)=P[i],P[i+1]; m=Vector(((x0+x1)/2,0,(z0_+z1_)/2)); d=Vector((x1-x0,0,z1_-z0_)).normalized(); o=Vector((-d.z,0,d.x)); r=.20-.02*i
        lathe([(-.03,r*.72),(-.03,r*.86),(.03,r*.86),(.03,r*.72)],m,d,METAL,24,0,p,.008,True)
        for s in(1,-1):
            q=Vector((x0,0,z0_)); c_(p,q+o*r*.72+Vector((0,s*r*.72,0)),q+o*r*.80+Vector((0,s*r*.72,0)),.018,METAL,n=8,ol=0); b_(p,q+Vector((0,s*r*.97,0)),(.16,.008,.05),EL if i%2 else BLK,(0,-math.atan2(d.z,d.x),0),0,0)
    curve([Vector((x,0,z))+Vector((x+1.35,0,z-1.95)).normalized()*(.24-.02*i) for i,(x,z) in enumerate(P)],[.022]*6,REDD,n=8,ol=.004)
    for i in range(3): lathe([(-.012,.125-.012*i),(-.012,.15-.012*i),(.012,.15-.012*i),(.012,.125-.012*i)],(-.86+i*.09,0,2.66-i*.014),(1,0,-.16),METAL,24,0,p,.006,True)
    TAIL_PARTS.update(set(bpy.data.objects)-_tail)
    for o in list(bpy.data.objects):
        if o not in b0 and o.parent is CAR: o.parent=p
    return p


def exhaust(name):
    """The pipes that breathe the turbo flames. Returns every opening: place, direction and radius."""
    chrome = paint('exC', '8d97bd', 'eef3ff'); burnt = paint('exB', '5a55b4', 'a7b6ff'); gold = paint('exG', 'c98a3c', 'ffe0a0')
    openings = []
    def tip(at, way, r, length=.34):
        """An open pipe end: flared, burnt blue and gold by the heat, with a dark throat."""
        at, way = Vector(at), Vector(way).normalized()
        L = length
        lathe([(-.02, r), (L * .30, r * 1.03)], at, way, gold, 30, 0, None, .008)
        lathe([(L * .28, r * 1.03), (L * .62, r * 1.12)], at, way, burnt, 30, 0, None, .008)
        lathe([(L * .60, r * 1.12), (L * .94, r * 1.28), (L, r * 1.30), (L, r * 1.10), (L * .45, r * .86), (L * .45, r * .80), (L * .58, r * 1.0)], at, way, chrome, 30, 0, None, .012, True)
        lathe([(L * .40, r * .98), (L * .985, r * 1.12)], at, way, BLK, 30, 0, None, 0)
        lathe([(L * .986, r * .62), (L * .990, r * .60)], at, way, HOT, 26, 0, None, 0)
        end = at + way * L
        openings.append(([round(-end.y, 3), round(end.z, 3), round(-end.x, 3)], [round(-way.y, 3), round(way.z, 3), round(-way.x, 3)], round(r * 1.1, 3)))
    def clamp(at, way, r): lathe([(-.022, r), (-.022, r + .022), (.022, r + .022), (.022, r)], at, way, DARK, 26, 0, None, .006, True)
    if name == 'ember':
        # Muscle car: one wide muffler and four fat tips below the bumper.
        lathe([(-.62, .06), (-.60, .13), (.60, .13), (.62, .06)], (-2.10, 0, .47), (0, 1, 0), chrome, 34, .01, None, .012)
        for y in (-.44, 0, .44): clamp((-2.10, y, .47), (0, 1, 0), .13)
        for s in (1, -1):
            tube([(-1.45, s * .52, .46), (-2.05, s * .52, .47)], .07, METAL, None)
            for y in (.24, .50):
                tube([(-2.14, s * y, .47), (-2.34, s * y, .47), (-2.46, s * y, .49)], .088, chrome, None); clamp((-2.30, s * y, .47), (1, 0, 0), .088)
                tip((-2.46, s * y, .49), (-1, 0, .07), .098)
    elif name == 'ironhorn':
        # Truck: tall stacks with heat shields, and two heavy pipes between the mud flaps.
        for s in (1, -1):
            lathe([(0, .118), (.02, .128), (.78, .128), (.80, .118), (.80, .100), (0, .100)], (.02, s * 1.088, 1.86), (0, s * .012, 1), chrome, 30, 0, None, .010, True)
            for i in range(5):
                for q in range(-1, 2):
                    a = q * .62; n = Vector((math.sin(a), s * math.cos(a), 0)); c = Vector((.02, s * 1.088, 1.98 + i * .135)) + n * .127
                    c_(None, c, c + n * .006, .028, BLK, n=12, ol=0)
            tip((-.10, s * 1.13, 2.92), (-.80, s * .12, .62), .108, .30)
            tube([(-1.30, s * .40, .56), (-2.20, s * .40, .52), (-2.42, s * .40, .52)], .105, METAL, None)
            lathe([(-.34, .10), (-.32, .17), (.32, .17), (.34, .10)], (-1.98, s * .40, .54), (1, 0, 0), chrome, 30, .01, None, .012)
            for x in (-1.80, -2.16): clamp((x, s * .40, .535), (1, 0, 0), .17)
            tip((-2.42, s * .40, .52), (-1, 0, .10), .125, .38)
    else:
        # Buggy: two long megaphones that sweep up beside the tail.
        for s in (1, -1):
            path = [(-1.30, s * .24, .64), (-1.68, s * .30, .64), (-1.98, s * .38, .76), (-2.12, s * .42, .86)]
            tube(path, .078, chrome, None)
            clamp((-1.50, s * .27, .64), (1, -s * .16, 0), .078); clamp((-1.84, s * .345, .705), (1, -s * .25, -.4), .078)
            for i in range(4): c_(None, (-1.36 + i * .07, s * (.24 + i * .012), .66), (-1.36 + i * .07, s * .30, .92), .030, BONE, n=12, ol=.004)
            tip((-2.12, s * .42, .86), (-1, s * .16, .52), .092, .46)
    print(name, 'exhaust openings in Godot axes', openings)
