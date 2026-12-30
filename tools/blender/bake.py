"""Builds a model, bakes its painted look into textures and saves everything the game needs.

Usage: python3 tools/blender/bake.py <asset> [size]
Needs: pip install bpy numpy pillow opencv-python-headless

Names: ember_body, ironhorn_wheel, stinger_tail and so on for cars, and the keys of PROPS and DOCKS for the rest.
"""

import math
import sys

import bpy
import bmesh  # Blender's own modules only exist after bpy.
from mathutils import Matrix, Vector

import docks
import harbour
import items
import kit
from baking import bake, export_asset, flatten, meshes, save_image, srgb, texture_path
from ember import ember
from exhausts import exhaust
from guns import GUNS
from ironhorn import ironhorn
from props import barrier, bollard, container, crate, gantry_crane, ground_material, lamp, pallet, ramp, tyres
from stinger import TAIL_PARTS, stinger
from talon import talon

CARS = {"ember": ember, "ironhorn": ironhorn, "stinger": stinger, "talon": talon}
PROPS = {
    "barrier": lambda: barrier(0, 0, 0),
    "tyre": lambda: tyres(0, 0, 1),
    "crate": lambda: crate(0, 0, 0, 0, 1.2),
    "ramp": lambda: ramp(0, 0, -math.pi / 2, 9, 6, 2.4),
    "lamp": lambda: lamp(0, 0, 0, 7.5),
    "pallet": lambda: pallet(0, 0, 0),
    "bollard": bollard,
    "crane": gantry_crane,
    "ramp_big": lambda: ramp(0, 0, -math.pi / 2, 20, 12, 4.5),
    "ramp_jump": lambda: ramp(0, 0, -math.pi / 2, 14, 11, 3.4),
}
# These functions have the name of their model.
DOCKS = {
    name: getattr(module, name)
    for module, names in [
        (docks, ["guard", "quay", "deck", "gantry", "bridge", "shed_wall", "shed_gate", "shed_roof", "shed_truss"]),
        (harbour, ["tank", "pipes", "truck", "tug", "ship", "buoy", "fuel_drum"]),
        (items, ["item_pad", "item_homing_missile", "item_mine", "item_repair_kit", "item_turbo_cell", "item_heavy_rocket"]),
    ]
    for name in names
}
CONTAINER_PAINT = [("1d9a94", "8ff5e6"), ("d9692a", "ffc890"), ("b02f66", "ff9ac6"), ("3f62b8", "a9c6ff")]
GROUND_TILE = 28.8
# Blender +X is the front of a car, Godot uses -Z.
TO_GODOT = Matrix.Rotation(math.pi / 2, 4, "Z")
TAIL_PIVOT = Vector((-1.35, 0, 1.05))


def bake_new(name, size, build, turn=None):
    """Bakes everything that build() makes."""
    before = set(bpy.data.objects)
    build()
    bpy.context.view_layer.update()
    parts = flatten(meshes(None, before), name)
    for ob in parts.values() if turn else ():
        ob.data.transform(turn)
    export_asset(parts, name, size)


def bake_car(name, part, size):
    """Bakes the body, a wheel or the tail out of the whole car."""
    car = CARS[name]()
    bpy.context.view_layer.update()
    wheels = [o for o in bpy.data.objects if o.name.startswith("w") and o.type == "EMPTY" and o.parent]
    wheel_parts = {m for w in wheels for m in w.children_recursive}
    move = None
    if part == "body":
        car.rotation_euler = (0, 0, math.pi / 2)
        chosen = [o for o in meshes(car) if o not in wheel_parts and o not in TAIL_PARTS]
    elif part == "tail":
        chosen = [o for o in TAIL_PARTS if o.type in ("MESH", "FONT") and not o.hide_render]
        move = TO_GODOT @ Matrix.Translation(-TAIL_PIVOT)
    else:
        left = [w for w in wheels if w.matrix_world.translation.y > 0]
        left.sort(key=lambda w: w.matrix_world.translation.x)
        wheel = left[-1] if part == "front_wheel" or name == "ember" else left[0]
        chosen = [o for o in wheel.children_recursive if o.type == "MESH"]
        move = TO_GODOT @ wheel.matrix_world.inverted()
    parts = flatten(chosen, part)
    for ob in parts.values() if move else ():
        ob.data.transform(move)
    export_asset(parts, f"{name}_{part}", size)


def bake_ground(size):
    """A square of concrete that repeats without a seam."""
    side = GROUND_TILE
    corners = [(0, 0, 0), (side, 0, 0), (side, side, 0), (0, side, 0)]
    ground = kit.add_mesh("ground", corners, [(0, 1, 2, 3)], ground_material(), 0, 1, None, 0)
    uv = ground.data.uv_layers.new(name="uv")
    for loop in ground.data.loops:
        at = ground.data.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = (at.x / side, at.y / side)
    save_image(srgb(bake(ground, "DIFFUSE", size)), texture_path("ground"))
    save_image(bake(ground, "ROUGHNESS", size // 2)[:, :, 0], texture_path("ground_roughness"))


def bake_container(index, size):
    """Containers stand everywhere, so the game draws a plain box that wears the baked waves and doors."""
    before = set(bpy.data.objects)
    paint, light = CONTAINER_PAINT[index]
    container(0, 0, 0, 0, kit.paint("container", paint, light, rust=0.75), index)
    detailed = flatten(meshes(None, before), "detailed", strip=False)[False]
    mesh = bpy.data.meshes.new("low")
    shape = bmesh.new()
    bmesh.ops.create_cube(shape, size=1)
    for v in shape.verts:
        v.co = Vector((v.co.x * 6.06, v.co.y * 2.50, (v.co.z + 0.5) * 2.62))
    shape.to_mesh(mesh)
    shape.free()
    box = bpy.data.objects.new("low", mesh)
    kit.collection.objects.link(box)
    mesh.materials.append(bpy.data.materials.new("low"))
    mesh.materials[0].use_nodes = True
    export_asset({False: box}, f"container{index}", size, detailed, ao=0.6, margin=0.004)


def main(asset, size):
    kit.use_bake_quality(thick_letters=asset.startswith("container"))
    car, _, part = asset.partition("_")
    if car in CARS and part == "gun":
        bake_new(asset, size, GUNS[car], TO_GODOT)
    elif car in CARS and part == "exhaust":
        bake_new(asset, size, lambda: exhaust(car), TO_GODOT)
    elif car in CARS:
        bake_car(car, part, size)
    elif asset == "ground":
        bake_ground(size)
    elif asset.startswith("container"):
        bake_container(int(asset[-1]), size)
    else:
        bake_new(asset, size, {**PROPS, **DOCKS}[asset])


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 1024)
