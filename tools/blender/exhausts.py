"""The exhaust pipes of every car."""

import math

from mathutils import Vector

from kit import BLACK, BONE, DARK, HOT, METAL, add_mesh, lathe, paint, rod, tube


def exhaust(name):
    """The pipes that breathe the turbo flames. Returns every opening: place, direction and radius."""
    chrome = paint("exC", "8d97bd", "eef3ff")
    burnt = paint("exB", "5a55b4", "a7b6ff")
    gold = paint("exG", "c98a3c", "ffe0a0")
    openings = []

    def tip(at, way, r, length=0.34):
        """An open pipe end: flared, burnt blue and gold by the heat, with a dark throat."""
        at, way = Vector(at), Vector(way).normalized()
        L = length
        lathe([(-0.02, r), (L * 0.30, r * 1.03)], at, way, gold, 30, 0, None, 0.008)
        lathe([(L * 0.28, r * 1.03), (L * 0.62, r * 1.12)], at, way, burnt, 30, 0, None, 0.008)
        lathe(
            [
                (L * 0.60, r * 1.12),
                (L * 0.94, r * 1.28),
                (L, r * 1.30),
                (L, r * 1.10),
                (L * 0.45, r * 0.86),
                (L * 0.45, r * 0.80),
                (L * 0.58, r * 1.0),
            ],
            at,
            way,
            chrome,
            30,
            0,
            None,
            0.012,
            True,
        )
        lathe([(L * 0.40, r * 0.98), (L * 0.985, r * 1.12)], at, way, BLACK, 30, 0, None, 0)
        lathe([(L * 0.986, r * 0.62), (L * 0.990, r * 0.60)], at, way, HOT, 26, 0, None, 0)
        end = at + way * L
        openings.append(
            (
                [round(-end.y, 3), round(end.z, 3), round(-end.x, 3)],
                [round(-way.y, 3), round(way.z, 3), round(-way.x, 3)],
                round(r * 1.1, 3),
            )
        )

    def clamp(at, way, r):
        lathe(
            [(-0.022, r), (-0.022, r + 0.022), (0.022, r + 0.022), (0.022, r)], at, way, DARK, 26, 0, None, 0.006, True
        )

    if name == "talon":
        # Jet: two afterburners with steel petals, like the engines of a fighter plane.
        for s in (1, -1):
            y = s * 0.34
            tube([(-1.45, s * 0.30, 0.72), (-1.95, y, 0.74), (-2.16, y, 0.75)], 0.135, METAL, None)
            clamp((-1.72, s * 0.32, 0.73), (1, 0, 0), 0.135)
            lathe(
                [(-0.10, 0.150), (-0.08, 0.176), (0.10, 0.176), (0.12, 0.155)],
                (-2.06, y, 0.75),
                (1, 0, 0),
                chrome,
                34,
                0,
                None,
                0.010,
            )
            for i in range(8):
                a = 2 * math.pi * i / 8
                n = Vector((0, math.cos(a), math.sin(a)))
                rod(
                    None,
                    Vector((-2.06, y, 0.75)) + n * 0.172,
                    Vector((-2.06, y, 0.75)) + n * 0.190,
                    0.014,
                    DARK,
                    n=8,
                    ol=0,
                )
            tip((-2.18, y, 0.75), (-1, 0, 0.05), 0.142, 0.40)
            for i in range(9):
                a = 2 * math.pi * i / 9
                n = Vector((0, math.cos(a), math.sin(a)))
                side = Vector((0, -math.sin(a), math.cos(a))) * 0.052
                o = Vector((-2.30, y, 0.755)) + n * 0.170
                e = Vector((-2.64, y, 0.772)) + n * 0.158
                petal = [o - side, o + side, e + side * 0.62, e - side * 0.62]
                add_mesh(
                    "petal",
                    petal + [q + n * 0.022 for q in petal],
                    [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
                    chrome if i % 2 else burnt,
                    0.004,
                    1,
                    None,
                    0.006,
                )
    elif name == "ember":
        # Muscle car: one wide muffler and four fat tips below the bumper.
        lathe(
            [(-0.62, 0.06), (-0.60, 0.13), (0.60, 0.13), (0.62, 0.06)],
            (-2.10, 0, 0.47),
            (0, 1, 0),
            chrome,
            34,
            0.01,
            None,
            0.012,
        )
        for y in (-0.44, 0, 0.44):
            clamp((-2.10, y, 0.47), (0, 1, 0), 0.13)
        for s in (1, -1):
            tube([(-1.45, s * 0.52, 0.46), (-2.05, s * 0.52, 0.47)], 0.07, METAL, None)
            for y in (0.24, 0.50):
                tube([(-2.14, s * y, 0.47), (-2.34, s * y, 0.47), (-2.46, s * y, 0.49)], 0.088, chrome, None)
                clamp((-2.30, s * y, 0.47), (1, 0, 0), 0.088)
                tip((-2.46, s * y, 0.49), (-1, 0, 0.07), 0.098)
    elif name == "ironhorn":
        # Truck: tall stacks with heat shields, and two heavy pipes between the mud flaps.
        for s in (1, -1):
            lathe(
                [(0, 0.118), (0.02, 0.128), (0.78, 0.128), (0.80, 0.118), (0.80, 0.100), (0, 0.100)],
                (0.02, s * 1.088, 1.86),
                (0, s * 0.012, 1),
                chrome,
                30,
                0,
                None,
                0.010,
                True,
            )
            for i in range(5):
                for q in range(-1, 2):
                    a = q * 0.62
                    n = Vector((math.sin(a), s * math.cos(a), 0))
                    c = Vector((0.02, s * 1.088, 1.98 + i * 0.135)) + n * 0.127
                    rod(None, c, c + n * 0.006, 0.028, BLACK, n=12, ol=0)
            tip((-0.10, s * 1.13, 2.92), (-0.80, s * 0.12, 0.62), 0.108, 0.30)
            tube([(-1.30, s * 0.40, 0.56), (-2.20, s * 0.40, 0.52), (-2.42, s * 0.40, 0.52)], 0.105, METAL, None)
            lathe(
                [(-0.34, 0.10), (-0.32, 0.17), (0.32, 0.17), (0.34, 0.10)],
                (-1.98, s * 0.40, 0.54),
                (1, 0, 0),
                chrome,
                30,
                0.01,
                None,
                0.012,
            )
            for x in (-1.80, -2.16):
                clamp((x, s * 0.40, 0.535), (1, 0, 0), 0.17)
            tip((-2.42, s * 0.40, 0.52), (-1, 0, 0.10), 0.125, 0.38)
    else:
        # Buggy: two long megaphones that sweep up beside the tail.
        for s in (1, -1):
            path = [(-1.30, s * 0.24, 0.64), (-1.68, s * 0.30, 0.64), (-1.98, s * 0.38, 0.76), (-2.12, s * 0.42, 0.86)]
            tube(path, 0.078, chrome, None)
            clamp((-1.50, s * 0.27, 0.64), (1, -s * 0.16, 0), 0.078)
            clamp((-1.84, s * 0.345, 0.705), (1, -s * 0.25, -0.4), 0.078)
            for i in range(4):
                rod(
                    None,
                    (-1.36 + i * 0.07, s * (0.24 + i * 0.012), 0.66),
                    (-1.36 + i * 0.07, s * 0.30, 0.92),
                    0.030,
                    BONE,
                    n=12,
                    ol=0.004,
                )
            tip((-2.12, s * 0.42, 0.86), (-1, s * 0.16, 0.52), 0.092, 0.46)
    print(name, "exhaust openings in Godot axes", openings)
