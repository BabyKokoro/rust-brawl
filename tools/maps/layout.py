"""Shared tools for the scripts that lay out an arena.

A layout stops with an error when a lane between containers is too narrow or two props overlap.
"""
import itertools
import json
import math
import os
import random

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
LEVEL = 2.62     # height of one container
LANE = 7.0       # narrowest lane between containers, about three cars wide
TOUCHING = 0.8   # closer than this counts as one block
SHAPES = json.load(open(os.path.join(ROOT, "props.json")))
IGNORED = ("crane", "ramp", "ramp_big", "ramp_jump", "gantry", "bridge", "deck", "shed_gate", "guard")  # cars drive below or over these

props = []
gates = []       # a gate is the only place where walls may stand closer


def add(kind, x, z, y=0.0, yaw=0.0):
    props.append([kind, round(x, 2), round(y, 2), round(z, 2), round(yaw, 1)])


def stack(x, z, height, yaw=0.0, base=0.0):
    for level in range(height):
        add(f"container{random.randrange(4)}",
            x + random.uniform(-.06, .06), z + random.uniform(-.06, .06),
            base + LEVEL * level, yaw + random.uniform(-.8, .8))


def gate(x, z):
    """Two walls with a container across the top. Cars drive through along Z."""
    for side in (-1, 1):
        stack(x + side * 3.9, z, 2, 90)
    add(f"container{random.randrange(4)}", x, z, LEVEL * 2, 0)
    gates.append((x, z))


def drums(places):
    """Explosive drums: a group of three at the first place, a single one at the next, and so on."""
    for i, (x, z) in enumerate(places):
        for dx, dz in ((0, 0), (.74, .1), (.32, .70))[:1 if i % 2 else 3]:
            add("fuel_drum", x + dx, z + dz, 0, random.uniform(0, 360))


def tyres(places):
    for x, z in places:
        for level in range(4):
            add("tyre", x + random.uniform(-.06, .06), z + random.uniform(-.06, .06), .27 * level, random.uniform(0, 360))
        for level in range(2):
            add("tyre", x + 1.05, z + .2, .27 * level, random.uniform(0, 360))


def crates(places):
    for x, z in places:
        add("pallet", x - 2, z, 0, random.uniform(0, 90))
        add("pallet", x - 1.95, z, .15, random.uniform(0, 90))
        add("crate", x, z + .3, 0, random.uniform(-20, 20))
        add("crate", x + .1, z + 1.8, 0, random.uniform(-20, 20))
        add("crate", x + .1, z + 1.0, 1.2, random.uniform(20, 40))


def corners(prop):
    if "round" in SHAPES[prop[0]]:
        radius = SHAPES[prop[0]]["round"][-1][0]
        return [(prop[1] + math.cos(i * math.pi / 8) * radius, prop[3] + math.sin(i * math.pi / 8) * radius) for i in range(16)]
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
        for i in range(len(p)):
            (x1, z1), (x2, z2) = p[i], p[(i + 1) % len(p)]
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
    ground = [p for p in props if p[2] < .1 and p[0] not in IGNORED and corners(p)]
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
    return problems


def rows(items):
    return "[\n    " + ",\n    ".join(json.dumps(i) for i in items) + "\n  ]"
