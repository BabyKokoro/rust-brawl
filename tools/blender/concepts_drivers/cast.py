"""The four drivers as realistic people. CONCEPT."""
from human import *
UN = "expression/units/caucasian/"
def fields(h):
    r = h.rest; h.x, h.y, h.z = r[:, 0], r[:, 1], r[:, 2]; n = len(r); w = np.zeros(n)
    for b, ws in WEIGHTS.items():
        if any(k in b for k in ("upperarm", "lowerarm", "wrist", "finger", "metacarpal")):
            for i, k in ws: w[int(i)] += k
    h.arm = np.clip(w, 0, 1); S = np.array(h.joint(RIG["bones"]["upperarm01.L"]["head"])); W = np.array(h.joint(RIG["bones"]["wrist.L"]["head"])); d = (W-S)/np.linalg.norm(W-S); L = np.linalg.norm(W-S)
    q = r.copy(); q[:, 1] = np.abs(q[:, 1]); h.t = ((q - S) @ d) / L; h.t[h.arm < .02] = 0  # 0 at the shoulder, 1 at the wrist
    e = h.rest[GROUPS_IDX["helper-l-eye"]].mean(0); h.eye = e; h.er = np.ptp(h.rest[GROUPS_IDX["helper-l-eye"]][:, 2])/2
A = lambda *a: np.minimum.reduce(a)
O = lambda *a: np.maximum.reduce(a)
def wear(h, m, mat, off, group="helper-tights", it=5, ol=.0022, thick=.004, bump=(.07, .010), sub=1):
    """Cloth where the field m is above 0."""
    G = GROUPS[group]; n0 = normals(h.v, G); m = np.where(m, 1., -1.) if m.dtype == bool else m; v, F = cut(h.v + n0 * off, G, m); return make("cloth", relax(v, F, it), F, mat, ol, sub, thick, None, bump)
def hide(h, m): h.shown = ~m
ARMS = {"upperarm01.L": [("x", -30)], "upperarm01.R": [("x", 30)], "lowerarm01.L": [("y", -14)], "lowerarm01.R": [("y", -14)]}
def person(shape, pose, scale=1.0, look=(0, 0)):
    h = Human(shape, pose, scale); fields(h); h.look = look; return h

# ---- hair ----
def scalp(h, line=0.0, side=0):
    """Places where hair can grow: (position, normal) on the unposed head."""
    top = h.rest[GROUPS_IDX["body"], 2].max(); s = h.eye[2]; out = []; n = normals(h.rest, GROUPS["body"]); H = top - s
    for i in GROUPS_IDX["body"]:
        x, y, z = h.rest[i]
        if z < s - .09 or np.hypot(x - .03, y) > .13: continue
        f = np.clip((x + .035) / .115, 0, 1); edge_ = s + H * (-.55 + 1.12 * f ** 1.1) + line - side*np.clip((abs(y)-.045)/.018, 0, 1)*(x < .075)
        ear = abs(y) > .058 and -.005 < x < .045 and z < s + .022
        if z > edge_ and not ear: out.append(i)
    return np.array(out), n
def cap(h, m, mat, off=.004):
    F = [f for f in GROUPS["body"] if all(m[i] for i in f)]; n = normals(h.v, GROUPS["body"]); make("cap", relax(h.v + n*off, F, 2), F, mat, .0018, 1, 0)
def grow(h, H, root, flow, L, lift=.006, r=.004, droop=0, steps=8, flat=.5, hug=True):
    """One lock that follows the head. flow(p) gives the direction to comb."""
    if not hasattr(h, "rbvh"): h.on_face(0, h.eye[2])
    p = Vector(root); pts = [p.copy()]
    for i in range(steps):
        d = Vector(flow(p)); a, n, _, dist = h.rbvh.find_nearest(p)
        out = (p - a).dot(n)
        d = d + Vector((0, 0, -droop * (i / steps)))
        if hug and out < lift*2.5: d = (d - n * d.dot(n)).normalized()
        else: d.normalize()
        p = p + d * (L / steps)
        a, n, _, dist = h.rbvh.find_nearest(p); up = lift * min(1, (i + 1.5) / 3)
        if hug and (p - a).dot(n) < up: p = a + n * up
        pts.append(p.copy())
    M = h.world["head"]; H.add([M @ q for q in pts], r, flat)
def band(h, z0, z1, mat, off=.006, tilt=0, thick=.004):
    zz = h.z - tilt * (h.x - .03); wear(h, A(zz-z0, z1-zz, h.z-h.eye[2]+.05), mat, off, "body", 2, .0016, thick, None, 0)
def head_pt(h, x, y, z): return h.world["head"] @ Vector((x, y, z))
def goggles(h, z, mat, lens, r=.030, gap=.036, x=None, tilt=.5):
    for s in (1, -1):
        p = h.on_face(s*gap, z); a = p[0]; d = (h.turn("head", (1, s*.28, tilt)) ).normalized(); c = a + d*.004
        lathe([(-.012, r*1.02), (.014, r*1.05), (.020, r*.95), (.020, r*.80), (.012, r*.78)], c, d, mat, 32, 0, CAR, .0018)
        lathe([(.013, r*.80), (.017, r*.55), (.018, .002)], c, d, lens, 28, 0, CAR, 0)
        for i in range(6): b = 2*P*i/6; u = d.orthogonal().normalized(); w = d.cross(u); lathe([(0, .0026), (.002, .002)], c + (u*math.cos(b)+w*math.sin(b))*r*.93 + d*.019, d, BLACK, 8, 0, CAR, 0)
    a, b = h.on_face(-gap+r, z), h.on_face(gap-r, z)
    cylinder(h.on_face(-.010, z)[0]+h.turn("head", (.010, 0, 0))*.012, h.on_face(.010, z)[0]+h.turn("head", (1, 0, 0))*.012, .006, mat, ol=.0015)
def boots(h, mat, top=.30, off=.014):
    wear(h, top-h.z, mat, off, it=3, bump=(.08, .008)); wear(h, A(top+.006-h.z, h.z-top+.030), STRAP2, off+.005, it=2, bump=None)
    for s in "LR":
        a = h.at("foot."+s); M = h.world["foot."+s].to_3x3(); toe = h.at("foot."+s, end="tail"); c = h.v[[i for i in GROUPS_IDX["helper-tights"] if h.z[i] < .05 and (h.y[i] > 0) == (s == "L")]]; m = Vector(c.mean(0))
        fw = M @ Vector((1, .22 if s == "L" else -.22, 0)).normalized(); fw.normalize(); up = (M @ Vector((0, 0, 1))).normalized(); sd = up.cross(fw); V = []; n = 28
        for zz in (-.030, .002):
            for i in range(n): t = 2*P*i/n; V.append(m + fw*math.copysign(abs(math.cos(t))**.8, math.cos(t))*.155 + sd*math.copysign(abs(math.sin(t))**.8, math.sin(t))*.056 + up*(zz - .008))
        add_mesh("sole", V, [tuple(range(n))[::-1], tuple(range(n, 2*n))] + [(i, (i+1)%n, n+(i+1)%n, n+i) for i in range(n)], RUBBER, .004, 2, CAR, .0025)
STRAP2 = cloth("st2", "6a4128", "c99058", wear=.5); BLK = cloth("blk2", "2a2632", "7a7390", 200, .4, .55); BRASS = pt("brass", "b98a34", "ffe9a0", wear=.6); STEEL2 = pt("ste2", "6b7080", "d8def0", wear=.6)
def belt(h, z=.955, mat=STRAP2, off=.026, buckle=BRASS):
    wear(h, A(h.z-z+.024, z+.024-h.z, .1-h.arm), mat, off, it=3, bump=None); q = h.v[[i for i in GROUPS_IDX["helper-tights"] if abs(h.z[i]-z) < .03 and abs(h.y[i]) < .02 and h.x[i] > 0]]; c = Vector(q.mean(0)); f = h.turn("spine05", (1, 0, 0))
    box(c + f*(off+.010), (.012, .060, .046), buckle, bevel=.003, ol=.002); box(c + f*(off+.015), (.010, .034, .022), BLACK, bevel=0, ol=0)
def gloves(h, mat, t0=.93, off=.0022, fingers=True):
    B = GROUPS_IDX["body"]; m = A(h.t-t0, h.arm-.5); wear(h, m, mat, off, "body", 0, .0018, 0, None); wear(h, A(h.t-t0+.05, t0+.09-h.t, h.arm-.5), mat, .009, "body", 1, .0018, .003, None)
def pants(h, mat, off=.013, top=1.0, low=.16): wear(h, A(top-h.z, h.z-low, .2-h.arm), mat, off, it=6, bump=(.10, .018))
def collar(h, mat, tall=.085, r=.082, gap=.9, off=.02, back=.03):
    """A stand-up collar that is open in front."""
    c = h.at("neck01", (.005, 0, -.022)); R = h.world["neck01"].to_3x3(); n = 30; V = []; F = []
    for j, (rr, zz) in enumerate(((r*1.12, 0), (r*1.30, tall), (r*1.20, tall), (r*1.02, 0))):
        for i in range(n): t = gap + (2*P-2*gap)*i/(n-1); k = .5-.5*math.cos(t); V.append(c + R @ Vector((rr*math.cos(t)*1.02, rr*math.sin(t)*1.08, zz + (back*k if j in (1, 2) else -.015*(1-k)))))
    for j in range(4):
        for i in range(n-1): F.append((j*n+i, j*n+i+1, ((j+1)%4)*n+i+1, ((j+1)%4)*n+i))
    F += [(0, n, 2*n, 3*n), (n-1, 4*n-1, 3*n-1, 2*n-1)]; ob = add_mesh("col", V, F, mat, 0, 2, CAR, .0025); return ob
def scarf(h, mat, r=.032, tail=True):
    c = h.at("neck01", (.012, 0, .010)); up = h.turn("neck01", (0, 0, 1))
    for k, (dz, R, rr) in enumerate(((-.020, .083, r), (.018, .078, r*.9), (-.002, .090, r*.8))):
        n = 28; pts = []; f = h.turn("neck01", (1, 0, 0)); s = up.cross(f)
        for i in range(n+1): a = 2*P*i/n; pts.append(c + f*math.cos(a)*R + s*math.sin(a)*R*1.05 + up*(dz + .012*math.sin(a*2+k*2) - .022*math.cos(a)))
        curved_tube(pts, [rr*(1+.12*math.sin(7*2*P*i/n+k)) for i in range(n+1)], mat, 14, .0022)
def flat_strip(pts, w, mat, nrm, th=.004, ol=.002):
    pts = [Vector(p) for p in pts]
    for a, b in zip(pts, pts[1:]):
        d = (b-a).normalized(); s = d.cross(Vector(nrm)).normalized()*w/2; plate([a-s, a+s, b+s, b-s], th, mat, ol, .001)
def strap_over(h, y0, z0, y1, z1, w, mat, off=.030, n=12, back=False):
    """A belt across the chest that lies on the clothes."""
    T = BVHTree.FromPolygons([tuple(q) for q in h.v], GROUPS["helper-tights"]); R = h.world["spine02"].to_3x3(); O = h.at("spine02"); f = R @ Vector((-1 if not back else 1, 0, 0)); pts = []; N = []
    base = h.at("spine02") - (h.world["spine02"].to_3x3() @ Vector(h.joint(RIG["bones"]["spine02"]["head"])))
    for i in range(n+1):
        t = i/n; q = Vector((0, y0+(y1-y0)*t, z0+(z1-z0)*t)); s = base + R @ q - f*.6; a, nn, _, _ = T.ray_cast(s, f)
        if a: pts.append(a + nn*off); N.append(nn)
    V = []; F = []; m = len(pts)
    for i in range(m):
        d = (pts[min(i+1, m-1)] - pts[max(i-1, 0)]).normalized(); s = d.cross(N[i]).normalized()*w/2
        V += [pts[i]-s, pts[i]+s, pts[i]+s+N[i]*.005, pts[i]-s+N[i]*.005]
    for i in range(m-1):
        for k in range(4): F.append((4*i+k, 4*i+(k+1)%4, 4*i+4+(k+1)%4, 4*i+4+k))
    F += [(0, 1, 2, 3), (4*m-1, 4*m-2, 4*m-3, 4*m-4)]; add_mesh("strap", V, F, mat, .001, 1, CAR, .002); return pts, N

# ================================================================= RAZE
def raze(pose=ARMS, look=(0, 0)):
    c = "macrodetails/"; T = {c+"universal-male-young-maxmuscle-maxweight": .85, c+"universal-male-young-maxmuscle-averageweight": .15, c+"caucasian-male-young": .7, c+"caucasian-male-old": .3, "head/head-square": .7, "chin/chin-width-incr": .7, "chin/chin-prominent-incr": .5, "head/head-age-incr": .45,
         "nose/nose-hump-incr": .6, "nose/nose-scale-horiz-incr": .5, "neck/neck-scale-horiz-incr": .8, "torso/torso-scale-horiz-incr": .3, "eyebrows/eyebrows-trans-down": .6, "eyebrows/eyebrows-angle-down": .6, UN+"eyebrows-left-down": .9, UN+"eyebrows-right-down": .9, UN+"nose-left-elevation": .35, UN+"nose-right-elevation": .35, UN+"mouth-depression": .3}
    h = person(T, pose, 1.07, look); s = h.eye[2]; tank = (h.z > .93) & (h.arm < .3) & (h.t < .02)
    hide(h, ((h.z < 1.33) & (h.arm < .15) & (np.abs(h.y) < .12)) | (h.z < 1.0) & (h.arm < .1))
    def paint_(tint, h):
        x, y, z = h.x, h.y, h.z; tint(np.clip((z - (s + .075)) / .02, 0, 1) * (np.abs(y) < .05), "8a4a30", .25)
        tint(((np.abs((y - .036) - (z - s)*.18) < .0032) & (z > s-.045) & (z < s+.050) & (x > .07)).astype(float), "a83c38", .85); tint(((np.hypot(y+.050, z-s+.034) < .016) & (x > .06)).astype(float), "4a3230", .22)
        a = h.arm > .5; tint((a & (np.abs(h.t-.30) < .018) | a & (np.abs(h.t-.36) < .008)).astype(float), "23273a", .8)
    skin = skin_material("skR"); red = hair_mat("hr", "8a2c0e", "e8702a"); face(h, skin, "d69a7c", "a8483e", "7c3d3a", iris("iR", "6f93a8"), red, (.0056, 1.25), extra=paint_)
    # Beard: long locks from the jaw, short ones on the lip.
    H = Hair(red); random.seed(2); B = GROUPS_IDX["body"]; mz = h.rest[np.where(mask("mouth/mouth-lowerlip-volume-incr") > .5)[0]].mean(0); n = normals(h.rest, GROUPS["body"])
    jaw = [i for i in B if h.z[i] < mz[2]-.010 + max(0, abs(h.y[i])-.030)*1.35 and h.z[i] > mz[2]-.075 and h.x[i] > .012 + .0 and abs(h.y[i]) < .085 and h.z[i] < s-.012 and h.x[i] + .9*(h.z[i]-mz[2]+.07) > .028 and not (abs(h.y[i]) > .066 and h.x[i] < .034)]
    for i in jaw:
        for k in range(4):
            q = h.rest[i] + np.random.default_rng(i*7+k).uniform(-.006, .006, 3); front = np.clip((h.x[i]-.03)/.09, 0, 1); grow(h, H, q, lambda p, f=front, y=h.y[i]: (.10+.25*f, -y*1.2, -1), .030+.050*front, .006+.007*front, .0036, .4, 6, .6)
    up = [i for i in np.where(mask("mouth/mouth-philtrum-volume-incr", "mouth/mouth-upperlip-height-incr") > .12)[0] if h.z[i] > mz[2]+.012 and h.z[i] < mz[2]+.030 and abs(h.y[i]) < .040 and i < 13380]
    for i in up:
        for k in range(5): q = h.rest[i] + np.random.default_rng(i*3+k).uniform(-.004, .004, 3); y = h.y[i]; grow(h, H, q, lambda p, y=y: (.05, np.sign(y+1e-6)*1.0, -.75), .030, .0075, .0030, .8, 6, .6)
    # Mohawk
    top = h.rest[B, 2].max()
    for j in range(150):
        a = random.uniform(-.05, 1.0); x = .115 - .20*a; y = random.uniform(-.013, .013); hit = h.rbvh.ray_cast(Vector((x, y, top+.2)), Vector((0, 0, -1)))
        if hit[0]: grow(h, H, hit[0], lambda p, x=x, y=y: (-.55 + random.uniform(-.12, .12), y*9, 1), .062+.022*math.sin(P*min(1, max(0, a))) , .03, .0050, 0, 5, .55, False)
    H.done()
    band(h, s+.052, s+.074, STRAP2, .004, .12); goggles(h, s+.058, STEEL2, glowing("lensR", "ff9a2a", 1.2), .027, .034, tilt=.55)
    # Clothes
    wear(h, A(h.z-.90, .10-h.t, O(np.abs(h.y)*1.0-.085+.0*h.z, 1.395-h.z), .150-np.abs(h.y)) , cloth("tnk", "3b3a44", "8d8c9c"), .006, it=2)
    vest = cloth("vst", "6e3b22", "d0905a", 90, .6, .6); wear(h, A(h.z-1.01, .07-h.t, O(np.abs(h.y)-.060-.05*np.clip((h.z-1.2)/.2, 0, 1), -h.x+.015), O(np.abs(h.y)-.078, 1.46-h.z), 1.55-h.z), vest, .018, it=4, bump=(.10, .010), thick=.008)
    pants(h, cloth("pnR", "3d4a5a", "93a6bc")); belt(h, .975); boots(h, BLK, .30, .019); gloves(h, cloth("glR", "4a2d20", "b57a4c", 90, .6, .6), .90)
    # Knee plate in the blue of the truck, a tyre with horns on the shoulder.
    BLU = pt("rzb2", "2f6f96", "a7dcff", wear=.9, rust=.6); OR = pt("rzo2", "e2742a", "ffd09a", wear=.8, rust=.5)
    c_ = h.at("upperarm01.L", (.0, .035, .040)); d = h.turn("upperarm01.L", (.05, .62, .78)); lathe([(-.050, .098), (-.012, .106), (.022, .092), (.044, .062), (.052, .01)], c_, d, OR, 36, 0, CAR, .003); ring(c_ - d*.040, d, .098, .017, RUBBER, .0025)
    spike(c_ + d*.044, d, .125, .032, BONE, .0025); u = d.orthogonal().normalized(); w = d.cross(u)
    for k in range(5): a = 2*P*k/5; e = u*math.cos(a)+w*math.sin(a); spike(c_ + d*.018 + e*.074, d*.7 + e, .055, .015, BONE, .002)
    strap_over(h, .15, 1.44, -.17, 1.06, .046, STRAP2, .030)
    ring(head_pt(h, .022, -.078, s-.052), h.turn("head", (0, 1, .1)), .011, .0022, BRASS, .001); return h

# ================================================================= SLICK
def slick(pose=ARMS, look=(0, 0)):
    c = "macrodetails/"; T = {c+"universal-male-young-averagemuscle-minweight": .55, c+"universal-male-young-averagemuscle-averageweight": .45, c+"caucasian-male-young": 1, "head/head-invertedtriangular": .6, "cheek/l-cheek-bones-incr": .7, "cheek/r-cheek-bones-incr": .7, "chin/chin-triangle": .5, "nose/nose-scale-horiz-decr": .4, "nose/nose-point-up": .2,
         UN+"mouth-corner-puller": .30, "mouth/mouth-angles-up": .4, "mouth/mouth-dimples-in": .5, UN+"eyebrows-left-extern-up": .8, UN+"eyebrows-right-down": .35}
    h = person(T, pose, 1.02, look); s = h.eye[2]; hide(h, ((h.z < 1.42) & (h.arm < .3)) | ((h.arm >= .3) & (h.t < .90)))
    def paint_(tint, h):
        jaw = np.clip((s-.035-h.z)/.02, 0, 1)*np.clip((h.x-.01)/.04, 0, 1)*(h.z > s-.115); tint(jaw, "3a2c30", .24); tint(((np.abs(h.y+.040 + (h.z-s-.03)*.3) < .0030) & (h.z > s+.018) & (h.z < s+.042) & (h.x > .05)).astype(float), "e0b8a0", .8)
    dark = hair_mat("hs", "17131a", "4a3f50"); lime = hair_mat("hl", "6fae12", "dcff72"); face(h, skin_material("skS"), "e0ac8c", "b85f58", "8a4c50", iris("iS", "7fae3a"), dark, (.0038, .9), extra=paint_)
    ids, n = scalp(h, .004); m = np.zeros(len(BASE), bool); m[ids] = True; cap(h, m, dark, .003); H = Hair(dark); G = Hair(lime); random.seed(5)
    for i in ids:
        for k in range(3):
            q = h.rest[i] + np.random.default_rng(i*5+k).uniform(-.006, .006, 3); front = h.x[i] > .055; y = h.y[i]
            K = G if (front and .010 < y < .030) else H; grow(h, K, q, lambda p, y=y: (-1, y*1.5, .35 if p[0] > .05 else -.35 - 3*max(0, -p[0])), .075 if h.z[i] > s+.03 else .030, .016 if h.z[i] > s+.055 else .006, .0046, .2, 7, .5)
    H.done(); G.done()
    # Racing suit
    LI = cloth("limj", "7fae18", "dcff80", 120, .35, .5); PU = cloth("purj", "3d2b62", "9680cc", 120, .35, .5); up = A(h.z-.95, .97-h.t, 1.535-h.z)
    wear(h, up, PU, .012, it=4, bump=(.06, .008)); a = h.arm-.4; wear(h, A(a, h.t-.14, .50-h.t), LI, .0165, it=2, bump=(.06, .006)); wear(h, A(a, h.t-.60, .66-h.t), LI, .016, it=1, bump=None); wear(h, A(a, h.t-.70, .73-h.t), LI, .016, it=1, bump=None)
    wear(h, A(.3-h.arm, h.z-1.20-.35*np.abs(h.y), 1.40+.1*np.abs(h.y)-h.z, np.abs(h.y)-.020), LI, .0175, it=2, bump=(.06, .005)); wear(h, A(.3-h.arm, h.z-1.045, 1.085-h.z), LI, .017, it=2, bump=None); wear(h, A(.3-h.arm, h.z-1.105, 1.120-h.z), LI, .017, it=2, bump=None)
    collar(h, LI, .050, .074, .55, back=.012); pants(h, cloth("pnS", "2c2740", "7a70a8", 120, .3, .5), .016, .985); belt(h, .965, BLK, .030, STEEL2); boots(h, BLK, .34, .021); gloves(h, BLK, .93)
    # Gas mask that hangs on the chest, and a belt with vials.
    p, N = strap_over(h, -.14, 1.42, .16, 1.10, .032, STRAP2, .024)
    for i in range(2, 11, 2): a_ = p[i]+N[i]*.018; z_ = Vector((0, 0, 1)); cylinder(a_-z_*.026, a_+z_*.026, .0105, VENOM, ol=.0018); cylinder(a_+z_*.026, a_+z_*.036, .0118, STEEL2, ol=.0015); cylinder(a_-z_*.030, a_-z_*.024, .0118, STEEL2, ol=.0015)
    o = h.at("neck01", (.105, 0, -.105)); f = h.turn("spine01", (1, 0, -.15)); lathe([(-.02, .044), (.012, .046), (.034, .034), (.040, .016)], o, f, BLK, 30, 0, CAR, .0025); lathe([(.036, .017), (.050, .017), (.052, .010)], o, f, STEEL2, 20, 0, CAR, .0015)
    for q in (1, -1): d = (f + Vector((0, q*.95, -.45))).normalized(); cylinder(o+d*.030, o+d*.058, .021, LI, ol=.002); cylinder(o+d*.058, o+d*.066, .024, STEEL2, ol=.002); cylinder(o+d*.066, o+d*.0665, .018, BLACK, ol=0)
    for q in (1, -1): bent([o+Vector((-.02, q*.040, .02)), h.at("neck01", (.060, q*.075, -.030)), h.at("neck01", (-.02, q*.085, .005))], [.0045]*3, BLK, 6, .0015, 8)
    # Headset
    c1 = head_pt(h, .024, -.082, s-.010); d = h.turn("head", (0, -1, 0)); lathe([(-.006, .022), (.010, .022), (.014, .015)], c1, d, LI, 26, 0, CAR, .002); bent([c1+d*.006, head_pt(h, .075, -.082, s-.050), head_pt(h, .112, -.050, s-.068)], [.0028, .0028, .0028], BLK, 6, .0012, 8); ball(head_pt(h, .113, -.047, s-.068), .006, BLK, ol=.001, n=12)
    return h

# ================================================================= WARDEN
def warden(pose=ARMS, look=(0, 0)):
    c = "macrodetails/"; T = {c+"universal-male-old-averagemuscle-averageweight": .45, c+"universal-male-young-maxmuscle-averageweight": .55, c+"asian-male-old": .50, c+"asian-male-young": .25, c+"caucasian-male-young": .25, "head/head-rectangular": .5, "cheek/l-cheek-bones-incr": .8, "cheek/r-cheek-bones-incr": .8, "nose/nose-curve-convex": .6, "nose/nose-scale-vert-incr": .25, "chin/chin-width-incr": .3, "head/head-age-incr": .35,
         UN+"eyebrows-left-down": .5, UN+"eyebrows-right-down": .5, UN+"mouth-compression": .3}
    h = person(T, pose, 1.06, look); s = h.eye[2]; hide(h, ((h.z < 1.42) & (h.arm < .3)) | ((h.arm >= .3) & (h.t < .90)))
    grey = hair_mat("hw", "4c4a55", "c9c6cf"); face(h, skin_material("skW", .4), "c78f69", "96504a", "6e4038", iris("iW", "7a5326"), grey, (.0050, 1.2))
    ids, n = scalp(h, .006); m = np.zeros(len(BASE), bool); m[ids] = True; cap(h, m, grey, .002); H = Hair(grey); random.seed(6)
    for i in ids:
        for k in range(3):
            q = h.rest[i] + np.random.default_rng(i*5+k).uniform(-.006, .006, 3); y = h.y[i]; hi = h.z[i] > s+.045
            grow(h, H, q, lambda p, y=y: (-1, (.35 if hi else 0) + y*2, .25 if p[0] > .06 else -.5), .058 if hi else .022, .013 if hi else .0035, .0042, .3, 7, .5)
    B = GROUPS_IDX["body"]; mz = h.rest[np.where(mask("mouth/mouth-lowerlip-volume-incr") > .5)[0]].mean(0)
    for i in B:
        x, y, z = h.rest[i]
        lip = mz[2]+.012 < z < mz[2]+.028 and abs(y) < .036 and x > .09; chin = mz[2]-.050 < z < mz[2]-.012 and abs(y) < .030 and x > .075; jaw_ = z < s-.052-.25*max(0, .06-abs(y)) and z > s-.105 and abs(y) > .035 and .015 < x < .105 and z < mz[2]-.004+(abs(y)-.030)*1.0
        if lip:
            for k in range(6): q = h.rest[i]+np.random.default_rng(i+k).uniform(-.004, .004, 3); grow(h, H, q, lambda p, y=y: (.0, np.sign(y+1e-6), -.62), .032, .006, .0027, .7, 6, .6)
        elif chin:
            for k in range(5): q = h.rest[i]+np.random.default_rng(i+k).uniform(-.004, .004, 3); grow(h, H, q, lambda p, y=y: (.28, -y*4, -1), .034, .006, .0028, .3, 6, .6)
        elif jaw_:
            for k in range(3): q = h.rest[i]+np.random.default_rng(i+k).uniform(-.004, .004, 3); grow(h, H, q, lambda p, y=y: (.4, 0, -1), .012, .003, .0022, .2, 4, .6)
    H.done()
    # Monocular scope on a headband over the right eye.
    band(h, s+.040, s+.056, STRAP2, .009, .0); e = head_pt(h, h.eye[0]+h.er+.018, h.eye[1], h.eye[2]); f = h.turn("head", (1, .06, 0))
    lathe([(-.004, .021), (.010, .022), (.012, .018), (.034, .018), (.036, .023), (.050, .023), (.050, .019), (.044, .018)], e, f, STEEL2, 32, 0, CAR, .002); lathe([(.044, .018), (.0455, .002)], e, f, glowing("lw", "39d8ff", 1.6), 28, 0, CAR, 0); ring(e+f*.024, f, .0185, .003, BRASS, .001)
    bent([e+f*.02+h.turn("head", (0, 0, 1))*.020, head_pt(h, h.eye[0]+.030, h.eye[1]+.004, s+.047)], [.004, .004], STEEL2, 4, .001, 8)
    # Long coat
    NV = cloth("nvc", "2b4272", "93b4ee", 130, .30, .8); CR = cloth("crm", "d8c8a4", "fff6dc", 130, .2, .85); up = A(h.z-.96, 1.0-h.t, 1.545-h.z)
    wear(h, A(h.z-.94, .08-h.t, 1.54-h.z), CR, .009, it=3); wear(h, A(up, O(np.abs(h.y)-.034-.16*np.clip(h.z-1.18, 0, .3), .01-h.x)), NV, .020, it=5, bump=(.09, .010), thick=.007)
    wear(h, A(h.z-.36, 1.075-h.z, O(np.abs(h.y)-.040-.10*np.clip(1-h.z, 0, 1), .01-h.x)), NV, .028, "helper-skirt", 3, bump=(.12, .025), thick=.007)
    collar(h, NV, .088, .086, .80, back=.030); scarf(h, CR, .023); pants(h, cloth("pnW", "4a3a34", "a88c78"), .008); belt(h, 1.02, STRAP2, .044); boots(h, cloth("btW", "4f3222", "b88556", 90, .5, .5), .42); gloves(h, cloth("glW", "4f3222", "b88556", 90, .5, .5), .92)
    for z in (1.10, 1.18, 1.26):
        for q in (1, -1):
            T_ = BVHTree.FromPolygons([tuple(p) for p in h.v], GROUPS["helper-tights"]); R = h.world["spine02"]; o = R @ Vector((.6, q*(.055+.10*max(0, z-1.18)), z)); a, nn, _, _ = T_.ray_cast(o, R.to_3x3() @ Vector((-1, 0, 0))); lathe([(0, .0125), (.004, .0115), (.006, .006)], a+nn*.032, nn, BRASS, 18, 0, CAR, .0015)
    # Eagle feathers on one shoulder, as the hunters of his home wear them.
    c_ = h.at("upperarm01.R", (0, -.020, .050)); d = h.turn("upperarm01.R", (0, -.55, .83)); lathe([(-.020, .070), (.006, .074), (.020, .050), (.026, .008)], c_, d, BRASS, 30, 0, CAR, .0025)
    BR = cloth("fbr", "5d3f2b", "a98460", 300, .1, .8)
    for i in range(9):
        a = -1.25+2.5*i/8; e_ = h.turn("upperarm01.R", (math.sin(a), -math.cos(a)*.75, -.55-.15*math.cos(a))).normalized(); s_ = e_.cross(d).normalized(); L_ = .150-.03*abs(a); b0 = c_ + h.turn("upperarm01.R", (math.sin(a)*.055, -.030, 0)) ; b0 = c_ + e_*.045
        for (t0, t1, w0, w1, mt) in ((0, .70, .016, .021, CR if i % 2 else BR), (.70, 1, .021, .002, BR if i % 2 else BLK)): plate([b0+e_*L_*t0-s_*w0, b0+e_*L_*t0+s_*w0, b0+e_*L_*t1+s_*w1, b0+e_*L_*t1-s_*w1], .004, mt, .0018, .0008)
    strap_over(h, .15, 1.44, -.17, 1.10, .034, STRAP2, .036); return h

# ================================================================= MAGPIE
def magpie(pose=ARMS, look=(0, 0)):
    c = "macrodetails/"; T = {c+"universal-female-young-averagemuscle-averageweight": .75, c+"universal-female-young-maxmuscle-averageweight": .25, c+"asian-female-young": .85, "breast/female-young-averagemuscle-averageweight-maxcup-averagefirmness": .55, c+"caucasian-female-young": .15, "head/head-oval": .5, "head/head-fat-incr": .15, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-upperlip-volume-incr": .3, "nose/nose-width2-incr": .15, "eyes/l-eye-scale-incr": .25, "eyes/r-eye-scale-incr": .25,
         UN+"mouth-corner-puller": .35, UN+"eyebrows-left-up": .25, UN+"eyebrows-right-extern-up": .4}
    T = {k: v for k, v in T.items() if os.path.exists(D+"targets/"+k+".target")}; print("shapes", [k for k in T if "breast" in k])
    h = person(T, pose, 1.0, look); s = h.eye[2]; hide(h, ((h.z < 1.38) & (h.arm < .3)) | ((h.arm >= .3) & (h.t < .48)))
    black = hair_mat("hm", "120f18", "46415a"); blue = hair_mat("hb", "1c62c8", "8fd4ff")
    def paint_(tint, h): tint(((np.hypot((h.y-.046)*1.0, (h.z-s+.034)*2.4) < .017) & (h.x > .05)).astype(float), "3a3436", .55); tint(((np.hypot(h.y+.020, (h.z-s-.050)*2.2) < .013) & (h.x > .05)).astype(float), "3a3436", .40)
    face(h, skin_material("skM", .15, .46), "cf9468", "b0504c", "8a4f44", iris("iM", "4a2a18"), black, (.0026, .75), extra=paint_, lash="0f0b14")
    ids, n = scalp(h, -.012, .055); m = np.zeros(len(BASE), bool); m[ids] = True; cap(h, m, black, .004); H = Hair(black); G = Hair(blue); random.seed(8); knot = Vector((-.105, 0, s+.055))
    for i in ids:
        for k in range(3):
            q = h.rest[i] + np.random.default_rng(i*5+k).uniform(-.006, .006, 3); d = (knot - Vector(q)); grow(h, G if .018 < h.y[i] < .034 and h.x[i] > .04 else H, q, lambda p: (knot-p), min(d.length*.95, .15), .008, .0044, 0, 8, .5)
    # Fringe
    for k in range(46):
        y = random.uniform(-.050, .050); hit = h.on_face(y, s+.066+random.uniform(-.004, .010)); 
        if hit: q = h.world["head"].inverted() @ hit[0]; grow(h, G if .020 < y < .032 else H, q, lambda p, y=y: (.55 if p[2] > s+.056 else .05, (.55 if y > -.008 else -.8)+y*6, -.8), .060+.35*abs(y), .011, .0040, .5, 7, .5)
    for q_ in (1, -1):
        for k in range(12): a = Vector((.052+random.uniform(-.006, .006), q_*.070, s+.022)); grow(h, H, a, lambda p: (.12, q_*.05, -1), .085+random.uniform(0, .03), .007, .0030, 0, 7, .5)
    ring(head_pt(h, *knot), h.turn("head", (-1, 0, .35)), .017, .008, cloth("tie", "2f7fd6", "a8dcff"), .0018)
    for k in range(70):
        a = random.uniform(0, 2*P); r0 = random.uniform(0, .014); st = knot + Vector((-.004, r0*math.cos(a), r0*math.sin(a))); L = random.uniform(.20, .30); pts = [h.world["head"] @ (st + Vector((-.075*math.sin(t*1.7), (r0*math.cos(a))*(1+2.6*t*(1-t)*2) , .035*math.sin(t*2.2) - L*t*t + r0*math.sin(a)*(1+t)))) for t in [i/8 for i in range(9)]]; (G if k % 7 == 0 else H).add(pts, .0060, .6)
    H.done(); G.done(); band(h, s+.074, s+.094, cloth("bnd", "2a3a5a", "8fb0e0"), .012, -.10); goggles(h, s+.086, BRASS, glowing("lm", "7fd4ff", .9), .024, .031, tilt=.75)
    # White top, open blue jacket with rolled sleeves, work trousers.
    WT = cloth("wt", "d9d6de", "ffffff", 260, .15, .85); BJ = cloth("bj", "2c6fb8", "a9dcff", 130, .35, .75); wear(h, A(h.z-.945, .10-h.t, O(np.abs(h.y)-.085, 1.42-h.z), .165-np.abs(h.y), 1.54-h.z), WT, .005, it=0, bump=(.05, .004), ol=.0018)
    top_ = h.at("neck01")[2]; wear(h, A(h.z-1.02, .56-h.t, O(np.abs(h.y)-.066, -h.x), 1.54-h.z), BJ, .015, it=2, bump=(.06, .009), thick=.005); wear(h, A(h.arm-.4, h.t-.47, .57-h.t), cloth("bj2", "9fd0f0", "ffffff"), .019, it=1, bump=None)
    pants(h, cloth("pnM", "39405c", "98a4d0"), .011, 1.0); belt(h, .975, STRAP2, .026); boots(h, cloth("btM", "5a3b28", "c08c5c", 90, .5, .5), .27, .017); gm = gloves(h, cloth("glM", "33364a", "8d95c0"), .95)
    scarf(h, cloth("scM", "3b8fe0", "bfe6ff"), .021)
    # Things that belonged to others, on a cord, and tools on the belt.
    p, N = strap_over(h, .13, 1.35, -.14, 1.02, .026, STRAP2, .018)
    for i, k in ((2, 0), (4, 1), (6, 0), (8, 2), (10, 0)):
        a = p[i]+N[i]*.010
        if k == 0: lathe([(-.004, .009), (-.004, .019), (.004, .019), (.004, .009)], a, N[i], BRASS if i != 6 else STEEL2, 12, 0, CAR, .0015, True)
        elif k == 1: ring(a, N[i], .010, .0025, STEEL2, .001); box(a+Vector((.004, 0, -.030)), (.004, .007, .042), BRASS, bevel=.0005, ol=.0012); box(a+Vector((.004, .006, -.046)), (.004, .010, .006), BRASS, bevel=0, ol=.001)
        else: lathe([(0, .017), (.006, .017), (.008, .010)], a, N[i], RED_LAMP, 20, 0, CAR, .0015)
    hp = h.at("upperleg01.R", (.02, -.085, -.02)); box(hp, (.075, .035, .085), STRAP2, bevel=.006, ol=.002); cylinder(hp+Vector((.015, 0, .02)), hp+Vector((.03, 0, .115)), .008, STEEL2, ol=.0015); cylinder(hp+Vector((-.018, 0, .02)), hp+Vector((-.025, 0, .10)), .010, RED, ol=.0015); return h
CAST = dict(raze=raze, slick=slick, warden=warden, magpie=magpie)
if __name__ == "__main__":
    who, W, S = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); full = len(sys.argv) > 4; h = CAST[who]()
    if h.size != 1: CAR.scale = (h.size,)*3; bpy.context.view_layer.update()
    kit.PICTURE.width = W; kit.PICTURE.height = int(W*(1.9 if full else 1.12)); kit.PICTURE.samples = S; kit.PICTURE.path = f"/tmp/drv/r_{who}{'_full' if full else ''}.png"
    evening_sky(.6, [(0, "6a4a9c"), (.4, "4a3a8a"), (1, "2a2460")]); scene.render.film_transparent = True; t = h.eye[2]*h.size
    if full: aim_camera((6, -2.0, 1.5), (0, 0, .93), 100)
    else: aim_camera((2.9, -1.15, t+.05), (0, 0, t-.13), 128 if who != "raze" else 116)
    scene.render.image_settings.color_mode = "RGBA"; f = (0, 0, t-.1)
    add_light("AREA", (2.2, -2.2, t+1.3), 85, "fff0dc", .9, f); add_light("AREA", (-1.5, 1.9, t+.7), 75, RIMC[who], .8, f); add_light("AREA", (-1.4, -2.0, t+.3), 10, "b0c0ff", .8, f); add_light("AREA", (2.6, 1.4, t-.2), 16, "7fb0ff", 1.4, f)
    bpy.ops.render.render(write_still=True)
