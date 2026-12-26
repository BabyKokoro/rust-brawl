"""Everything that only Sunset Docks and the items need.

X is right, Y is away and Z is up. In Godot the same point is (X, Z, -Y).
"""

import math
import random

from mathutils import Vector

from kit import (
    BLACK,
    BONE,
    CONCRETE,
    CRANE_PAINT,
    CYAN_LAMP,
    DARK,
    GLASS,
    HOT,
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
    glowing,
    lathe,
    paint,
    plain,
    rod,
    text,
)
from props import ramp

TANK_PAINT = paint("tkp", "cfcadd", "ffffff", rust=0.9)
SHED_PAINT = paint("shd", "2f8f8a", "9ff0e4", rust=0.8)
ROOF_PAINT = paint("rfp", "4a6f9a", "b4d8ff", rust=0.8)
HULL_PAINT = paint("hul", "c8323a", "ff9a8f", rust=0.9)
HULL_DARK = paint("hud", "2a2448", "7f78c8", rust=0.6)
SKYLIGHT = plain("skl", "9be9ff", 0.2)
GUN_METAL = paint("gnm", "3c3a5c", "8f8cc8", rust=0.2)


def hazard(p, x0, x1, y, w, z, m1=None, m2=None, along=True, step=1.5):
    """Yellow and black stripes on a flat top."""
    m1, m2 = m1 or YELLOW, m2 or BLACK
    L = x1 - x0
    block(
        p,
        ((x0 + x1) / 2, y, z - 0.01) if along else (y, (x0 + x1) / 2, z - 0.01),
        (L, w, 0.02) if along else (w, L, 0.02),
        m1,
        bev=0,
        ol=0,
    )
    for i in range(int(L / step)):
        u = x0 + i * step + 0.12
        q = [(u, -w / 2), (u + step * 0.45, -w / 2), (u + step * 0.45 + w * 0.5, w / 2), (u + w * 0.5, w / 2)]
        q = [(min(a, x1), b) for a, b in q]
        add_mesh(
            "hz",
            [(a, y + b, z + 0.012) if along else (y + b, a, z + 0.012) for a, b in q],
            [(0, 1, 2, 3) if along else (3, 2, 1, 0)],
            m2,
            0,
            1,
            p,
            0,
        )


def quay():
    """Ten metres of harbour wall. The water side faces -Y."""
    p = empty((0, 0, 0))
    block(p, (0, 0.75, -3.2), (10, 1.5, 6.4), CONCRETE, bev=0, ol=0)
    block(p, (0, 0.55, 0.06), (10, 1.5, 0.16), CONCRETE, bev=0, ol=0.02)
    hazard(p, -5, 5, 0.55, 1.2, 0.15)
    for x in (-5, 0):
        block(p, (x + 0.12, -0.03, -3.2), (0.22, 0.10, 6.2), STEEL, bev=0, ol=0)
    for x in (-2.6, 2.4):
        lathe(
            [(-0.16, 0.42), (-0.16, 0.80), (0.16, 0.80), (0.16, 0.42)],
            (x, -0.18, -1.15),
            (0, 1, 0),
            RUBBER,
            22,
            0,
            p,
            0.02,
            True,
        )
        rod(p, (x, -0.10, 0.10), (x, -0.10, -0.45), 0.035, STEEL, n=6, ol=0)


def deck():
    """The crane deck over the canal: 30 by 38 metres, 4.5 high."""
    p = empty((0, 0, 0))
    X, Y, H = 30, 38, 4.5
    block(p, (0, 0, H / 2 - 0.1), (X, Y, H - 0.2), CONCRETE, bev=0.12, ol=0.03)
    block(p, (0, 0, H - 0.06), (X - 0.5, Y - 0.5, 0.12), STEEL, bev=0, ol=0)
    for i in range(1, 6):
        block(p, (-X / 2 + i * 5, 0, H + 0.005), (0.10, Y - 1.4, 0.012), BLACK, bev=0, ol=0)
    for i in range(1, 8):
        block(p, (0, -Y / 2 + i * 4.75, H + 0.005), (X - 1.4, 0.10, 0.012), BLACK, bev=0, ol=0)
    for s in (1, -1):
        hazard(p, -X / 2 + 0.3, X / 2 - 0.3, s * (Y / 2 - 0.75), 1.0, H + 0.012)
        hazard(p, -Y / 2 + 1.4, Y / 2 - 1.4, s * (X / 2 - 0.75), 1.0, H + 0.012, along=False)
        for i in range(7):
            block(
                p,
                (s * (X / 2 + 0.06), -Y / 2 + 1.2 + i * 5.93, H / 2 - 0.1),
                (0.28, 0.6, H - 0.4),
                STEEL,
                bev=0,
                ol=0.02,
            )
        for i in range(6):
            block(
                p,
                (-X / 2 + 1.2 + i * 5.52, s * (Y / 2 + 0.06), H / 2 - 0.1),
                (0.6, 0.28, H - 0.4),
                STEEL,
                bev=0,
                ol=0.02,
            )
    lathe(
        [(H + 0.010, 4.6), (H + 0.022, 4.6), (H + 0.022, 4.1), (H + 0.010, 4.1)],
        (0, 0, 0),
        (0, 0, 1),
        YELLOW,
        60,
        0,
        p,
        0,
        True,
    )
    text("7", (0, 0, H + 0.02), 5.4, YELLOW, (0, 0, 0), p, ext=0.002)


def gantry():
    """The harbour crane that stands across the canal. Its legs leave room beside the deck."""
    p = empty((0, 0, 0))
    LX, LY, TOP = 22, 15, 25
    for sx in (-LX, LX):
        for sy in (-LY, LY):
            block(p, (sx, sy, TOP / 2 + 0.6), (1.5, 1.5, TOP - 1.6), CRANE_PAINT, ol=0.03)
            block(p, (sx, sy, 0.95), (2.4, 3.6, 1.5), STEEL, ol=0.03)
            for q in (-1.1, 1.1):
                rod(p, (sx - 1.3, sy + q, 0.55), (sx + 1.3, sy + q, 0.55), 0.55, BLACK, n=20)
            for j in range(6):
                block(p, (sx, sy, 2.0 + j * 0.8), (1.56, 1.56, 0.4), BLACK if j % 2 else YELLOW, bev=0, ol=0)
            for z in (9, 17):
                block(p, (sx, sy, z), (1.8, 1.8, 0.4), STEEL, ol=0.02)
        for z0, z1 in ((7, 14.5), (14.5, 22)):
            rod(p, (sx, -LY + 0.6, z0), (sx, LY - 0.6, z1), 0.26, CRANE_PAINT, n=10)
            rod(p, (sx, LY - 0.6, z0), (sx, -LY + 0.6, z1), 0.26, CRANE_PAINT, n=10)
            block(p, (sx, 0, z1), (0.8, LY * 2 - 1, 0.8), CRANE_PAINT, ol=0.02)
    for sy in (-LY, LY):
        block(p, (4, sy, TOP + 0.4), (68, 1.4, 1.8), CRANE_PAINT, ol=0.04)
        for i in range(23):
            u = -28.5 + i * 2.8
            rod(p, (u, sy - 0.72, TOP - 0.3), (u + 1.4, sy - 0.72, TOP + 1.1), 0.09, STEEL, n=6, ol=0)
            rod(p, (u + 1.4, sy - 0.72, TOP + 1.1), (u + 2.8, sy - 0.72, TOP - 0.3), 0.09, STEEL, n=6, ol=0)
        for i in range(18):
            rod(p, (-29 + i * 3.88, sy, TOP + 1.3), (-29 + i * 3.88, sy, TOP + 2.5), 0.06, STEEL, n=6, ol=0)
        rod(p, (-29.4, sy, TOP + 2.5), (37.4, sy, TOP + 2.5), 0.08, STEEL, n=6)
        text(
            "DOCK 7",
            (0, sy - math.copysign(0.72, sy) * -1, TOP + 0.4),
            1.5,
            INK,
            (math.pi / 2, 0, 0 if sy < 0 else math.pi),
            p,
        )
    for i in range(8):
        block(p, (-28 + i * 9.1, 0, TOP + 0.5), (0.7, LY * 2, 0.9), CRANE_PAINT, ol=0.02)
    block(p, (9, 0, TOP + 1.9), (7, 9, 2.4), STEEL, ol=0.04)
    block(p, (9, -4.6, TOP + 1.9), (5, 0.12, 1.3), GLASS, ol=0.02)
    block(p, (9, 0, TOP + 3.3), (4, 5, 0.5), DARK, ol=0.03)
    for a in (-1, 1):
        for b in (-1, 1):
            rod(p, (9 + a * 2.2, b * 1.0, 15.6), (9 + a * 1.4, b * 0.8, TOP + 0.8), 0.06, BLACK, n=6, ol=0)
    block(p, (9, 0, 15.45), (6.4, 2.6, 0.4), YELLOW, ol=0.03)
    for sx in (-29.5, 37.5):
        for sy in (-LY, LY):
            lathe([(0, 0.35), (0.6, 0.35), (0.8, 0.15)], (sx, sy, TOP + 1.3), (0, 0, 1), RED_LAMP, 14, 0, p, 0)
    for sx in (-8, 20):
        block(p, (sx, -LY - 0.8, TOP - 0.7), (1.4, 0.5, 0.45), DARK)
        block(p, (sx, -LY - 0.8, TOP - 0.95), (1.2, 0.4, 0.06), LAMP, bev=0, ol=0)


def bridge():
    """A steel bridge of 25 metres along Y. The road is 12.4 metres wide."""
    p = empty((0, 0, 0))
    W, L = 6.8, 12.5
    block(p, (0, 0, -0.22), (W * 2, L * 2, 0.5), STEEL, bev=0, ol=0.03)
    for i in range(16):
        block(p, (0, -L + 0.78 + i * 1.56, 0.035), (W * 2 - 1.2, 0.16, 0.03), BLACK, bev=0, ol=0)
    for s in (1, -1):
        hazard(p, -W + 0.5, W - 0.5, s * (L - 0.5), 0.8, 0.06)
        block(p, (s * W, 0, 4.0), (0.55, L * 2, 0.55), CRANE_PAINT, ol=0.03)
        block(p, (s * W, 0, 0.25), (0.6, L * 2, 0.6), CRANE_PAINT, ol=0.03)
        block(p, (s * (W - 0.15), 0, 1.0), (0.10, L * 2, 0.30), YELLOW, bev=0, ol=0.01)
        for i in range(7):
            u = -L + 0.3 + i * (L * 2 - 0.6) / 6
            block(p, (s * W, u, 2.1), (0.38, 0.38, 3.5), CRANE_PAINT, bev=0, ol=0.02)
            block(p, (s * W, u, 4.0), (0.7, 0.7, 0.7), STEEL, bev=0, ol=0.02)
            if i < 6:
                v = u + (L * 2 - 0.6) / 6
                rod(
                    p,
                    (s * W, u, 0.5 if i % 2 else 3.8),
                    (s * W, v, 3.8 if i % 2 else 0.5),
                    0.15,
                    CRANE_PAINT,
                    n=8,
                    ol=0.02,
                )
    for u in (-L + 4.4, 0, L - 4.4):
        block(p, (0, u, 5.4), (W * 2 + 0.5, 0.5, 0.5), CRANE_PAINT, ol=0.03)
    for u in (-L + 4.4, 0, L - 4.4):
        for s in (1, -1):
            block(p, (s * W, u, 4.8), (0.45, 0.45, 1.3), CRANE_PAINT, bev=0, ol=0.02)
    for x in (-3, 3):
        block(p, (x, 0, 5.08), (0.8, 0.4, 0.16), DARK)
        block(p, (x, 0, 4.98), (0.7, 0.32, 0.05), LAMP, bev=0, ol=0)


def guard():
    """Ten metres of steel guard rail along X, one metre high."""
    p = empty((0, 0, 0))
    for x in (-4.8, -2.4, 0, 2.4, 4.8):
        block(p, (x, 0, 0.5), (0.18, 0.22, 1.0), STEEL, bev=0, ol=0.012)
        block(p, (x, 0, 0.06), (0.42, 0.42, 0.08), CONCRETE, bev=0, ol=0)
    for z in (0.42, 0.84):
        block(p, (0, 0, z), (9.96, 0.12, 0.24), CRANE_PAINT, bev=0, ol=0.014)
        for s in (1, -1):
            block(p, (0, s * 0.075, z), (9.96, 0.05, 0.08), CRANE_PAINT, bev=0, ol=0)
    for i in range(10):
        for s in (1, -1):
            block(p, (-4.5 + i, s * 0.105, 0.84), (0.42, 0.02, 0.20), BLACK if i % 2 else YELLOW, bev=0, ol=0)


def shed_wall():
    """One panel of the warehouse: 7.7 wide, 10 high. The outside faces -Y."""
    p = empty((0, 0, 0))
    W, H = 7.7, 10
    block(p, (0, 0, H / 2), (W, 0.40, H), SHED_PAINT, bev=0, ol=0)
    for i in range(12):
        for s in (1, -1):
            block(p, (-W / 2 + 0.32 + i * 0.642, s * 0.24, H / 2), (0.26, 0.12, H - 0.7), SHED_PAINT, bev=0, ol=0)
    block(p, (0, 0, H), (W, 0.9, 0.55), CRANE_PAINT, bev=0, ol=0.03)
    block(p, (0, 0, 0.3), (W, 0.7, 0.6), CONCRETE, bev=0, ol=0.02)
    for x in (-W / 2, W / 2):
        block(p, (x, 0, H / 2), (0.34, 0.74, H), STEEL, bev=0, ol=0.02)
    for x in (-1.9, 1.9):
        for s in (1, -1):
            block(p, (x, s * 0.30, 6.9), (1.9, 0.10, 1.5), STEEL, bev=0, ol=0.015)
            block(p, (x, s * 0.34, 6.9), (1.65, 0.06, 1.25), SKYLIGHT, bev=0, ol=0)
            block(p, (x, s * 0.38, 6.9), (0.08, 0.04, 1.25), STEEL, bev=0, ol=0)


def shed_gate():
    """The frame over a wide door: two panels wide, 15.4 metres, open to 7 metres high."""
    p = empty((0, 0, 0))
    W, H = 15.4, 10
    for x in (-W / 2 + 0.3, W / 2 - 0.3):
        block(p, (x, 0, H / 2), (0.8, 1.0, H), CRANE_PAINT, bev=0, ol=0.03)
        for j in range(5):
            block(p, (x, 0, 0.5 + j * 1.1), (0.84, 1.04, 0.55), BLACK if j % 2 else YELLOW, bev=0, ol=0)
    block(p, (0, 0, 8.6), (W, 0.5, 2.8), SHED_PAINT, bev=0, ol=0.02)
    block(p, (0, 0, H), (W, 1.0, 0.6), CRANE_PAINT, bev=0, ol=0.03)
    block(p, (0, 0, 7.15), (W, 0.9, 0.5), CRANE_PAINT, bev=0, ol=0.03)
    for s in (1, -1):
        text("WAREHOUSE 3", (0, -s * 0.27, 8.65), 1.7, WHITE, (math.pi / 2, 0, 0 if s > 0 else math.pi), p)
    for i in range(6):
        rod(p, (-5 + i * 2, -0.5, 7.6), (-5 + i * 2, -0.9, 7.45), 0.05, STEEL, n=6, ol=0)
        block(p, (-5 + i * 2, -0.95, 7.38), (0.5, 0.3, 0.10), LAMP if i % 2 else DARK, bev=0, ol=0)


def shed_roof():
    """One roof strip of 7.7 by 47 metres along Y, standing on its own truss."""
    p = empty((0, 0, 0))
    W, L = 7.7, 47.2
    for s in (1, -1):
        block(p, (0, s * L / 4, 1.55), (W, L / 2 + 0.3, 0.22), ROOF_PAINT, (-s * 0.085, 0, 0), 0, 0.03)
        for j in range(9):
            block(
                p,
                (-W / 2 + 0.45 + j * 0.85, s * L / 4, 1.70),
                (0.18, L / 2, 0.10),
                ROOF_PAINT,
                (-s * 0.085, 0, 0),
                0,
                0,
            )
        for v in (6.5, 16.5):
            block(p, (0, s * v, 1.95 + (11.8 - v) * 0.085 * 1.0), (3.0, 5.6, 0.16), STEEL, (-s * 0.085, 0, 0), 0, 0.02)
            block(p, (0, s * v, 2.03 + (11.8 - v) * 0.085), (2.6, 5.2, 0.10), SKYLIGHT, (-s * 0.085, 0, 0), 0, 0)
    block(p, (0, 0, 2.62), (W, 0.8, 0.25), STEEL, bev=0, ol=0.02)
    _truss(p, -W / 2)
    lathe([(0, 0.55), (0.5, 0.55), (0.8, 0.9), (1.0, 0.2)], (1.9, 0, 2.7), (0, 0, 1), STEEL, 20, 0, p, 0.02)


def _truss(p, x):
    L = 47.2
    block(p, (x, 0, 0.1), (0.35, L, 0.4), STEEL, bev=0, ol=0.02)
    for i in range(12):
        u = -L / 2 + i * L / 12
        m = u + L / 24
        v = u + L / 12
        top = lambda y: 0.5 + 2.0 * (1 - abs(y) / (L / 2)) + 0.4
        rod(p, (x, u, 0.2), (x, m, top(m)), 0.10, STEEL, n=6, ol=0)
        rod(p, (x, m, top(m)), (x, v, 0.2), 0.10, STEEL, n=6, ol=0)
        if i < 11:
            rod(p, (x, m, top(m)), (x, m + L / 12, top(m + L / 12)), 0.13, STEEL, n=6, ol=0.01)


def shed_truss():
    """An open part of the roof: only the truss is left."""
    p = empty((0, 0, 0))
    _truss(p, 0)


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


# ---------- items. Every model is centred on its own middle, so it turns straight above the pad.

ITEM = {
    n: (paint("p_" + n, c, l, rust=0.12), glowing("g_" + n, c, 5))
    for n, c, l in (
        ("homing_missile", "ff5a2a", "ffc2a0"),
        ("mine", "ffc21a", "fff0a8"),
        ("repair_kit", "58f095", "d6ffe4"),
        ("turbo_cell", "22c8ff", "c4f6ff"),
        ("heavy_rocket", "c04bff", "eec6ff"),
    )
}
WHM = paint("whm", "e9e6f2", "ffffff", rust=0.12)
PLAIN = plain("pln", "f6f2ff")


def fins(e, r, z0, z1, span, m, n=4):
    for i in range(n):
        t = i * 2 * math.pi / n + math.pi / 4
        d = Vector((math.cos(t), math.sin(t), 0))
        k = d.cross(Vector((0, 0, 1))) * 0.022
        a = [
            d * r * 0.9 + Vector((0, 0, z0)),
            d * span + Vector((0, 0, z0 - 0.06)),
            d * span + Vector((0, 0, z0 + (z1 - z0) * 0.45)),
            d * r * 0.9 + Vector((0, 0, z1)),
        ]
        add_mesh(
            "fin",
            [v - k for v in a] + [v + k for v in a],
            [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)],
            m,
            0,
            1,
            e,
            0.012,
        )


def item_homing_missile(parent=None):
    """One missile, pointing up. The game shows two of them on a pad."""
    m, g = ITEM["homing_missile"]
    e = empty((0, 0, 0), 0, "m", parent)
    lathe([(-0.56, 0.08), (-0.54, 0.115), (0.26, 0.115), (0.30, 0.10)], (0, 0, 0), (0, 0, 1), WHM, 32, 0, e, 0.012)
    lathe([(0.29, 0.112), (0.40, 0.098), (0.50, 0.066), (0.56, 0.022)], (0, 0, 0), (0, 0, 1), m, 32, 0, e, 0.012)
    for z in (-0.10, -0.38):
        lathe([(0, 0.119), (0.07, 0.119)], (0, 0, z), (0, 0, 1), m, 32, 0, e, 0)
    rod(e, (0, 0, 0.555), (0, 0, 0.60), 0.035, CYAN_LAMP, ol=0)
    fins(e, 0.115, -0.54, -0.22, 0.30, m)
    fins(e, 0.115, 0.06, 0.20, 0.20, GUN_METAL)
    rod(e, (0, 0, -0.64), (0, 0, -0.55), 0.075, GUN_METAL)
    rod(e, (0, 0, -0.645), (0, 0, -0.63), 0.055, HOT, ol=0)


def item_mine():
    m, g = ITEM["mine"]
    p = empty((0, 0, -0.06))
    lathe(
        [(-0.20, 0.30), (-0.18, 0.44), (-0.06, 0.54), (0.06, 0.54), (0.16, 0.42), (0.20, 0.26)],
        (0, 0, 0),
        (0, 0, 1),
        GUN_METAL,
        40,
        0,
        p,
        0.014,
    )
    lathe([(-0.05, 0.545), (0.05, 0.545)], (0, 0, 0), (0, 0, 1), m, 40, 0, p, 0)
    for i in range(8):
        t = i * math.pi / 4
        block(p, (math.cos(t) * 0.548, math.sin(t) * 0.548, 0), (0.012, 0.10, 0.105), BLACK, (0, 0, t), 0, 0)
        d = Vector((math.cos(t + 0.39), math.sin(t + 0.39), 0))
        rod(p, d * 0.50 + Vector((0, 0, 0.02)), d * 0.74 + Vector((0, 0, 0.05)), 0.055, BONE, 0.004, n=14, ol=0.01)
    lathe([(0.19, 0.24), (0.26, 0.22), (0.27, 0.18)], (0, 0, 0), (0, 0, 1), m, 32, 0, p, 0.010)
    lathe([(0.26, 0.12), (0.31, 0.11), (0.35, 0.06), (0.36, 0.01)], (0, 0, 0), (0, 0, 1), RED_LAMP, 24, 0, p, 0)
    for i in range(4):
        t = i * math.pi / 2
        rod(
            p,
            (math.cos(t) * 0.33, math.sin(t) * 0.33, 0.15),
            (math.cos(t) * 0.33, math.sin(t) * 0.33, 0.20),
            0.035,
            STEEL,
            n=10,
            ol=0.004,
        )


def item_repair_kit():
    m, g = ITEM["repair_kit"]
    p = empty((0, 0, -0.05))
    block(p, (0, 0, -0.12), (0.92, 0.46, 0.46), m, bev=0.03, ol=0.016)
    block(p, (0, 0, 0.15), (0.96, 0.50, 0.12), m, bev=0.02, ol=0.016)
    block(p, (0, 0, 0.085), (0.97, 0.51, 0.022), BLACK, bev=0, ol=0)
    for s in (-1, 1):
        for q in (-1, 1):
            block(p, (s * 0.27, q * 0.262, 0.07), (0.10, 0.03, 0.17), STEEL, ol=0.008)
        rod(p, (s * 0.22, 0, 0.20), (s * 0.22, 0, 0.34), 0.028, STEEL)
        # A spanner on both sides.
        f = empty((0, s * 0.238, -0.13), 0, "w", p)
        f.rotation_euler = (0, -0.75, 0)
        block(f, (0, 0, 0), (0.09, 0.02, 0.30), PLAIN, bev=0, ol=0)
        for u in (-1, 1):
            lathe(
                [(-0.010, 0.045), (-0.010, 0.098), (0.010, 0.098), (0.010, 0.045)],
                (0, 0, u * 0.175),
                (0, 1, 0),
                PLAIN,
                26,
                0,
                f,
                0,
                True,
            )
            block(f, (0, s * 0.004, u * 0.245), (0.07, 0.03, 0.09), m, bev=0, ol=0)
    rod(p, (-0.25, 0, 0.34), (0.25, 0, 0.34), 0.038, RUBBER)


def item_turbo_cell():
    m, g = ITEM["turbo_cell"]
    e = empty((0, 0, -0.03))
    lathe(
        [(-0.50, 0.10), (-0.47, 0.22), (-0.40, 0.27), (0.22, 0.27), (0.34, 0.20), (0.40, 0.09)],
        (0, 0, 0),
        (0, 0, 1),
        m,
        40,
        0,
        e,
        0.014,
    )
    lathe([(-0.26, 0.275), (0.06, 0.275)], (0, 0, 0), (0, 0, 1), PLAIN, 40, 0, e, 0)
    for z in (-0.30, 0.10):
        lathe(
            [(-0.025, 0.27), (-0.025, 0.30), (0.025, 0.30), (0.025, 0.27)],
            (0, 0, z),
            (0, 0, 1),
            GUN_METAL,
            40,
            0,
            e,
            0.008,
            True,
        )
    rod(e, (0, 0, 0.38), (0, 0, 0.50), 0.06, STEEL)
    lathe(
        [(-0.03, 0.05), (-0.03, 0.13), (0.03, 0.13), (0.03, 0.05)], (0, 0, 0.53), (0, 0, 1), RED, 20, 0, e, 0.010, True
    )
    z = [(-0.05, 0.13), (0.05, 0.13), (0.012, 0.02), (0.075, 0.02), (-0.045, -0.17), (-0.005, -0.04), (-0.075, -0.04)]
    for a in (0, 2.094, 4.189):
        d = Vector((math.sin(a), -math.cos(a), 0))
        t = Vector((-d.y, d.x, 0))
        add_mesh(
            "bolt",
            [d * 0.281 + t * x + Vector((0, 0, y - 0.10)) for x, y in z],
            [tuple(range(7))[::-1]],
            ITEM["mine"][1],
            0,
            1,
            e,
            0,
        )


def item_heavy_rocket():
    m, g = ITEM["heavy_rocket"]
    e = empty((0, 0, 0))
    lathe(
        [(-0.62, 0.13), (-0.58, 0.22), (-0.50, 0.24), (0.22, 0.24), (0.40, 0.20), (0.56, 0.12), (0.66, 0.03)],
        (0, 0, 0),
        (0, 0, 1),
        GUN_METAL,
        44,
        0,
        e,
        0.014,
    )
    lathe(
        [(0.23, 0.243), (0.41, 0.203), (0.57, 0.123), (0.67, 0.03), (0.69, 0.004)],
        (0, 0, 0),
        (0, 0, 1),
        m,
        44,
        0,
        e,
        0.010,
    )
    lathe([(-0.40, 0.245), (-0.28, 0.245)], (0, 0, 0), (0, 0, 1), m, 44, 0, e, 0)
    lathe([(-0.20, 0.245), (-0.16, 0.245)], (0, 0, 0), (0, 0, 1), WHITE, 44, 0, e, 0)
    fins(e, 0.24, -0.60, -0.14, 0.50, m)
    lathe([(-0.72, 0.19), (-0.62, 0.13)], (0, 0, 0), (0, 0, 1), STEEL, 32, 0, e, 0.012)
    lathe([(-0.725, 0.14), (-0.72, 0.13)], (0, 0, 0), (0, 0, 1), HOT, 32, 0, e, 0)
    for side in (-math.pi / 2, math.pi / 2):  # An angry face on both sides.
        for s in (-1, 1):
            a = side + s * 0.48
            d = Vector((math.cos(a), math.sin(a), 0))
            t = Vector((-d.y, d.x, 0))
            add_mesh(
                "eye",
                [
                    d * 0.230 + t * (s * k * 0.015) + Vector((0, 0, 0.33 + h))
                    for k, h in ((-3, -0.005), (3, 0.045), (2, -0.035), (-2.4, -0.05))
                ],
                [(0, 1, 2, 3)],
                PLAIN,
                0,
                1,
                e,
                0,
            )
        for i in range(7):
            a = side + (i - 3) * 0.24
            d = Vector((math.cos(a), math.sin(a), 0))
            t = Vector((-d.y, d.x, 0))
            add_mesh(
                "th",
                [
                    d * 0.249 + t * 0.028 + Vector((0, 0, 0.20)),
                    d * 0.249 - t * 0.028 + Vector((0, 0, 0.20)),
                    d * 0.251 + Vector((0, 0, 0.12)),
                ],
                [(0, 1, 2)],
                PLAIN,
                0,
                1,
                e,
                0,
            )


def item_pad():
    """The round plate below every item. The game colours its light."""
    p = empty((0, 0, 0))
    r = 1.5
    white = glowing("g_pad", "ffffff", 5)
    lathe(
        [(0, r), (0.07, r), (0.13, r - 0.14), (0.13, r - 0.46), (0.08, r - 0.50), (0.08, 0.05)],
        (0, 0, 0),
        (0, 0, 1),
        STEEL,
        64,
        0,
        p,
        0.02,
    )
    lathe(
        [(0.131, r - 0.17), (0.140, r - 0.17), (0.140, r - 0.36), (0.131, r - 0.36)],
        (0, 0, 0),
        (0, 0, 1),
        white,
        64,
        0,
        p,
        0,
        True,
    )
    lathe([(0.082, 0.55), (0.090, 0.55), (0.090, 0.46), (0.082, 0.46)], (0, 0, 0), (0, 0, 1), white, 40, 0, p, 0, True)
    for i in range(6):
        t = i * math.pi / 3
        block(p, (math.cos(t) * r, math.sin(t) * r, 0.07), (0.22, 0.34, 0.14), CRANE_PAINT, (0, 0, t), 0, 0.015)
        block(p, (math.cos(t) * 0.86, math.sin(t) * 0.86, 0.085), (0.5, 0.07, 0.02), GUN_METAL, (0, 0, t), 0, 0)


DOCKS = {
    "guard": guard,
    "quay": quay,
    "deck": deck,
    "gantry": gantry,
    "bridge": bridge,
    "shed_wall": shed_wall,
    "shed_gate": shed_gate,
    "shed_roof": shed_roof,
    "shed_truss": shed_truss,
    "tank": tank,
    "pipes": pipes,
    "truck": truck,
    "tug": tug,
    "ship": ship,
    "buoy": buoy,
    "fuel_drum": fuel_drum,
    "item_pad": item_pad,
    "ramp_big": lambda: ramp(0, 0, -math.pi / 2, 20, 12, 4.5),
    "ramp_jump": lambda: ramp(0, 0, -math.pi / 2, 14, 11, 3.4),
    "item_homing_missile": item_homing_missile,
    "item_mine": item_mine,
    "item_repair_kit": item_repair_kit,
    "item_turbo_cell": item_turbo_cell,
    "item_heavy_rocket": item_heavy_rocket,
}
