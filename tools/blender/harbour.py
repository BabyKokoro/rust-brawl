"""What stands and floats around Sunset Docks: tanks, pipes, vehicles, ships and drums.

X is right, Y is away and Z is up. In Godot the same point is (X, Z, -Y).
"""

import math
import random

from mathutils import Vector

from items import GUN_METAL
from kit import (
    BLACK,
    CONCRETE,
    CRANE_PAINT,
    DARK,
    GLASS,
    INK,
    LAMP,
    RED,
    RED_LAMP,
    RUBBER,
    STEEL,
    TAIL,
    WHITE,
    YELLOW,
    add_mesh,
    block,
    empty,
    lathe,
    paint,
    rod,
    text,
)

TANK_PAINT = paint("tkp", "cfcadd", "ffffff", rust=0.9)
HULL_PAINT = paint("hul", "c8323a", "ff9a8f", rust=0.9)
HULL_DARK = paint("hud", "2a2448", "7f78c8", rust=0.6)


def tank():
    """A fuel tank with a radius of 10.5 metres and 14.6 high, with a stair around it."""
    p = empty((0, 0, 0))
    r = 10.5
    lathe([(0, r + 1.0), (0.5, r + 1.0), (0.5, r)], (0, 0, 0), (0, 0, 1), CONCRETE, 88, 0, p, 0.03)
    lathe(
        [(0.4, r), (12.6, r), (14.0, r * 0.80), (14.6, r * 0.28), (14.7, 0.2)],
        (0, 0, 0),
        (0, 0, 1),
        TANK_PAINT,
        96,
        0,
        p,
        0.04,
    )
    for z in (3.4, 6.8, 10.2):
        lathe(
            [(-0.10, r + 0.02), (-0.10, r + 0.14), (0.10, r + 0.14), (0.10, r + 0.02)],
            (0, 0, z),
            (0, 0, 1),
            STEEL,
            80,
            0,
            p,
            0,
            True,
        )
    lathe([(4.6, r + 0.04), (5.6, r + 0.04)], (0, 0, 0), (0, 0, 1), RED, 80, 0, p, 0)
    lathe([(14.5, 1.1), (15.2, 1.1), (15.4, 0.8)], (0, 0, 0), (0, 0, 1), RED, 26, 0, p, 0.02)
    for i in range(32):
        t = -2.5 + i * 0.054
        d = Vector((math.cos(t), math.sin(t), 0))
        block(p, d * (r + 0.62) + Vector((0, 0, 0.8 + i * 0.38)), (1.1, 0.52, 0.10), STEEL, (0, 0, t), 0, 0)
        if i % 3 == 0:
            rod(
                p,
                d * (r + 1.12) + Vector((0, 0, 0.8 + i * 0.38)),
                d * (r + 1.12) + Vector((0, 0, 1.9 + i * 0.38)),
                0.04,
                YELLOW,
                n=6,
                ol=0,
            )
    for i in range(24):
        t = i * 2 * math.pi / 24
        d = Vector((math.cos(t), math.sin(t), 0))
        rod(p, d * (r - 0.4) + Vector((0, 0, 12.6)), d * (r - 0.4) + Vector((0, 0, 13.8)), 0.05, STEEL, n=6, ol=0)
    lathe(
        [(13.75, r - 0.34), (13.87, r - 0.34), (13.87, r - 0.46), (13.75, r - 0.46)],
        (0, 0, 0),
        (0, 0, 1),
        STEEL,
        64,
        0,
        p,
        0,
        True,
    )
    for a in (-math.pi / 2, math.pi / 2, 0):
        text(
            "FUEL",
            (math.cos(a) * (r + 0.10), math.sin(a) * (r + 0.10), 8.6),
            2.9,
            INK,
            (math.pi / 2, 0, a + math.pi / 2),
            p,
        )
    for i in range(26):  # A warning band near the ground.
        t = i * 2 * math.pi / 26
        d = Vector((math.cos(t), math.sin(t), 0))
        block(p, d * (r + 0.03) + Vector((0, 0, 1.3)), (0.08, 1.25, 0.8), YELLOW if i % 2 else BLACK, (0, 0, t), 0, 0)


def pipes():
    """Eight metres of double fuel pipe along X, 1.7 high."""
    p = empty((0, 0, 0))
    for y, r, m, z in ((-0.35, 0.42, RED, 1.15), (0.55, 0.28, CRANE_PAINT, 1.0)):
        rod(p, (-4, y, z), (4, y, z), r, m, n=22, ol=0.02)
        for x in (-3.9, 0, 3.9):
            lathe(
                [(-0.09, r), (-0.09, r + 0.12), (0.09, r + 0.12), (0.09, r)],
                (x, y, z),
                (1, 0, 0),
                STEEL,
                22,
                0,
                p,
                0.01,
                True,
            )
    for x in (-2.4, 2.4):
        block(p, (x, 0.1, 0.36), (0.6, 1.9, 0.72), CONCRETE, bev=0, ol=0.02)
    rod(p, (1.2, -0.35, 1.5), (1.2, -0.35, 2.0), 0.08, STEEL, n=8)
    lathe(
        [(-0.05, 0.30), (-0.05, 0.38), (0.05, 0.38), (0.05, 0.30)],
        (1.2, -0.35, 2.0),
        (0, 0, 1),
        YELLOW,
        22,
        0,
        p,
        0.01,
        True,
    )
    block(p, (1.2, -0.35, 2.0), (0.66, 0.06, 0.05), YELLOW, bev=0, ol=0)
    block(p, (1.2, -0.35, 2.0), (0.06, 0.66, 0.05), YELLOW, bev=0, ol=0)


def truck():
    """A parked truck along X, 13 metres. The container on its back is a prop of its own."""
    p = empty((0, 0, 0))
    m = paint("trk", "d98a2b", "ffe0a0", rust=0.5)
    block(p, (5.0, 0, 1.95), (2.3, 2.5, 2.5), m, bev=0.10, ol=0.03)
    block(p, (6.35, 0, 1.35), (0.6, 2.45, 1.3), m, bev=0.08, ol=0.02)
    block(p, (6.13, 0, 2.55), (0.10, 2.1, 0.85), GLASS, bev=0, ol=0.01)
    for s in (1, -1):
        block(p, (5.2, s * 1.26, 2.5), (1.2, 0.05, 0.8), GLASS, bev=0, ol=0.01)
        block(p, (6.66, s * 0.82, 1.15), (0.06, 0.42, 0.26), LAMP, bev=0, ol=0)
        rod(p, (3.7, s * 0.95, 1.2), (3.7, s * 0.95, 4.0), 0.12, STEEL, n=12, ol=0.01)
        block(p, (6.0, s * 1.5, 2.55), (0.12, 0.3, 0.5), DARK, bev=0, ol=0.01)
    block(p, (6.67, 0, 1.55), (0.05, 1.5, 0.5), BLACK, bev=0, ol=0)
    block(p, (6.72, 0, 0.75), (0.16, 2.5, 0.35), STEEL, bev=0, ol=0.02)
    for i in range(4):
        block(p, (6.70, 0, 1.38 + i * 0.11), (0.05, 1.4, 0.04), STEEL, bev=0, ol=0)
    block(p, (-1.4, 0, 1.0), (10.0, 2.5, 0.28), GUN_METAL, bev=0, ol=0.02)
    block(p, (-0.4, 0, 0.72), (11.4, 0.9, 0.36), DARK, bev=0, ol=0)
    for x in (-5.2, -3.9, 2.6, 5.4):
        for s in (1, -1):
            rod(p, (x, s * 0.82, 0.55), (x, s * 1.24, 0.55), 0.55, RUBBER, n=22, ol=0.02)
            rod(p, (x, s * 1.24, 0.55), (x, s * 1.27, 0.55), 0.27, STEEL, n=12, ol=0)
    for s in (1, -1):
        block(p, (-6.42, s * 0.9, 0.95), (0.05, 0.4, 0.2), TAIL, bev=0, ol=0)


def tug():
    """A small tug boat, 15 metres along X. Zero is the water line."""
    p = empty((0, 0, 0))
    o = paint("tgo", "e08a2a", "ffd49a", rust=0.6)
    V = [
        (-6, -2.3, -0.9),
        (3.6, -2.3, -0.9),
        (7.4, 0, -0.9),
        (3.6, 2.3, -0.9),
        (-6, 2.3, -0.9),
        (-6.6, -2.8, 1.3),
        (4.2, -2.8, 1.6),
        (9.0, 0, 2.3),
        (4.2, 2.8, 1.6),
        (-6.6, 2.8, 1.3),
    ]
    add_mesh(
        "tg",
        V,
        [(0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (4, 0, 5, 9), (5, 6, 7, 8, 9)],
        o,
        0,
        1,
        p,
        0.04,
    )
    block(p, (-1.2, 0, 2.5), (5.0, 3.2, 2.2), TANK_PAINT, bev=0.08, ol=0.03)
    block(p, (-0.4, 0, 4.4), (3.0, 2.9, 1.7), TANK_PAINT, bev=0.08, ol=0.03)
    block(p, (1.12, 0, 4.5), (0.06, 2.4, 0.8), GLASS, bev=0, ol=0.01)
    for s in (1, -1):
        block(p, (-0.4, s * 1.46, 4.5), (2.2, 0.06, 0.8), GLASS, bev=0, ol=0.01)
    lathe([(0, 0.62), (2.6, 0.55), (2.6, 0.4)], (-2.9, 0, 3.6), (0, 0, 1), RED, 26, 0, p, 0.02)
    rod(p, (-0.4, 0, 5.2), (-0.4, 0, 8.0), 0.07, STEEL, n=8)
    block(p, (-0.4, 0, 7.2), (0.08, 1.6, 0.08), STEEL, bev=0, ol=0)
    lathe([(0, 0.12), (0.25, 0.10)], (-0.4, 0, 8.0), (0, 0, 1), RED_LAMP, 10, 0, p, 0)
    for i in range(7):
        for s in (1, -1):
            lathe(
                [(-0.10, 0.20), (-0.12, 0.42), (0.12, 0.42), (0.10, 0.20)],
                (-5.6 + i * 1.6, s * 2.85, 0.8),
                (0, 1, 0),
                RUBBER,
                16,
                0,
                p,
                0.01,
                True,
            )


def ship():
    """The hull and the bridge of the cargo ship, 190 metres along X. Zero is the water line."""
    p = empty((0, 0, 0))

    def ring(z, g):
        return [
            (-92 + g, -15 + g * 0.4, z),
            (60, -15 + g * 0.4, z),
            (84 - g, -6, z),
            (94 - g, 0, z),
            (84 - g, 6, z),
            (60, 15 - g * 0.4, z),
            (-92 + g, 15 - g * 0.4, z),
        ]

    side = [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)]
    add_mesh("h1", ring(-1, 3) + ring(4, 1), side, HULL_PAINT, 0, 1, p, 0.1)
    add_mesh("h2", ring(4, 1) + ring(11, 0), side + [tuple(range(7, 14))], HULL_DARK, 0, 1, p, 0.1)
    for s in (1, -1):
        text("KRAKEN CO", (0, -s * 15.1, 7.4), 5.2, WHITE, (math.pi / 2, 0, 0 if s > 0 else math.pi), p, ext=0.02)
    block(p, (-74, 0, 18), (16, 24, 14), TANK_PAINT, bev=0.15, ol=0.1)
    block(p, (-74, 0, 27.4), (14, 30, 5), TANK_PAINT, bev=0.15, ol=0.1)
    block(p, (-66.9, 0, 27.9), (0.2, 27, 2), GLASS, bev=0, ol=0.03)
    for s in (1, -1):
        block(p, (-74, s * 15.1, 27.9), (12, 0.2, 2), GLASS, bev=0, ol=0.03)
        for z in (14, 18, 22):
            for i in range(6):
                block(
                    p, (-80 + i * 2.4, s * 12.05, z), (1.3, 0.15, 1.3), LAMP if (i * 3 + z) % 5 else GLASS, bev=0, ol=0
                )
    lathe([(0, 2.6), (8, 2.4), (8, 2)], (-82, 2, 29.5), (0, 0, 1), HULL_PAINT, 30, 0, p, 0.08)
    rod(p, (-74, 0, 30), (-74, 0, 40), 0.3, STEEL, n=8)
    block(p, (-74, 0, 37), (0.3, 8, 0.3), STEEL, bev=0, ol=0)
    lathe([(0, 0.5), (0.8, 0.4)], (-74, 0, 40), (0, 0, 1), RED_LAMP, 10, 0, p, 0)
    rod(p, (86, 0, 11), (86, 0, 19), 0.25, STEEL, n=8)
    cargo = [
        paint("cg%d" % i, *c, rust=0.5)
        for i, c in enumerate(
            (
                ("c4344a", "ff9aa8"),
                ("2f8f8a", "9ff0e4"),
                ("d98a2b", "ffe0a0"),
                ("3f62b8", "a9c6ff"),
                ("8a4fc0", "dcb4ff"),
            )
        )
    ]
    pick = random.Random(5)
    for i in range(14):
        if i % 5 == 4:
            continue
        for j in range(3):
            for k in range(pick.choice((2, 3, 3, 4))):
                for y in ((j - 1) * 9.2 - 2.1, (j - 1) * 9.2 + 2.1):
                    block(
                        p,
                        (-56 + i * 8.6, y, 12.8 + k * 3.55),
                        (8.1, 3.4, 3.4),
                        cargo[pick.randrange(5)],
                        bev=0,
                        ol=0.05,
                    )


def buoy():
    p = empty((0, 0, 0))
    lathe([(-0.6, 0.9), (0.5, 1.2), (1.1, 0.8), (3.2, 0.25)], (0, 0, 0), (0, 0, 1), RED, 22, 0, p, 0.03)
    lathe([(1.5, 0.72), (2.2, 0.52)], (0, 0, 0), (0, 0, 1), WHITE, 22, 0, p, 0)
    lathe([(3.2, 0.22), (3.6, 0.18)], (0, 0, 0), (0, 0, 1), RED_LAMP, 12, 0, p, 0)


def fuel_drum():
    """An explosive drum. A flame sign and yellow rings warn the player."""
    m = paint("fdr", "ef2b2b", "ffb0a0", rust=0.35)
    p = empty((0, 0, 0))
    lathe(
        [
            (0, 0.28),
            (0.015, 0.305),
            (0.04, 0.305),
            (0.055, 0.285),
            (0.27, 0.285),
            (0.285, 0.31),
            (0.315, 0.31),
            (0.33, 0.285),
            (0.57, 0.285),
            (0.585, 0.31),
            (0.615, 0.31),
            (0.63, 0.285),
            (0.85, 0.285),
            (0.865, 0.305),
            (0.89, 0.305),
            (0.90, 0.285),
            (0.90, 0.26),
            (0.875, 0.255),
        ],
        (0, 0, 0),
        (0, 0, 1),
        m,
        40,
        0,
        p,
        0.012,
    )
    for z in (0.285, 0.585):
        lathe([(z, 0.313), (z + 0.03, 0.313)], (0, 0, 0), (0, 0, 1), YELLOW, 40, 0, p, 0)
    rod(p, (0.13, 0.05, 0.87), (0.13, 0.05, 0.905), 0.045, STEEL)
    for a in (-1.57, 0.52, 2.6):
        d = Vector((math.cos(a), math.sin(a), 0))
        t = Vector((-d.y, d.x, 0))
        o = d * 0.292 + Vector((0, 0, 0.45))
        add_mesh(
            "sg",
            [o + t * x + Vector((0, 0, z)) for x, z in ((0, 0.125), (-0.125, 0), (0, -0.125), (0.125, 0))],
            [(0, 1, 2, 3)],
            YELLOW,
            0,
            1,
            p,
            0,
        )
        add_mesh(
            "fl",
            [
                o + d * 0.006 + t * x + Vector((0, 0, z))
                for x, z in (
                    (0, 0.09),
                    (-0.03, 0.03),
                    (-0.05, 0.035),
                    (-0.055, -0.02),
                    (-0.03, -0.06),
                    (0.03, -0.06),
                    (0.055, -0.02),
                    (0.04, 0.02),
                    (0.02, 0.005),
                )
            ],
            [tuple(range(9))],
            BLACK,
            0,
            1,
            p,
            0,
        )
