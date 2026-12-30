"""The items and their pad. Every model is centred on its own middle, so it turns straight above the pad."""

import math

from mathutils import Vector

from kit import (
    BLACK,
    BONE,
    CRANE_PAINT,
    CYAN_LAMP,
    HOT,
    RED,
    RED_LAMP,
    RUBBER,
    STEEL,
    WHITE,
    add_mesh,
    block,
    empty,
    glowing,
    lathe,
    paint,
    plain,
    rod,
)

GUN_METAL = paint("gnm", "3c3a5c", "8f8cc8", rust=0.2)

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
