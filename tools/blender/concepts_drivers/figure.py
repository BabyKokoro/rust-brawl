"""CONCEPT drivers. +X is where they look, +Y is their left hand."""
import sys, math
sys.path.insert(0, "/home/claude/rust-brawl/tools/blender")
from kit import *
import kit
from cars import plate
P = math.pi
SKIN = {}
def pt(n, c, l, **k):
    k = dict(dict(rust=0.0, wear=0.35), **k); return paint(n, c, l, **k)
LEATHER = pt("lea", "5a3b34", "b98a6a", wear=0.7); BLACKL = pt("blkl", "2b2540", "6c63a0", wear=0.6)
STRAP = pt("strap", "8a5a34", "e0ac72", wear=0.6)
EYE = glowing("eyeY", "ffd84a", 5); EYEC = glowing("eyeC", "35e6ff", 5); VENOM = glowing("ven", "8dff2e", 3)
GOLD = pt("gold", "f0ad24", "fff0a8", wear=0.5); CREAM = pt("cream", "eadcc0", "ffffff", wear=0.4)

def loftz(secs, mat, n=40, ol=0.018, along="z", smooth=True, bevel=0):
    """secs: (place, centre a, centre b, radius a, radius b, squareness). along z: a = x, b = y. along x: a = z, b = y."""
    V = []; F = []
    for pl, ca, cb, ra, rb, p in secs:
        for i in range(n):
            t = 2 * P * i / n; c, s = math.cos(t), math.sin(t)
            a = ca + ra * math.copysign(abs(c) ** (2 / p), c); b = cb + rb * math.copysign(abs(s) ** (2 / p), s)
            V.append((a, b, pl) if along == "z" else (pl, b, a))
    m = len(secs)
    for j in range(m - 1):
        for i in range(n): F.append((j*n+i, j*n+(i+1)%n, (j+1)*n+(i+1)%n, (j+1)*n+i))
    F += [tuple(range(n))[::-1], tuple(range((m-1)*n, m*n))]
    return add_mesh("loft", V, F, mat, bevel, 2, CAR, ol, smooth)
def blend(secs, k=5):
    """Catmull-Rom between the sections, so few numbers make a round shape."""
    out = []
    for i in range(len(secs) - 1):
        a, b, c, d = secs[max(i-1,0)], secs[i], secs[i+1], secs[min(i+2,len(secs)-1)]
        for j in range(k):
            t = j / k
            out.append(tuple(0.5*((2*q)+(-p+r)*t+(2*p-5*q+4*r-s)*t*t+(-p+3*q-3*r+s)*t**3) for p,q,r,s in zip(a,b,c,d)))
    out.append(secs[-1]); return [(*s[:3], max(s[3], .004), max(s[4], .004), max(s[5], 1.2)) for s in out]
def ball(c, r, mat, sq=(1,1,1), ol=0.014, n=28):
    k = 12
    return loftz([(c[2]-r*sq[2]*math.cos(P*i/k), c[0], c[1], max(.004, r*sq[0]*math.sin(P*i/k)), max(.004, r*sq[1]*math.sin(P*i/k)), 2) for i in range(k+1)], mat, n, ol)
def spike(c, d, h, r, mat, ol=0.012):
    d = Vector(d).normalized(); lathe([(0, r), (h*.5, r*.62), (h, .004)], c, d, mat, 20, 0, CAR, ol)
def ring(c, axis, R, r, mat, ol=0.01):
    lathe([(r*math.sin(2*P*i/10), R + r*math.cos(2*P*i/10)) for i in range(10)], c, axis, mat, 36, 0, CAR, ol, True)
def bent(pts, rs, mat, k=6, ol=0.016, n=22):
    """A smooth tube through a few points."""
    q = blend([(*p, r, r, 2) for p, r in zip(pts, rs)], k); curved_tube([s[:3] for s in q], [s[3] for s in q], mat, n, ol)
def bolts(pts, d, mat=METAL, r=0.022):
    for p in pts: lathe([(-.01, r), (.012, r*.9), (.02, r*.5)], p, d, mat, 8, 0, CAR, 0.005)
def quad(pts, mat, th=0.03, ol=0.01): plate(pts, th, mat, ol, 0.008)

def body(coat, w=0.9, deep=0.5, tall=1.55, neck=0.24, skin=None, arm=0.26, sleeves=None, arms="down", legs=None, boots=None):
    loftz(blend([(0.0, 0, 0, deep*.82, w*.70, 2.6), (0.45, .02, 0, deep*.84, w*.72, 2.6), (1.0, .05, 0, deep*1.02, w*.92, 2.6), (tall-.22, .0, 0, deep*.90, w*.92, 2.5), (tall-.02, -.02, 0, deep*.62, w*.60, 2.3), (tall+.10, 0, 0, neck*1.2, neck*1.3, 2), (tall+.32, 0.03, 0, neck, neck, 2)]), coat)
    sl = sleeves or coat
    for s in (1, -1):
        sh = (0, s*w*.92, tall-.30)
        if arms == "down":
            el = (-.10, s*(w+.30), tall-.98); ha = (.30, s*(w+.20), tall-1.50)
        elif arms == "crossed":
            el = (.10, s*(w+.26), tall-.95); ha = (deep+.20, -s*w*.12, tall-.80 - .1*s)
        elif arms == "hips":
            el = (-.12, s*(w+.62), tall-.92); ha = (.18, s*(w*.72+.12), tall-1.38)
        bent([sh, tuple((a+b)/2 for a, b in zip(sh, el)), el], [arm*1.05, arm, arm*.82], sl)
        bent([el, tuple((a*.55+b*.45) for a, b in zip(el, ha)), ha], [arm*.82, arm*.86, arm*.62], skin or sl)
        d = (Vector(ha) - Vector(el)).normalized()
        lathe([(-.22, arm*.86), (-.20, arm*.95), (0, arm*.90), (.02, arm*.7)], ha, d, BLACKL, 26, 0)
        h = Vector(ha) + d*.13
        ball(h, arm*.72, BLACKL, (1, .85, .95))
        if arms != "crossed":
            for i in range(4): ball(h + Vector((.12, s*(-.10+.07*i)*.8, -.10)), arm*.26, BLACKL, ol=.008, n=14)
    if legs:
        for s in (1, -1):
            bent([(0, s*w*.34, .10), (.05, s*w*.40, -.65), (-.02, s*w*.46, -1.35)], [w*.36, w*.30, w*.23], legs)
            loftz(blend([(-1.80, .10, s*w*.48, .36, .19, 3), (-1.62, .08, s*w*.48, .35, .19, 3), (-1.45, -.02, s*w*.47, .22, .19, 2.4), (-1.05, -.02, s*w*.45, .22, .22, 2.2)]), boots or BLACKL)
            block(CAR, (.10, s*w*.48, -1.82), (.76, .42, .08), RUBBER)
        loftz([(-.06, 0, 0, deep*.88, w*.74, 2.6), (.10, 0, 0, deep*.88, w*.74, 2.6)], STRAP); box((deep*.88, 0, .02), (.08, .26, .20), GOLD)

# ------------------------------------------------------------------ RAZE
BLUE = pt("rzb", "2f6f96", "a7dcff", wear=0.8, rust=.5); ORANGE = pt("rzo", "e2742a", "ffd09a", wear=0.7, rust=.4)
def raze_body(**k):
    skin = pt("rzs", "b8705a", "f0b090", wear=0.1)
    body(LEATHER, 1.02, .56, 1.55, .32, skin=k.pop("skin", skin), arm=.33, **k)
    # Chest plate from the hood of a truck, with a grill.
    loftz(blend([(.62, .20, 0, .47, .66, 3), (.9, .22, 0, .52, .78, 3), (1.22, .16, 0, .50, .74, 3), (1.36, .1, 0, .40, .56, 3)]), BLUE)
    for i in range(6): box((.70, -.30+.12*i, .98), (.10, .055, .34), METAL, (0, .06, 0))
    box((.69, 0, 1.18), (.12, .80, .07), ORANGE); box((.72, 0, .79), (.12, .80, .07), ORANGE)
    bolts([(.60, s*.60, z) for s in (1, -1) for z in (.85, 1.10)], (1, 0, 0), r=.035)
    for s in (1, -1):
        # A tyre cut in half as a shoulder pad, and horns on it.
        c = Vector((0, s*1.05, 1.34)); d = Vector((0, s*.8, .75)).normalized()
        lathe([(-.16, .40), (-.02, .43), (.10, .37), (.18, .24), (.21, .05)], c, d, ORANGE, 40)
        ring(c - d*.12, d, .41, .06, DARK)
        spike(c + d*.17, d, .44, .13, BONE)
        for a in (-.9, .9): spike(c + d*.06 + Vector((math.sin(a)*.31, 0, 0)), d + Vector((math.sin(a)*.9, 0, 0)), .26, .085, BONE)
        # Exhausts on the back.
        cylinder((-.52, s*.42, .9), (-.62, s*.52, 2.12), .115, METAL); cylinder((-.62, s*.52, 2.08), (-.80, s*.56, 2.42), .125, STEEL, .15)
        cylinder((-.795, s*.56, 2.41), (-.803, s*.56, 2.425), .115, HOT, ol=0)
        for i in range(3): ring((-.55 - .025*i, s*(.44 + .025*i), 1.25 + .28*i), (-.08, s*.08, 1), .118, .018, DARK)
        quad([(.50, s*.30, 1.46), (.62, s*.42, .70), (.60, s*.52, .70), (.44, s*.42, 1.46)], STRAP)
def raze_mask():
    raze_body()
    z = 2.12
    loftz(blend([(z-.50, .10, 0, .34, .33, 3.2), (z-.32, .08, 0, .45, .44, 3.4), (z, .02, 0, .47, .47, 3.2), (z+.26, -.02, 0, .44, .44, 2.8), (z+.44, -.04, 0, .30, .30, 2.4), (z+.50, -.04, 0, .06, .06, 2)]), BLUE)
    # Jaw like a bumper.
    loftz(blend([(z-.58, .26, 0, .28, .30, 4), (z-.36, .28, 0, .36, .42, 4), (z-.16, .24, 0, .34, .40, 4)]), ORANGE)
    for i in range(7): box((.645, -.27+.09*i, z-.36), (.04, .045, .24), BLACK, ol=0)
    for s in (1, -1):
        quad([(.50, s*.05, z+.02), (.50, s*.05, z-.08), (.36, s*.42, z+.0), (.36, s*.42, z+.16)], BLACK, .05, 0)
        quad([(.535, s*.10, z+.0), (.535, s*.10, z-.055), (.435, s*.34, z+.01), (.435, s*.34, z+.095)], EYE, .05, 0)
        quad([(.60, s*.02, z+.10), (.60, s*.02, z+.0), (.42, s*.47, z+.14), (.38, s*.47, z+.28)], ORANGE, .08)
        spike((.40, s*.36, z-.42), (.6, s*.9, .75), .36, .10, BONE)
        lathe([(0, .15), (.06, .15), (.08, .10)], (-.02, s*.44, z-.02), (0, s, 0), METAL, 24); bolts([(-.02+.09*math.cos(a), s*.505, z-.02+.09*math.sin(a)) for a in (0, 1.57, 3.14, 4.71)], (0, s, 0), DARK, .02)
        quad([(-.10, s*.28, z+.36), (.12, s*.30, z+.36), (.0, s*.42, z+.74)], BLUE, .10)
    bent([(.36, 0, z+.26), (.60, 0, z+.36), (.76, 0, z+.58), (.78, 0, z+.92)], [.17, .14, .09, .012], BONE)
    ring((.43, 0, z+.29), (1, 0, .35), .165, .035, METAL)
    spike((.12, 0, z+.42), (.35, 0, 1), .26, .09, BONE)
    box((.52, 0, z-.02), (.10, .09, .26), ORANGE, (0, -.15, 0))
    bolts([(.05+.30*math.cos(a), .30*math.sin(a), z+.40) for a in (2.2, 3.1, 4.0)], (0, 0, 1), r=.03)
def raze_beast():
    hide = pt("hide", "7d7a92", "c8c4e0", wear=.35)
    raze_body(skin=hide)
    z = 2.08
    loftz(blend([(-.46, z+.10, 0, .10, .12, 2), (-.38, z+.10, 0, .34, .33, 2.2), (-.10, z+.08, 0, .47, .45, 2.3), (.18, z+.02, 0, .44, .43, 2.4), (.46, z-.12, 0, .35, .33, 2.5), (.76, z-.20, 0, .32, .33, 2.8), (.93, z-.22, 0, .27, .30, 2.8), (1.0, z-.22, 0, .10, .14, 2.2)]), hide, along="x")
    bent([(.78, 0, z+.02), (.92, 0, z+.26), (.96, 0, z+.56), (.86, 0, z+.94)], [.19, .15, .095, .01], BONE)
    bent([(.42, 0, z+.16), (.50, 0, z+.34), (.47, 0, z+.56)], [.12, .08, .01], BONE)
    ring((.84, 0, z+.12), (.5, 0, 1), .175, .03, METAL)
    bent([(.96, -.26, z-.38), (.88, 0, z-.46), (.96, .26, z-.38)], [.02, .03, .02], BLACK, ol=0)
    for s in (1, -1):
        ball((.26, s*.375, z+.10), .09, BLACK, ol=0); ball((.315, s*.40, z+.10), .062, EYE, ol=0)
        quad([(.44, s*.30, z+.10), (.40, s*.38, z+.17), (.12, s*.48, z+.26), (.12, s*.36, z+.30)], hide, .09)
        ball((.965, s*.15, z-.15), .06, BLACK, (.6, 1, 1.1), ol=0)
        bent([(-.12, s*.30, z+.42), (-.16, s*.42, z+.62), (-.10, s*.47, z+.82)], [.10, .14, .02], hide); 
        quad([(-.04, s*.36, z+.52), (-.02, s*.50, z+.62), (-.05, s*.47, z+.76)], pt("inear", "b0727e", "e0a0a8"), .03, 0)
        for i in range(3): bent([(.50+.10*i, s*.33, z+.02-.05*i), (.52+.10*i, s*.345, z-.12-.05*i), (.50+.10*i, s*.33, z-.26-.05*i)], [.012]*3, BLACK, ol=0)
        bent([(.72, s*.32, z-.36), (.80, s*.46, z-.34), (.84, s*.48, z-.16)], [.06, .05, .008], BONE)
    ring((-.05, .56, z+.70), (1, 0, 0), .07, .015, GOLD)
def raze_human():
    raze_body()
    sk = pt("sk", "c47c62", "f6bd9c", wear=.05); hair = pt("hair", "d9541e", "ffb060", wear=.3)
    z = 2.08
    loftz(blend([(z-.50, .14, 0, .22, .24, 3), (z-.38, .12, 0, .33, .34, 3), (z-.12, .05, 0, .38, .385, 2.8), (z+.16, .0, 0, .39, .38, 2.5), (z+.36, -.03, 0, .31, .30, 2.3), (z+.45, -.04, 0, .08, .08, 2)]), sk)
    bent([(.38, 0, z+.08), (.50, 0, z-.06), (.44, 0, z-.14)], [.05, .095, .07], sk, ol=.01)
    loftz(blend([(z-.74, .32, 0, .05, .06, 2), (z-.58, .24, 0, .22, .24, 3), (z-.36, .16, 0, .335, .365, 3), (z-.20, .10, 0, .35, .385, 3), (z-.16, .08, 0, .30, .34, 3)]), hair)
    box((.485, 0, z-.29), (.08, .26, .075), BLACK, ol=0); [box((.51, -.09+.045*i, z-.27), (.05, .035, .04), CREAM if i != 1 else GOLD, ol=0) for i in range(5)]
    bent([(.46, -.24, z-.24), (.52, 0, z-.17), (.46, .24, z-.24)], [.05, .065, .05], hair, ol=.01)
    for i in range(8):
        a = i/7; plate([(.30-.62*a, 0, z+.36+.04*math.sin(P*a)), (.14-.62*a, 0, z+.36+.04*math.sin(P*a)), (.04-.72*a, 0, z+.64+.20*math.sin(P*a))], .13, hair, .012)
    for s in (1, -1):
        d = Vector((1, s*.22, 0)).normalized(); c = Vector((.36, s*.18, z+.08))
        lathe([(-.06, .16), (.07, .165), (.10, .13)], c, d, METAL, 30); lathe([(.095, .125), (.115, .11)], c, d, EYE, 30, 0, CAR, 0)
        ball((.0, s*.39, z-.02), .10, sk, (.8, .5, 1.1))
        quad([(.46, s*.04, z+.24), (.42, s*.34, z+.34), (.42, s*.34, z+.27), (.46, s*.04, z+.18)], hair, .06, .008)
    ring((-.0, 0, z+.10), (.12, 0, 1), .395, .035, BLACKL)
    bent([(.36, .30, z-.02), (.40, .27, z-.12), (.36, .29, z-.20)], [.013]*3, pt("scar", "8a3a3a", "8a3a3a"), ol=0)
    ring((.03, -.42, z-.14), (0, 1, 0), .055, .013, GOLD)

# ------------------------------------------------------------------ SLICK
LIME = pt("lime", "86b81e", "e4ff8a", wear=.6); PURP = pt("purp", "3a2a5e", "8d78c8", wear=.6)
def slick():
    body(PURP, .74, .40, 1.50, .19, arm=.20, sleeves=BLACKL)
    for i, z in enumerate((.42, .66, .90, 1.14)):
        loftz(blend([(z-.10, .10, 0, .34, .40+.04*i, 2.6), (z, .14, 0, .36, .44+.04*i, 2.6), (z+.12, .08, 0, .33, .42+.04*i, 2.6)]), LIME)
    for i in range(5):
        a = i/4; c = Vector((.53-.02*i, .40-.80*a, 1.26-.62*a)); cylinder(c - Vector((0,0,.09)), c + Vector((0,0,.09)), .050, VENOM, ol=.008); cylinder(c + Vector((0,0,.09)), c + Vector((0,0,.13)), .055, METAL)
    quad([(.50, .52, 1.32), (.50, -.46, .56), (.50, -.46, .44), (.50, .52, 1.20)], STRAP, .04)
    z = 2.0
    # Hood
    loftz(blend([(z-.62, -.10, 0, .44, .50, 2.2), (z-.36, -.10, 0, .43, .45, 2.2), (z, -.10, 0, .45, .45, 2.2), (z+.30, -.12, 0, .41, .38, 2.1), (z+.52, -.20, 0, .26, .20, 2), (z+.64, -.34, 0, .06, .04, 2)]), LIME)
    loop = [(.30+.05*math.cos(t), .36*math.cos(t), z-.04+.46*math.sin(t)) for t in [2*P*i/24 for i in range(25)]]
    loop = [(.24 + (.06 if b > z else -.02), a, b) for _, a, b in loop]
    curved_tube(loop, [.055]*25, PURP, 14, .012)
    loftz(blend([(z-.46, .10, 0, .22, .24, 2.6), (z-.26, .12, 0, .29, .31, 2.6), (z, .08, 0, .30, .32, 2.6), (z+.26, .02, 0, .27, .28, 2.4), (z+.38, -.05, 0, .10, .1, 2)]), BLACKL)
    loftz(blend([(.30, z-.24, 0, .20, .23, 3), (.44, z-.25, 0, .17, .19, 3), (.54, z-.27, 0, .10, .12, 3)]), DARK, along="x")
    lathe([(0, .085), (.06, .085), (.07, .06)], (.53, 0, z-.27), (1, 0, -.15), METAL, 20)
    for s in (1, -1):
        d = Vector((.75, s*.75, -.35)).normalized(); c = Vector((.38, s*.17, z-.30))
        cylinder(c, c+d*.20, .10, DARK); cylinder(c+d*.20, c+d*.30, .125, LIME); cylinder(c+d*.30, c+d*.312, .095, BLACK, ol=0)
        # Pincers
        bent([(.42, s*.30, z-.42), (.60, s*.34, z-.50), (.74, s*.20, z-.50), (.78, s*.05, z-.46)], [.05, .06, .045, .006], LIME)
        quad([(.375, s*.05, z+.06), (.375, s*.06, z-.04), (.32, s*.27, z+.10), (.31, s*.29, z+.20)], EYEC, .05, 0)
        quad([(.42, s*.02, z+.10), (.41, s*.03, z+.05), (.33, s*.31, z+.20), (.31, s*.31, z+.28)], PURP, .05)
        loftz(blend([(1.10, 0, s*.80, .24, .22, 2.4), (1.30, 0, s*.80, .27, .24, 2.4), (1.44, 0, s*.72, .16, .16, 2.2)]), LIME)
        spike((-.02, s*.98, 1.34), (-.2, s, .5), .22, .06, BONE)
    # The tail over the head
    pts = [(-.45, .10, .7), (-.95, .16, 1.0), (-1.20, .20, 1.7), (-1.10, .22, 2.4), (-.65, .22, 2.92), (-.05, .20, 3.0)]
    q = blend([(*p, .16-.012*i, 0, 2) for i, p in enumerate(pts)], 3)
    for i in range(len(q)-1):
        a, b = Vector(q[i][:3]), Vector(q[i+1][:3]); d = b-a
        cylinder(a+d*.02, b-d*.12, .17-.004*i, LIME if i % 2 else PURP, .15-.004*i, 22, 0); ring(b-d*.06, d, .10, .03, METAL)
    t = Vector(q[-1][:3]); ball(t, .16, PURP); bent([t+Vector((.08,0,.0)), t+Vector((.34,0,-.02)), t+Vector((.48,0,-.30))], [.11, .085, .006], EYEC, ol=.01)

# ------------------------------------------------------------------ WARDEN
NAVY = pt("navy", "2c4a86", "a9c8ff", wear=.55); BROWN = pt("brn", "6b4636", "b98c70", wear=.4)
def feather(base, d, L, w, nrm, m=CREAM, tip=GOLD):
    base = Vector(base); d = Vector(d).normalized(); n = Vector(nrm); s = d.cross(n).normalized()
    quad([base-s*w*.35, base+d*L*.72-s*w*.5, base+d*L*.72+s*w*.5, base+s*w*.35], m, .035); quad([base+d*L*.72-s*w*.5, base+d*L, base+d*L*.72+s*w*.5], tip, .035)
def warden():
    body(NAVY, .82, .43, 1.55, .22, arm=.23)
    loftz([(0.0, .03, 0, .37, .60, 2.6), (.5, .05, 0, .38, .61, 2.6)], NAVY)
    quad([(.50, .20, 1.44), (.49, .26, .30), (.49, -.26, .30), (.50, -.20, 1.44)], CREAM, .04)
    for s in (1, -1):
        for i in range(4): lathe([(-.02, .05), (.02, .05), (.035, .03)], (.52, s*.155, .45+.27*i), (1, 0, 0), GOLD, 20, 0, CAR, .008)
        quad([(.46, s*.22, 1.62), (.55, s*.24, 1.0), (.50, s*.50, 1.20), (.38, s*.52, 1.52)], BROWN, .05)
        c = Vector((0, s*.86, 1.38)); lathe([(-.10, .27), (.02, .28), (.10, .20), (.13, .04)], c, (0, s*.55, .83), GOLD, 34)
        for i in range(5):
            a = -.9 + .45*i; feather(c+Vector((math.sin(a)*.20, s*.12, -.02)), (math.sin(a)*.8, s*.9, -.55), .44, .17, (0, s*.5, .8), NAVY if i % 2 else CREAM)
    quad([(.56, .46, 1.02), (.56, .30, 1.02), (.57, .38, .86)], RED, .03); lathe([(0, .07), (.02, .07)], (.555, .38, .84), (1, 0, 0), GOLD, 8)
    # High collar
    n = 26; V = []; F = []
    for j, (r1, h) in enumerate(((.30, 1.52), (.42, 1.98), (.38, 1.98), (.27, 1.52))):
        for i in range(n):
            t = .62 + (2*P-1.24)*i/(n-1); V.append((r1*math.cos(t)*1.05-.02, r1*math.sin(t)*1.1, h - (.16*max(0, math.cos(t)) if j in (1, 2) else 0)))
    for j in range(4):
        for i in range(n-1): F.append((j*n+i, j*n+i+1, ((j+1)%4)*n+i+1, ((j+1)%4)*n+i))
    F += [(0, n, 2*n, 3*n), (n-1, 4*n-1, 3*n-1, 2*n-1)]; add_mesh("col", V, F, BROWN, 0, 2, CAR, .016)
    z = 2.16
    loftz(blend([(z-.42, .06, 0, .24, .24, 2.6), (z-.24, .06, 0, .34, .32, 2.5), (z+.02, .02, 0, .39, .37, 2.3), (z+.28, -.04, 0, .34, .32, 2.2), (z+.42, -.08, 0, .14, .13, 2)]), CREAM)
    loftz(blend([(z+.06, -.05, 0, .41, .40, 2.3), (z+.28, -.08, 0, .37, .355, 2.2), (z+.44, -.12, 0, .16, .15, 2), (z+.46, -.12, 0, .02, .02, 2)]), NAVY)
    # Beak
    loftz(blend([(.28, z-.06, 0, .19, .21, 2.6), (.50, z-.07, 0, .17, .165, 2.4), (.70, z-.14, 0, .125, .105, 2.2), (.82, z-.26, 0, .07, .055, 2), (.84, z-.38, 0, .012, .012, 2)]), GOLD, along="x")
    for s in (1, -1):
        quad([(.395, s*.17, z+.10), (.40, s*.17, z+.0), (.27, s*.335, z+.06), (.26, s*.335, z+.14)], BLACK, .05, 0)
        quad([(.60, s*.02, z+.14), (.42, s*.20, z+.13), (.14, s*.42, z+.26), (.20, s*.33, z+.32), (.44, s*.10, z+.24)], GOLD, .07)
        ball((.535, s*.11, z-.02), .025, BLACK, ol=0)
    quad([(.415, -.18, z+.075), (.415, -.18, z+.025), (.31, -.32, z+.07), (.30, -.32, z+.115)], EYE, .05, 0)
    c = Vector((.36, .25, z+.06)); d = Vector((1, .30, 0)).normalized()
    cylinder(c-d*.05, c+d*.20, .12, METAL); cylinder(c+d*.20, c+d*.26, .14, GOLD); cylinder(c+d*.26, c+d*.275, .11, EYEC, ol=0); cylinder((.10, .40, z+.06), (.10, .46, z+.06), .13, METAL)
    for i in range(7):
        a = (i-3)/3; feather((-.18, a*.20, z+.34-.06*a*a), (-.75, a*.75, 1.0-.3*a*a), .62-.12*abs(a), .17, (1, 0, .7), CREAM if i % 2 else BROWN)

# ------------------------------------------------------------------ MAGPIE
INKB = pt("inkb", "20264a", "6f8fe0", wear=.5); SKY = pt("sky", "4a9be8", "d0ecff", wear=.5); WH = pt("whm", "ece8f4", "ffffff", wear=.3)
def magpie(**k):
    body(INKB, .72, .38, 1.48, .18, arm=.19, sleeves=SKY, **k)
    loftz(blend([(.10, .06, 0, .32, .42, 2.5), (.6, .10, 0, .33, .44, 2.5), (1.12, .10, 0, .34, .52, 2.5), (1.30, .04, 0, .28, .40, 2.4)]), WH)
    for s in (1, -1): quad([(.40, s*.14, 1.36), (.49, s*.10, .1), (.40, s*.42, .1), (.36, s*.52, 1.2)], INKB, .06)
    # Belt with things that belonged to others
    q = [Vector((.53-.10*abs(t), .46-.92*(t+1)/2, 1.22-.80*(t+1)/2)) for t in [-1+2*i/8 for i in range(9)]]
    quad([q[0]+Vector((-.06,0,.07)), q[-1]+Vector((-.06,0,.07)), q[-1]+Vector((-.06,0,-.07)), q[0]+Vector((-.06,0,-.07))], STRAP, .03) if False else [box((q[i]+q[i+1])/2, (.04, .16, .13), STRAP, (.72, 0, 0), ol=.01) for i in range(8)]
    for i, p in enumerate(q[1:-1]):
        c = p + Vector((.05, 0, -.03))
        if i % 3 == 0: lathe([(-.02, .045), (-.02, .10), (.02, .10), (.02, .045)], c, (1, 0, 0), GOLD, 6*2, 0, CAR, .008, True)
        elif i % 3 == 1: ring(c+Vector((0,0,-.05)), (1, 0, 0), .06, .015, METAL); box(c+Vector((.02, 0, -.20)), (.03, .04, .20), GOLD, ol=.007); box(c+Vector((.02, .03, -.27)), (.03, .06, .03), GOLD, ol=.007)
        else: lathe([(0, .085), (.03, .085), (.035, .06)], c, (1, 0, 0), METAL if i > 3 else RED_LAMP, 8, 0, CAR, .008)
    # Scarf
    for a, r in ((1.50, .30), (1.60, .27)): ring((.03, 0, a), (.1, .06*(1 if r > .28 else -1), 1), r, .095, SKY, .014)
    bent([(-.20, .22, 1.52), (-.52, .52, 1.50), (-.90, .72, 1.62), (-1.22, 1.02, 1.50)], [.10, .11, .12, .05], SKY)
    z = 2.02
    loftz(blend([(z-.42, .06, 0, .22, .22, 2.5), (z-.24, .06, 0, .33, .31, 2.4), (z, .02, 0, .38, .37, 2.2), (z+.26, -.02, 0, .34, .33, 2.1), (z+.42, -.05, 0, .16, .16, 2), (z+.45, -.05, 0, .02, .02, 2)]), INKB)
    loftz(blend([(z+.10, .0, 0, .392, .385, 2.2), (z+.17, -.01, 0, .385, .378, 2.2), (z+.22, -.01, 0, .37, .36, 2.1)], 3), WH)
    # Slim beak
    loftz(blend([(.26, z-.13, 0, .13, .17, 2.4), (.44, z-.14, 0, .105, .115, 2.2), (.70, z-.17, 0, .065, .06, 2), (.98, z-.23, 0, .008, .008, 2)]), BLACKL, along="x")
    bent([(.38, .13, z-.17), (.62, .075, z-.19), (.92, .012, z-.235)], [.010]*3, GOLD, ol=0); bent([(.38, -.13, z-.17), (.62, -.075, z-.19), (.92, -.012, z-.235)], [.010]*3, GOLD, ol=0)
    for s in (1, -1):
        d = Vector((1, s*.34, .06)).normalized(); c = Vector((.29, s*.17, z+.05))
        lathe([(-.05, .17), (.09, .175), (.12, .135)], c, d, GOLD if s > 0 else METAL, 34); lathe([(.112, .13), (.13, .12), (.145, .06)], c, d, SKYG, 34, 0, CAR, 0)
        quad([c+d*.05+Vector((.06, s*-.17, .10)), c+d*.05+Vector((.06, s*-.17, .19)), c+d*.05+Vector((.03, s*.17, .20)), c+d*.05+Vector((.03, s*.17, .13))], INKB, .05)
        cylinder((0, s*.35, z-.02), (0, s*.43, z-.02), .12, METAL)
        lathe([(-.05, .19), (.04, .20), (.10, .10)], (0, s*.70, 1.28), (0, s*.6, .8), SKY, 30)
    cylinder((.22, 0, z+.36), (.36, 0, z+.35), .085, METAL); cylinder((.36, 0, z+.35), (.372, 0, z+.35), .065, HEAD, ol=0)
    for i in range(5):
        a = (i-2)/2; feather((-.30, a*.10, z+.18), (-1.0, a*.50, .35-.10*abs(a)), .95-.18*abs(a), .15, (.3, 0, 1), INKB if i % 2 else SKY, WH if i % 2 else SKY)
SKYG = glowing("skyg", "ffe27a", 2.2)

FIGS = dict(raze_mask=raze_mask, raze_beast=raze_beast, raze_human=raze_human, slick=slick, warden=warden, magpie=magpie)
RIMC = dict(raze="ff5a36", slick="a6e02e", warden="ffc23a", magpie="5bbcff")
if __name__ == "__main__":
    who, W, S = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    FIGS[who]()
    kit.PICTURE.width = W; kit.PICTURE.height = int(W*1.12); kit.PICTURE.samples = S; kit.PICTURE.path = f"/tmp/drv/{who}.png"
    evening_sky(.55, [(0, "6a4a9c"), (.4, "4a3a8a"), (1, "2a2460")]); scene.render.film_transparent = True
    aim_camera((7.4, -3.6, 2.35), (.0, 0, 1.78 if who == "slick" else 1.62), 70 if who == "slick" else 78); scene.render.image_settings.color_mode = "RGBA"
    add_light("AREA", (5, -5, 6), 620, "fff0dc", 2.5, (0, 0, 1.6)); add_light("AREA", (-3.5, 4.5, 3.5), 900, RIMC[who.split("_")[0]], 2, (0, 0, 1.6)); add_light("AREA", (-3, -5, 2.5), 420, "ff4fa0", 2, (0, 0, 1.6)); add_light("AREA", (6, 3, 1.5), 130, "7fb0ff", 3, (0, 0, 1.6))
    bpy.ops.render.render(write_still=True)
