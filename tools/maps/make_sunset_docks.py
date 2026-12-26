"""Lays out Sunset Docks and writes data/maps/sunset_docks.json.

Two docks with a canal between them. X runs along the canal, -Z is north. The canal can be crossed
on two bridges, over the crane deck in the middle, or with a jump.
Usage: python3 tools/maps/make_sunset_docks.py, then bake_shadows.py sunset_docks
"""
import json
import math
import os
import random

from layout import ROOT, add, check, crates, drums, gate, props, rows, stack, tyres

OUT = os.path.join(ROOT, "maps", "sunset_docks.json")
HALF = 120.0
CANAL = 10.5          # half of its width
BRIDGES = (-92, 92)
JUMPS = (-29, 29)     # with 50 metres of free road in front of every ramp
SHED = (66, -66)      # middle of the warehouse
PANEL = 7.7
TANKS = ((-86, 48), (-50, 56), (-82, 88))
YARD = (69, 66)       # middle of the jump yard

random.seed(41)
paint = []            # stripes on the ground: colour, x, z, length, width, direction


def edges():
    """Harbour walls, guard rails, and red stripes where a rail is missing."""
    for i in range(24):
        x = -115 + i * 10
        add("quay", x, -HALF, 0, 180)
        add("quay", x, HALF)
        if abs(x) > 10:
            add("quay", x, -CANAL)
            add("quay", x, CANAL, 0, 180)
        for side in (-1, 1):
            if abs(x) in (35, 45):
                paint.append(["red", x, side * 117, 10, 3, 0])
            else:
                add("guard", x, side * 118.7)
    length = HALF - CANAL
    for i in range(11):
        z = CANAL + length * (i + .5) / 11
        for side in (-1, 1):
            add("quay", -HALF, side * z, -.01, -90)
            add("quay", HALF, side * z, -.01, 90)
            for wall, broken in ((-118.7, (4, 5) if side > 0 else (8,)), (118.7, (2, 3) if side > 0 else (1, 2))):
                if i in broken:
                    paint.append(["red", math.copysign(117, wall), side * z, 10, 3, 90])
                else:
                    add("guard", wall, side * z, 0, 90)
    for side, places, open_places in ((-1, (-114, -104, -80, -70, -50, -40, 40, 50, 70, 80, 104, 114), ((-60, 9), (-19.5, 7), (19.5, 7), (60, 9))),
                                      (1, (-114, -104, -66, -56, -46, 46, 56, 66, 104, 114), ((-78, 13), (-38, 5), (-19.5, 7), (19.5, 7), (38, 5), (78, 13)))):
        for x in places:
            add("guard", x, side * 11.9)
        for x, size in open_places:
            paint.append(["red", x, side * 13.4, size, 2.4, 0])


def crossings():
    add("deck", 0, 0)
    add("gantry", 0, 0)
    add("ramp_big", 0, -39)
    add("ramp_big", 0, 39, 0, 180)
    for x in BRIDGES:
        add("bridge", x, 0, .13)
    for x in JUMPS:
        add("ramp_jump", x, -25)
        add("ramp_jump", x, 25, 0, 180)


def row(x, z, columns, heights, lanes=2):
    """A row of containers along X that starts at its west end."""
    for i in range(columns):
        for lane in range(lanes):
            stack(x + 3.1 + i * 6.25, z + (lane - (lanes - 1) / 2) * 2.62, heights[(i + lane) % len(heights)])


def container_alley():
    """North west: long rows, a gate, a square with a fallen stack, and a short cut."""
    row(-105, -105, 3, (4, 3, 4))
    row(-68, -106.4, 4, (2, 3, 2), 1)
    row(-105, -90, 2, (2, 3))
    gate(-87.2, -90)
    row(-82, -90, 4, (3, 1, 2, 3))
    row(-41, -90, 2, (1, 2), 1)
    row(-105, -74.5, 4, (3, 2, 1, 2))
    stack(-69.5, -75.5, 1, 6)
    stack(-57.6, -73.5, 1, 84)
    row(-49, -74.5, 2, (4, 3))
    for z in (-58, -51.75):
        stack(-104, z, 2, 90)
        stack(-101.4, z, 1, 90)
    row(-88, -59.5, 3, (2, 1, 2))
    row(-62, -58, 4, (1, 3, 2, 1))
    row(-84.6, -44, 5, (1, 2, 1, 2, 3), 1)
    stack(-43, -43.5, 1, 24)


def warehouse():
    """North east: a hall with four doors. Part of its roof is gone."""
    x0, z0 = SHED
    wide, deep = PANEL * 4, PANEL * 3
    for side in (-1, 1):
        for i in (0, 1, 2, 5, 6, 7):
            add("shed_wall", x0 - wide + PANEL * (i + .5), z0 + side * deep, 0, 0 if side > 0 else 180)
        add("shed_gate", x0, z0 + side * deep, 0, 0 if side > 0 else 180)
        for i in (0, 1, 4, 5):
            add("shed_wall", x0 + side * wide, z0 - deep + PANEL * (i + .5), 0, 90 * side)
        add("shed_gate", x0 + side * wide, z0, 0, 90 * side)
    for i in range(8):
        add("shed_roof" if i in (0, 1, 5, 6, 7) else "shed_truss", x0 - wide + PANEL * (i + (.5 if i in (0, 1, 5, 6, 7) else 0)), z0, 10.2)
    add("shed_truss", x0 + wide, z0, 10.2)
    stack(47, -83.5, 2)
    stack(87, -84, 1, 90)
    stack(84, -50, 2, 8)
    stack(45.5, -52, 1, 90)
    crates(((57, -78), (78, -73), (54, -54), (74, -52.5)))


def fuel_depot():
    """South west: three tanks, pipes between them, and red drums that explode."""
    for x, z in TANKS:
        add("tank", x, z, 0, random.choice((0, 25, -20)))
    add("pipes", -85, 63.2, 0, 90)
    for z in (71.2, 79.2):
        add("pipes", -50, z, 0, 90)
    for x in (-54, -62, -67.3):
        add("pipes", x, 84.4)
    drums(((-67, 37), (-37, 45), (-64, 63), (-41, 76), (-106, 68), (-102, 34), (-60, 100), (-37.5, 66)))


def jump_yard():
    """South east: four ramps around one item in the air."""
    x, z = YARD
    add("ramp_jump", x - 26, z, 0, 90)
    add("ramp_jump", x + 26, z, 0, -90)
    add("ramp_jump", x, z - 26)
    add("ramp_jump", x, z + 26, 0, 180)
    for sx in (-1, 1):
        for sz in (-1, 1):
            for i in range(4):
                for level in range(2 if i % 2 else 1):
                    add("tyre", x + sx * (13.5 + i * .95), z + sz * 13.5, .27 * level, random.uniform(0, 360))
    stack(105, 106, 2, 40)
    stack(104, 46, 1, 82)


def trucks():
    for x, z, yaw in ((-70, -23.5, 4), (-26, 92, 82), (27, -99, -86), (106, 21, 8), (14.5, -68, 88)):
        add("truck", x, z, 0, yaw)
        a = math.radians(yaw)
        add(f"container{random.randrange(4)}", x - 2.3 * math.cos(a), z + 2.3 * math.sin(a), 1.14, yaw)


def small_props():
    for x, z, yaw in ((-20, 74, 24), (-17.6, 73, 24), (20, 72, -18), (22.3, 72.7, -18), (-14, -72, 12), (-11.6, -72.5, 12),
                      (12, -84, -30), (-58, -29, 68), (58, 22, -70), (104, -40, 80), (104.4, -42.4, 80), (-108, 100, 40)):
        add("barrier", x, z, 0, yaw)
    drums(((-112, -30), (-24, -97), (48, -19), (108, -104), (-60, 24), (20, 103), (108, 60), (-66, -102)))
    tyres(((-12, -96), (32, -108), (108, -72), (-108, 20), (17, 48), (-112, 112), (66, 112)))
    crates(((-62, -20), (13, 66), (-14, 106), (108, -20), (42, 104), (104, 84), (-38, 108)))
    for x, z, yaw in ((-41, -27, 180), (41, -27, 0), (-20.5, 50, 90), (21, 60, 0), (-109, -24, 0), (109, 47, 180), (-18, 111, 90),
                      (18, -111, -90), (109, -30, 180), (-108, 82, 0), (-20, -58, 0), (34, 96, 0)):
        add("lamp", x, z, 0, yaw)


def sea():
    add("ship", 8, -156, -2.5)
    add("tug", -66, 1.5, -2.5, 4)
    add("tug", 165, 62, -2.5, 110)
    for x, z in ((-142, 42), (-138, -24), (144, -46), (150, 88), (-58, 150), (62, 146), (-152, 112), (134, 6), (-134, 4)):
        add("buoy", x, z, -2.5)


# Ships that sail around the map: [model, metres from the middle, degrees where it starts, km/h].
BOATS = [["ship", 275, 200, 11], ["ship", 262, 20, 11], ["tug", 178, 135, -16], ["tug", 196, 320, 19]]


def markings():
    for i in range(-10, 11):
        for side in (-1, 1):
            if abs(i) > 2:
                paint.append(["yellow", i * 11, side * 31, 5.5, .45, 0])
            if 4 <= abs(i) and i * side > 0:
                paint.append(["yellow", 0, i * 11, 5.5, .45, 90])
    for x in BRIDGES:   # arrows of light towards the crossings
        for side in (-1, 1):
            for k in range(3):
                paint.append(["yellow", x, side * (19 + k * 3), 5 - k, .5, 0])
    for x in JUMPS:
        for side in (-1, 1):
            for k in range(3):
                paint.append(["white", x, side * (30 + k * 3), 6 - k * 1.5, .5, 0])


def smooth(points, step):
    """A round path through all points."""
    out = []
    n = len(points)
    for i in range(n):
        a, b, c, d = (points[(i + k) % n] for k in (-1, 0, 1, 2))
        count = max(1, round(math.dist(b, c) / step))
        for k in range(count):
            t = k / count
            out.append([round(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                    + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3), 2) for j in (0, 1)])
    return out


for part in (edges, crossings, container_alley, warehouse, fuel_depot, jump_yard, trucks, small_props, sea, markings):
    part()
problems = check()
if problems:
    print("\n".join(problems))

path = smooth([[-92, -20], [-92, 0], [-92, 20], [-84, 29], [-60, 31], [-30, 34], [-12, 47], [12, 47], [30, 33], [60, 31], [84, 29],
               [92, 20], [92, 0], [92, -20], [84, -31], [60, -33], [32, -34], [12, -46], [-12, -46], [-30, -33], [-60, -34], [-84, -28]], 6)
spawns = [[-15, -108, 180], [14, 111, 0], [-111, -38, -90], [111, 8 + 24, 90], [40, -106, 90], [-112, 74, -90], [104, -92, 180],
          [84, 108, 0], [-92, -31, 180], [92, 35, 0]]
# Routes that the tests drive to prove that a car fits.
lanes = {
    "alley_rows": [[-80, -98], [-60, -98], [-32, -98.5], [-25, -90], [-28, -82], [-50, -82], [-74, -81], [-83.5, -81], [-87.2, -90], [-87, -97]],
    "alley_square": [[-68, -67], [-76, -70], [-76.5, -76], [-75, -82], [-65, -82], [-62.4, -75], [-62, -68]],
    "warehouse": [[66, -35], [66, -45], [66, -60], [66, -78], [66, -95], [58, -99], [38, -98], [29.5, -86], [30, -70], [36, -66], [50, -66], [60, -62], [68, -50], [72, -38]],
    "fuel_depot": [[-68, 40], [-67, 52], [-68, 66], [-72, 73], [-82, 72], [-96, 72], [-104, 60], [-102, 42], [-88, 30], [-74, 30]],
    "crane_deck": [[0, -52], [0, -40], [0, -20], [0, 0], [0, 20], [0, 40], [0, 52], [16, 56], [30, 44], [60, 33], [84, 29], [92, 20], [92, 0], [92, -20], [80, -32], [40, -36], [12, -52]],
}
skids = [[[-100, -20], [-60, -26], [-22, -48]], [[100, 22], [60, 30], [26, 52]], [[-6, 108], [6, 60], [40, 30]], [[5, -106], [-4, -60], [-30, -24]],
         [[-92, 40], [-90, 26], [-70, 27]], [[92, 40], [92, 24], [72, 36]], [[-104, 104], [-60, 112], [-24, 84]], [[30, -40], [20, -70], [30, -90]],
         [[98, -30], [108, -60], [106, -100]], [[36, 90], [60, 112], [100, 90]], [[-116, -30], [-100, -36], [-70, -38]]]
items = [[-8, 0, 4.52], [8, 0, 4.52], [-92, 0, .16], [92, 0, .16], [-60, -98, 0], [-67, -66.5, 0], [-93, -50, 0], [66, -66, 0], [66, -98, 0],
         [-68, 71, 0], [-29, 44, 0], [69, 66, 0, 4.4], [98, 96, 0], [0, 74, 0]]

with open(OUT, "w") as f:
    f.write('{\n  "id": "sunset_docks",\n  "display_name": "SUNSET DOCKS",\n  "half_size": 120.0,\n  "size": "S",\n  "max_cars": 4,\n')
    f.write('  "min_spawn_distance": 60,\n  "sea_level": -2.5,\n  "fall": {"depth": -5.5, "damage": 15},\n')
    f.write(f'  "boats": {json.dumps(BOATS)},\n')
    f.write('  "grounds": [[-120, -120, 120, -10.5], [-120, 10.5, 120, 120]],\n')
    f.write('  "passes": [[-13, -18, 13, 18], [-4, -42, 4, -17], [-4, 17, 4, 42], [-97, -15, -87, 15], [87, -15, 97, 15]],\n')
    f.write(f'  "spawns": {json.dumps(spawns)},\n  "items": {json.dumps(items)},\n  "loop_path": {json.dumps(path)},\n  "lanes": {json.dumps(lanes)},\n')
    f.write(f'  "words": [["DOCK 7", 0, 90, 17]],\n  "skids": {json.dumps(skids)},\n')
    f.write(f'  "paint": {rows(paint)},\n  "props": {rows(props)}\n}}\n')
print(len(props), "props,", sum(p[0].startswith("container") for p in props), "containers")
