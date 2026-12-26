"""Renders the 360 degree city backdrop used around the arena.

Usage: python3 tools/blender/skyline.py [width] [samples]
"""

import math
import random
import sys

import bpy
from PIL import Image

import kit
from baking import texture_path
from kit import CRANE_PAINT, RED_LAMP, STEEL, add_light, block, color, color_ramp, empty, glowing, noise, plain, rod
from props import window_material

LOW, HIGH = -5.0, 40.0  # Degrees shown below and above the horizon.
SEA_LEVEL = -4
# For every ring: how many towers, their distance and their possible heights.
RINGS = [(84, 230, (10, 16, 22, 30, 42)), (96, 310, (22, 34, 48, 64))]
# Angle and size of the harbour cranes.
CRANES = [(1.2, 2.6), (2.6, 2.2), (4.1, 2.8), (5.5, 2.3)]
WALLS = [("4a2c78", "ffcf6a"), ("5d3590", "ff9ad0"), ("40266e", "ffcf6a")]
SKY = [(0, "ffb35c"), (0.07, "ff7a5a"), (0.20, "d13c86"), (0.42, "5a2a92"), (0.75, "1a1440")]


def add_sea():
    material, nodes, surface = kit.new_material("sea")
    pattern = color_ramp(nodes, noise(nodes, 0.05, 4, 0.5), 0.47, 0.54, color("33276b"), color("74479c"))
    nodes.links.new(pattern, surface.inputs["Base Color"])
    surface.inputs["Roughness"].default_value = 0.25
    corners = [(-900, -900, SEA_LEVEL), (900, -900, SEA_LEVEL), (900, 900, SEA_LEVEL), (-900, 900, SEA_LEVEL)]
    kit.add_mesh("sea", corners, [(0, 1, 2, 3)], material, 0, 1, None, 0)


def add_towers():
    walls = [window_material(wall, light) for wall, light in WALLS]
    roof = plain("roof", "3a2262")
    for ring, (count, distance, heights) in enumerate(RINGS):
        for i in range(count):
            angle = 2 * math.pi * (i + random.random() * 0.5) / count
            away = distance + random.random() * 40
            height = random.choice(heights)
            width = 11 + random.random() * 9
            tower = empty((math.cos(angle) * away, math.sin(angle) * away, SEA_LEVEL), angle + math.pi / 2)
            block(tower, (0, 0, height / 2), (width, 8, height), walls[(i + ring) % 3], bev=0, ol=0.18)
            block(tower, (0, 0, height), (width + 0.6, 8.6, 0.7), roof, bev=0, ol=0)
            if i % 3 == 0:
                rod(tower, (0, 0, height), (0, 0, height + 8), 0.2, roof, n=6, ol=0)
                block(tower, (0, 0, height + 8), (0.9, 0.9, 0.9), RED_LAMP, bev=0, ol=0)
            elif i % 3 == 1:
                block(tower, (width * 0.2, 0, height + 1.6), (width * 0.35, 4, 3), roof, bev=0, ol=0.1)


def add_crane(angle, size):
    crane = empty((math.cos(angle) * 170, math.sin(angle) * 170, SEA_LEVEL), angle + math.pi / 2)
    crane.scale = (size,) * 3
    for x in (-4, 4):
        for y in (-2.5, 2.5):
            block(crane, (x, y, 6), (0.7, 0.7, 12), CRANE_PAINT, ol=0.05)
        rod(crane, (x, -2.5, 2), (x, 2.5, 7), 0.16, CRANE_PAINT)
        rod(crane, (x, 2.5, 7), (x, -2.5, 12), 0.16, CRANE_PAINT)
        block(crane, (x, 0, 12), (0.8, 5.6, 0.8), CRANE_PAINT, ol=0.05)
    block(crane, (-3, 0, 12.8), (24, 1, 1), CRANE_PAINT, ol=0.05)
    block(crane, (0, 0, 15), (0.7, 0.7, 4), CRANE_PAINT, ol=0.05)
    rod(crane, (0, 0, 17), (-14, 0, 13.2), 0.1, STEEL, ol=0)
    rod(crane, (0, 0, 17), (8, 0, 13.2), 0.1, STEEL, ol=0)
    block(crane, (5, 0, 13.8), (3, 2.2, 1.8), STEEL, ol=0.04)


def build():
    random.seed(4)
    add_sea()
    add_towers()
    for angle, size in CRANES:
        add_crane(angle, size)
    # The sun.
    kit.lathe([(0, 26), (0.2, 26)], (0, 520, 42), (0, -1, 0), glowing("sun", "ffe09a", 1.5), 96, 0, None, 0)


def render(width, samples, path):
    kit.PICTURE.width, kit.PICTURE.height = width, width // 2
    kit.PICTURE.samples, kit.PICTURE.path = samples, path
    kit.evening_sky(0.95, SKY)
    add_light("SUN", (90, 400, 170), 3.0, "ffb070", 0.012, (0, 0, 0))
    add_light("SUN", (-40, -80, 80), 1.6, "ffe2cc", 0.07, (0, 0, 0))
    camera = kit.aim_camera((0, 0, 2), (0, 100, 2), 30)
    camera.data.type = "PANO"
    # The setting moved between versions of Blender.
    for holder in (camera.data, getattr(camera.data, "cycles", None)):
        if hasattr(holder, "panorama_type"):
            holder.panorama_type = "EQUIRECTANGULAR"
    picture = kit.scene.render
    picture.use_border = picture.use_crop_to_border = True
    picture.border_min_x, picture.border_max_x = 0, 1
    picture.border_min_y, picture.border_max_y = (LOW + 90) / 180, (HIGH + 90) / 180
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build()
    render(
        int(sys.argv[1]) if len(sys.argv) > 1 else 4096,
        int(sys.argv[2]) if len(sys.argv) > 2 else 48,
        "/tmp/skyline.png",
    )
    Image.open("/tmp/skyline.png").convert("RGB").save(texture_path("skyline"))
