"""Lays out the harbour test arena and writes data/maps/test_arena.json.

Every corner has its own character, and lanes between containers stay wide enough to fight in.
The script stops with an error when a lane is too narrow or two props overlap.
Usage: python3 tools/maps/make_test_arena.py
"""
import itertools
import json
import math
import os
import random

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
OUT = os.path.join(ROOT, "maps", "test_arena.json")
RING = 38.5      # radius of the open road used by the FPS test
LEVEL = 2.62     # height of one container
EDGE = 57.5      # containers here stand against the outer barriers
LANE = 7.0       # narrowest lane between containers, about three cars wide
TOUCHING = 0.8   # closer than this counts as one block

random.seed(23)
props = []
gates = []       # a gate is the only place where walls may stand closer


def add(kind, x, z, y=0.0, yaw=0.0):
    props.append([kind, round(x, 2), round(y, 2), round(z, 2), round(yaw, 1)])


def stack(x, z, height, yaw=0.0):
    for level in range(height):
        add(f"container{random.randrange(4)}",
            x + random.uniform(-.06, .06), z + random.uniform(-.06, .06),
            LEVEL * level, yaw + random.uniform(-.8, .8))


def gate(x, z):
    """Two walls with a container across the top. Cars drive through along Z."""
    for side in (-1, 1):
        stack(x + side * 3.9, z, 2, 90)
    add(f"container{random.randrange(4)}", x, z, LEVEL * 2, 0)
    gates.append((x, z))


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
    for x, z in ((-30, 8), (10.5, -21), (51, 18), (-52, -20), (-10, -19), (28, -14), (56, -25), (-56.4, 56.2), (21, 44.5)):
        for dx, dz in ((0, 0), (.72, .12), (.3, .72), (-.42, .62)):
            add("barrel", x + dx, z + dz, 0, random.uniform(0, 360))
    for x, z in ((30.5, 11), (-29, -10), (57, -40), (-26, 43.5), (54, 45), (9.5, 11), (-56, -51)):
        for level in range(4):
            add("tyre", x + random.uniform(-.06, .06), z + random.uniform(-.06, .06), .27 * level, random.uniform(0, 360))
        for level in range(2):
            add("tyre", x + 1.05, z + .2, .27 * level, random.uniform(0, 360))
    for x, z in ((-55.5, 48.5), (20, 23.5), (53, -20), (-25, -19), (-10, 24)):
        add("pallet", x - 2, z, 0, random.uniform(0, 90))
        add("pallet", x - 1.95, z, .15, random.uniform(0, 90))
        add("crate", x, z + .3, 0, random.uniform(-20, 20))
        add("crate", x + .1, z + 1.8, 0, random.uniform(-20, 20))
        add("crate", x + .1, z + 1.0, 1.2, random.uniform(20, 40))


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


def corners(prop):
    boxes = SHAPES[prop[0]].get("box", [])
    if not boxes:
        return []
    cx, _, cz, w, _, d = boxes[0]
    a = math.radians(prop[4])
    out = []
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        lx, lz = cx + sx * w / 2, cz + sz * d / 2
        out.append((prop[1] + lx * math.cos(a) + lz * math.sin(a), prop[3] - lx * math.sin(a) + lz * math.cos(a)))
    return out


def gap(a, b):
    """Distance between two boxes on the ground. Zero or less means they overlap."""
    pa, pb = corners(a), corners(b)
    best, apart = 1e9, False
    for p, q in ((pa, pb), (pb, pa)):
        for i in range(4):
            (x1, z1), (x2, z2) = p[i], p[(i + 1) % 4]
            length = math.hypot(x2 - x1, z2 - z1)
            nx, nz = (z2 - z1) / length, -(x2 - x1) / length
            away = [(x - x1) * nx + (z - z1) * nz for x, z in q]
            inside = [(x - x1) * nx + (z - z1) * nz for x, z in p]
            apart |= min(away) > max(inside) or max(away) < min(inside)
            for x, z in q:
                t = max(0, min(1, ((x - x1) * (x2 - x1) + (z - z1) * (z2 - z1)) / length ** 2))
                best = min(best, math.hypot(x - x1 - t * (x2 - x1), z - z1 - t * (z2 - z1)))
    return best if apart else 0.0


def blocks(walls):
    """Gives touching containers the same number, so a row counts as one block."""
    number = list(range(len(walls)))
    for a, b in itertools.combinations(range(len(walls)), 2):
        if gap(walls[a], walls[b]) < TOUCHING:
            old, new = number[a], number[b]
            number = [new if n == old else n for n in number]
    return number


def check():
    problems = []
    ground = [p for p in props if p[2] < .1 and p[0] not in ("crane", "ramp") and corners(p)]
    walls = [p for p in ground if p[0].startswith("container")]
    number = blocks(walls)
    through = set()  # pairs of blocks with a gate between them
    for x, z in gates:
        sides = {number[i] for i, p in enumerate(walls) for side in (-1, 1)
                 if abs(p[1] - x - side * 3.9) < .5 and abs(p[3] - z) < .5}
        through.add(frozenset(sides))
    for a, b in itertools.combinations(range(len(walls)), 2):
        space = gap(walls[a], walls[b])
        if number[a] != number[b] and space < LANE and frozenset((number[a], number[b])) not in through:
            problems.append(f"narrow lane {space:.1f} m: {walls[a][1:4:2]} and {walls[b][1:4:2]}")
    for a, b in itertools.combinations(ground, 2):
        if a[0] != b[0] and not (a in walls and b in walls) and gap(a, b) <= 0:
            problems.append(f"overlap: {a[0]} {a[1:4:2]} and {b[0]} {b[1:4:2]}")
    if problems:
        raise SystemExit("\n".join(problems))


def rows(items):
    return "[\n    " + ",\n    ".join(json.dumps(i) for i in items) + "\n  ]"


SHAPES = json.load(open(os.path.join(ROOT, "props.json")))
for part in (north_west, north_east, south_east, south_west, centre, waterfront, small_props, lamps_and_bollards):
    part()
check()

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

with open(OUT, "w") as f:
    f.write('{\n  "id": "test_arena",\n  "display_name": "TEST ARENA",\n  "half_size": 60.0,\n')
    f.write(f'  "spawns": {json.dumps(spawns)},\n  "loop_path": {json.dumps(path)},\n  "lanes": {json.dumps(lanes)},\n')
    f.write(f'  "props": {rows(props)}\n}}\n')
print(len(props), "props,", sum(p[0].startswith("container") for p in props), "containers")
