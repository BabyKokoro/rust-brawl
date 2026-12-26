"""Models and renders the War Face app icon.

Usage: python3 tools/blender/logo.py 1024 128 /tmp/logo.png, then tools/blender/icons.py /tmp/logo.png
Needs: pip install bpy
"""

import bpy, sys, math, random
from mathutils import Vector

SIZE, SPP, OUT = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
import addon_utils

addon_utils.enable("cycles", default_set=True)
sc = bpy.context.scene
col = sc.collection
random.seed(4)


def hexc(h):
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (1,)


def mat(name, c, metal=0, rough=0.35, edge=None, wear=0, coat=0, under="3a1d14"):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    L = nt.links.new
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = 0.12
    b.inputs["Base Color"].default_value = hexc(c)
    if not wear:
        return m
    tc = nt.nodes.new("ShaderNodeTexCoord")

    def noise(s, d=10, r=0.65):
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = s
        n.inputs["Detail"].default_value = d
        n.inputs["Roughness"].default_value = r
        L(tc.outputs["Object"], n.inputs["Vector"])
        return n.outputs[0]

    def ramp(src, a, z, inv=False):
        r = nt.nodes.new("ShaderNodeValToRGB")
        e = r.color_ramp.elements
        e[0].position = a
        e[1].position = z
        if inv:
            e[0].color = (1, 1, 1, 1)
            e[1].color = (0, 0, 0, 1)
        L(src, r.inputs[0])
        return r.outputs[0]

    def mixc(f, a, z):
        n = nt.nodes.new("ShaderNodeMix")
        n.data_type = "RGBA"
        L(f, n.inputs[0])
        for s, v in ((n.inputs[6], a), (n.inputs[7], z)):
            if isinstance(v, tuple):
                s.default_value = v
            else:
                L(v, s)
        return n.outputs[2]

    def mul(a, z):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = "MULTIPLY"
        L(a, n.inputs[0])
        L(z, n.inputs[1])
        return n.outputs[0]

    bv = nt.nodes.new("ShaderNodeBevel")
    bv.samples = 8
    bv.inputs["Radius"].default_value = 0.035
    g = nt.nodes.new("ShaderNodeNewGeometry")
    d = nt.nodes.new("ShaderNodeVectorMath")
    d.operation = "DOT_PRODUCT"
    L(bv.outputs[0], d.inputs[0])
    L(g.outputs["Normal"], d.inputs[1])
    ed = ramp(d.outputs["Value"], 0.86, 0.98, True)
    chip = mul(ed, ramp(noise(9), 0.40, 0.52))
    spots = ramp(noise(3.2), 0.70 - 0.12 * wear, 0.72 - 0.12 * wear)
    n1 = ramp(noise(5), 0.3, 0.75)
    dark = tuple(x * 0.55 for x in hexc(c)[:3]) + (1,)
    base = mixc(n1, dark, hexc(c))
    rust = mixc(ramp(noise(22), 0.35, 0.65), hexc(under), hexc("a34a1c"))
    cc = mixc(spots, base, rust)
    cc = mixc(chip, cc, hexc(edge or "e8e2dc"))
    L(cc, b.inputs["Base Color"])
    mx = nt.nodes.new("ShaderNodeMath")
    mx.operation = "MAXIMUM"
    L(chip, mx.inputs[0])
    mx.inputs[1].default_value = metal
    L(mx.outputs[0], b.inputs["Metallic"])
    r = nt.nodes.new("ShaderNodeMapRange")
    L(spots, r.inputs[0])
    r.inputs[3].default_value = rough
    r.inputs[4].default_value = 0.85
    L(r.outputs[0], b.inputs["Roughness"])
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = 0.25
    bp.inputs["Distance"].default_value = 0.02
    L(noise(14), bp.inputs["Height"])
    L(bp.outputs[0], b.inputs["Normal"])
    return m


def emis(name, c, s):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hexc(c)
    b.inputs["Emission Color"].default_value = hexc(c)
    b.inputs["Emission Strength"].default_value = s
    return m


OR = mat("or", "f2701c", 0, 0.32, "ffe1b0", 0.55, 0.6)
YE = mat("ye", "ffb21e", 0, 0.32, "fff0c0", 0.35, 0.6)
ST = mat("st", "c9ccd6", 0.85, 0.33, "ffffff", 0.35)
DK = mat("dk", "2a2636", 0.6, 0.42, "8b86a8", 0.2)
RB = mat("rb", "15131c", 0, 0.62)
CH = mat("ch", "f2f3f8", 0.9, 0.2)
BONEM = mat("bone", "fff2dc", 0, 0.4, "ffffff", 0.7)
RED = mat("red", "c22a26", 0, 0.3, "ffc9b0", 0.45, 0.6)
CY = emis("cy", "00b8ff", 3.2)
WARM = emis("warm", "ffd58a", 9)
HOT = emis("hot", "ff5a1e", 6)


def ob(me, m, name="o"):
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    me.materials.clear()
    me.materials.append(m)
    return o


def bev(o, w, seg=4):
    b = o.modifiers.new("b", "BEVEL")
    b.width = w
    b.segments = seg
    b.limit_method = "ANGLE"
    b.angle_limit = 0.5
    for p in o.data.polygons:
        p.use_smooth = True
    w_ = o.modifiers.new("w", "WEIGHTED_NORMAL")
    w_.keep_sharp = True
    return o


def poly(pts, y0, y1, m, b=0.03):  # Extruded XZ outline (counter clockwise seen from the front, -Y).
    n = len(pts)
    v = [(x, y0, z) for x, z in pts] + [(x, y1, z) for x, z in pts]
    f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [
        (i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)
    ]
    me = bpy.data.meshes.new("p")
    me.from_pydata(v, [], f)
    me.update()
    import bmesh

    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return bev(ob(me, m), b)


def box(c, s, m, rot=(0, 0, 0), b=0.03):
    o = poly(
        [(-s[0] / 2, -s[2] / 2), (s[0] / 2, -s[2] / 2), (s[0] / 2, s[2] / 2), (-s[0] / 2, s[2] / 2)],
        -s[1] / 2,
        s[1] / 2,
        m,
        b,
    )
    o.location = c
    o.rotation_euler = rot
    return o


def cone(p, d, r, l, m, r2=0.0, n=28):
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r2, depth=l)
    o = bpy.context.object
    d = Vector(d).normalized()
    o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    o.location = Vector(p) + d * l / 2
    o.data.materials.append(m)
    for q in o.data.polygons:
        q.use_smooth = len(q.vertices) < 5
    if r2:
        bev(o, min(r2, r) * 0.18, 3)
    return o


def bolt(x, y, z, r=0.055, m=None):
    cone((x, y, z), (0, -1, 0), r, 0.045, m or CH, r * 0.86, 6)


def ring(c, R, r, m, axis=(0, 1, 0), seg=96):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=seg, minor_segments=20, location=c)
    o = bpy.context.object
    o.rotation_euler = Vector(axis).to_track_quat("Z", "Y").to_euler()
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def concept_face():
    # War Face: slanted headlights, a steel grille and a bumper full of teeth.
    poly(
        [
            (-1.14, -0.38),
            (1.14, -0.38),
            (1.26, 0.10),
            (1.02, 0.62),
            (0.54, 0.80),
            (-0.54, 0.80),
            (-1.02, 0.62),
            (-1.26, 0.10),
        ],
        -0.1,
        0.75,
        OR,
        0.10,
    )
    poly(
        [(-0.42, 0.26), (0.42, 0.26), (0.49, 0.98), (0.28, 1.15), (-0.28, 1.15), (-0.49, 0.98)], -0.20, 0.6, YE, 0.08
    )  # Hood scoop.
    poly(
        [(-0.30, 0.56), (0.30, 0.56), (0.33, 0.90), (0.19, 1.02), (-0.19, 1.02), (-0.33, 0.90)], -0.27, -0.1, RB, 0.035
    )
    for i in range(3):
        box((0, -0.29, 0.65 + 0.12 * i), (0.54 - 0.05 * i, 0.07, 0.045), CH, b=0.018)
    box((0, -0.21, 0.40), (0.13, 0.05, 0.22), RED, b=0.015)
    for s in (-1, 1):
        q = [(s * 0.40, 0.12), (s * 1.06, 0.24), (s * 1.12, 0.62), (s * 0.44, 0.32)]
        q = q if s > 0 else q[::-1]
        c = (sum(p[0] for p in q) / 4, sum(p[1] for p in q) / 4)
        big = [(c[0] + (x - c[0]) * 1.18, c[1] + (z - c[1]) * 1.40) for x, z in q]
        poly(big, -0.22, 0.05, DK, 0.04)
        poly(q, -0.28, -0.12, CY, 0.03)
        # A small dark pupil makes the lamp look angry.
        cone((s * 0.71, -0.265, 0.325), (0, -1, 0), 0.105, 0.03, DK, 0.10, 36)
        cone((s * 0.71, -0.29, 0.325), (0, -1, 0), 0.058, 0.02, WARM, 0.055, 30)
        brow = [(s * 0.28, 0.36), (s * 0.38, 0.25), (s * 1.22, 0.60), (s * 1.22, 0.84)]
        brow = brow if s > 0 else brow[::-1]
        poly(brow, -0.44, 0.10, YE, 0.055)
        for a in (0.42, 0.72, 1.04):
            bolt(s * a, -0.44, 0.37 + (a - 0.42) * 0.58, 0.05)
        # War paint on the cheek.
        for k in range(2):
            poly(
                [
                    (s * (0.62 + 0.16 * k), -0.02),
                    (s * (0.70 + 0.16 * k), -0.02),
                    (s * (0.78 + 0.16 * k), -0.30),
                    (s * (0.70 + 0.16 * k), -0.30),
                ][::s],
                -0.125,
                -0.05,
                BONEM,
                0.006,
            )
        # Tyre with fat blocks.
        poly(
            [
                (s * 1.02, -0.92),
                (s * 1.46, -0.92),
                (s * 1.52, -0.80),
                (s * 1.52, 0.02),
                (s * 1.44, 0.12),
                (s * 1.02, 0.12),
            ][::s],
            -0.02,
            0.75,
            RB,
            0.07,
        )
        for k in range(5):
            box((s * 1.29, -0.05, -0.78 + 0.19 * k), (0.44, 0.10, 0.10), DK, (0, s * 0.30, 0), b=0.025)
        for k in range(3):
            p = (s * (0.66 + 0.18 * k), 0.10, 0.76 - 0.05 * k)
            d = (s * 0.42, -0.05, 1)
            cone(p, d, 0.085, 0.42 - 0.06 * k, ST, 0.070)
            e = Vector(p) + Vector(d).normalized() * (0.42 - 0.06 * k)
            cone(e - Vector(d).normalized() * 0.03, d, 0.092, 0.05, DK, 0.088)
            cone(e + Vector(d).normalized() * 0.012, d, 0.058, 0.02, HOT, 0.055)
    poly([(-0.90, -0.36), (0.90, -0.36), (0.98, 0.08), (-0.98, 0.08)], -0.22, 0.1, DK, 0.045)
    for i in range(9):
        box((-0.76 + 0.19 * i, -0.26, -0.14), (0.075, 0.10, 0.38), CH, b=0.025)
    poly(
        [(-1.42, -0.70), (1.42, -0.70), (1.52, -0.47), (1.38, -0.26), (-1.38, -0.26), (-1.52, -0.47)],
        -0.50,
        0.0,
        ST,
        0.07,
    )
    for i in range(6):
        bolt(-1.15 + 0.46 * i, -0.50, -0.37, 0.055, DK)
    for i in range(7):
        x = -1.20 + 0.40 * i
        cone((x, -0.40, -0.62), (0, -0.42, -1), 0.145, 0.50 if i % 2 == 0 else 0.36, CH)
    for s in (-1, 1):
        cone((s * 1.44, -0.25, -0.47), (s * 1, -0.35, 0.12), 0.11, 0.34, CH)


concept_face()


# Backdrop: sunset panel with a low sun.
def back():
    sunm = bpy.data.materials.new("sun")
    sunm.use_nodes = True
    nt = sunm.node_tree
    nt.nodes.clear()
    L = nt.links.new
    g = nt.nodes.new("ShaderNodeNewGeometry")
    s = nt.nodes.new("ShaderNodeSeparateXYZ")
    L(g.outputs["Position"], s.inputs[0])
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs[1].default_value = SUN[1] - 1.95
    mr.inputs[2].default_value = SUN[1] + 1.4
    L(s.outputs["Z"], mr.inputs[0])
    r = nt.nodes.new("ShaderNodeValToRGB")
    e = r.color_ramp.elements
    e[0].color = hexc("ff4f5e")
    e[1].color = hexc("ffd257")
    k = e.new(0.45)
    k.color = hexc("ff9438")
    L(mr.outputs[0], r.inputs[0])
    em = nt.nodes.new("ShaderNodeEmission")
    L(r.outputs[0], em.inputs[0])
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    L(em.outputs[0], o.inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=14, location=(0, 2.6, 0), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.object
    m = bpy.data.materials.new("bg")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    L = nt.links.new
    g = nt.nodes.new("ShaderNodeNewGeometry")
    s = nt.nodes.new("ShaderNodeSeparateXYZ")
    L(g.outputs["Position"], s.inputs[0])
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs[1].default_value = -2.3
    mr.inputs[2].default_value = 2.3
    L(s.outputs["Z"], mr.inputs[0])
    r = nt.nodes.new("ShaderNodeValToRGB")
    e = r.color_ramp.elements
    e[0].color = hexc("c2264f")
    e[1].color = hexc("140c38")
    e[1].position = 1
    for p, c in ((0.30, "8a2280"), (0.60, "3f1c86")):
        k = e.new(p)
        k.color = hexc(c)
    L(mr.outputs[0], r.inputs[0])
    em = nt.nodes.new("ShaderNodeEmission")
    L(r.outputs[0], em.inputs[0])
    em.inputs[1].default_value = 0.95
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    L(em.outputs[0], out.inputs[0])
    o.data.materials.append(m)
    sx, sz = SUN
    bpy.ops.mesh.primitive_circle_add(
        vertices=128, radius=1.95, fill_type="NGON", location=(sx, 2.5, sz), rotation=(math.pi / 2, 0, 0)
    )
    bpy.context.object.data.materials.append(sunm)


pos, tgt = (1.7, -8.0, 0.65), (0, 0, 0.0)
k = (2.5 - pos[1]) / (tgt[1] - pos[1])
SUN = (pos[0] + (tgt[0] - pos[0]) * k, pos[2] + (tgt[2] - pos[2]) * k + 0.25)
back()


def area(loc, e, c, size, tgt=(0, 0, 0)):
    l = bpy.data.lights.new("l", "AREA")
    l.energy = e
    l.color = hexc(c)[:3]
    l.size = size
    o = bpy.data.objects.new("l", l)
    col.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    o.visible_camera = False


area((-2.6, -4.2, 4.2), 420, "fff1dd", 2.4)
area((3.8, -2.2, 0.6), 230, "ff5fa8", 1.6)
area((-4, -1.4, -1.2), 170, "35c8ff", 1.6)
area((0, 1.6, 3.6), 330, "ffb067", 2.2)
area((0, -6, -3.2), 170, "ffd9c0", 4)
area((0.6, -7.5, 2.2), 130, "ffffff", 5)
w = bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = hexc("8a6cc0")
w.node_tree.nodes["Background"].inputs[1].default_value = 0.7
cam = bpy.data.cameras.new("c")
cam.lens = 74
co = bpy.data.objects.new("c", cam)
col.objects.link(co)
co.location = pos
co.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
sc.camera = co
r = sc.render
r.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = SPP
sc.cycles.use_adaptive_sampling = True
sc.cycles.adaptive_threshold = 0.03
sc.cycles.max_bounces = 6
try:
    sc.cycles.use_denoising = True
    sc.cycles.denoiser = "OPENIMAGEDENOISE"
except Exception as x:
    print("nodenoise", x)
r.resolution_x = r.resolution_y = SIZE
r.filepath = OUT
sc.view_settings.view_transform = "Khronos PBR Neutral"
sc.view_settings.exposure = -0.25
bpy.ops.render.render(write_still=True)
