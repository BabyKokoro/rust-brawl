"""Lays out the harbour test arena and writes data/maps/test_arena.json.

Every corner has its own character, and lanes between containers stay wide enough to fight in.
Usage: python3 tools/maps/make_test_arena.py
"""
import json
import math
import os
import random

from layout import LEVEL, ROOT, add, barrels, check, crates, gap, gate, props, rows, stack, tyres

OUT = os.path.join(ROOT, "maps", "test_arena.json")
RING = 38.5      # radius of the open road used by the FPS test
EDGE = 57.5      # containers here stand against the outer barriers

random.seed(23)


def north_west():
    """Storage yard: long rows with two wide lanes."""
    for x, h in ((-55.2, 4), (-48.95, 3), (-42.7, 3), (-36.45, 4), (-30.2, 2)):
        stack(x, -EDGE, h)
    for x, h in ((-46, 3), (-39.75, 2), (-33.5, 2)):
        stack(x, -44.5, h)
    for x, h in ((-48.5, 2), (-42.25, 1)):
        stack(x, -33, h)


def north_east():
    """One big stepped block and a diagonal wall around an open court."""
    for x, heights in ((49.4, (3, 2, 1)), (55.65, (4, 4, 2))):
        for z, h in zip((-57.5, -55.0, -52.5), heights):
            stack(x, z, h)
    for x, z, h in ((29.6, -38.4, 1), (34.0, -34.0, 2), (38.4, -29.6, 2)):
        stack(x, z, h, -45)
    stack(44.5, -41, 1, 20)


def south_east():
    """Drift court: a few loose containers and plenty of room."""
    stack(EDGE, 27, 2, 90)
    stack(EDGE, 33.25, 3, 90)
    stack(45, 41, 1, 35)
    stack(33, 52, 2, -15)
    stack(54.3, 54.3, 2, 45)


def south_west():
    """Back street with a gate and a loading pocket."""
    for z, h in ((31, 2), (37.25, 3), (43.5, 2)):
        stack(-EDGE, z, h, 90)
    stack(-46.5, 36, 2, 90)
    gate(-42.85, 42.25)
    stack(-35.5, 54, 1, 8)


def centre():
    add("crane", 0, 0)
    stack(-13, -12, 3)
    stack(-19.25, -12, 2)
    stack(-16, -23.8, 2, 90)
    stack(17, -12, 2)
    stack(18.8, -16.35, 3, 90)
    gate(-17, 18)
    stack(12, 15, 1, 90)
    stack(12, 21.25, 2, 90)
    stack(24, 16, 1, -20)


def waterfront():
    for x, z, h, yaw in ((12, -EDGE, 2, 0), (18.25, -EDGE, 1, 0), (-22, EDGE, 2, 0),
                         (-EDGE, -9, 2, 90), (-EDGE, -2.75, 1, 90), (EDGE, 5, 2, 90)):
        stack(x, z, h, yaw)


def small_props():
    for x, z, yaw in ((0, 27, 180), (-27, -3, 90), (27, 3, -90)):
        add("ramp", x, z, 0, yaw)
    for x, z, yaw in ((-6.5, -26, 20), (-4.1, -26.8, 16), (8.5, -29, -30), (-51, 14, 82), (-51, 16.6, 88),
                      (50, -12, 60), (20, 50.5, 12), (-30, 47, -40)):
        add("barrier", x, z, 0, yaw)
    barrels(((-30, 8), (10.5, -21), (51, 18), (-52, -20), (-10, -19), (28, -14), (56, -25), (-56.4, 56.2), (21, 44.5)))
    tyres(((30.5, 11), (-29, -10), (57, -40), (-26, 43.5), (54, 45), (9.5, 11), (-56, -51)))
    crates(((-55.5, 48.5), (20, 23.5), (53, -20), (-25, -19), (-10, 24)))


def lamps_and_bollards():
    for i in range(8):  # outside the road, facing it
        angle = (i + .5) * math.pi / 4
        radius = RING + 6.4
        add("lamp", math.sin(angle) * radius, -math.cos(angle) * radius, 0, math.degrees(-angle) - 90)
    for x, z, yaw in ((9.6, 7.6, 135), (-9.6, 7.6, 45), (9.6, -7.6, -135), (-9.6, -7.6, -45)):
        add("lamp", x, z, 0, yaw)
    walls = [p for p in props if p[0].startswith("container") and p[2] == 0]
    for i in range(19):
        along = -54 + i * 6
        for side in (-1, 1):
            for x, z in ((along, side * 58.2), (side * 58.2, along)):
                if all(gap(["bollard", x, 0, z, 0], wall) > .3 for wall in walls):
                    add("bollard", x, z)


for part in (north_west, north_east, south_east, south_west, centre, waterfront, small_props, lamps_and_bollards):
    part()
problems = check()
if problems:
    raise SystemExit("\n".join(problems))

POINTS = 48
path = [[round(math.sin(i * 2 * math.pi / POINTS) * RING, 2),
         round(-math.cos(i * 2 * math.pi / POINTS) * RING, 2)] for i in range(POINTS)]
spawns = [[0, 45, 0], [8, 45, 0], [-8, 45, 0], [0, 51, 0],
          [-36, 8, 0], [36, -8, 180], [-36, -10, 0], [36, 12, 180]]
# Closed routes through the container lanes. The tests drive them to prove that a car fits.
lanes = {
    "north_west": [[-27, -38.7], [-40, -38.7], [-50, -38.7], [-53.5, -44.5], [-50, -51], [-40, -51], [-27, -51]],
    "north_east": [[37, -46], [47, -47], [52, -40], [46, -33.5], [38.5, -38]],
    "south_east": [[45, 49], [53, 41], [46, 33], [37, 41]],
    "south_west": [[-43, 24], [-42.85, 34], [-42.85, 43], [-44, 50.5], [-48.5, 52], [-52, 47], [-52, 36], [-50, 26]],
    "centre_gate": [[-17, 10], [-17, 18], [-17, 27], [-25, 27], [-27, 18], [-25.5, 8], [-21, 3], [-17, 4]],
}

items = [[0, 33, 0], [-30, -28, 0], [30, -24, 0], [-26, 34, 0], [45, 24, 0], [-50, -14, 0]]

with open(OUT, "w") as f:
    f.write('{\n  "id": "test_arena",\n  "display_name": "TRAINING",\n  "half_size": 60.0,\n')
    f.write(f'  "spawns": {json.dumps(spawns)},\n  "items": {json.dumps(items)},\n  "loop_path": {json.dumps(path)},\n  "lanes": {json.dumps(lanes)},\n')
    f.write(f'  "props": {rows(props)}\n}}\n')
print(len(props), "props,", sum(p[0].startswith("container") for p in props), "containers")
