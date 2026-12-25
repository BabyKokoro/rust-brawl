"""Builds a model, bakes its procedural paint into textures and exports a .glb.

Usage: python3 tools/blender/bake.py <asset> [size]
Needs: pip install bpy numpy pillow
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ASSET = sys.argv[1]
SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
SAMPLES = int(sys.argv[3]) if len(sys.argv) > 3 else 16
sys.argv = ["bake", "stylized", "64", "64", "4", "/tmp/unused.png"]

src = open(HERE + "/cars.py").read()
_props = open(HERE + "/props.py").read()
# Worn decals use transparency, which a color bake cannot store.
_props = _props.replace("    if worn: nt.links", "    if False: nt.links")
if not ASSET.startswith("container"):                 # flat letters are cheaper, containers only need their looks
    _props = _props.replace("c.extrude=ext;", "c.extrude=0.0; c.resolution_u=2;")
src = src.replace("exec(open(HERE + '/props.py').read())", "exec(_props)")
exec(src)

import numpy as np
from PIL import Image, ImageFilter
from collections import defaultdict

DETAIL = 0.55
_lathe = lathe
def lathe(prof, c, axis, mat, n=48, bevel=0, parent=CAR, ol=.012, closed=False):
    return _lathe(prof, c, axis, mat, max(6, int(n * DETAIL)), 0, parent, ol, closed)

def is_glow(m):
    if not m or not m.use_nodes: return False
    b = m.node_tree.nodes.get("Principled BSDF")
    return bool(b) and b.inputs["Emission Strength"].default_value > 0 and not b.inputs["Emission Color"].is_linked

def flatten(objs, name, strip=True):
    """Joins evaluated objects into one mesh in world space, split by glow or paint."""
    bpy.context.view_layer.update()
    for o in objs:
        for m in list(o.modifiers):
            if m.type in ("SOLIDIFY", "WEIGHTED_NORMAL") or (strip and m.type == "BEVEL"): o.modifiers.remove(m)
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    out = {}
    for glow in (False, True):
        V, F, MI, mats, SM = [], [], [], [], []
        for o in objs:
            ev = o.evaluated_get(dg); me = ev.to_mesh()
            if not me or not me.polygons: continue
            sl = [s.material for s in o.material_slots] or [None]
            if is_glow(sl[0]) != glow: ev.to_mesh_clear(); continue
            base = len(V); mw = o.matrix_world; V += [mw @ v.co for v in me.vertices]
            flip = mw.determinant() < 0
            for p in me.polygons:
                idx = [base + i for i in p.vertices]; F.append(idx[::-1] if flip else idx)
                m = sl[min(p.material_index, len(sl) - 1)]
                if m not in mats: mats.append(m)
                MI.append(mats.index(m)); SM.append(p.use_smooth)
            ev.to_mesh_clear()
        if not F: continue
        me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V], [], F); me.update()
        for m in mats: me.materials.append(m)
        me.polygons.foreach_set("material_index", MI); me.polygons.foreach_set("use_smooth", SM)
        ob = bpy.data.objects.new(name + ("_glow" if glow else ""), me); col.objects.link(ob); out[glow] = ob
    return out

def only(ob):
    for o in bpy.context.selected_objects: o.select_set(False)
    ob.hide_set(False); ob.select_set(True); bpy.context.view_layer.objects.active = ob

def unwrap(ob, margin):
    only(ob); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=margin, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")

def bake(ob, kind, size, source=None, **kw):
    img = bpy.data.images.new(kind + ob.name, size, size, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"          # keep linear values, encode once on save
    for m in ob.data.materials:
        nt = m.node_tree; n = nt.nodes.new("ShaderNodeTexImage"); n.image = img; nt.nodes.active = n; n.select = True
    only(ob)
    if source: source.select_set(True)
    sc.render.engine = "CYCLES"; sc.cycles.samples = SAMPLES * (2 if kind == "AO" else 1); sc.cycles.use_denoising = False
    sc.render.bake.use_pass_direct = sc.render.bake.use_pass_indirect = False; sc.render.bake.use_pass_color = True
    bpy.ops.object.bake(type=kind, margin=max(4, size // 256), use_selected_to_active=bool(source), **kw)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(size, size, 4)[::-1, :, :3]
    return a

def srgb(a):
    a = np.clip(a, 0, 1); return np.where(a <= .0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - .055)

def outline_normals(me):
    """Stores averaged normals in vertex color, so the in-game outline has no gaps."""
    acc = defaultdict(lambda: Vector((0, 0, 0)))
    key = lambda v: tuple(round(x, 4) for x in v)
    for p in me.polygons:
        for i in p.vertices: acc[key(me.vertices[i].co)] += p.normal * p.area
    at = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for l in me.loops:
        n = acc[key(me.vertices[l.vertex_index].co)]; n = n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))
        at.data[l.index].color = (n.x * .5 + .5, n.y * .5 + .5, n.z * .5 + .5, 1)
    me.color_attributes.active_color = at

def tex_material(name, img_path, normal=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .6
    n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(img_path); nt.links.new(n.outputs[0], b.inputs["Base Color"])
    return m

def even_out(c):
    """The quick bake leaves dark bars across the large curved walls of the tank. This lifts them to the tone beside them."""
    import cv2
    low, high = c.min(axis=2), c.max(axis=2)
    wall = (high > .15) & ((high - low < .10) | ((c[:, :, 0] > .25) & (c[:, :, 1] < .16)))
    tone = cv2.GaussianBlur(high.astype(np.float32), (0, 0), 2)
    beside = np.maximum(*(cv2.morphologyEx(cv2.GaussianBlur(tone, (0, 0), 6), cv2.MORPH_CLOSE, np.ones(k, np.uint8)) for k in ((110, 1), (1, 110))))
    lift = np.where(wall & (beside > 1.22 * tone), beside / np.maximum(tone, .02), 1).clip(1, 2.4)
    return c * cv2.GaussianBlur(lift.astype(np.float32), (0, 0), 1.2)[:, :, None]

def export_asset(parts, name, size, source=None, ao=.62, margin=.0015):
    ob = parts[False]; tdir = f"{ROOT}/assets/textures"; mdir = f"{ROOT}/assets/models"; os.makedirs(tdir, exist_ok=True); os.makedirs(mdir, exist_ok=True)
    unwrap(ob, margin); kw = dict(cage_extrusion=.14, max_ray_distance=.45) if source else {}
    c = bake(ob, "DIFFUSE", size, source, **kw); a = bake(ob, "AO", size, source, **kw)
    # A light blur hides the grain of a quick bake without softening the paint.
    a = np.asarray(Image.fromarray((np.clip(a[:, :, 0], 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5)), dtype=np.float32)[:, :, None] / 255
    if source:
        # Lettering floats just above the wall, so its own shading is noise. Give it one even tone.
        letters = np.clip(1.4 - np.abs(srgb(c) - np.array([.953, .925, .863])).max(axis=2, keepdims=True) * 5, 0, 1)
        a = a * (1 - letters) + .72 * letters
    c = srgb(c) * (1 - ao + ao * np.clip(a, 0, 1) ** .9)
    if name == "tank": c = even_out(c)
    Image.fromarray((np.clip(c, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{tdir}/{name}.png")
    if source:
        n = bake(ob, "NORMAL", size, source, **kw); Image.fromarray((np.clip(n, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{tdir}/{name}_normal.png")
    outline_normals(ob.data); ob.data.materials.clear(); m = bpy.data.materials.new("paint"); m.use_nodes = True; ob.data.materials.append(m); ob.name = "body"
    objs = [ob]
    if True in parts:
        g = parts[True]; at = g.data.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
        for p in g.data.polygons:
            e = g.data.materials[p.material_index].node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value
            for li in p.loop_indices: at.data[li].color = (e[0], e[1], e[2], 1)
        g.data.color_attributes.active_color = at; g.data.materials.clear(); m = bpy.data.materials.new("glow"); m.use_nodes = True; g.data.materials.append(m); g.name = "glow"; objs.append(g)
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{mdir}/{name}.glb", export_format="GLB", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="PLACEHOLDER", export_normals=True, export_tangents=False)
    for o in objs: o.data.calc_loop_triangles(); print(name, o.name, "triangles", len(o.data.loop_triangles))

def meshes(root=None, before=()):
    pool = root.children_recursive if root else [o for o in bpy.data.objects if o not in before]
    return [o for o in pool if o.type in ("MESH", "FONT") and not o.hide_render]

def bollard():
    lathe([(0, .42), (.06, .42), (.12, .24), (.52, .22), (.60, .40), (.74, .40), (.80, .28)], (0, 0, 0), (0, 0, 1), STEEL, 30, 0, None, 0)
    for i in range(4): t = i * math.pi / 2 + .4; cyl((math.cos(t) * .33, math.sin(t) * .33, .05), (math.cos(t) * .33, math.sin(t) * .33, .1), .05, CRN, parent=None, n=14, ol=0)
    lathe([(.24, .235), (.40, .232)], (0, 0, 0), (0, 0, 1), YEL, 30, 0, None, 0)

def gantry_crane():
    """A ship-to-shore crane. Cars can drive between its legs."""
    cr = E_((0, 0, 0))
    for sx in (-7, 7):
        for sy in (-5.5, 5.5):
            b_(cr, (sx, sy, 9.5), (.95, .95, 17), CRN); b_(cr, (sx, sy, .8), (1.7, 2.4, 1.0), STEEL)
            for q in (-.75, .75): c_(cr, (sx - .95, sy + q, .42), (sx + .95, sy + q, .42), .42, BLK, n=24)
            for j in range(6): b_(cr, (sx, sy, 1.6 + j * .46), (1.0, 1.0, .23), BLK if j % 2 else YEL, bev=0)
            for z_ in (6, 12): b_(cr, (sx, sy, z_), (1.2, 1.2, .3), STEEL)
        for z0_, z1_ in ((4.6, 9.4), (9.4, 14.4)):
            c_(cr, (sx, -5.1, z0_), (sx, 5.1, z1_), .17, CRN, n=12); c_(cr, (sx, 5.1, z0_), (sx, -5.1, z1_), .17, CRN, n=12); b_(cr, (sx, 0, z1_), (.5, 10.2, .5), CRN)
    for sy in (-5.5, 5.5):
        b_(cr, (0, sy, 17.6), (26, .9, 1.2), CRN)
        for i in range(17): u = -12 + i * 1.42; c_(cr, (u, sy - .48, 17.15), (u + .71, sy - .48, 18.1), .06, STEEL, n=8); c_(cr, (u + .71, sy - .48, 18.1), (u + 1.42, sy - .48, 17.15), .06, STEEL, n=8)
        for i in range(14): c_(cr, (-12.6 + i * 1.94, sy, 18.2), (-12.6 + i * 1.94, sy, 19.1), .04, STEEL, n=6)
        c_(cr, (-12.7, sy, 19.1), (12.7, sy, 19.1), .05, STEEL, n=6)
    for x_ in (-12.5, 12.5): b_(cr, (x_, 0, 17.6), (.6, 10.6, .8), CRN)
    for z_ in range(26): b_(cr, (-7.65, -5.5, 3 + z_ * .5), (.06, .5, .05), STEEL, bev=0)
    for q in (-.27, .27): c_(cr, (-7.65, -5.5 + q, 2.6), (-7.65, -5.5 + q, 16.5), .035, STEEL, n=6)
    b_(cr, (3.4, -5.0, 15.5), (2.8, 2.4, 2.3), CRN); b_(cr, (3.4, -6.22, 15.7), (2.3, .06, 1.3), GLASS); b_(cr, (3.4, -6.27, 15.7), (.09, .05, 1.3), STEEL)
    b_(cr, (-2, 0, 18.6), (3.6, 8, 1.4), STEEL); b_(cr, (-2, 0, 11.2), (5.6, 2.2, .35), YEL)
    for q in (-1, 1):
        for r_ in (-.8, .8): c_(cr, (-2 + q * 1.6, r_, 11.3), (-2 + q * .8, r_ * .6, 17.9), .04, BLK, n=6)
    for s in (1, -1): text("DOCK 7", (0, -s * 5.97, 17.6), .95, INK, (math.pi / 2, 0, 0 if s > 0 else math.pi), cr)
    for sx in (-12.4, 12.4):
        for sy in (-5.5, 5.5): lathe([(0, .22), (.36, .22), (.46, .1)], (sx, sy, 18.2), (0, 0, 1), REDL, 16, 0, None, 0)
    for sx in (-4, 4): b_(cr, (sx, -5.9, 16.9), (.9, .35, .3), DARK); b_(cr, (sx, -5.9, 16.73), (.75, .28, .04), LAMP, bev=0)

GUN, GUN_BASE = set(), []
_mgun = mgun
def mgun(x, y, z, g=1):
    """Remembers the parts of the gun, because it turns on its own in the game."""
    seen = set(bpy.data.objects); _mgun(x, y, z, g); GUN.update(set(bpy.data.objects) - seen); GUN_BASE.append(Vector((x, y, z)))

def bake_car(name, part):
    """part is body, wheel, front_wheel, gun, tail or exhaust. Blender +X is the front of a car, Godot uses -Z."""
    turn = Matrix.Rotation(math.pi / 2, 4, "Z")
    if part == "exhaust":
        seen = set(bpy.data.objects); exhaust(name); bpy.context.view_layer.update()
        parts = flatten(meshes(None, seen), part)
        for ob in parts.values(): ob.data.transform(turn)
        export_asset(parts, f"{name}_{part}", SIZE)
        return
    car = {"ember": ember, "ironhorn": ironhorn, "stinger": stinger}[name](); bpy.context.view_layer.update()
    gun, base = (TURRET, TURRET_BASE) if name == "ember" else (GUN, GUN_BASE[0])
    tail = TAIL_PARTS if name == "stinger" else set()
    wheels = [o for o in bpy.data.objects if o.name.startswith("w") and o.type == "EMPTY" and o.parent]
    wheel_parts = {m for w in wheels for m in w.children_recursive}
    if part == "body":
        car.rotation_euler = (0, 0, math.pi / 2)
        chosen = [o for o in meshes(car) if o not in wheel_parts and o not in gun and o not in tail]; move = None
    elif part in ("gun", "tail"):
        pivot = base if part == "gun" else Vector((-1.35, 0, 1.05))
        print(name, part, "pivot in Godot axes", [round(v, 3) for v in (-pivot.y, pivot.z, -pivot.x)])
        chosen = [o for o in (gun if part == "gun" else tail) if o.type in ("MESH", "FONT") and not o.hide_render]; move = turn @ Matrix.Translation(-pivot)
    else:
        left = sorted((w for w in wheels if w.matrix_world.translation.y > 0), key=lambda w: w.matrix_world.translation.x)
        w = left[-1] if part == "front_wheel" or name == "ember" else left[0]
        print(name, part, "place", [round(v, 3) for v in w.matrix_world.translation])
        chosen = [o for o in w.children_recursive if o.type == "MESH"]; move = turn @ w.matrix_world.inverted()
    parts = flatten(chosen, part)
    if move:
        for ob in parts.values(): ob.data.transform(move)
    export_asset(parts, f"{name}_{part}", SIZE)

exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "docks.py")).read())

before = set(bpy.data.objects)
CAR_PART = ASSET.split("_", 1)
if CAR_PART[0] in ("ember", "ironhorn", "stinger"):
    bake_car(CAR_PART[0], CAR_PART[1])
else:
    bpy.data.objects["ground"].hide_render = True; low = None
    if ASSET == "ground":
        A = 28.8; g = mk("g", [(0, 0, 0), (A, 0, 0), (A, A, 0), (0, A, 0)], [(0, 1, 2, 3)], groundmat(), 0, 1, None, 0)
        uv = g.data.uv_layers.new(name="uv")
        for l in g.data.loops: v = g.data.vertices[l.vertex_index].co; uv.data[l.index].uv = (v.x / A, v.y / A)
        os.makedirs(f"{ROOT}/assets/textures", exist_ok=True)
        c = srgb(bake(g, "DIFFUSE", SIZE)); Image.fromarray((np.clip(c, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{ROOT}/assets/textures/ground.png")
        c = bake(g, "ROUGHNESS", SIZE // 2); Image.fromarray((np.clip(c[:, :, 0], 0, 1) * 255 + .5).astype(np.uint8)).save(f"{ROOT}/assets/textures/ground_roughness.png")
        sys.exit(0)
    if ASSET.startswith("container"):
        i = int(ASSET[-1]); a, b = [("1d9a94", "8ff5e6"), ("d9692a", "ffc890"), ("b02f66", "ff9ac6"), ("3f62b8", "a9c6ff")][i]
        container(0, 0, 0, 0, paint("k", a, b, rust=.75), i)
        me = bpy.data.meshes.new("low"); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = Vector((v.co.x * 6.06, v.co.y * 2.50, (v.co.z + .5) * 2.62))
        bm.to_mesh(me); bm.free(); low = bpy.data.objects.new("low", me); col.objects.link(low); me.materials.append(bpy.data.materials.new("low")); me.materials[0].use_nodes = True
        hi = flatten([o for o in meshes(None, before) if o is not low], "hi", strip=False); hi_ob = hi[False]
        export_asset({False: low}, ASSET, SIZE, hi_ob, ao=.6, margin=.004)
    else:
        {"barrier": lambda: barrier2(0, 0, 0), "barrel": lambda: barrel2(0, 0, paint("br", "cf2f4e", "ff9fb4", rust=.6)), "tyre": lambda: tyres(0, 0, 1), "crate": lambda: crate(0, 0, 0, 0, 1.2),
         "ramp": lambda: ramp2(0, 0, -math.pi / 2, 9, 6, 2.4), "lamp": lambda: lamp(0, 0, 0, 7.5), "pallet": lambda: pallet(0, 0, 0),
         "bollard": bollard, "crane": gantry_crane, **DOCKS}[ASSET]()
        export_asset(flatten(meshes(None, before), ASSET), ASSET, SIZE)
