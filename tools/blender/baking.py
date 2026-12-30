"""Turns a finished shape into a light mesh with baked textures, and saves both for the game."""

import math
import os
from collections import defaultdict

import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageFilter

from kit import collection, scene

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAMPLES = 16
SIGN_COLOR = (0.984, 0.965, 0.918)  # SIGN in car_parts.py.


def save_image(pixels, path):
    """Saves an array with values from 0 to 1."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray((np.clip(pixels, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path)


def texture_path(name):
    return f"{ROOT}/assets/textures/{name}.png"


def is_glow(m):
    if not m or not m.use_nodes:
        return False
    b = m.node_tree.nodes.get("Principled BSDF")
    return bool(b) and b.inputs["Emission Strength"].default_value > 0 and not b.inputs["Emission Color"].is_linked


def flatten(objs, name, strip=True):
    """Joins evaluated objects into one mesh in world space, split by glow or paint."""
    bpy.context.view_layer.update()
    for o in objs:
        for m in list(o.modifiers):
            if m.type in ("SOLIDIFY", "WEIGHTED_NORMAL") or (strip and m.type == "BEVEL"):
                o.modifiers.remove(m)
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    out = {}
    for glow in (False, True):
        V, F, MI, mats, SM = [], [], [], [], []
        for o in objs:
            ev = o.evaluated_get(dg)
            me = ev.to_mesh()
            if not me or not me.polygons:
                continue
            sl = [s.material for s in o.material_slots] or [None]
            if is_glow(sl[0]) != glow:
                ev.to_mesh_clear()
                continue
            base = len(V)
            mw = o.matrix_world
            V += [mw @ v.co for v in me.vertices]
            flip = mw.determinant() < 0
            for p in me.polygons:
                idx = [base + i for i in p.vertices]
                F.append(idx[::-1] if flip else idx)
                m = sl[min(p.material_index, len(sl) - 1)]
                if m not in mats:
                    mats.append(m)
                MI.append(mats.index(m))
                SM.append(p.use_smooth)
            ev.to_mesh_clear()
        if not F:
            continue
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in V], [], F)
        me.update()
        for m in mats:
            me.materials.append(m)
        me.polygons.foreach_set("material_index", MI)
        me.polygons.foreach_set("use_smooth", SM)
        ob = bpy.data.objects.new(name + ("_glow" if glow else ""), me)
        collection.objects.link(ob)
        out[glow] = ob
    return out


def only(ob):
    """Selects one object and nothing else."""
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.hide_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def unwrap(ob, margin):
    only(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=margin, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake(ob, kind, size, source=None, **kw):
    """One picture of the paint, the shade or the bumps of an object, as an array in linear light."""
    img = bpy.data.images.new(kind + ob.name, size, size, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"  # Keep linear values, encode once on save.
    for m in ob.data.materials:
        nt = m.node_tree
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        nt.nodes.active = n
        n.select = True
    only(ob)
    if source:
        source.select_set(True)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = SAMPLES * (2 if kind == "AO" else 1)
    scene.cycles.use_denoising = False
    scene.render.bake.use_pass_direct = scene.render.bake.use_pass_indirect = False
    scene.render.bake.use_pass_color = True
    bpy.ops.object.bake(type=kind, margin=max(4, size // 256), use_selected_to_active=bool(source), **kw)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(size, size, 4)[::-1, :, :3]
    return a


def srgb(a):
    a = np.clip(a, 0, 1)
    return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)


def outline_normals(me):
    """Stores averaged normals in vertex color, so the in-game outline has no gaps."""
    acc = defaultdict(lambda: Vector((0, 0, 0)))
    key = lambda v: tuple(round(x, 4) for x in v)
    for p in me.polygons:
        for i in p.vertices:
            acc[key(me.vertices[i].co)] += p.normal * p.area
    at = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for l in me.loops:
        n = acc[key(me.vertices[l.vertex_index].co)]
        n = n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))
        at.data[l.index].color = (n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1)
    me.color_attributes.active_color = at


def near(c, wanted):
    """1 where the paint has this colour, and 0 elsewhere."""
    return np.clip(2 - np.abs(c - np.array(wanted)).max(axis=2, keepdims=True) * 60, 0, 1)


def even_out(c):
    """The quick bake leaves dark bars across the large curved walls of the tank. This lifts them to the tone beside them."""
    import cv2

    low, high = c.min(axis=2), c.max(axis=2)
    wall = (high > 0.15) & ((high - low < 0.10) | ((c[:, :, 0] > 0.25) & (c[:, :, 1] < 0.16)))
    tone = cv2.GaussianBlur(high.astype(np.float32), (0, 0), 2)
    beside = np.maximum(
        *(
            cv2.morphologyEx(cv2.GaussianBlur(tone, (0, 0), 6), cv2.MORPH_CLOSE, np.ones(k, np.uint8))
            for k in ((110, 1), (1, 110))
        )
    )
    lift = np.where(wall & (beside > 1.22 * tone), beside / np.maximum(tone, 0.02), 1).clip(1, 2.4)
    return c * cv2.GaussianBlur(lift.astype(np.float32), (0, 0), 1.2)[:, :, None]


def export_asset(parts, name, size, source=None, ao=0.62, margin=0.0015):
    """Bakes and saves one model. With a source, its details are baked onto a simple shape. ao is the strength of soft shade."""
    ob = parts[False]
    unwrap(ob, margin)
    kw = dict(cage_extrusion=0.14, max_ray_distance=0.45) if source else {}
    c = bake(ob, "DIFFUSE", size, source, **kw)
    a = bake(ob, "AO", size, source, **kw)
    # A light blur hides the grain of a quick bake without softening the paint.
    grainy = Image.fromarray((np.clip(a[:, :, 0], 0, 1) * 255).astype(np.uint8))
    a = np.asarray(grainy.filter(ImageFilter.MedianFilter(5)), dtype=np.float32)[:, :, None] / 255
    if source:
        # Lettering floats just above the wall, so its own shading is noise. Give it one even tone.
        letters = np.clip(1.4 - np.abs(srgb(c) - np.array([0.953, 0.925, 0.863])).max(axis=2, keepdims=True) * 5, 0, 1)
        a = a * (1 - letters) + 0.72 * letters
    # Names and numbers stay bright, also in the shade of a wheel arch.
    signs = near(srgb(c), SIGN_COLOR)
    a = a * (1 - signs) + signs
    c = srgb(c) * (1 - ao + ao * np.clip(a, 0, 1) ** 0.9)
    if name == "tank":
        c = even_out(c)
    save_image(c, texture_path(name))
    if source:
        save_image(bake(ob, "NORMAL", size, source, **kw), texture_path(name + "_normal"))
    outline_normals(ob.data)
    ob.data.materials.clear()
    m = bpy.data.materials.new("paint")
    m.use_nodes = True
    ob.data.materials.append(m)
    ob.name = "body"
    objs = [ob]
    if True in parts:
        g = parts[True]
        at = g.data.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
        for p in g.data.polygons:
            lamp = g.data.materials[p.material_index].node_tree.nodes["Principled BSDF"]
            e = lamp.inputs["Emission Color"].default_value
            for li in p.loop_indices:
                at.data[li].color = (e[0], e[1], e[2], 1)
        g.data.color_attributes.active_color = at
        g.data.materials.clear()
        m = bpy.data.materials.new("glow")
        m.use_nodes = True
        g.data.materials.append(m)
        g.name = "glow"
        objs.append(g)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    os.makedirs(f"{ROOT}/assets/models", exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=f"{ROOT}/assets/models/{name}.glb",
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_materials="PLACEHOLDER",
        export_normals=True,
        export_tangents=False,
    )
    for o in objs:
        o.data.calc_loop_triangles()
        print(name, o.name, "triangles", len(o.data.loop_triangles))


def meshes(root=None, before=()):
    """All visible shapes below root, or all that were built after `before`."""
    pool = root.children_recursive if root else [o for o in bpy.data.objects if o not in before]
    return [o for o in pool if o.type in ("MESH", "FONT") and not o.hide_render]
