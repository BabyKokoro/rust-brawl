"""STINGER, the scorpion with a tail that moves on its own."""

import math

import bpy
from mathutils import Vector

from car_parts import WHEELS, add_flares, name_plate, side_number, wheel
from kit import (
    BLACK,
    BONE,
    CAR,
    DARK,
    GLASS,
    HEAD,
    LAMP,
    METAL,
    RED,
    RUBBER,
    STEEL,
    TAIL,
    YELLOW,
    add_panel,
    block,
    box,
    curved_tube,
    cylinder,
    frustum,
    glowing,
    lathe,
    loft,
    pack,
    paint,
    rod,
    tube,
)

TAIL_PARTS = set()  # The tail of STINGER moves on its own in the game.


def stinger_shape():
    """The scorpion buggy, before its details."""
    b = set(bpy.data.objects)
    body = paint("sg", "8fc31f", "e6ff8a")
    acc = paint("sgA", "39305e", "8d7fd6")
    el = glowing("el", "5ff0ff", 3.2)
    keep = WHEELS.rim
    WHEELS.rim = body
    loft(
        [
            (-1.35, 0.34, 0.48, 0.38, 0.50, 0.72, 0.98),
            (-0.9, 0.40, 0.56, 0.46, 0.42, 0.72, 1.08),
            (0.35, 0.40, 0.56, 0.46, 0.40, 0.68, 1.02),
            (1.35, 0.28, 0.38, 0.28, 0.40, 0.58, 0.78),
            (1.86, 0.16, 0.22, 0.14, 0.44, 0.54, 0.62),
        ],
        body,
    )
    w, r_, l_ = frustum(-0.72, 0.62, -0.48, 0.12, 0.44, 0.32, 1.0, 1.42, acc, 0.05)
    add_panel(w, GLASS, (0.08, 0.92, 0.12, 0.90))
    add_panel(r_, GLASS, (0.14, 0.88, 0.18, 0.84))
    add_panel(l_, GLASS, (0.12, 0.86, 0.18, 0.84))
    WHEELS.radius, WHEELS.width, WHEELS.track = 0.60, 0.52, 1.0
    for s in (1, -1):
        wheel(-1.18, s, 0)
    add_flares(-1.18, acc, 30, 150, 0.08, 14)
    WHEELS.radius, WHEELS.width, WHEELS.track = 0.46, 0.34, 0.94
    for s in (1, -1):
        wheel(1.38, s, math.radians(-16))
    add_flares(1.38, acc, 30, 150, 0.07, 12)
    for s in (1, -1):
        for z, d in ((0.46, 0), (0.66, 0.12)):
            tube([(1.25 - d, s * 0.28, z), (1.38, s * 0.80, z)], 0.034, METAL)
            tube([(-1.0 + d, s * 0.42, z + 0.08), (-1.18, s * 0.78, z + 0.08)], 0.045, METAL)
        # Outer frame.
        tube(
            [
                (1.0, s * 0.34, 0.86),
                (0.30, s * 0.60, 1.16),
                (-0.05, s * 0.44, 1.56),
                (-0.62, s * 0.44, 1.56),
                (-1.25, s * 0.52, 1.04),
            ],
            0.036,
            acc,
        )
        tube(
            [(0.30, s * 0.60, 1.16), (0.25, s * 0.66, 0.62), (-0.62, s * 0.66, 0.62), (-0.62, s * 0.44, 1.56)],
            0.036,
            acc,
        )
        # Front claws.
        curved_tube(
            [
                (1.62, s * 0.20, 0.52),
                (1.86, s * 0.48, 0.50),
                (2.20, s * 0.58, 0.50),
                (2.46, s * 0.46, 0.50),
                (2.62, s * 0.22, 0.50),
            ],
            [0.08, 0.11, 0.10, 0.065, 0.005],
            body,
        )
        curved_tube(
            [(2.02, s * 0.50, 0.50), (2.24, s * 0.34, 0.50), (2.40, s * 0.16, 0.50)], [0.05, 0.045, 0.004], BONE
        )
        cylinder((1.50, s * 0.24, 0.72), (1.62, s * 0.25, 0.70), 0.085, METAL)
        cylinder((1.61, s * 0.25, 0.70), (1.635, s * 0.25, 0.70), 0.066, HEAD, ol=0)
        box((-0.10, s * 0.585, 0.72), (0.70, 0.05, 0.20), METAL, bevel=0.012)
        box((-0.10, s * 0.615, 0.72), (0.56, 0.01, 0.05), el, bevel=0, ol=0)
        tube([(-1.2, s * 0.22, 0.70), (-1.70, s * 0.26, 0.72), (-1.95, s * 0.28, 0.90)], 0.06, METAL)
    tube([(-0.05, -0.44, 1.56), (-0.05, 0.44, 1.56)], 0.036, acc)
    tube([(-0.62, -0.44, 1.56), (-0.62, 0.44, 1.56)], 0.036, acc)
    box((-1.35, 0, 1.0), (0.55, 0.56, 0.36), METAL, bevel=0.02)
    for s in (1, -1):
        for i in range(3):
            cylinder((-1.52 + i * 0.16, s * 0.24, 1.08), (-1.52 + i * 0.16, s * 0.40, 1.26), 0.045, BONE, n=14)
    _tail = set(bpy.data.objects)
    P = [(-1.50, 1.20), (-1.88, 1.50), (-2.02, 1.92), (-1.88, 2.32), (-1.52, 2.60), (-1.06, 2.68)]
    for i, (x, z) in enumerate(P):
        r = 0.235 - 0.022 * i
        x2, z2 = P[min(i + 1, 5)] if i < 5 else (x + 0.4, z - 0.02)
        a = math.atan2(z2 - z, x2 - x)
        box((x, 0, z), (0.40, r * 1.9, r * 1.75), body if i % 2 == 0 else acc, (0, -a, 0), 0.05, taper=0.80)
        if i < 5:
            tube([(x, 0, z), (x2, 0, z2)], r * 0.50, DARK)
    cylinder((-0.92, 0, 2.67), (-0.62, 0, 2.62), 0.13, METAL, 0.10)
    lathe([(0, 0.17), (0.05, 0.19), (0.10, 0.17)], (-0.80, 0, 2.65), (1, 0, -0.16), el, 28, 0, CAR, 0)
    curved_tube(
        [(-0.62, 0, 2.62), (-0.36, 0, 2.56), (-0.16, 0, 2.40), (-0.08, 0, 2.20)], [0.11, 0.085, 0.05, 0.005], el, ol=0
    )
    TAIL_PARTS.clear()
    TAIL_PARTS.update(set(bpy.data.objects) - _tail)
    WHEELS.rim = keep
    return pack(b, "SENGAT")


def stinger():
    p = stinger_shape()
    PU = paint("sgP", "4a3a86", "a99bf2")
    EL = glowing("elx", "5ff0ff", 5)

    def coil(a, b, r, n=6, w=0.018):
        a, b = Vector(a), Vector(b)
        d = b - a
        u = d.normalized().orthogonal().normalized()
        v = d.normalized().cross(u)
        m = n * 10
        curved_tube(
            [
                a + d * (i / m) + (u * math.cos(i * 2 * math.pi / 10) + v * math.sin(i * 2 * math.pi / 10)) * r
                for i in range(m + 1)
            ],
            [w] * (m + 1),
            YELLOW,
            n=6,
            ol=0.004,
        )
        rod(p, a, b, w * 1.6, METAL)

    for s in (1, -1):
        coil((1.18, s * 0.40, 1.02), (1.36, s * 0.74, 0.62), 0.062)
        coil((-0.92, s * 0.52, 1.18), (-1.14, s * 0.76, 0.78), 0.078)
        block(p, (-0.12, s * 0.645, 0.885), (0.60, 0.03, 0.31), STEEL, bev=0.01, ol=0.01)
        for x_ in (-0.38, 0.14):
            for z_ in (0.77, 1.00):
                cylinder((x_, s * 0.65, z_), (x_, s * 0.672, z_), 0.014, METAL, n=8, ol=0, parent=p)
        for x_, y_, z_ in (
            (0.30, 0.60, 1.16),
            (-0.05, 0.44, 1.56),
            (-0.62, 0.44, 1.56),
            (0.25, 0.66, 0.62),
            (-0.62, 0.66, 0.62),
        ):
            lathe(
                [(-0.05, 0.03), (-0.03, 0.055), (0.03, 0.055), (0.05, 0.03)],
                (x_, s * y_, z_),
                (0, 0, 1),
                METAL,
                16,
                0,
                p,
                0.006,
            )
        for i in range(5):
            block(
                p,
                (0.66 + i * 0.10, s * (0.41 - 0.022 * i), 0.80 - 0.022 * i),
                (0.045, 0.05, 0.10),
                BLACK,
                (0, 0, 0),
                0.006,
                0,
            )
        for i in range(4):  # Teeth of the claws.
            x_ = 2.02 + i * 0.13
            rod(
                p,
                (x_, s * (0.50 - 0.03 * abs(i - 1)), 0.55),
                (x_ + 0.02, s * (0.40 - 0.04 * abs(i - 1)), 0.60),
                0.03,
                BONE,
                0.003,
                n=10,
            )
        rod(p, (1.625, s * 0.25, 0.70), (1.65, s * 0.25, 0.70), 0.032, LAMP, n=16, ol=0)
        for a_ in (-0.035, 0.035):
            block(p, (1.662, s * 0.25 + a_, 0.70), (0.01, 0.012, 0.16), METAL, bev=0, ol=0)
        for x_, R_, T_ in ((-1.18, 0.60, 1.0), (1.38, 0.46, 0.94)):
            for i in range(5):
                t = math.radians(40 + i * 25)
                rr = R_ * 1.13 + 0.045
                rod(
                    p,
                    (x_ + math.cos(t) * rr, s * (T_ + 0.13), R_ + math.sin(t) * rr),
                    (x_ + math.cos(t) * rr, s * (T_ + 0.165), R_ + math.sin(t) * rr),
                    0.02,
                    METAL,
                    n=8,
                    ol=0,
                )
        rod(p, (-1.42, s * 0.30, 0.78), (-1.55, s * 0.62, 0.80), 0.04, RUBBER, n=10)
        block(p, (-1.42, s * 0.42, 1.22), (0.22, 0.03, 0.12), BLACK, ol=0)
        block(p, (-1.60, s * 0.30, 1.02), (0.05, 0.16, 0.08), TAIL, ol=0.008)
    lathe([(0, 0.15), (0.03, 0.15), (0.04, 0.05)], (-1.64, 0, 1.02), (-1, 0, 0), METAL, 28, 0, p, 0.01)
    for i in range(6):
        t = i * math.pi / 3
        block(p, (-1.69, math.cos(t) * 0.085, 1.02 + math.sin(t) * 0.085), (0.012, 0.11, 0.035), DARK, (t, 0, 0), 0, 0)
    for s in (-0.045, 0.045):
        rod(p, (-1.62, s * 1.6 - 0.12 * 0, 1.10), (-1.62, s * 1.6, 1.24), 0.02, RED, n=8, ol=0)
    block(p, (-0.42, 0, 1.02), (0.40, 0.40, 0.10), BLACK, ol=0)
    block(p, (0.35, 0, 1.115), (0.34, 0.10, 0.018), PU, (0, 0.12, 0), 0.004, 0)
    block(p, (0.92, 0, 0.965), (0.52, 0.12, 0.016), PU, (0, 0.24, 0), 0.004, 0)
    _tail = set(bpy.data.objects)
    P = [(-1.50, 1.20), (-1.88, 1.50), (-2.02, 1.92), (-1.88, 2.32), (-1.52, 2.60), (-1.06, 2.68)]
    for i in range(5):  # Cables and rings of the tail.
        (x0, z0_), (x1, z1_) = P[i], P[i + 1]
        m = Vector(((x0 + x1) / 2, 0, (z0_ + z1_) / 2))
        d = Vector((x1 - x0, 0, z1_ - z0_)).normalized()
        o = Vector((-d.z, 0, d.x))
        r = 0.20 - 0.02 * i
        lathe(
            [(-0.03, r * 0.72), (-0.03, r * 0.86), (0.03, r * 0.86), (0.03, r * 0.72)],
            m,
            d,
            METAL,
            24,
            0,
            p,
            0.008,
            True,
        )
        for s in (1, -1):
            q = Vector((x0, 0, z0_))
            rod(
                p,
                q + o * r * 0.72 + Vector((0, s * r * 0.72, 0)),
                q + o * r * 0.80 + Vector((0, s * r * 0.72, 0)),
                0.018,
                METAL,
                n=8,
                ol=0,
            )
            block(
                p,
                q + Vector((0, s * r * 0.97, 0)),
                (0.16, 0.008, 0.05),
                EL if i % 2 else BLACK,
                (0, -math.atan2(d.z, d.x), 0),
                0,
                0,
            )
    curved_tube(
        [
            Vector((x, 0, z)) + Vector((x + 1.35, 0, z - 1.95)).normalized() * (0.24 - 0.02 * i)
            for i, (x, z) in enumerate(P)
        ],
        [0.022] * 6,
        RED,
        n=8,
        ol=0.004,
    )
    for i in range(3):
        lathe(
            [
                (-0.012, 0.125 - 0.012 * i),
                (-0.012, 0.15 - 0.012 * i),
                (0.012, 0.15 - 0.012 * i),
                (0.012, 0.125 - 0.012 * i),
            ],
            (-0.86 + i * 0.09, 0, 2.66 - i * 0.014),
            (1, 0, -0.16),
            METAL,
            24,
            0,
            p,
            0.006,
            True,
        )
    TAIL_PARTS.update(set(bpy.data.objects) - _tail)
    side_number(p, "09", -0.12, 0.665, 0.885, 0.30)
    block(p, (-1.92, 0, 1.17), (0.24, 0.10, 0.06), METAL, ol=0.01)
    name_plate(p, "STINGER", -2.06, 1.17, 0.66, 0.155)
    for o in list(bpy.data.objects):
        if o.parent is CAR:
            o.parent = p
    return p
