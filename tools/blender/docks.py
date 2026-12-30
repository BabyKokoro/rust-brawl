"""The ground of Sunset Docks: quay, crane deck, bridges, barriers and the shed.

X is right, Y is away and Z is up. In Godot the same point is (X, Z, -Y).
"""

import math

from kit import (
    BLACK,
    CONCRETE,
    CRANE_PAINT,
    DARK,
    GLASS,
    INK,
    LAMP,
    RED_LAMP,
    RUBBER,
    STEEL,
    WHITE,
    YELLOW,
    add_mesh,
    block,
    empty,
    lathe,
    paint,
    plain,
    rod,
    text,
)

SHED_PAINT = paint("shd", "2f8f8a", "9ff0e4", rust=0.8)
ROOF_PAINT = paint("rfp", "4a6f9a", "b4d8ff", rust=0.8)
SKYLIGHT = plain("skl", "9be9ff", 0.2)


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
