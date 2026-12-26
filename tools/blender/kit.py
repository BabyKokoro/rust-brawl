"""The shared workshop of all model scripts: a clean scene, materials, and helpers that build shapes.

Everything is made in metres. +X is the front of a car, +Y is its left side and Z is up.
Most shapes take `ol`, the width of the dark outline in rendered pictures. The game draws its own.
"""

import math
import random
import subprocess
from types import SimpleNamespace

import bpy
import addon_utils  # Blender's own modules only exist after bpy.
import bmesh
from mathutils import Euler, Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
addon_utils.enable("cycles", default_set=True)
random.seed(7)
scene = bpy.context.scene
collection = scene.collection

# Full quality is for rendered pictures. use_bake_quality() makes models light enough for the game.
QUALITY = SimpleNamespace(roundness=1.0, bevels=True, thick_letters=True)
PICTURE = SimpleNamespace(width=1280, height=720, samples=48, path="/tmp/picture.png")


def use_bake_quality(thick_letters=False):
    """Fewer sides, no bevels and flat letters. Worn letters lose their holes, which a baked colour cannot store."""
    QUALITY.roundness = 0.55
    QUALITY.bevels = False
    QUALITY.thick_letters = thick_letters
    for material in bpy.data.materials:
        for link in list(material.node_tree.links) if material.use_nodes else []:
            if link.to_socket.name == "Alpha":
                material.node_tree.links.remove(link)


def color(h, a=1):
    """A colour like "e2401c" as linear values."""
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (a,)


def new_material(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    return m, nt, nt.nodes["Principled BSDF"]


def add_node(nt, t, **k):
    n = nt.nodes.new(t)
    for a, v in k.items():
        if isinstance(v, (int, float, tuple)) and a in n.inputs:
            n.inputs[a].default_value = v
        else:
            setattr(n, a, v)
    return n


def color_ramp(nt, src, a, b, c0=(0, 0, 0, 1), c1=(1, 1, 1, 1)):
    r = nt.nodes.new("ShaderNodeValToRGB")
    e = r.color_ramp.elements
    e[0].position = a
    e[1].position = b
    e[0].color = c0
    e[1].color = c1
    nt.links.new(src, r.inputs[0])
    return r.outputs[0]


def mix(nt, f, a, b, mode="MIX"):
    n = nt.nodes.new("ShaderNodeMix")
    n.data_type = "RGBA"
    n.blend_type = mode
    for s, v in ((n.inputs[0], f), (n.inputs[6], a), (n.inputs[7], b)):
        if isinstance(v, (tuple, float, int)):
            s.default_value = v
        else:
            nt.links.new(v, s)
    return n.outputs[2]


def edge(nt, rad):
    b = nt.nodes.new("ShaderNodeBevel")
    b.samples = 6
    b.inputs["Radius"].default_value = rad
    g = nt.nodes.new("ShaderNodeNewGeometry")
    d = nt.nodes.new("ShaderNodeVectorMath")
    d.operation = "DOT_PRODUCT"
    nt.links.new(b.outputs[0], d.inputs[0])
    nt.links.new(g.outputs["Normal"], d.inputs[1])
    return color_ramp(nt, d.outputs["Value"], 0.90, 0.985, (1, 1, 1, 1), (0, 0, 0, 1))


def noise(nt, scale, detail=8, rough=0.6):
    tc = nt.nodes.new("ShaderNodeTexCoord")
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = scale
    n.inputs["Detail"].default_value = detail
    n.inputs["Roughness"].default_value = rough
    nt.links.new(tc.outputs["Object"], n.inputs["Vector"])
    return n.outputs[0]


def stretched_noise(nt, sx, sy, sz, detail=4, rough=0.55):
    """Noise that is longer in one direction, for scratches and streaks."""
    tc = nt.nodes.new("ShaderNodeTexCoord")
    m = nt.nodes.new("ShaderNodeMapping")
    m.inputs["Scale"].default_value = (sx, sy, sz)
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = 1
    n.inputs["Detail"].default_value = detail
    n.inputs["Roughness"].default_value = rough
    nt.links.new(tc.outputs["Object"], m.inputs[0])
    nt.links.new(m.outputs[0], n.inputs["Vector"])
    return n.outputs[0]


def paint(name, c, light, metal=0.0, rough=0.4, coat=0, wear=1.0, rust=0.5, grime=1.0):
    # Painted look: gradient, blotches, scratches, streaks of rust, dust below and chipped edges.
    m, nt, b = new_material(name)
    L = nt.links.new
    base = color(c)
    g = nt.nodes.new("ShaderNodeNewGeometry")
    s = nt.nodes.new("ShaderNodeSeparateXYZ")
    L(g.outputs["Position"], s.inputs[0])
    dark = tuple(x * 0.50 for x in base[:3]) + (1,)
    cc = color_ramp(nt, s.outputs["Z"], 0.1, 1.5, dark, base)
    cc = mix(
        nt,
        1.0,
        cc,
        color_ramp(nt, noise(nt, 1.9, 3, 0.5), 0.46, 0.52, (0.80, 0.80, 0.84, 1), (1.04, 1.04, 1.04, 1)),
        "MULTIPLY",
    )
    cc = mix(
        nt, 1.0, cc, color_ramp(nt, noise(nt, 11, 5, 0.6), 0.40, 0.47, (0.84, 0.84, 0.87, 1), (1, 1, 1, 1)), "MULTIPLY"
    )
    st_ = color_ramp(nt, stretched_noise(nt, 7, 7, 0.55, 4), 0.60, 0.66)  # Rust that ran down.
    cc = mix(nt, mix(nt, 1.0, st_, (0.62 * rust,) * 3 + (1,), "MULTIPLY"), cc, color("6b2f1c"))
    scr = color_ramp(nt, stretched_noise(nt, 3, 3, 55, 2), 0.70, 0.72)  # Thin scratches.
    cc = mix(nt, mix(nt, 1.0, scr, (0.45 * wear,) * 3 + (1,), "MULTIPLY"), cc, color(light))
    e = edge(nt, 0.03)
    ch = mix(nt, 1.0, e, color_ramp(nt, noise(nt, 16, 5, 0.7), 0.36, 0.44), "MULTIPLY")
    cc = mix(nt, ch, cc, color(light))
    chip = color_ramp(nt, noise(nt, 7.5, 8, 0.75), 0.685, 0.70)  # Chipped paint.
    cc = mix(nt, mix(nt, 1.0, chip, (0.75 * wear,) * 3 + (1,), "MULTIPLY"), cc, color("4a3a44"))
    L(cc, b.inputs["Base Color"])
    L(
        color_ramp(nt, noise(nt, 5, 6, 0.6), 0.35, 0.7, (0.34, 0.34, 0.34, 1), (0.66, 0.66, 0.66, 1)),
        b.inputs["Roughness"],
    )
    b.inputs["Specular IOR Level"].default_value = 0.42
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = 0.22
    bp.inputs["Distance"].default_value = 0.012
    L(noise(nt, 22, 6, 0.65), bp.inputs["Height"])
    L(bp.outputs[0], b.inputs["Normal"])
    return m


def glowing(name, c, s):
    """A lamp or neon part. These become the `glow` mesh in the game."""
    m, nt, b = new_material(name)
    b.inputs["Base Color"].default_value = color(c)
    b.inputs["Emission Color"].default_value = color(c)
    b.inputs["Emission Strength"].default_value = s
    return m


BODY = paint("body", "e2401c", "ffb347")
ACCENT = paint("acc", "f7c21a", "fff3a6")
METAL = paint("metal", "5c6690", "b9c8ff")
DARK = paint("dark", "2c2a48", "6f6cb0")
TIRE = paint("tire", "2b2740", "5a5488")
RIM = paint("rim", "f7c21a", "fff3a6")
GLASS = paint("glass", "173a5e", "4fd8ff")
BONE = paint("bone", "f3e6c8", "ffffff")
HEAD = glowing("head", "ffe98a", 1.25)
TAIL = glowing("tail", "ff2d55", 5)
HOT = glowing("hot", "ff8a1f", 5)
NEON = glowing("neon", "27e6ff", 5)


def outline_material():
    """Shows only the back of a slightly larger copy, which looks like an ink line."""
    m, nt, _ = new_material("outline")
    nt.nodes.clear()
    o = add_node(nt, "ShaderNodeOutputMaterial")
    mx = add_node(nt, "ShaderNodeMixShader")
    tr = add_node(nt, "ShaderNodeBsdfTransparent")
    em = add_node(nt, "ShaderNodeEmission")
    em.inputs[0].default_value = color("120b22")
    g = add_node(nt, "ShaderNodeNewGeometry")
    lp = add_node(nt, "ShaderNodeLightPath")
    mt = add_node(nt, "ShaderNodeMath")
    mt.operation = "MULTIPLY"
    inv = add_node(nt, "ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1
    nt.links.new(g.outputs["Backfacing"], inv.inputs[1])
    nt.links.new(inv.outputs[0], mt.inputs[0])
    nt.links.new(lp.outputs["Is Camera Ray"], mt.inputs[1])
    nt.links.new(mt.outputs[0], mx.inputs[0])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], o.inputs[0])
    return m


OUTLINE = outline_material()

# ---------- mesh helpers ----------
CAR = bpy.data.objects.new("CAR", None)
collection.objects.link(CAR)


def add_mesh(name, verts, faces, mat, bevel=0.012, seg=2, parent=CAR, ol=0.016, smooth=True):
    """Every shape ends here: makes an object, rounds its edges and adds the outline."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    collection.objects.link(ob)
    me.materials.append(mat)
    ob.parent = parent
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    add_finish(ob, bevel, seg, ol)
    return ob


def add_finish(ob, bevel, seg, ol):
    if bevel:
        b = ob.modifiers.new("bev", "BEVEL")
        b.width = bevel * 1.9
        b.segments = seg
        b.limit_method = "ANGLE"
        b.angle_limit = math.radians(32)
        b.harden_normals = False
        ob.modifiers.new("wn", "WEIGHTED_NORMAL").keep_sharp = True
    if ol:
        ob.data.materials.append(OUTLINE)
        s = ob.modifiers.new("ol", "SOLIDIFY")
        s.thickness = ol
        s.offset = 1
        s.use_flip_normals = True
        s.material_offset = 1
        s.use_rim = False


def box(c, s, mat, rot=(0, 0, 0), bevel=0.012, parent=CAR, ol=0.016, taper=1.0):
    """A box with its middle at c and its full size s. A taper below 1 makes the top smaller."""
    x, y, z = [a / 2 for a in s]
    V = []
    R = Euler(rot).to_matrix()
    for zz in (-z, z):
        t = taper if zz > 0 else 1
        for xx, yy in ((-x, -y), (x, -y), (x, y), (-x, y)):
            V.append(R @ Vector((xx * t, yy * t, zz)) + Vector(c))
    return add_mesh(
        "box",
        V,
        [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
        mat,
        bevel,
        2,
        parent,
        ol,
    )


def lathe(prof, c, axis, mat, n=48, bevel=0, parent=CAR, ol=0.012, closed=False):
    """Turns a profile of (height, radius) points around an axis that starts at c."""
    n = max(6, int(n * QUALITY.roundness))
    bevel = bevel if QUALITY.bevels else 0
    a = Vector(axis).normalized()
    u = a.orthogonal().normalized()
    v = a.cross(u)
    V = []
    F = []
    for h, r in prof:
        for i in range(n):
            t = 2 * math.pi * i / n
            V.append(Vector(c) + a * h + (u * math.cos(t) + v * math.sin(t)) * r)
    k = len(prof)
    for j in range(k if closed else k - 1):
        for i in range(n):
            j2 = (j + 1) % k
            F.append((j * n + i, j * n + (i + 1) % n, j2 * n + (i + 1) % n, j2 * n + i))
    if not closed:
        F += [tuple(range(n))[::-1], tuple(range((k - 1) * n, k * n))]
    return add_mesh("lathe", V, F, mat, bevel, 2, parent, ol)


def cylinder(a, b, r, mat, r2=None, n=28, bevel=0.006, parent=CAR, ol=0.012):
    """From point a to point b. With r2 the end has another radius."""
    a, b = Vector(a), Vector(b)
    d = b - a
    return lathe([(0, r), (d.length, r if r2 is None else r2)], a, d, mat, n, bevel, parent, ol)


def tube(pts, r, mat, parent=CAR):
    """A pipe through several points."""
    for a, b in zip(pts, pts[1:]):
        cylinder(a, b, r, mat, bevel=0, parent=parent)
    for p in pts[1:-1]:
        lathe(
            [
                (-r + 1e-3 + 2 * r * i / 8 * 0.998, math.sqrt(max(1e-6, r * r - (-r + 2 * r * i / 8 * 0.998) ** 2)))
                for i in range(9)
            ],
            p,
            (0, 0, 1),
            mat,
            20,
            0,
            parent,
            0.012,
        )


def loft(secs, mat, bevel=0.03, seg=3, ol=0.02):
    """A car body from cross sections: (x, width below, middle, top, height below, middle, top)."""
    V = []
    F = []
    n = 6
    for x, wb, wm, wt, zb, zm, zt in secs:
        V += [(x, -wb, zb), (x, -wm, zm), (x, -wt, zt), (x, wt, zt), (x, wm, zm), (x, wb, zb)]
    for j in range(len(secs) - 1):
        for i in range(n):
            F.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    F += [tuple(range(n)), tuple(range((len(secs) - 1) * n, len(secs) * n))[::-1]]
    return add_mesh("loft", V, F, mat, bevel, seg, CAR, ol)


def add_panel(q, mat, ins=(0.08, 0.92, 0.1, 0.9), t=0.012, off=0.0, bevel=0.004, ol=0.0):
    """A thin plate on a wall q. ins is the part of the wall it covers, from 0 to 1."""
    q = [Vector(p) for p in q]
    nrm = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
    P = lambda u, v: (q[0] * (1 - u) + q[1] * u) * (1 - v) + (q[3] * (1 - u) + q[2] * u) * v
    a, b, c, d = ins
    f = [P(a, c), P(b, c), P(b, d), P(a, d)]
    V = [p + nrm * (off - t) for p in f] + [p + nrm * (off + t) for p in f]
    return add_mesh(
        "panel",
        V,
        [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
        mat,
        bevel,
        2,
        CAR,
        ol,
    )


def pack(before, name):
    """Puts everything that was built since `before` under one parent."""
    e = bpy.data.objects.new(name, None)
    collection.objects.link(e)
    for o in list(bpy.data.objects):
        if o in before or o is e:
            continue
        if o.parent is None or o.parent is CAR:
            o.parent = e
    return e


def frustum(xb0, xb1, xt0, xt1, wb, wt, z0, z1, mat, bev=0.035):
    """A cabin that gets smaller to the top. Returns its front, right and left wall."""
    P = [
        (xb0, -wb, z0),
        (xb1, -wb, z0),
        (xb1, wb, z0),
        (xb0, wb, z0),
        (xt0, -wt, z1),
        (xt1, -wt, z1),
        (xt1, wt, z1),
        (xt0, wt, z1),
    ]
    add_mesh(
        "cab", P, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat, bev, 3
    )
    return (P[1], P[2], P[6], P[5]), (P[0], P[1], P[5], P[4]), (P[2], P[3], P[7], P[6])


def curved_tube(pts, rs, mat, n=22, ol=0.016):
    # A bent tube with a changing radius.
    V = []
    F = []
    pts = [Vector(p) for p in pts]
    u = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = (u - d * u.dot(d)).normalized() if u else d.orthogonal().normalized()
        v = d.cross(u)
        for k_ in range(n):
            t = 2 * math.pi * k_ / n
            V.append(p + (u * math.cos(t) + v * math.sin(t)) * rs[i])
    m = len(pts)
    for i in range(m - 1):
        for k_ in range(n):
            F.append((i * n + k_, i * n + (k_ + 1) % n, (i + 1) * n + (k_ + 1) % n, (i + 1) * n + k_))
    F += [tuple(range(n))[::-1], tuple(range((m - 1) * n, m * n))]
    return add_mesh("curve", V, F, mat, 0, 1, CAR, ol)


EVENING = [(0, "ff8a3c"), (0.10, "f0457a"), (0.26, "7a2f9c"), (0.62, "1a1440")]


def evening_sky(strength=0.75, colors=EVENING):
    """Colours from the horizon (0) to the top (1)."""
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    scene.world = world
    nodes = world.node_tree
    background = nodes.nodes["Background"]
    height = nodes.nodes.new("ShaderNodeSeparateXYZ")
    nodes.links.new(nodes.nodes.new("ShaderNodeTexCoord").outputs["Generated"], height.inputs[0])
    gradient = nodes.nodes.new("ShaderNodeValToRGB")
    stops = gradient.color_ramp.elements
    stops[0].position, stops[0].color = colors[0][0], color(colors[0][1])
    stops[1].position, stops[1].color = colors[-1][0], color(colors[-1][1])
    for place, tone in colors[1:-1]:
        stops.new(place).color = color(tone)
    nodes.links.new(height.outputs["Z"], gradient.inputs[0])
    nodes.links.new(gradient.outputs[0], background.inputs[0])
    background.inputs[1].default_value = strength


def aim_camera(loc, tgt, lens=46, ortho=None):
    cam = bpy.data.cameras.new("c")
    co = bpy.data.objects.new("c", cam)
    collection.objects.link(co)
    scene.camera = co
    cam.clip_end = 900
    co.location = loc
    co.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam.lens = lens
    if ortho:
        cam.type = "ORTHO"
        cam.ortho_scale = ortho
    scene.render.engine = "CYCLES"
    cy = scene.cycles
    cy.samples = PICTURE.samples
    cy.use_denoising = True
    cy.denoiser = "OPENIMAGEDENOISE"
    cy.max_bounces = 6
    cy.adaptive_threshold = 0.02
    cy.sample_clamp_indirect = 6
    cy.caustics_reflective = False
    cy.caustics_refractive = False
    cy.transparent_max_bounces = 12
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = PICTURE.width, PICTURE.height
    scene.render.filepath = PICTURE.path
    scene.render.image_settings.file_format = "PNG"
    bpy.context.view_layer.update()
    return co


def add_light(t, loc, e, c, size=1, tgt=(0, 0, 0.7), ang=None):
    l = bpy.data.lights.new("l", t)
    l.energy = e
    l.color = color(c)[:3]
    o = bpy.data.objects.new("l", l)
    collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    if t == "AREA":
        l.size = size
    elif t == "SUN":
        l.angle = size
    else:
        l.shadow_soft_size = size
    return o


FONT = bpy.data.fonts.load(
    subprocess.run("fc-match -f '%{file}' 'sans:bold'", shell=True, capture_output=True, text=True).stdout
)


def plain(n, c, rough=0.6, worn=0):
    """One even colour, for letters and stripes."""
    m, nt, b = new_material(n)
    b.inputs["Base Color"].default_value = color(c)
    b.inputs["Roughness"].default_value = rough
    if worn:
        nt.links.new(color_ramp(nt, noise(nt, 9, 8, 0.7), 0.40 + worn * 0.1, 0.44 + worn * 0.1), b.inputs["Alpha"])
    return m


WHITE = plain("wht", "f3ecdc", worn=0.2)
BLACK = plain("blk", "17121f")
YELLOW = plain("yel", "ffc526", worn=0.15)
RED = plain("rdd", "e0322f", worn=0.15)
INK = plain("ink", "1d1730", worn=0.1)
STEEL = paint("steel", "6d7699", "d5deff", rust=0.8)
CRANE_PAINT = paint("crn", "e39a22", "ffe39a", rust=0.7)
RUBBER = plain("rub", "221d2e", 0.85)
WOOD = paint("wood", "a8713f", "e8bd86", rust=0.15)
CONCRETE = paint("cnc", "8a7bab", "cfc2ee", rust=0.35)
LAMP = glowing("lamp", "ffe9b0", 9)
RED_LAMP = glowing("redl", "ff2a3a", 8)
CYAN_LAMP = glowing("cyn", "35e2ff", 6)


def empty(loc, rz=0, name="e", parent=None):
    """A parent without a shape, to move a group of parts."""
    e = bpy.data.objects.new(name, None)
    collection.objects.link(e)
    e.location = loc
    e.rotation_euler = (0, 0, rz)
    e.parent = parent
    return e


def text(t, loc, size, mat, rot, par, align="CENTER", ext=0.004):
    c = bpy.data.curves.new("t", "FONT")
    c.body = t
    c.size = size
    c.font = FONT
    c.align_x = align
    c.align_y = "CENTER"
    if QUALITY.thick_letters:
        c.extrude = ext
    else:
        c.resolution_u = 2
    c.materials.append(mat)
    o = bpy.data.objects.new("t", c)
    collection.objects.link(o)
    o.location = loc
    o.rotation_euler = rot
    o.parent = par
    return o


def block(p, c, s, m, rot=(0, 0, 0), bev=0.012, ol=0.012, tp=1):
    """Like box(), with the parent first."""
    return box(c, s, m, rot, bev, p, ol, tp)


def rod(p, a, b, r, m, r2=None, n=14, ol=0.008, bev=0):
    """Like cylinder(), with the parent first."""
    return cylinder(a, b, r, m, r2, n, bev, p, ol)
