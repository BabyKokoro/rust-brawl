"""The gun of every car. Each one has its own outline, like its picture in the HUD.

+X is forward, Z is up, and zero is the point where the gun turns on the car.
"""

import math

from mathutils import Vector

from kit import BLACK, BONE, DARK, RED, add_mesh, block, empty, glowing, lathe, paint, rod

GOLD = paint("ggl", "ffb52a", "fff0a0", rust=0.35)
BRASS = paint("gbr", "d99a2b", "ffe9a0", rust=0.15)
GUN_BLUE = paint("ggb", "4a5496", "aab4f0", rust=0.3)
GUN_LIGHT = paint("ggs", "8f98c4", "e6ebff", rust=0.3)
RUST_ORANGE = paint("gor", "d8602c", "ffc49a", rust=0.6)
ACID_GREEN = paint("gac", "7fc22c", "e2ffa0", rust=0.35)
PULSE = glowing("gpu", "27e6ff", 6)


def ring(p, x, y, z, r, w, t, m, n=26):
    """A band around a barrel that points forward."""
    lathe([(-w / 2, r), (-w / 2, r + t), (w / 2, r + t), (w / 2, r)], (x, y, z), (1, 0, 0), m, n, 0, p, 0.008, True)


def gun_foot(p, r, m):
    lathe([(-0.02, r), (0.05, r), (0.08, r * 0.84), (0.08, 0.02)], (0, 0, 0), (0, 0, 1), DARK, 32, 0, p, 0.010)
    lathe([(0.05, r * 0.74), (0.12, r * 0.70)], (0, 0, 0), (0, 0, 1), m, 32, 0, p, 0.008)


def machine_gun():
    """Two long barrels in cooling jackets, fed with a brass belt from a drum."""
    p = empty((0, 0, 0))
    gun_foot(p, 0.30, GUN_LIGHT)
    for s in (1, -1):
        block(p, (-0.02, s * 0.20, 0.20), (0.30, 0.05, 0.26), GUN_BLUE, bev=0.02, ol=0.012)
        rod(p, (-0.02, s * 0.22, 0.28), (-0.02, s * 0.25, 0.28), 0.06, GUN_LIGHT, n=16, ol=0.006)
    block(p, (-0.02, 0, 0.30), (0.78, 0.32, 0.24), GUN_BLUE, bev=0.03, ol=0.014)
    block(p, (-0.10, 0, 0.435), (0.46, 0.22, 0.05), GOLD, bev=0.012, ol=0.010)
    for i in range(4):
        block(p, (-0.28 + i * 0.10, 0, 0.465), (0.04, 0.16, 0.015), DARK, bev=0, ol=0)
    block(p, (-0.46, 0, 0.29), (0.14, 0.24, 0.18), GUN_LIGHT, bev=0.02, ol=0.010)
    for s in (1, -1):
        y = s * 0.106
        rod(p, (0.34, y, 0.30), (1.18, y, 0.30), 0.068, GUN_LIGHT, n=26, ol=0.010)
        rod(p, (1.15, y, 0.30), (1.52, y, 0.30), 0.036, DARK, n=18, ol=0.008)
        for i in range(5):  # The holes of the jacket.
            for a in (0, math.pi / 2, math.pi, -math.pi / 2):
                d = Vector((0, math.cos(a), math.sin(a)))
                o = Vector((0.46 + i * 0.15, y, 0.30)) + d * 0.066
                rod(p, o, o + d * 0.006, 0.026, BLACK, n=10, ol=0)
        ring(p, 0.38, y, 0.30, 0.066, 0.06, 0.022, GOLD)
        ring(p, 1.17, y, 0.30, 0.066, 0.05, 0.018, GOLD)
        rod(p, (1.46, y, 0.30), (1.64, y, 0.30), 0.060, DARK, n=20, ol=0.010)
        rod(p, (1.635, y, 0.30), (1.645, y, 0.30), 0.034, BLACK, n=14, ol=0)
        for i in (0, 1):
            block(p, (1.51 + i * 0.06, y, 0.30), (0.025, 0.135, 0.05), BLACK, bev=0, ol=0)
    lathe(
        [(-0.10, 0.05), (-0.10, 0.20), (-0.07, 0.225), (0.07, 0.225), (0.10, 0.20), (0.10, 0.05)],
        (-0.06, -0.36, 0.24),
        (0, 1, 0),
        GOLD,
        36,
        0,
        p,
        0.014,
    )
    for i in range(6):
        a = i * math.pi / 3
        rod(
            p,
            (-0.06 + math.cos(a) * 0.14, -0.462, 0.24 + math.sin(a) * 0.14),
            (-0.06 + math.cos(a) * 0.14, -0.470, 0.24 + math.sin(a) * 0.14),
            0.028,
            DARK,
            n=10,
            ol=0,
        )
    for i in range(6):
        t = i / 5
        o = Vector((0.02 + 0.06 * t, -0.34 + 0.20 * t, 0.46 + 0.05 * math.sin(math.pi * t)))
        rod(p, o + Vector((-0.07, 0, 0)), o + Vector((0.05, 0, 0)), 0.024, BRASS, n=10, ol=0.004)
        rod(p, o + Vector((0.05, 0, 0)), o + Vector((0.10, 0, 0)), 0.022, RUST_ORANGE, 0.006, n=10, ol=0)
    rod(p, (0.10, 0.10, 0.44), (0.10, 0.10, 0.56), 0.012, DARK, n=8, ol=0)
    lathe(
        [(-0.008, 0.035), (-0.008, 0.050), (0.008, 0.050), (0.008, 0.035)],
        (0.10, 0.10, 0.59),
        (1, 0, 0),
        DARK,
        20,
        0,
        p,
        0.004,
        True,
    )


def scattergun():
    """Four short, wide barrels behind a thick shield."""
    p = empty((0, 0, 0))
    gun_foot(p, 0.34, RUST_ORANGE)
    block(p, (-0.06, 0, 0.26), (0.62, 0.54, 0.36), RUST_ORANGE, bev=0.04, ol=0.016)
    block(p, (-0.06, 0, 0.455), (0.42, 0.34, 0.05), GUN_LIGHT, bev=0.012, ol=0.010)
    block(p, (-0.40, 0, 0.26), (0.12, 0.40, 0.26), DARK, bev=0.02, ol=0.010)
    for s in (1, -1):
        block(p, (-0.08, s * 0.285, 0.26), (0.40, 0.05, 0.24), GUN_BLUE, bev=0.012, ol=0.010)
        for i in (-1, 1):
            rod(
                p, (-0.08 + i * 0.13, s * 0.305, 0.26), (-0.08 + i * 0.13, s * 0.325, 0.26), 0.032, BONE, n=10, ol=0.004
            )
        for i in range(4):
            rod(p, (-0.26 + i * 0.10, s * 0.12, 0.47), (-0.26 + i * 0.10, s * 0.12, 0.545), 0.034, RED, n=12, ol=0.005)
            rod(p, (-0.26 + i * 0.10, s * 0.12, 0.468), (-0.26 + i * 0.10, s * 0.12, 0.490), 0.037, BRASS, n=12, ol=0)
    add_mesh(
        "shield",
        [
            (0.27, -0.36, 0.06),
            (0.27, 0.36, 0.06),
            (0.27, 0.40, 0.30),
            (0.27, 0.24, 0.50),
            (0.27, -0.24, 0.50),
            (0.27, -0.40, 0.30),
            (0.33, -0.36, 0.06),
            (0.33, 0.36, 0.06),
            (0.33, 0.40, 0.30),
            (0.33, 0.24, 0.50),
            (0.33, -0.24, 0.50),
            (0.33, -0.40, 0.30),
        ],
        [(5, 4, 3, 2, 1, 0), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)],
        GUN_LIGHT,
        0.015,
        2,
        p,
        0.014,
    )
    for y, z in ((-0.30, 0.13), (0.30, 0.13), (-0.32, 0.33), (0.32, 0.33)):
        rod(p, (0.33, y, z), (0.35, y, z), 0.026, DARK, n=10, ol=0)
    for y in (-0.125, 0.125):
        for z in (0.155, 0.385):
            lathe(
                [(0.30, 0.098), (0.82, 0.098), (0.98, 0.128), (1.05, 0.128), (1.05, 0.100), (0.70, 0.088)],
                (0, y, z),
                (1, 0, 0),
                GUN_BLUE,
                32,
                0,
                p,
                0.012,
            )
            rod(p, (0.72, y, z), (0.74, y, z), 0.09, BLACK, n=24, ol=0)
            ring(p, 0.42, y, z, 0.096, 0.06, 0.022, RUST_ORANGE)
            ring(p, 0.78, y, z, 0.096, 0.04, 0.016, GUN_LIGHT)
    block(p, (0.58, 0, 0.27), (0.14, 0.46, 0.08), GUN_LIGHT, bev=0.012, ol=0.008)
    block(p, (0.58, 0, 0.27), (0.10, 0.08, 0.44), GUN_LIGHT, bev=0.012, ol=0.008)


def pulse_blaster():
    """A slim energy gun: glowing coils around the barrel and three prongs that hold the spark."""
    p = empty((0, 0, 0))
    gun_foot(p, 0.20, ACID_GREEN)
    block(
        p,
        (-0.05, 0, 0.17),
        (0.40, 0.24, 0.19),
        ACID_GREEN,
        bev=0.04,
        ol=0.012,
    )
    block(p, (-0.07, 0, 0.275), (0.26, 0.13, 0.04), GUN_BLUE, bev=0.010, ol=0.008)
    block(p, (-0.07, 0, 0.30), (0.18, 0.05, 0.012), PULSE, bev=0, ol=0)
    for s in (1, -1):
        block(p, (-0.06, s * 0.128, 0.17), (0.22, 0.025, 0.07), GUN_BLUE, bev=0.006, ol=0.006)
        block(p, (-0.06, s * 0.143, 0.17), (0.16, 0.010, 0.025), PULSE, bev=0, ol=0)
        rod(p, (-0.24, s * 0.06, 0.16), (-0.36, s * 0.07, 0.11), 0.028, GUN_BLUE, n=12, ol=0.006)
    rod(p, (0.14, 0, 0.17), (0.64, 0, 0.17), 0.046, GUN_BLUE, n=22, ol=0.010)
    for i in range(4):
        r = 0.092 - i * 0.010
        x = 0.21 + i * 0.115
        ring(p, x, 0, 0.17, 0.044, 0.050, r - 0.044, GUN_LIGHT)
        ring(p, x + 0.052, 0, 0.17, 0.044, 0.030, r - 0.056, PULSE)
    lathe([(0.64, 0.040), (0.68, 0.072), (0.72, 0.060)], (0, 0, 0.17), (1, 0, 0), ACID_GREEN, 26, 0, p, 0.010)
    for a in (math.pi / 2, math.pi / 2 + 2.094, math.pi / 2 - 2.094):
        d = Vector((0, math.cos(a), math.sin(a)))
        o = Vector((0.68, 0, 0.17))
        rod(p, o + d * 0.055, o + d * 0.090 + Vector((0.09, 0, 0)), 0.020, GUN_LIGHT, 0.017, n=10, ol=0.006)
        rod(
            p,
            o + d * 0.090 + Vector((0.09, 0, 0)),
            o + d * 0.045 + Vector((0.22, 0, 0)),
            0.017,
            GUN_LIGHT,
            0.005,
            n=10,
            ol=0.006,
        )
    lathe(
        [(0.775, 0.004), (0.79, 0.026), (0.815, 0.036), (0.84, 0.026), (0.855, 0.004)],
        (0, 0, 0.17),
        (1, 0, 0),
        PULSE,
        20,
        0,
        p,
        0,
    )


GUNS = {"ember": machine_gun, "ironhorn": scattergun, "stinger": pulse_blaster}
