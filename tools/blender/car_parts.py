"""Parts that every car needs: plates, flares, wheel arches and wheels."""

import math
from types import SimpleNamespace

import bpy
from mathutils import Vector

from kit import BONE, CAR, DARK, METAL, RIM, TIRE, add_mesh, block, box, collection, cylinder, lathe, plain, text

SIGN = plain("sign", "fbf6ea", 0.5)  # Cleaner than the rest of the car, so it can be read.
PLATE = plain("plate", "cfc4ab", 0.6)  # Darker than the numbers, or the sun eats the letters.
LETTERS = plain("letters", "17112c", 0.6)


def set_wheels(r, tw, tr, rim):
    WHEELS.radius, WHEELS.width, WHEELS.track, WHEELS.rim = r, tw, tr, rim


def name_plate(parent, name, x, z, width, size):
    """The licence plate behind the car, with its name."""
    block(parent, (x, 0, z), (0.05, width + 0.10, size * 1.38), METAL, ol=0.012)
    block(parent, (x - 0.028, 0, z), (0.012, width, size * 1.08), PLATE, bev=0, ol=0)
    for y in (-width / 2 - 0.025, width / 2 + 0.025):
        cylinder((x - 0.02, y, z), (x - 0.045, y, z), 0.014, BONE, n=10, ol=0, parent=parent)
    text(name, (x - 0.038, 0, z), size, LETTERS, (math.pi / 2, 0, -math.pi / 2), parent)


def side_number(parent, number, x, y, z, size, lean=0.0):
    """The number on both sides, white on steel. y is the distance to the middle of the car."""
    for s in (1, -1):
        text(number, (x, s * y, z), size, SIGN, (math.pi / 2 + lean, 0, 0 if s < 0 else math.pi), parent)


def plate(pts, th, mat, ol=0.014, bev=0.01):
    """A flat plate from a polygon, with its thickness along its normal."""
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


def add_flares(x, mat, t0=-4, t1=184, th=0.13, n=26, w0=0.45, w1=0.42):
    """The curved plates over the wheels."""
    for s in (1, -1):
        V = []
        F = []
        r0, r1 = WHEELS.radius * 1.13, WHEELS.radius * 1.13 + th
        y0, y1 = s * (WHEELS.track - WHEELS.width * w0), s * (WHEELS.track + WHEELS.width * w1)
        for i in range(n + 1):
            t = math.radians(t0 + (t1 - t0) * i / n)
            c, q = math.cos(t), math.sin(t)
            for r, y in ((r0, y0), (r1, y0), (r1 * 0.985, y1), (r0, y1)):
                V.append((x + c * r, y, WHEELS.radius + q * r))
        for i in range(n):
            for j in range(4):
                F.append((i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j))
        F += [(0, 1, 2, 3), (n * 4 + 3, n * 4 + 2, n * 4 + 1, n * 4)]
        add_mesh("flare", V, F, mat, 0.012)


def cut_wheel_arches(ob, x, inner):
    """Cuts room for the wheels out of a body."""
    for q in (1, -1):
        me = lathe(
            [(inner, WHEELS.radius * 1.14), (2.4, WHEELS.radius * 1.14)],
            (x, 0, WHEELS.radius),
            (0, q, 0),
            DARK,
            48,
            0,
            None,
            0,
        )
        me.hide_render = True
        m = ob.modifiers.new("b", "BOOLEAN")
        m.operation = "DIFFERENCE"
        m.object = me
        m.solver = "EXACT"
        ob.modifiers.move(len(ob.modifiers) - 1, 0)


WHEELS = SimpleNamespace(radius=0.62, width=0.50, track=0.98, rim=RIM)  # Of the car that is being built.


def wheel(x, s, steer):
    """A tyre with tread, rim, spokes and a spike. s is the side: 1 left, -1 right."""
    e = bpy.data.objects.new("w", None)
    collection.objects.link(e)
    e.parent = CAR
    e.location = (x, s * WHEELS.track, WHEELS.radius)
    e.rotation_euler = (0, 0, steer)
    h = WHEELS.width / 2
    ri = WHEELS.radius * 0.60
    lathe(
        [
            (-h * 0.92, ri),
            (-h, WHEELS.radius * 0.72),
            (-h * 0.98, WHEELS.radius * 0.88),
            (-h * 0.74, WHEELS.radius * 0.965),
            (0, WHEELS.radius * 0.975),
            (h * 0.74, WHEELS.radius * 0.965),
            (h * 0.98, WHEELS.radius * 0.88),
            (h, WHEELS.radius * 0.72),
            (h * 0.92, ri),
            (h * 0.55, ri * 0.97),
            (-h * 0.55, ri * 0.97),
        ],
        (0, 0, 0),
        (0, 1, 0),
        TIRE,
        72,
        0,
        e,
        0.02,
        True,
    )
    nt_ = 16
    for i in range(nt_):
        for q in (-1, 1):
            t = 2 * math.pi * (i + (0.5 if q > 0 else 0)) / nt_
            r = WHEELS.radius * 0.975
            box(
                (math.cos(t) * r, q * h * 0.50, math.sin(t) * r),
                (WHEELS.radius * 0.07, h * 0.86, 2 * math.pi * WHEELS.radius / nt_ * 0.60),
                TIRE,
                (0, -t, 0),
                0.006,
                e,
                0,
            )
    f = s * h
    lathe(
        [
            (-h * 0.8, ri * 0.99),
            (h * 0.80, ri * 0.99),
            (h * 0.96, ri * 1.02),
            (h * 0.96, ri * 0.90),
            (h * 0.5, ri * 0.84),
            (-h * 0.8, ri * 0.80),
        ],
        (0, 0, 0),
        (0, s, 0),
        WHEELS.rim,
        56,
        0,
        e,
        0,
        True,
    )
    cylinder((0, f * 0.05, 0), (0, f * 0.30, 0), ri * 0.84, DARK, parent=e, ol=0)
    sp = 5
    for i in range(sp):
        t = 2 * math.pi * i / sp + 0.3
        box(
            (math.cos(t) * ri * 0.5, f * 0.62, math.sin(t) * ri * 0.5),
            (ri * 0.86, h * 0.26, ri * 0.30),
            WHEELS.rim,
            (0, -t, 0),
            0.012,
            e,
            0.01,
        )
    cylinder((0, f * 0.4, 0), (0, f * 0.86, 0), ri * 0.30, METAL, ri * 0.24, parent=e)
    cylinder((0, f * 0.86, 0), (0, f * 1.45, 0), ri * 0.13, BONE, 0.004, parent=e)
    return e
