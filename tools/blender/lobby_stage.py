"""Paints the neon stage behind the car in the lobby, as one picture for one fixed camera.

The camera here and the one in scripts/world/showroom.gd are the same. Change both or neither.
Usage: python3 tools/blender/lobby_stage.py [height] [samples]
"""

import math
import os
import random
import sys

import bpy
from PIL import Image

import kit
import props
from kit import CYAN_LAMP, INK, YELLOW, add_light, block, empty, glowing, lathe, paint, plain, rod

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui", "stage_neon.webp")
EYE, TARGET, LENS = (12.0, -2.9, 2.55), (0, -0.15, 1.12), 43
WIDEST = 2.4  # The width of the picture for its height.
PINK_LAMP = glowing("pinkl", "ff4fa8", 7)
CONTAINERS = [  # x, y, z, turn, paint
    (-7.6, -6.4, 0, 1.45, 0),
    (-8.2, 0.2, 0, 1.6, 1),
    (-7.4, 6.8, 0, 1.72, 2),
    (-7.9, -3.4, 2.62, 1.52, 3),
    (-7.8, 4.6, 2.62, 1.66, 4),
    (-2.2, -8.8, 0, 0.25, 2),
    (-1.6, 9.4, 0, -0.3, 3),
    (-2.4, 9.5, 2.62, -0.26, 0),
    (-2.8, -8.9, 2.62, 0.2, 1),
]
PAINTS = [("a8325e", "ff9ac0"), ("2f8f8a", "9ff0e4"), ("4152b8", "a9b8ff"), ("d0632a", "ffc08a"), ("6a3aa0", "c8a0ff")]


def ring(height, radius, thick, lamp):
    points = [(thick * math.sin(math.tau * i / 10), radius + thick * math.cos(math.tau * i / 10)) for i in range(10)]
    lathe(points, (0, 0, height), (0, 0, 1), lamp, 36, 0, None, 0, True)


def add_stage():
    dark = paint("night", "3a2f63", "7f74c8", rust=0.2, wear=0.6)
    lathe([(0, 5.1), (0.30, 4.9), (0.42, 4.75)], (0, 0, 0), (0, 0, 1), dark, 96, 0, None, 0.02)
    ring(0.425, 4.05, 0.035, PINK_LAMP)
    ring(0.15, 5.06, 0.04, CYAN_LAMP)
    for i in range(48):
        turn = empty((0, 0, 0.425), math.tau * i / 48)
        block(turn, (4.42, 0, 0), (0.36, 0.30, 0.012), YELLOW if i % 2 else INK, (0, 0, 0.5), 0, 0)


def add_yard():
    bpy.ops.mesh.primitive_plane_add(size=90)
    bpy.context.object.data.materials.append(props.ground_material())
    paints = [paint(f"lobby{i}", *colors, rust=0.6) for i, colors in enumerate(PAINTS)]
    for i, (x, y, z, turn, color) in enumerate(CONTAINERS):
        props.container(x, y, z, turn, paints[color], i)
    for y in (-5.4, 5.6):
        props.barrier(-3.4, y, 1.6 if y > 0 else 1.5, 1)
    for side in (1, -1):
        mast, bar = (PINK_LAMP, CYAN_LAMP) if side > 0 else (CYAN_LAMP, PINK_LAMP)
        rod(None, (-4.6, side * 6.6, 0.2), (-4.6, side * 6.6, 5.6), 0.06, mast, ol=0)
        rod(None, (-6.2, side * 2.1, 2.9), (-6.2, side * 5.1, 2.9), 0.05, bar, ol=0)


def add_city():
    random.seed(3)
    windows = [glowing(f"win{i}", c, 1.2) for i, c in enumerate(("ffd36a", "5fe0ff", "ff8ac0"))]
    wall = plain("tower", "191338", 0.9)
    for i in range(16):
        y = -46 + 6.2 * i + random.uniform(-1, 1)
        height = random.uniform(9, 24)
        x = -40 - random.uniform(0, 10)
        block(None, (x, y, height / 2), (4, 4.6, height), wall, bev=0, ol=0)
        for column in range(5):
            for row in range(int(height / 1.3)):
                if random.random() < 0.42:
                    at = (x + 2.02, y - 1.7 + 0.85 * column, 1 + 1.3 * row)
                    block(None, at, (0.04, 0.42, 0.6), random.choice(windows), bev=0, ol=0)


def render(height, samples):
    kit.evening_sky(0.6, [(0, "c0408a"), (0.12, "6a2f9c"), (0.35, "2a1a5c"), (1, "120d30")])
    kit.PICTURE.width, kit.PICTURE.height = int(height * WIDEST), height
    kit.PICTURE.samples, kit.PICTURE.path = samples, "/tmp/stage_neon.png"
    camera = kit.aim_camera(EYE, TARGET, LENS).data
    camera.sensor_fit = "VERTICAL"
    camera.sensor_height = 36 * 9 / 16
    print("vertical field of view:", math.degrees(2 * math.atan(camera.sensor_height / 2 / LENS)))
    add_light("AREA", (6, -6, 7), 950, "ffe9d6", 3, (0, -0.6, 1))
    add_light("AREA", (-4, -5, 4.5), 900, "28dcff", 2.5, (0, -1, 1))
    add_light("AREA", (-3.5, 5.5, 4.5), 1200, "ff4fa8", 2.5, (0, 0.5, 1))
    add_light("AREA", (7, 5, 2), 260, "8a7bff", 3, (0, 0, 1))
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    add_stage()
    add_yard()
    add_city()
    render(int(sys.argv[1]) if len(sys.argv) > 1 else 900, int(sys.argv[2]) if len(sys.argv) > 2 else 24)
    Image.open("/tmp/stage_neon.png").convert("RGB").save(OUT, quality=86, method=6)
