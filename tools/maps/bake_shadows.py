"""Paints the sun shadows of an arena into one picture for the ground.

The sun and the containers never move, so this is far cheaper than real shadows, and the
browser does not have to prepare extra shaders. Run it after every change to the arena.
Needs numpy, opencv-python-headless and trimesh. Usage: python3 tools/maps/bake_shadows.py test_arena
"""
import json
import os
import sys

import cv2
import numpy as np
import trimesh

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SIZE = 2048
SUN = np.array([12.0, 26.0, -34.0])  # the same place as in scripts/world/arena.gd
BARRIER_SPACING = 2.4
FINE = 16  # fillPoly works with 1/16 pixel

name = sys.argv[1]
arena = json.load(open(os.path.join(ROOT, "data", "maps", name + ".json")))
kinds = json.load(open(os.path.join(ROOT, "data", "props.json")))
half = arena["half_size"]
props = [p for p in arena["props"] if "loose" not in kinds[p[0]]]  # lamps too: they can fall
for i in range(int(half * 2 / BARRIER_SPACING)):
    along = -half + BARRIER_SPACING * (i + .5)
    for side in (-1, 1):
        props.append(["barrier", along, 0, side * (half - .6), 0])
        props.append(["barrier", side * (half - .6), 0, along, 90])

meshes = {}
picture = np.zeros((SIZE, SIZE), np.uint8)
for kind, x, y, z, yaw in props:
    if kind not in meshes:
        scene = trimesh.load(os.path.join(ROOT, "assets", "models", kind + ".glb"))
        parts = scene.dump() if isinstance(scene, trimesh.Scene) else [scene]
        meshes[kind] = np.concatenate([part.vertices[part.faces] for part in parts])
    a = np.radians(yaw)
    points = meshes[kind]
    wx = points[..., 0] * np.cos(a) + points[..., 2] * np.sin(a) + x
    wz = -points[..., 0] * np.sin(a) + points[..., 2] * np.cos(a) + z
    height = np.maximum(points[..., 1] + y, 0)
    gx = wx - SUN[0] / SUN[1] * height
    gz = wz - SUN[2] / SUN[1] * height
    pixels = np.stack([(gx + half) / (2 * half) * SIZE, (gz + half) / (2 * half) * SIZE], -1)
    for triangle in np.round(pixels * FINE).astype(np.int32):
        cv2.fillConvexPoly(picture, triangle, 255, cv2.LINE_AA, 4)
picture = cv2.GaussianBlur(picture, (0, 0), 1.6)
out = os.path.join(ROOT, "assets", "textures", name + "_shadow.png")
cv2.imwrite(out, picture)
print(out, f"{(picture > 127).mean() * 100:.1f}% of the ground is in shadow", os.path.getsize(out) // 1024, "KB")
