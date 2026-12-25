"""Lays out the harbour test arena and writes data/maps/test_arena.json.

Usage: python3 tools/maps/make_test_arena.py
"""
import json
import math
import os
import random

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "maps", "test_arena.json")
STEP = 6.25   # length of one container plus a small gap
RING = 38.5   # radius of the open road used by the FPS test
LEVEL = 2.62  # height of one container
SIDES = (-1, 1)

random.seed(11)
props = []


def add(kind, x, z, y=0.0, yaw=0.0):
    props.append([kind, round(x, 2), round(y, 2), round(z, 2), round(yaw, 1)])


def stack(x, z, height, yaw=0.0):
    for level in range(height):
        add(f"container{random.randrange(4)}",
            x + random.uniform(-.08, .08), z + random.uniform(-.08, .08),
            LEVEL * level, yaw + random.uniform(-.9, .9))


def waterfront():
    """Long container walls behind the road, open in the middle to show the sea."""
    for i in range(6):
        along = 21.0 + i * STEP
        for sx in SIDES:
            for sz in SIDES:
                stack(sx * along, sz * 55.4, random.choice((2, 2, 3, 3, 4)))
                if i < 2:
                    stack(sx * 55.4, sz * along, random.choice((1, 2, 3)), 90)


def corner_yards():
    """Rows of stacks with alleys wide enough for a car and one gap per row."""
    for sx in SIDES:
        for sz in SIDES:
            for z, first, count in ((34.0, 39.2, 3), (41.2, 33.4, 4), (48.4, 27.4, 5)):
                gap = random.randrange(1, count - 1)
                for i in range(count):
                    if i != gap:
                        stack(sx * (first + i * STEP), sz * z, random.choice((2, 2, 3, 3, 4)))


def centre_yards():
    for sx in SIDES:
        for sz in SIDES:
            for x, z in ((12.8, 11.2), (19.05, 11.2), (22.4, 18.6), (12.8, 25.8), (19.05, 25.8)):
                stack(sx * x, sz * z, random.choice((1, 2, 2, 3)))
            add("crate", sx * 14.0, sz * 17.4, 0, 12)
            add("crate", sx * 15.5, sz * 17.6, 0, -9)
            add("crate", sx * 14.7, sz * 17.5, 1.2, 31)


def small_props():
    add("crane", 0, 0)
    for x, z, yaw in ((0, 27, 180), (-27, -3, 90), (27, 3, -90)):
        add("ramp", x, z, 0, yaw)
    for x, z, yaw in ((-6.5, -26, 20), (-4.1, -26.8, 16), (6.5, -26, -20), (4.1, -26.8, -16),
                      (-49, 9, 82), (-49, 11.4, 88), (49, -9, 82), (49, -11.4, 88),
                      (-18, 50.5, 8), (18, -50.5, 8)):
        add("barrier", x, z, 0, yaw)
    for x, z in ((-30.5, 7), (30.5, -7), (-47, -20), (47, 20), (9.4, -18.5), (-9.4, 18.5),
                 (20, 46), (-20, -46), (-52, 3), (52, -3)):
        for dx, dz in ((0, 0), (.72, .12), (.3, .72), (-.42, .62)):
            add("barrel", x + dx, z + dz, 0, random.uniform(0, 360))
    for x, z in ((-30, -9), (30, 9), (46, -23), (-46, 23), (9.2, -11), (-9.2, 11), (-14, 48), (14, -48)):
        for level in range(4):
            add("tyre", x + random.uniform(-.06, .06), z + random.uniform(-.06, .06), .27 * level, random.uniform(0, 360))
        for level in range(2):
            add("tyre", x + 1.05, z + .2, .27 * level, random.uniform(0, 360))
    for x, z in ((24, 47), (-24, -47), (51, 12), (-51, -12), (-17, 21), (15, -21.5)):
        add("pallet", x, z, 0, random.uniform(0, 90))
        add("pallet", x + .05, z, .15, random.uniform(0, 90))
        add("crate", x + 2.0, z + .3, 0, random.uniform(-20, 20))
        add("crate", x + 2.1, z + 1.8, 0, random.uniform(-20, 20))


def lamps_and_bollards():
    for i in range(8):  # outside the road, facing it
        angle = (i + .5) * math.pi / 4
        radius = RING + 6.4
        add("lamp", math.sin(angle) * radius, -math.cos(angle) * radius, 0, math.degrees(-angle) - 90)
    for x, z, yaw in ((9.6, 7.6, 135), (-9.6, 7.6, 45), (9.6, -7.6, -135), (-9.6, -7.6, -45)):
        add("lamp", x, z, 0, yaw)
    for i in range(19):
        along = -54 + i * 6
        for side in SIDES:
            add("bollard", along, side * 58.2)
            add("bollard", side * 58.2, along)


def rows(items):
    return "[\n    " + ",\n    ".join(json.dumps(i) for i in items) + "\n  ]"


waterfront()
corner_yards()
centre_yards()
small_props()
lamps_and_bollards()

POINTS = 48
path = [[round(math.sin(i * 2 * math.pi / POINTS) * RING, 2),
         round(-math.cos(i * 2 * math.pi / POINTS) * RING, 2)] for i in range(POINTS)]
spawns = [[0, 45, 0], [8, 45, 0], [-8, 45, 0], [0, 51, 0],
          [-36, 8, 0], [36, -8, 180], [-36, -10, 0], [36, 12, 180]]

with open(OUT, "w") as f:
    f.write('{\n  "id": "test_arena",\n  "display_name": "TEST ARENA",\n  "half_size": 60.0,\n')
    f.write(f'  "spawns": {json.dumps(spawns)},\n  "loop_path": {json.dumps(path)},\n')
    f.write(f'  "props": {rows(props)}\n}}\n')
print(len(props), "props,", sum(p[0].startswith("container") for p in props), "containers")
