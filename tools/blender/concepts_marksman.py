"""Concept models of the three Marksman ideas: TALON (chosen for v0.5.0), VOLTFIN and MIRAGE (kept for later).

They are not baked for the game yet.
Pictures: docs/images/concept-talon.jpg, concept-voltfin.jpg and concept-mirage.jpg.
"""

import math
import random

import bpy
from mathutils import Vector

from kit import (
    BLACK,
    BONE,
    CAR,
    CYAN_LAMP,
    DARK,
    GLASS,
    HOT,
    INK,
    METAL,
    TAIL,
    WHITE,
    add_mesh,
    add_panel,
    box,
    curved_tube,
    cylinder,
    frustum,
    glowing,
    lathe,
    loft,
    pack,
    paint,
    text,
    tube,
)
from cars import WHEELS, add_flares, cut_wheel_arches, wheel

P = math.pi


def set_wheels(r, tw, tr, rim):
    WHEELS.radius, WHEELS.width, WHEELS.track, WHEELS.rim = r, tw, tr, rim


def hub(x, m):
    for s in (1, -1):
        cylinder(
            (x, s * (WHEELS.track + WHEELS.width / 2 - 0.10), WHEELS.radius),
            (x, s * (WHEELS.track + WHEELS.width / 2 + 0.06), WHEELS.radius),
            0.12,
            METAL,
        )
        cylinder(
            (x, s * (WHEELS.track + WHEELS.width / 2 + 0.05), WHEELS.radius),
            (x, s * (WHEELS.track + WHEELS.width / 2 + 0.20), WHEELS.radius),
            0.07,
            m,
            0.004,
            n=14,
        )


def plate(pts, th, mat, ol=0.014, bev=0.01):
    """a flat plate from a polygon, with thickness along its normal"""
    pts = [Vector(p) for p in pts]
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized() * th / 2
    k = len(pts)
    return add_mesh(
        "pl",
        [p - n for p in pts] + [p + n for p in pts],
        [tuple(range(k))[::-1], tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)],
        mat,
        bev,
        2,
        CAR,
        ol,
    )


def talon():
    b = set(bpy.data.objects)
    body = paint("ta", "eee6d6", "ffffff", rust=0.35)
    navy = paint("tn", "2b3f7c", "7f9cf0")
    gold = paint("tg", "f4b126", "fff0a0")
    feath = paint("tf", "6a4030", "c99a72")
    eye = glowing("te", "ffd21a", 7)
    rail = glowing("tr", "ff4fa8", 6)
    # Low wedge body.
    set_wheels(0.60, 0.50, 1.02, gold)
    AXF, AXR = 1.42, -1.34
    box((0, 0, 0.62), (4.0, 1.2, 0.34), DARK, ol=0)
    shell = loft(
        [
            (-2.10, 0.62, 0.78, 0.60, 0.52, 0.80, 1.02),
            (-1.6, 0.84, 0.98, 0.74, 0.48, 0.80, 1.14),
            (-0.4, 0.86, 1.0, 0.74, 0.44, 0.76, 1.12),
            (0.8, 0.80, 0.96, 0.64, 0.44, 0.72, 1.00),
            (1.7, 0.62, 0.78, 0.42, 0.46, 0.68, 0.86),
            (2.15, 0.40, 0.50, 0.26, 0.48, 0.64, 0.76),
        ],
        body,
    )
    cut_wheel_arches(shell, AXF, 0.60)
    cut_wheel_arches(shell, AXR, 0.60)
    add_flares(AXF, navy, 12, 168, 0.11, 20)
    for s in (1, -1):
        wheel(AXF, s, math.radians(-14))
    hub(AXF, BONE)
    set_wheels(0.68, 0.60, 1.04, gold)
    add_flares(AXR, navy, 8, 172, 0.12, 20)
    for s in (1, -1):
        wheel(AXR, s, 0)
    hub(AXR, BONE)
    # Cockpit: a dark visor far back.
    w, r_, l_ = frustum(-1.15, 0.72, -0.92, -0.10, 0.66, 0.46, 1.06, 1.50, navy, 0.05)
    add_panel(w, GLASS, (0.06, 0.94, 0.10, 0.92))
    add_panel(r_, GLASS, (0.12, 0.86, 0.18, 0.84))
    add_panel(l_, GLASS, (0.14, 0.88, 0.18, 0.84))
    for v in (0.40, 0.68):
        add_panel(w, METAL, (0.03, 0.97, v, v + 0.06), 0.014, 0.03, ol=0.008)
    # Eagle head: brow, eyes, hooked beak.
    add_mesh(
        "beak",
        [
            (2.00, -0.34, 0.92),
            (2.00, 0.34, 0.92),
            (2.00, 0.36, 0.60),
            (2.00, -0.36, 0.60),
            (2.52, -0.20, 0.88),
            (2.52, 0.20, 0.88),
            (2.52, 0.20, 0.56),
            (2.52, -0.20, 0.56),
            (2.84, -0.09, 0.70),
            (2.84, 0.09, 0.70),
            (2.80, 0.07, 0.42),
            (2.80, -0.07, 0.42),
            (2.88, 0, 0.22),
        ],
        [
            (0, 1, 5, 4),
            (1, 2, 6, 5),
            (2, 3, 7, 6),
            (3, 0, 4, 7),
            (4, 5, 9, 8),
            (5, 6, 10, 9),
            (6, 7, 11, 10),
            (7, 4, 8, 11),
            (8, 9, 12),
            (9, 10, 12),
            (10, 11, 12),
            (11, 8, 12),
            (0, 3, 2, 1),
        ],
        gold,
        0.02,
        3,
        CAR,
        0.018,
    )
    add_mesh(
        "jaw",
        [
            (1.98, -0.30, 0.52),
            (1.98, 0.30, 0.52),
            (1.98, 0.26, 0.38),
            (1.98, -0.26, 0.38),
            (2.56, -0.10, 0.44),
            (2.56, 0.10, 0.44),
            (2.56, 0.08, 0.36),
            (2.56, -0.08, 0.36),
        ],
        [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (0, 3, 2, 1)],
        feath,
        0.015,
        2,
    )
    for s in (1, -1):
        plate([(2.34, s * 0.215, 0.80), (2.46, s * 0.200, 0.81), (2.42, s * 0.205, 0.77)], 0.02, BLACK, 0, 0)
        # Slanted headlight eyes below angry brows.
        q = [(2.05, s * 0.40, 0.74), (1.96, s * 0.70, 0.84), (1.88, s * 0.74, 0.72), (2.02, s * 0.46, 0.64)]
        plate([(x + 0.035, y, z) for x, y, z in q], 0.03, BLACK, 0.012)
        plate([(x * 0.97 + 0.105, y * 0.92 + s * 0.045, z * 0.90 + 0.074) for x, y, z in q], 0.03, eye, 0, 0.004)
        plate(
            [(2.20, s * 0.28, 0.90), (1.86, s * 0.84, 1.04), (1.66, s * 0.84, 1.06), (1.92, s * 0.28, 0.97)],
            0.07,
            gold,
            0.014,
        )
        # Crest feathers over the brow.
        for i in range(4):
            plate(
                [
                    (1.62 - i * 0.20, s * (0.52 + 0.05 * i), 1.00 + 0.03 * i),
                    (1.40 - i * 0.20, s * (0.66 + 0.05 * i), 1.00 + 0.03 * i),
                    (1.06 - i * 0.20, s * (0.76 + 0.05 * i), 1.16 + 0.045 * i),
                ],
                0.035,
                feath if i % 2 else body,
                0.010,
            )
        # Talons on the front corners.
        tube([(1.70, s * 0.60, 0.46), (2.18, s * 0.84, 0.40)], 0.06, DARK)
        lathe([(-0.09, 0.09), (-0.05, 0.13), (0.05, 0.13), (0.09, 0.09)], (2.18, s * 0.84, 0.40), (0, 1, 0), METAL, 22)
        for i in (-1, 0, 1):
            curved_tube(
                [
                    (2.20, s * (0.84 + i * 0.11), 0.42),
                    (2.42, s * (0.86 + i * 0.17), 0.46),
                    (2.60, s * (0.87 + i * 0.20), 0.36),
                    (2.66, s * (0.87 + i * 0.20), 0.18),
                ],
                [0.075, 0.065, 0.042, 0.004],
                BONE,
            )
        # Wings: seven steel feathers each side.
        root = Vector((-1.10, s * 0.66, 1.16))
        tube([tuple(root), (-1.28, s * 0.98, 1.36)], 0.09, METAL)
        lathe(
            [(-0.08, 0.13), (-0.04, 0.17), (0.04, 0.17), (0.08, 0.13)], (-1.30, s * 0.98, 1.36), (0, 1, 0.4), gold, 28
        )
        for i in range(7):
            t = i / 6
            a = math.radians(6 + 80 * t)
            A_ = Vector((-1, s * 0.16, 0.05))
            B_ = Vector((-0.30, s * 0.58, 0.76))
            d = (A_ * math.cos(a) + B_ * math.sin(a)).normalized()
            up = (B_ * math.cos(a) - A_ * math.sin(a)).normalized() * 0.165
            o = Vector((-1.30, s * 0.98, 1.36)) + d * 0.10 + d.cross(up).normalized() * 0.03 * i * s
            L = 1.10 + 0.45 * math.sin(P * (0.15 + 0.55 * t))
            plate(
                [o - up, o + d * L * 0.72 - up * 1.15, o + d * L + up * 0.1, o + d * L * 0.78 + up * 0.95, o + up],
                0.035,
                (navy if i < 2 else feath if i % 2 else body),
                0.012,
            )
            plate(
                [o + d * L * 0.74 - up * 1.05, o + d * L * 0.985 + up * 0.05, o + d * L * 0.80 + up * 0.85],
                0.042,
                gold,
                0,
                0.003,
            )
            cylinder(
                o + d * 0.10 + Vector((0.0, s * -0.02, 0)) - up * 0.0,
                o + d * 0.10 + Vector((0.03, 0, 0.05)),
                0.03,
                BONE,
                n=10,
                ol=0,
            )
        # Intakes, side numbers, exhausts.
        box((-0.30, s * 0.985, 0.80), (0.80, 0.05, 0.24), navy, bevel=0.012)
        for i in range(4):
            box((-0.56 + i * 0.17, s * 1.015, 0.80), (0.05, 0.03, 0.17), DARK, (0, 0.4, 0), 0.004, ol=0)
        text("21", (0.52, s * 0.955, 0.80), 0.30, INK, (P / 2 + 0.05, 0, 0 if s < 0 else P), CAR)
        tube([(-1.95, s * 0.30, 0.66), (-2.34, s * 0.32, 0.70)], 0.095, METAL)
        cylinder((-2.33, s * 0.32, 0.70), (-2.35, s * 0.32, 0.70), 0.07, HOT, ol=0)
        box((-2.12, s * 0.60, 0.92), (0.06, 0.34, 0.09), TAIL, (0, 0, 0), 0.01, ol=0.01)
    # Tail feathers.
    for i in range(5):
        a = (i - 2) * 0.34
        plate(
            [
                (-2.02, math.sin(a) * 0.10 - 0.07, 1.04),
                (-2.02, math.sin(a) * 0.10 + 0.07, 1.04),
                (-2.66, math.sin(a) * 0.86 + 0.11, 1.12),
                (-2.80, math.sin(a) * 0.90, 1.13),
                (-2.66, math.sin(a) * 0.86 - 0.11, 1.12),
            ],
            0.04,
            (feath, body, navy, body, feath)[i],
            0.012,
        )
    # Railgun on the roof.
    lathe([(0, 0.30), (0.14, 0.27), (0.16, 0.18)], (-0.52, 0, 1.48), (0, 0, 1), METAL, 36)
    box((-0.62, 0, 1.80), (0.86, 0.36, 0.30), navy, bevel=0.03, taper=0.86)
    box((-1.02, 0, 1.80), (0.20, 0.30, 0.22), METAL)
    for s in (1, -1):
        box((0.92, s * 0.105, 1.80), (2.50, 0.075, 0.20), METAL, bevel=0.012)
        box((0.92, s * 0.060, 1.80), (2.46, 0.012, 0.07), rail, bevel=0, ol=0)
        for i in range(6):
            box((-0.02 + i * 0.34, s * 0.155, 1.80), (0.07, 0.05, 0.27), gold, bevel=0.008, ol=0.008)
        box((2.10, s * 0.13, 1.80), (0.24, 0.10, 0.28), navy, bevel=0.015)
    for i in range(3):
        lathe(
            [(-0.05, 0.20), (-0.05, 0.245), (0.05, 0.245), (0.05, 0.20)],
            (0.28 + i * 0.55, 0, 1.80),
            (1, 0, 0),
            DARK,
            32,
            0,
            CAR,
            0.010,
            True,
        )
    cylinder((-0.70, 0, 2.04), (-0.10, 0, 2.04), 0.075, DARK)
    cylinder((-0.10, 0, 2.04), (-0.08, 0, 2.04), 0.06, CYAN_LAMP, ol=0)
    box((-0.45, 0, 1.97), (0.20, 0.06, 0.08), METAL)
    for i in range(3):
        text("TALON", (-2.14, 0, 0.92), 0.13, INK, (P / 2, 0, -P / 2), CAR) if i == 0 else None
    return pack(b, "TALON")


def voltfin():
    b = set(bpy.data.objects)
    body = paint("va", "147a86", "7ff2ff", rust=0.4)
    belly = paint("vb", "e8d44a", "fff7b0", rust=0.4)
    dk = paint("vd", "23325e", "7c96e0")
    el = glowing("ve", "7dfff0", 7)
    fin = glowing("vf", "1fa9b8", 0.55)
    eye = glowing("vy", "f6ff5a", 8)
    set_wheels(0.54, 0.48, 0.98, belly)
    XS = (1.62, -0.55, -1.66)
    box((-0.1, 0, 0.60), (4.8, 1.1, 0.30), DARK, ol=0)
    # A long low body that narrows to the tail.
    shell = loft(
        [
            (-2.95, 0.10, 0.16, 0.08, 0.62, 0.80, 0.98),
            (-2.35, 0.40, 0.52, 0.32, 0.52, 0.78, 1.06),
            (-1.6, 0.70, 0.88, 0.56, 0.48, 0.76, 1.14),
            (-0.5, 0.78, 0.96, 0.62, 0.46, 0.76, 1.18),
            (0.6, 0.76, 0.94, 0.62, 0.46, 0.76, 1.16),
            (1.5, 0.80, 0.98, 0.66, 0.46, 0.78, 1.10),
            (2.15, 0.76, 0.92, 0.58, 0.50, 0.80, 1.02),
            (2.45, 0.62, 0.76, 0.44, 0.56, 0.80, 0.94),
        ],
        body,
    )
    for x in XS:
        cut_wheel_arches(shell, x, 0.60)
    for x in XS:
        add_flares(x, dk, 18, 162, 0.10, 18)
        for s in (1, -1):
            wheel(x, s, math.radians(-13) if x > 1 else 0)
    hub(-0.55, belly)
    # Jaws: glowing throat, teeth above and below.
    add_mesh(
        "lip",
        [
            (2.36, -0.80, 0.76),
            (2.36, 0.80, 0.76),
            (2.74, 0.52, 0.70),
            (2.86, 0, 0.68),
            (2.74, -0.52, 0.70),
            (2.30, -0.72, 0.98),
            (2.30, 0.72, 0.98),
            (2.62, 0.46, 0.90),
            (2.72, 0, 0.88),
            (2.62, -0.46, 0.90),
        ],
        [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4), (4, 9, 5, 0), (0, 5, 6, 1)],
        body,
        0.03,
        3,
    )
    add_mesh(
        "jaw",
        [
            (2.20, -0.76, 0.44),
            (2.20, 0.76, 0.44),
            (2.70, 0.50, 0.36),
            (2.84, 0, 0.34),
            (2.70, -0.50, 0.36),
            (2.20, -0.70, 0.26),
            (2.20, 0.70, 0.26),
            (2.60, 0.44, 0.22),
            (2.72, 0, 0.20),
            (2.60, -0.44, 0.22),
        ],
        [(0, 1, 2, 3, 4)[::-1], (9, 8, 7, 6, 5), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4), (4, 9, 5, 0), (0, 5, 6, 1)],
        belly,
        0.03,
        3,
    )
    box((2.22, 0, 0.58), (0.10, 1.30, 0.34), BLACK, bevel=0.01, ol=0)
    lathe([(0, 0.16), (0.10, 0.13), (0.14, 0.06)], (2.24, 0, 0.58), (1, 0, 0), el, 28, 0, CAR, 0)
    for i in range(9):
        t = (i - 4) / 4
        x = 2.80 - 0.42 * abs(t) ** 1.7
        y = t * 0.72
        cylinder((x - 0.03, y, 0.70), (x + 0.03, y, 0.50 + 0.02 * (i % 2)), 0.052, BONE, 0.004, n=12)
        if i < 8:
            y2 = y + 0.09
            cylinder((x - 0.05, y2, 0.38), (x, y2, 0.54), 0.045, BONE, 0.004, n=12)
    for s in (1, -1):
        lathe([(-0.05, 0.15), (0.03, 0.15), (0.07, 0.11)], (2.26, s * 0.56, 1.04), (0.75, s * 0.45, 0.35), dk, 28)
        lathe(
            [(0, 0.105), (0.05, 0.09), (0.08, 0.04)],
            (2.295, s * 0.585, 1.06),
            (0.75, s * 0.45, 0.35),
            eye,
            24,
            0,
            CAR,
            0,
        )
        # Gills that glow.
        for i in range(4):
            box((0.98 - i * 0.17, s * 0.955, 0.82), (0.05, 0.05, 0.30), el, (0, 0.45, 0), 0.004, ol=0)
            box((1.04 - i * 0.17, s * 0.965, 0.82), (0.06, 0.05, 0.36), dk, (0, 0.45, 0), 0.008, ol=0.008)
        # Side stripe and spots.
        for i in range(7):
            lathe(
                [(0, 0.05 + 0.012 * (i % 3)), (0.012, 0.045)],
                (-0.20 - i * 0.30, s * (0.915 - 0.004 * i - 0.028 * max(0, i - 3)), 0.98),
                (0, s, 0.45),
                belly,
                18,
                0,
                CAR,
                0,
            )
        text("88", (0.22, s * 0.955, 0.80), 0.28, WHITE, (P / 2, 0, 0 if s < 0 else P), CAR)
        # Pectoral fins.
        plate(
            [(0.30, s * 0.94, 0.62), (-0.10, s * 0.94, 0.60), (-0.62, s * 1.52, 0.52), (-0.18, s * 1.44, 0.55)],
            0.045,
            dk,
            0.012,
        )
        for k in range(3):
            cylinder(
                (0.18 - k * 0.12, s * 0.96, 0.62), (-0.24 - k * 0.14, s * (1.42 + 0.03 * k), 0.56), 0.02, el, n=8, ol=0
            )
        # Coils on the back.
        c = Vector((-1.62, s * 0.38, 1.12))
        cylinder(c, c + Vector((-0.10, s * 0.05, 0.18)), 0.13, METAL)
        d = Vector((-0.16, s * 0.10, 1)).normalized()
        for i in range(6):
            lathe(
                [(-0.03, 0.075), (-0.03, 0.125 - 0.006 * i), (0.03, 0.125 - 0.006 * i), (0.03, 0.075)],
                c + d * (0.22 + i * 0.085),
                d,
                (belly if i % 2 else METAL),
                24,
                0,
                CAR,
                0.008,
                True,
            )
        cylinder(c + d * 0.1, c + d * 0.80, 0.07, DARK)
        lathe([(-0.13, 0.02), (-0.10, 0.09), (0, 0.14), (0.10, 0.09), (0.13, 0.02)], c + d * 0.90, d, el, 28, 0, CAR, 0)
        tube([(-2.2, s * 0.30, 0.60), (-2.62, s * 0.34, 0.62)], 0.085, METAL)
        cylinder((-2.61, s * 0.34, 0.62), (-2.63, s * 0.34, 0.62), 0.062, HOT, ol=0)
    # Cabin: one long bubble.
    w, r_, l_ = frustum(-0.85, 1.30, -0.45, 0.55, 0.58, 0.38, 1.12, 1.54, dk, 0.06)
    add_panel(w, GLASS, (0.05, 0.95, 0.08, 0.94))
    add_panel(r_, GLASS, (0.12, 0.88, 0.16, 0.84))
    add_panel(l_, GLASS, (0.12, 0.88, 0.16, 0.84))
    # Dorsal fin from the cabin to the tail.
    N_ = 11
    top = []
    base = []
    for i in range(N_):
        t = i / (N_ - 1)
        x = -0.55 - 2.55 * t
        h = (0.62 * math.sin(P * (0.16 + 0.80 * t)) + 0.12) * (1 + 0.10 * (i % 2))
        base.append((x, 0, 1.48 - 0.55 * t**1.3))
        top.append((x - 0.34, 0, 1.48 - 0.55 * t**1.3 + h))
    for i in range(N_ - 1):
        add_mesh(
            "fin",
            [(p[0], s_ * 0.018, p[2]) for s_ in (-1, 1) for p in (base[i], base[i + 1], top[i + 1], top[i])],
            [(0, 1, 2, 3), (7, 6, 5, 4), (3, 2, 6, 7)],
            fin,
            0,
            1,
            CAR,
            0,
        )
    for i in range(N_):
        cylinder(base[i], top[i], 0.045, dk, 0.016, n=12)
        cylinder(top[i], (top[i][0] - 0.05, 0, top[i][2] + 0.09), 0.03, el, 0.004, n=10, ol=0)
    # Arc cannon in the nose.
    lathe([(0, 0.24), (0.10, 0.22), (0.12, 0.14)], (1.62, 0, 1.06), (0, 0, 1), METAL, 32)
    box((1.62, 0, 1.28), (0.46, 0.34, 0.22), belly, bevel=0.03, taper=0.86)
    for s in (1, -1):
        curved_tube(
            [(1.80, s * 0.13, 1.30), (2.10, s * 0.20, 1.32), (2.36, s * 0.17, 1.32), (2.50, s * 0.08, 1.31)],
            [0.045, 0.045, 0.035, 0.02],
            METAL,
        )
    for i in range(4):
        lathe(
            [(-0.025, 0.05), (-0.025, 0.10), (0.025, 0.10), (0.025, 0.05)],
            (1.90 + i * 0.09, 0, 1.30),
            (1, 0, 0),
            (METAL, belly)[i % 2],
            22,
            0,
            CAR,
            0.006,
            True,
        )
    cylinder((1.8, 0, 1.30), (2.24, 0, 1.30), 0.05, DARK)
    lathe(
        [(-0.09, 0.02), (-0.06, 0.075), (0, 0.095), (0.06, 0.075), (0.09, 0.02)],
        (2.40, 0, 1.31),
        (1, 0, 0),
        el,
        24,
        0,
        CAR,
        0,
    )

    # Small lightning between the coils.
    def bolt(a, b_, seed, r=0.018):
        rr = random.Random(seed)
        a, b_ = Vector(a), Vector(b_)
        pts = [
            a
            + (b_ - a) * (i / 7)
            + Vector((rr.uniform(-0.09, 0.09), rr.uniform(-0.05, 0.05), rr.uniform(-0.09, 0.09)))
            * (0 if i in (0, 7) else 1)
            for i in range(8)
        ]
        for p, q in zip(pts, pts[1:]):
            cylinder(p, q, r, el, n=6, bevel=0, ol=0)

    bolt((-1.77, -0.47, 2.00), (-1.77, 0.47, 2.00), 3)
    bolt((-1.77, 0.47, 2.00), (-2.05, 0.05, 1.80), 5, 0.012)
    bolt((2.40, 0, 1.31), (2.50, 0.17, 1.30), 8, 0.010)
    text("VOLTFIN", (-2.62, 0, 0.86), 0.10, WHITE, (P / 2, 0, -P / 2), CAR)
    return pack(b, "VOLTFIN")


def mirage():
    b = set(bpy.data.objects)
    g1 = paint("ma", "2fa866", "b6ffb0")
    g2 = paint("mb", "f0862c", "ffd79a")
    g3 = paint("mc", "d8408c", "ffb3dc")
    sand = paint("md", "d9b36a", "fff0c0")
    dk = paint("me", "3a2f57", "9384d0")
    eye = glowing("my", "ffcf33", 4)
    lens = glowing("ml", "ff3b6b", 6)
    set_wheels(0.70, 0.52, 1.06, sand)
    AX = 1.40
    box((0, 0, 0.88), (4.0, 1.1, 0.30), DARK, ol=0)
    cab = loft(
        [
            (-2.10, 0.72, 0.90, 0.74, 0.80, 1.12, 1.44),
            (-1.5, 0.80, 1.0, 0.82, 0.74, 1.10, 1.50),
            (-0.2, 0.82, 1.02, 0.82, 0.72, 1.08, 1.46),
            (1.1, 0.78, 0.98, 0.74, 0.74, 1.06, 1.36),
            (1.95, 0.62, 0.80, 0.54, 0.82, 1.04, 1.24),
            (2.30, 0.42, 0.56, 0.34, 0.88, 1.04, 1.14),
        ],
        g1,
    )
    cut_wheel_arches(cab, AX, 0.62)
    cut_wheel_arches(cab, -AX, 0.62)
    for x in (AX, -AX):
        add_flares(x, (g2 if x > 0 else g3), 10, 170, 0.12, 18)
        for s in (1, -1):
            wheel(x, s, math.radians(-14) if x > 0 else 0)
    hub(AX, sand)
    hub(-AX, sand)
    # Suspension that shows how high it stands.
    for x in (AX, -AX):
        for s in (1, -1):
            tube([(x + 0.10, s * 0.44, 0.62), (x, s * 0.86, 0.70)], 0.05, METAL)
            cylinder((x - 0.12, s * 0.52, 1.02), (x - 0.12, s * 0.78, 0.66), 0.075, g2)
    # Cabin.
    w, r_, l_ = frustum(-1.35, 0.92, -1.05, 0.18, 0.80, 0.60, 1.42, 2.06, g1, 0.06)
    add_panel(w, GLASS, (0.07, 0.93, 0.12, 0.90))
    add_panel(r_, GLASS, (0.44, 0.90, 0.18, 0.84))
    add_panel(l_, GLASS, (0.10, 0.56, 0.18, 0.84))
    # Scales that change colour from nose to tail.
    rr = random.Random(4)
    fade = [g2, g2, g1, g1, g3, g3]
    for s in (1, -1):
        for i in range(12):
            for j in range(2):
                x = 0.62 - i * 0.185 - (j % 2) * 0.09
                m = fade[min(5, max(0, int(i / 2.2 + rr.uniform(-0.8, 0.8))))]
                if abs(x + AX) < 0.86:
                    continue
                lathe(
                    [(0, 0.115), (0.03, 0.10)],
                    (x, s * (1.005 - 0.03 * abs(j - 0.5)), 0.98 + j * 0.17),
                    (0, s, 0.10 if j else -0.12),
                    m,
                    6,
                    0,
                    CAR,
                    0.008,
                )
        # Ball turret eyes: they look in different directions.
        look = Vector((0.86, s * 0.30, 0.18)) if s > 0 else Vector((0.55, s * 0.80, 0.05))
        c = Vector((1.72, s * 0.56, 1.40))
        look.normalize()
        lathe(
            [(-0.24, 0.05), (-0.20, 0.17), (-0.10, 0.255), (0.02, 0.27), (0.12, 0.235), (0.20, 0.16)], c, look, g1, 40
        )
        lathe([(0.10, 0.245), (0.14, 0.245), (0.20, 0.17), (0.16, 0.17)], c, look, g2, 40, 0, CAR, 0.006, True)
        lathe([(0.19, 0.155), (0.235, 0.12), (0.25, 0.05)], c, look, eye, 28, 0, CAR, 0)
        lathe([(0.245, 0.055), (0.262, 0.035)], c, look, BLACK, 20, 0, CAR, 0)
        cylinder((1.60, s * 0.52, 1.16), (1.70, s * 0.55, 1.28), 0.16, dk)
        text("13", (0.02, s * 1.045, 0.80), 0.01, WHITE, (P / 2, 0, 0), CAR)
        # Rock sliders, jerry can, spare smoke pots.
        tube([(0.62, s * 1.06, 0.66), (-0.62, s * 1.06, 0.66)], 0.065, METAL)
        for i in range(3):
            c0 = Vector((-1.16 - 0.21 * i, s * 0.86, 1.56))
            cylinder(c0, c0 + Vector((-0.05, s * 0.17, 0.27)), 0.085, dk)
            cylinder(
                c0 + Vector((-0.05, s * 0.17, 0.27)),
                c0 + Vector((-0.053, s * 0.18, 0.285)),
                0.062,
                HOT if i == 9 else g3,
                ol=0,
            )
        tube([(-1.95, s * 0.40, 0.86), (-2.36, s * 0.46, 0.90)], 0.085, METAL)
        cylinder((-2.35, s * 0.46, 0.90), (-2.37, s * 0.46, 0.90), 0.062, HOT, ol=0)
        box((-2.12, s * 0.66, 1.22), (0.06, 0.24, 0.14), TAIL, bevel=0.01)
        # Mouth line and nostrils.
        curved_tube(
            [(2.34, s * 0.02, 0.93), (2.24, s * 0.38, 0.94), (2.00, s * 0.68, 0.98), (1.76, s * 0.82, 1.03)],
            [0.028] * 4,
            BLACK,
            n=10,
            ol=0,
        )
        cylinder((2.27, s * 0.14, 1.10), (2.30, s * 0.15, 1.115), 0.035, BLACK, ol=0)
        box((2.10, s * 0.60, 0.72), (0.34, 0.10, 0.12), METAL)
    # Crest along the roof.
    for i in range(8):
        x = 0.02 - i * 0.21
        h = 0.13 + 0.17 * math.sin(P * (i + 1) / 9)
        plate(
            [(x + 0.11, 0, 2.04), (x - 0.11, 0, 2.04), (x - 0.17, 0, 2.06 + h)], 0.07, fade[min(5, i * 6 // 8)], 0.010
        )
    # Tongue winch.
    cylinder((2.20, -0.26, 0.72), (2.20, 0.26, 0.72), 0.12, dk)
    curved_tube([(2.26, 0, 0.76), (2.55, 0, 0.80), (2.78, 0, 0.70), (2.95, 0, 0.74)], [0.055, 0.05, 0.05, 0.06], g3)
    lathe([(-0.09, 0.03), (-0.05, 0.10), (0.05, 0.11), (0.09, 0.05)], (3.0, 0, 0.76), (1, 0, 0.2), g3, 24)
    box((2.22, 0, 0.60), (0.12, 1.3, 0.10), METAL)
    # Curled tail.
    pts = []
    rs = []
    pts += [Vector((-1.95, 0, 1.28)), Vector((-2.35, 0, 1.36))]
    rs += [0.24, 0.215]
    for i in range(26):
        t = i / 25
        a = -P / 2 + t * P * 2 * 1.42
        r = 0.62 * (1 - t) ** 0.8 + 0.10
        pts.append(Vector((-2.62 - math.cos(a) * r, 0, 2.02 + math.sin(a) * r)))
        rs.append(0.20 * (1 - t) + 0.055)
    curved_tube(pts, rs, g3, n=20)
    for i in range(2, 24, 3):
        p = pts[i]
        q = (p - Vector((-2.62, 0, 2.02))).normalized()
        d = (pts[i + 1] - pts[i - 1]).normalized()
        lathe(
            [(-0.035, rs[i] + 0.004), (-0.035, rs[i] + 0.026), (0.035, rs[i] + 0.026), (0.035, rs[i] + 0.004)],
            p,
            d,
            (g2 if i % 2 else sand),
            22,
            0,
            CAR,
            0.006,
            True,
        )
    # Sniper rifle on the roof, beside the crest.
    y = -0.30
    lathe([(0, 0.22), (0.10, 0.20), (0.12, 0.12)], (-0.45, y, 2.04), (0, 0, 1), METAL, 30)
    box((-0.55, y, 2.26), (0.80, 0.20, 0.22), dk, bevel=0.025, taper=0.9)
    cylinder((-0.15, y, 2.27), (2.30, y, 2.27), 0.055, METAL, 0.042)
    cylinder((-0.15, y, 2.27), (0.62, y, 2.27), 0.082, DARK)
    for i in range(6):
        lathe(
            [(-0.014, 0.082), (-0.014, 0.102), (0.014, 0.102), (0.014, 0.082)],
            (-0.02 + i * 0.11, y, 2.27),
            (1, 0, 0),
            METAL,
            20,
            0,
            CAR,
            0,
            True,
        )
    box((2.40, y, 2.27), (0.30, 0.15, 0.15), dk, bevel=0.02)
    for i in (-0.07, 0.06):
        box((2.40 + i, y, 2.27), (0.05, 0.17, 0.06), BLACK, bevel=0, ol=0)
    cylinder((-0.80, y, 2.50), (-0.10, y, 2.50), 0.08, dk)
    cylinder((-0.12, y, 2.50), (0.02, y, 2.50), 0.11, dk)
    cylinder((0.02, y, 2.50), (0.035, y, 2.50), 0.09, lens, ol=0)
    box((-0.42, y, 2.41), (0.24, 0.06, 0.10), METAL)
    box((-0.98, y, 2.24), (0.16, 0.14, 0.26), METAL)
    # Camouflage net and spare wheel on the back.
    cylinder((-1.72, 0.26, 1.56), (-1.72, -0.62, 1.56), 0.15, sand)
    for q in (0.0, -0.38):
        lathe(
            [(-0.03, 0.152), (-0.03, 0.172), (0.03, 0.172), (0.03, 0.152)],
            (-1.72, q, 1.56),
            (0, 1, 0),
            dk,
            20,
            0,
            CAR,
            0,
            True,
        )
    text("MIRAGE", (-2.125, 0, 1.20), 0.15, WHITE, (P / 2, 0, -P / 2), CAR)
    return pack(b, "MIRAGE")
