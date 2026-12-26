"""Paints the sun shadows and the road markings of an arena into one picture for the ground.

The sun and the containers never move, so this is far cheaper than real shadows, and the
browser does not have to prepare extra shaders. Run it after every change to the arena.
Red is shadow, green is yellow paint, blue is white paint, green with blue is red paint.
Needs numpy, opencv-python-headless, pillow and trimesh. Usage: python3 tools/maps/bake_shadows.py test_arena
"""
import json
import os
import sys

import cv2
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont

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
props = [p for p in props if p[2] > -1 and p[0] != "quay"]  # nothing in the water, no harbour walls
for i in range(int(half * 2 / BARRIER_SPACING) if "grounds" not in arena else 0):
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
print(f"{(picture > 127).mean() * 100:.1f}% of the ground is in shadow")
picture = cv2.GaussianBlur(picture, (0, 0), 1.6 * 60 / half)


def spot(x, z):
    return (np.array([x, z]) + half) / (2 * half) * SIZE


def skid(points):
    """Two tyre tracks along a bend."""
    a, b, c = (np.array(p, float) for p in points)
    t = np.linspace(0, 1, 60)[:, None]
    line = (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t ** 2 * c
    along = np.gradient(line, axis=0)
    side = np.stack([along[:, 1], -along[:, 0]], 1) / np.linalg.norm(along, axis=1)[:, None]
    for offset in (-.85, .85):
        track = np.round((spot(0, 0) + (line + side * offset) / (2 * half) * SIZE) * FINE).astype(np.int32)
        cv2.polylines(tracks, [track], False, 95, 2, cv2.LINE_AA, 4)


yellow, white, tracks = (np.zeros_like(picture) for _ in range(3))
for colour, x, z, length, width, yaw in arena.get("paint", []):
    a = np.radians(yaw)
    u, v = np.array([np.cos(a), -np.sin(a)]), np.array([np.sin(a), np.cos(a)])
    if colour == "red":  # slanted warning stripes
        shapes = [[(k, -width / 2), (k + .8, -width / 2), (k + 1.7, width / 2), (k + .9, width / 2)] for k in np.arange(-length / 2, length / 2 - 1, 1.7)]
    else:
        shapes = [[(-length / 2, -width / 2), (length / 2, -width / 2), (length / 2, width / 2), (-length / 2, width / 2)]]
    for shape in shapes:
        points = np.round(np.array([spot(*(np.array([x, z]) + u * p + v * q)) for p, q in shape]) * FINE).astype(np.int32)
        for layer in ([yellow, white] if colour == "red" else [yellow] if colour == "yellow" else [white]):
            cv2.fillConvexPoly(layer, points, 255, cv2.LINE_AA, 4)
for word, x, z, height in arena.get("words", []):
    font = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "chakra_petch_bold.woff2"), int(height / (2 * half) * SIZE))
    layer = Image.fromarray(white)
    ImageDraw.Draw(layer).text(tuple(spot(x, z)), word, 255, font, anchor="mm")
    white = np.array(layer)
for points in arena.get("skids", []):
    skid(points)
picture = np.maximum(picture, tracks)
soft = [cv2.GaussianBlur(layer, (0, 0), .7) for layer in (white, yellow)]
out = os.path.join(ROOT, "assets", "textures", name + "_shadow.png")
cv2.imwrite(out, cv2.merge([soft[0], soft[1], picture]) if "grounds" in arena else picture)
print(out, os.path.getsize(out) // 1024, "KB")
