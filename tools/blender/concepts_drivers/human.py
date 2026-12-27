"""Realistic people from the free MakeHuman body (CC0). +X is where they look, +Y is their left, Z is up, in metres."""
import json, os, sys, math, random
import numpy as np
sys.path[:0] = ["/tmp/drv", "/home/claude/rust-brawl/tools/blender"]
from figure import *
import kit
from mathutils import Matrix
from mathutils.bvhtree import BVHTree
D = "/tmp/mh/makehuman/makehuman/data/"
def load_base():
    V, G, g = [], {}, None
    for line in open(D + "3dobjs/base.obj"):
        if line.startswith("v "): V.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("g "): g = line.split()[1]
        elif line.startswith("f "): G.setdefault(g, []).append([int(a.split("/")[0]) - 1 for a in line.split()[1:]])
    return np.array(V), G
BASE, GROUPS = load_base()
RIG = json.load(open(D + "rigs/default.mhskel")); WEIGHTS = json.load(open(D + "rigs/default_weights.mhw"))["weights"]
def target(name):
    d = np.zeros_like(BASE)
    for line in open(D + "targets/" + name + ".target"):
        if line[0] != "#" and line.strip():
            i, x, y, z = line.split(); d[int(i)] = float(x), float(y), float(z)
    return d
def both(name, k): return {name % "l": k, name % "r": k}
TO = lambda v: np.stack([v[:, 2], v[:, 0], v[:, 1]], 1) * .1

NEXT = {"upperarm01": "lowerarm01", "lowerarm01": "wrist", "upperleg01": "lowerleg01", "lowerleg01": "foot"}
class Human:
    def __init__(self, shape, pose=None, scale=1.0):
        v = BASE.copy()
        for n, k in shape.items(): v = v + target(n) * k
        v = TO(v); v[:, 2] -= v[GROUPS_IDX["body"], 2].min(); self.size = scale; self.rest = v * 1.786 / v[GROUPS_IDX["body"], 2].max()
        self.world = self.solve(pose or {}); self.v = self.skin(self.rest)
        self.tree = {}
    def joint(self, n): return self.rest[RIG["joints"][n]].mean(0)
    def solve(self, pose):
        out = {}; B = RIG["bones"]
        def get(b):
            if b in out: return out[b]
            p = B[b]["parent"]; M = get(p) if p else Matrix.Identity(4)
            if b in pose and isinstance(pose[b], tuple):  # Points a limb in a direction.
                h = Vector(self.joint(B[b]["head"])); d0 = (Vector(self.joint(B[NEXT[b[:-2]] + b[-2:]]["head"])) - h) if b[:-2] in NEXT else Vector(self.joint(B[b]["tail"])) - h
                q = d0.rotation_difference(M.to_3x3().inverted() @ Vector(pose[b][:3])).to_matrix().to_4x4()
                if len(pose[b]) > 3: q = q @ Matrix.Rotation(math.radians(pose[b][3]), 4, d0.normalized())
                M = M @ Matrix.Translation(h) @ q @ Matrix.Translation(-h)
            elif b in pose:
                h = Vector(self.joint(B[b]["head"])); r = Matrix.Identity(4)
                for ax, deg in pose[b]:
                    ax = {"x": (1,0,0), "y": (0,1,0), "z": (0,0,1)}.get(ax, ax); r = Matrix.Rotation(math.radians(deg), 4, Vector(ax)) @ r
                M = M @ Matrix.Translation(h) @ r @ Matrix.Translation(-h)
            out[b] = M; return M
        for b in B: get(b)
        return out
    def skin(self, pts):
        acc = np.zeros((len(pts), 3)); tot = np.zeros(len(pts)); h = np.c_[pts, np.ones(len(pts))]
        for b, w in WEIGHTS.items():
            if not w: continue
            i = np.array([int(a[0]) for a in w]); k = np.array([a[1] for a in w]); M = np.array(self.world[b])[:3]
            acc[i] += (h[i] @ M.T) * k[:, None]; tot[i] += k
        ok = tot > 1e-6; acc[ok] /= tot[ok, None]; acc[~ok] = pts[~ok]; return acc
    def at(self, bone, off=(0, 0, 0), end="head"):
        """A point near a joint that follows the pose."""
        return self.world[bone] @ (Vector(self.joint(RIG["bones"][bone][end])) + Vector(off))
    def turn(self, bone, d): return (self.world[bone].to_3x3() @ Vector(d)).normalized()
GROUPS_IDX = {g: np.unique([i for f in fs for i in f]) for g, fs in GROUPS.items()}

def normals(v, F):
    n = np.zeros_like(v)
    for f in F:
        a, b, c = v[f[0]], v[f[1]], v[f[2]]; q = np.cross(b - a, c - a); 
        if len(f) == 4: q = q + np.cross(c - a, v[f[3]] - a)
        for i in f: n[i] += q
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
def make(name, v, F, mat, ol=.004, sub=1, thick=0, col=None, bump=None):
    """A mesh of its own from some faces of the body."""
    if not F: print("EMPTY", mat.name); return None
    used = sorted({i for f in F for i in f}); m = {o: i for i, o in enumerate(used)}
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v[i]) for i in used], [], [[m[i] for i in f] for f in F]); me.update()
    ob = bpy.data.objects.new(name, me); collection.objects.link(ob); me.materials.append(mat); ob.parent = CAR
    for p in me.polygons: p.use_smooth = True
    if col is not None:
        c = me.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
        c.data.foreach_set("color", np.c_[col[used], np.ones(len(used))].astype(np.float32).ravel())
    if thick: s = ob.modifiers.new("t", "SOLIDIFY"); s.thickness = thick; s.offset = 1
    if sub: s = ob.modifiers.new("s", "SUBSURF"); s.levels = s.render_levels = sub
    if bump:
        t = bpy.data.textures.new("f", "CLOUDS"); t.noise_scale = bump[0]; t.noise_depth = 1
        d = ob.modifiers.new("d", "DISPLACE"); d.texture = t; d.strength = bump[1]; d.mid_level = .5; d.texture_coords = "GLOBAL"
    if ol: add_finish(ob, 0, 1, ol)
    return ob
def relax(v, F, it, keep=None):
    """Smooths cloth, so it hangs over muscles instead of showing them. Its edges only get smoother along themselves."""
    if not F or not it: return v
    v = v.copy(); N = {}; E = {}
    for f in F:
        for i in range(len(f)): a, b = f[i], f[(i+1) % len(f)]; N.setdefault(a, set()).add(b); N.setdefault(b, set()).add(a); k = (min(a, b), max(a, b)); E[k] = E.get(k, 0) + 1
    rim = {}
    for (a, b), c in E.items():
        if c == 1: rim.setdefault(a, set()).add(b); rim.setdefault(b, set()).add(a)
    N.update(rim)
    I = np.array(list(N)); k = max(len(x) for x in N.values()); T = np.array([list(N[i]) + [i] * (k - len(N[i])) for i in I]); C = np.array([len(N[i]) for i in I]); P_ = np.array([k - len(N[i]) for i in I]); W = np.where(np.isin(I, list(rim)), .34, .5)[:, None]
    for _ in range(it): v[I] = v[I] * (1-W) + W * (v[T].sum(1) - v[I] * P_[:, None]) / C[:, None]
    return v
def cut(v, F, fld):
    """Keeps the part of the faces where the field is above 0, with a clean edge."""
    v = list(v); out = []; made = {}
    def mid(a, b):
        k = (min(a, b), max(a, b))
        if k not in made:
            t = fld[a] / (fld[a] - fld[b]); t = min(.98, max(.02, t)) if a < b else 1 - min(.98, max(.02, 1 - t)); made[k] = len(v); v.append(np.asarray(v[a]) * (1 - t) + np.asarray(v[b]) * t)
        return made[k]
    for f in F:
        if all(fld[i] > 0 for i in f): out.append(list(f)); continue
        if all(fld[i] <= 0 for i in f): continue
        g = []
        for i, a in enumerate(f):
            b = f[(i+1) % len(f)]
            if fld[a] > 0: g.append(a)
            if (fld[a] > 0) != (fld[b] > 0): g.append(mid(a, b))
        if len(g) >= 3: out.append(g)
    return np.array(v), out

def skin_material(name, bump=.25, rough=.5):
    m, nt, b = new_material(name); L = nt.links.new
    a = nt.nodes.new("ShaderNodeVertexColor"); a.layer_name = "paint"
    c = mix(nt, 1.0, a.outputs[0], color_ramp(nt, noise(nt, 14, 5, .6), .36, .62, (.86, .82, .82, 1), (1.06, 1.05, 1.04, 1)), "MULTIPLY")
    c = mix(nt, 1.0, c, color_ramp(nt, noise(nt, 190, 3, .6), .30, .60, (.86, .80, .78, 1), (1.03, 1.03, 1.03, 1)), "MULTIPLY"); L(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough; b.inputs["Subsurface Weight"].default_value = .12; b.inputs["Subsurface Radius"].default_value = (.02, .007, .004); b.inputs["Subsurface Scale"].default_value = .5
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = .0012; L(noise(nt, 260, 5, .65), bp.inputs["Height"]); L(bp.outputs[0], b.inputs["Normal"]); return m
def mask(*names):
    d = sum(np.linalg.norm(target(n), axis=1) for n in names); return np.clip(d / max(d.max() * .55, 1e-9), 0, 1)
def lin(h): return np.array(color(h)[:3])

def cloth(name, c, light, scale=320, wear=.35, rough=.78):
    """Fabric or leather for the size of a person."""
    m, nt, b = new_material(name); L = nt.links.new
    cc = mix(nt, 1.0, color(c), color_ramp(nt, noise(nt, 7, 5, .6), .38, .60, (.66, .66, .72, 1), (1.05, 1.05, 1.05, 1)), "MULTIPLY")
    cc = mix(nt, mix(nt, 1.0, color_ramp(nt, noise(nt, 130, 8, .75), .60, .72), (wear*.45,)*3 + (1,), "MULTIPLY"), cc, color(light)); cc = mix(nt, mix(nt, 1.0, color_ramp(nt, stretched_noise(nt, 9, 9, 300, 3), .66, .70), (wear*.5,)*3 + (1,), "MULTIPLY"), cc, color(light)); L(cc, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough; b.inputs["Specular IOR Level"].default_value = .35
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .35; bp.inputs["Distance"].default_value = .002; L(noise(nt, scale, 4, .6), bp.inputs["Height"]); L(bp.outputs[0], b.inputs["Normal"]); return m
def strand(pts, r, mat, flat=.5, n=6):
    """One lock of hair: thick at the root, a point at the end."""
    V = []; F = []; pts = [Vector(p) for p in pts]; m = len(pts); u = None
    for i, p in enumerate(pts):
        d = (pts[min(i+1, m-1)] - pts[max(i-1, 0)]).normalized(); u = (u - d*u.dot(d)).normalized() if u else d.orthogonal().normalized(); w = d.cross(u); t = i/(m-1); q = r*(1.0 if t < .55 else max(.03, 1-(t-.55)/.45)) * (.6 + .4*min(1, t*4))
        for k in range(n): a = 2*P*k/n; V.append(p + (u*math.cos(a) + w*math.sin(a)*flat)*q)
    for i in range(m-1):
        for k in range(n): F.append((i*n+k, i*n+(k+1)%n, (i+1)*n+(k+1)%n, (i+1)*n+k))
    return V, F
class Hair:
    """Collects many locks into one mesh."""
    def __init__(self, mat, ol=0): self.V, self.F, self.mat, self.ol = [], [], mat, ol
    def add(self, pts, r, flat=.5):
        V, F = strand(pts, r, None, flat); k = len(self.V); self.V += V; self.F += [tuple(i+k for i in f) for f in F]
    def done(self): return add_mesh("hair", self.V, self.F, self.mat, 0, 1, CAR, self.ol)
def hair_mat(n, c, l):
    m, nt, b = new_material(n); cc = color_ramp(nt, stretched_noise(nt, 160, 160, 160, 3), .35, .68, color(c), color(l)); nt.links.new(cc, b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .42; return m

EYEW = plain("eyew", "e9e2dc", .15)
def face(h, skin, tone, lips, socket, iris, brows, brow_kind=(.0042, 1.0), stubble=None, extra=None, lash="17121f"):
    """The skin with its colours, the eyes and the eyebrows."""
    body = GROUPS["body"]; n = len(BASE); col = np.tile(lin(tone), (n, 1))
    def tint(m, c, k): nonlocal col; m = (m * k)[:, None]; col = col * (1 - m) + lin(c) * m
    tint(mask("cheek/l-cheek-volume-incr", "cheek/r-cheek-volume-incr"), lips, .28); tint(mask("nose/nose-point-up"), lips, .30); tint(mask("ears/l-ear-scale-incr", "ears/r-ear-scale-incr"), lips, .25)
    tint(mask("eyes/l-eye-bag-incr", "eyes/r-eye-bag-incr"), socket, .45); tint(mask("eyes/l-eye-eyefold-up", "eyes/r-eye-eyefold-up"), socket, .35)
    if stubble: tint(stubble[0](h), stubble[1], stubble[2])
    tint(mask("mouth/mouth-lowerlip-volume-incr") ** 1.5, lips, .85); tint(mask("mouth/mouth-upperlip-volume-incr") ** 1.5, lips, .80)
    if extra: extra(tint, h)
    ob = make("skin", h.v, body if h.shown is None else [f for f in body if all(h.shown[i] for i in f)], skin, .0035, 1, 0, col)
    for s in "lr":
        q = h.v[GROUPS_IDX[f"helper-{s}-eye"]]; c = Vector((q.max(0) + q.min(0)) / 2); r = float((q.max(0) - q.min(0)).max()) / 2 * .985
        d = (h.world["head"].to_3x3() @ Vector((1, (.03 if s == "l" else -.03) + h.look[0], h.look[1]))).normalized()
        ball(c, r, EYEW, ol=0, n=32)
        def disc(a, b, m, k=1.004): lathe([(math.cos(t)*r*k, max(1e-5, math.sin(t)*r*k)) for t in [a + (b-a)*i/5 for i in range(6)]], c, d, m, 28, 0, CAR, 0, False)
        for a, b, m, k in ((.55, .001, INKEYE, 1.004), (.49, .001, iris, 1.010), (.23, .001, INKEYE, 1.016)): lathe([(math.cos(a*(1-i/6))*r*k, max(1e-5, math.sin(a*(1-i/6))*r*k)) for i in range(7)], c, d, m, 28, 0, CAR, 0)
        g = (d + h.turn("head", (0, .30, .38))).normalized(); ball(c + g*r*1.0, r*.13, EYEW, ol=0, n=10)
        lv = h.v; F = [f for g_ in (f"helper-{s}-eyelashes-1", f"helper-{s}-eyelashes-2") for f in GROUPS[g_]]; make("lash", lv, F, plain("lash"+s, lash), 0, 0)
    h.bvh = BVHTree.FromPolygons([tuple(x) for x in h.v], body)
    # Eyebrows from short hairs that lie on the skin.
    if brows:
        H = Hair(brows, .0008); bw = target("eyebrows/eyebrows-trans-up"); w = np.linalg.norm(bw, axis=1)
        for s in (1, -1):
            idx = [i for i in np.where(w > w.max()*.5)[0] if h.rest[i, 1]*s > .008]; q = h.rest[idx]; y0, y1 = np.abs(q[:, 1]).min(), np.abs(q[:, 1]).max()
            eye = h.rest[GROUPS_IDX["helper-l-eye" if s > 0 else "helper-r-eye"]].mean(0); r = np.ptp(h.rest[GROUPS_IDX["helper-l-eye"]][:, 2])/2
            for k in range(130):
                t = random.random(); y = s*(abs(eye[1]) - r*1.05 + t*r*2.55); z = eye[2] + r*(1.30 + .34*math.sin(min(1, t*1.25)*P*.62) - max(0, t-.6)*1.0) + random.uniform(-1, 1)*brow_kind[0]*(1.15 - .75*t)*brow_kind[1]
                p = h.on_face(y, z)
                if p: a, nn = p; d = h.turn("head", (-.15 - t*.5, s*(.45+.5*t), .55 - .85*t)); H.add([a - nn*.0005, a + d*.004 + nn*.0014, a + d*.0085 + nn*.0010], .00085, .8)
        H.done()
    return ob
def on_face(self, y, z, x=.4):
    """The skin at a height and side of the unposed head, found from the front."""
    if not hasattr(self, "rbvh"): self.rbvh = BVHTree.FromPolygons([tuple(q) for q in self.rest], GROUPS["body"])
    a, n, i, d = self.rbvh.ray_cast(Vector((x, y, z)), Vector((-1, 0, 0)))
    if a is None: return None
    M = self.world["head"]; return M @ a, (M.to_3x3() @ n).normalized()
Human.on_face = on_face; Human.shown = None; Human.look = (0, 0)
INKEYE = plain("inkeye", "120c14", .08)
def iris(n, c): return plain(n, c, .08)
def seen(h, rule):
    """Hides skin below clothes."""
    h.shown = np.array([rule(p) for p in h.rest])
def garment(h, rule, mat, off, group="helper-tights", it=6, ol=.004, thick=.004, bump=(.09, .012), grow=None):
    """Cloth from the loose suit around the body: the faces where rule(rest position) is true, pushed out by off."""
    F = [f for f in GROUPS[group] if all(rule(h.rest[i]) for i in f)]; n0 = normals(h.v, GROUPS[group]); v = h.v + n0 * (off if grow is None else np.array([grow(p) for p in h.rest])[:, None])
    return make("cloth", relax(v, F, it), F, mat, ol, 1, thick, None, bump)
