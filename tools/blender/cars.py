"""The three cars and their exhausts. Every car is built from its shape and then covered with details."""

import math
from types import SimpleNamespace

import bpy
from mathutils import Vector

from kit import (
    collection,
    ACCENT,
    BLACK,
    BODY,
    BONE,
    CAR,
    DARK,
    GLASS,
    HEAD,
    HOT,
    INK,
    LAMP,
    METAL,
    NEON,
    RED,
    RIM,
    RUBBER,
    TAIL,
    TIRE,
    WHITE,
    YELLOW,
    add_mesh,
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
    text,
    tube,
)


def set_wheels(r, tw, tr, rim):
    WHEELS.radius, WHEELS.width, WHEELS.track, WHEELS.rim = r, tw, tr, rim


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


TAIL_PARTS = set()  # The tail of STINGER moves on its own in the game.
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


def ember_shape():
    """The first design of EMBER, from the picture that decided the look of the game."""
    before = set(bpy.data.objects)
    WHEELS.radius, WHEELS.width, AX, WHEELS.track, LIFT, SX = 0.62, 0.50, 1.28, 0.98, 0.10, 0.88
    Z = lambda z: z + LIFT
    k = 1.12
    B = [
        (-2.30, 0.70, 0.84, 0.76, 0.52, 0.74, 0.98),
        (-2.08, 0.80, 0.93, 0.86, 0.42, 0.76, 1.05),
        (-0.85, 0.82, 0.95, 0.88, 0.38, 0.76, 1.06),
        (0.72, 0.82, 0.95, 0.88, 0.38, 0.76, 1.08),
        (1.85, 0.80, 0.93, 0.82, 0.42, 0.74, 1.00),
        (2.26, 0.70, 0.84, 0.72, 0.52, 0.72, 0.88),
    ]
    B = [(x * SX, a * k, b * k, c * k, Z(d), Z(e), Z(f) * 1.05) for x, a, b, c, d, e, f in B]
    body = loft(B, BODY)

    def boolcyl(x):
        for q in (1, -1):
            me = lathe(
                [(0.74, WHEELS.radius * 1.16), (2.0, WHEELS.radius * 1.16)],
                (x, 0, WHEELS.radius),
                (0, q, 0),
                DARK,
                56,
                0,
                None,
                0,
            )
            me.hide_render = True
            me.display_type = "BOUNDS"
            m = body.modifiers.new("b", "BOOLEAN")
            m.operation = "DIFFERENCE"
            m.object = me
            m.solver = "EXACT"
            body.modifiers.move(len(body.modifiers) - 1, 0)

    boolcyl(AX)
    boolcyl(-AX)
    box((0, 0, Z(0.62)), (4.1 * SX, 1.02 * k, 0.34), DARK, ol=0)
    # Flares.
    for sx in (AX, -AX):
        for s in (1, -1):
            V = []
            F = []
            n = 26
            r0, r1 = WHEELS.radius * 1.13, WHEELS.radius * 1.13 + 0.13
            y0, y1 = s * (WHEELS.track - WHEELS.width * 0.45), s * (WHEELS.track + WHEELS.width * 0.42)
            for i in range(n + 1):
                t = math.radians(-4 + 188 * i / n)
                c, q = math.cos(t), math.sin(t)
                for r, y in ((r0, y0), (r1, y0), (r1 * 0.985, y1), (r0, y1)):
                    V.append((sx + c * r, y, WHEELS.radius + q * r))
            for i in range(n):
                for j in range(4):
                    F.append((i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j))
            F += [(0, 1, 2, 3), (n * 4 + 3, n * 4 + 2, n * 4 + 1, n * 4)]
            add_mesh("flare", V, F, ACCENT, 0.012)
            for i in range(2, n, 4):
                t = math.radians(-4 + 188 * i / n)
                rr = (r0 + r1) / 2
                cylinder(
                    (sx + math.cos(t) * rr, y1 - s * 0.01, WHEELS.radius + math.sin(t) * rr),
                    (sx + math.cos(t) * rr, y1 + s * 0.014, WHEELS.radius + math.sin(t) * rr),
                    0.026,
                    METAL,
                    n=10,
                    ol=0,
                )
    # Wheels.
    for s in (1, -1):
        wheel(AX, s, math.radians(-17))
        wheel(-AX, s, 0)
    # Cabin.
    zr = 1.06 * 1.05
    z0 = Z(zr)
    z1 = z0 + 0.40
    wb, wt = 0.80 * k, 0.70
    xb0, xb1, xt0, xt1 = [v * SX for v in (-1.05, 0.82, -0.72, 0.16)]
    C = [
        (xb0, -wb, z0 - 0.05),
        (xb1, -wb, z0 - 0.05),
        (xb1, wb, z0 - 0.05),
        (xb0, wb, z0 - 0.05),
        (xt0, -wt, z1),
        (xt1, -wt, z1),
        (xt1, wt, z1),
        (xt0, wt, z1),
    ]
    add_mesh(
        "cab", C, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], BODY, 0.035, 3
    )
    wind = (C[1], C[2], C[6], C[5])
    right = (C[0], C[1], C[5], C[4])
    left = (C[2], C[3], C[7], C[6])
    add_panel(wind, GLASS, (0.08, 0.92, 0.16, 0.88))
    add_panel(right, GLASS, (0.12, 0.90, 0.18, 0.84))
    add_panel(left, GLASS, (0.10, 0.88, 0.18, 0.84))
    for i in range(4):
        v = 0.24 + i * 0.165
        add_panel(wind, METAL, (0.05, 0.95, v, v + 0.065), 0.012, 0.035, ol=0.008)
    for sd in (right, left):
        for u in (0.30, 0.48, 0.66):
            add_panel(sd, METAL, (u, u + 0.05, 0.12, 0.90), 0.012, 0.03, ol=0.008)
    # Hood: stripe, scoop, louvres.
    hz = lambda x: B[3][6] + (B[4][6] - B[3][6]) * (x - B[3][0]) / (B[4][0] - B[3][0])
    hr = math.atan2(B[3][6] - B[4][6], B[4][0] - B[3][0])
    xm = (B[3][0] + B[4][0]) / 2
    for y in (-0.42 * k, 0.42 * k):
        box((xm + 0.02, y, hz(xm) + 0.004), (1.05 * SX, 0.15, 0.014), ACCENT, (0, hr, 0), 0.004, ol=0)
    sxx = 1.22 * SX
    box((sxx, 0, hz(sxx) + 0.09), (0.66, 0.46, 0.24), METAL, (0, hr, 0), 0.02, taper=0.9)
    box((sxx + 0.10, 0, hz(sxx) + 0.27), (0.44, 0.36, 0.16), DARK, (0, hr, 0), 0.02)
    for y in (-0.11, 0, 0.11):
        cylinder((sxx + 0.30, y, hz(sxx) + 0.265), (sxx + 0.345, y, hz(sxx) + 0.262), 0.045, HOT, n=20, ol=0)
    for s in (1, -1):
        for i in range(4):
            cylinder(
                (sxx - 0.24 + i * 0.15, s * 0.22, hz(sxx) + 0.08),
                (sxx - 0.28 + i * 0.15, s * 0.40, hz(sxx) + 0.24),
                0.034,
                BONE,
                n=16,
            )
    # Front: grille, lights, ram plough.
    fx = B[-1][0]
    fz = Z(0.72)
    box((fx - 0.02, 0, fz), (0.10, 0.74 * k, 0.26), DARK, (0, 0, 0), 0.01)
    for i in range(9):
        box((fx + 0.045, (-0.31 + i * 0.0775) * k, fz), (0.03, 0.035, 0.24), METAL, bevel=0.005, ol=0)
    for s in (1, -1):
        for q, rr in ((0.50, 0.105), (0.40, 0.0)):
            if rr:
                cylinder((fx - 0.08, s * q * k, fz + 0.05), (fx + 0.05, s * q * k, fz + 0.05), rr * 1.25 * 1.15, METAL)
                cylinder((fx + 0.04, s * q * k, fz + 0.05), (fx + 0.062, s * q * k, fz + 0.05), rr * 1.15, HEAD, ol=0)
    px = fx + 0.30
    for s in (1, -1):
        V = [
            (px + 0.16, 0, Z(0.24)),
            (px - 0.10, s * 1.06 * k, Z(0.24)),
            (px - 0.16, s * 1.06 * k, Z(0.62)),
            (px + 0.02, 0, Z(0.60)),
            (px + 0.10, 0, Z(0.24)),
            (px - 0.16, s * 1.06 * k, Z(0.24)),
            (px - 0.22, s * 1.06 * k, Z(0.62)),
            (px - 0.04, 0, Z(0.60)),
        ]
        add_mesh(
            "plow",
            V,
            [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (3, 2, 6, 7), (1, 5, 6, 2), (0, 3, 7, 4)],
            ACCENT,
            0.012,
        )
        for i in range(4):
            y = s * (0.16 + i * 0.27) * k
            t = abs(y) / (1.06 * k)
            bx = px + 0.09 - 0.24 * t
            cylinder((bx - 0.03, y, Z(0.43)), (bx + 0.36, y, Z(0.41)), 0.075, BONE, 0.003, n=16)
        for i in range(3):
            y = s * (0.29 + i * 0.27) * k
            t = abs(y) / (1.06 * k)
        tube([(fx - 0.15, s * 0.45, Z(0.52)), (px - 0.02, s * 0.45, Z(0.48))], 0.045, DARK)
        tube(
            [(fx - 0.02, s * 0.78 * k, Z(0.60)), (fx + 0.12, s * 0.78 * k, Z(0.94)), (fx + 0.12, s * 0.02, Z(0.98))],
            0.032,
            METAL,
        )
    # Door armour + side pipes.
    for s in (1, -1):
        y = s * (0.955 * k)
        box((-0.02, y, Z(0.80)), (1.05 * SX, 0.05, 0.36), METAL, (0, 0, 0), 0.012)
        for xx in (-0.44, -0.15, 0.15, 0.44):
            for zz in (-0.13, 0.13):
                cylinder(
                    (xx * SX - 0.02, y, Z(0.80) + zz),
                    (xx * SX - 0.02, y + s * 0.045, Z(0.80) + zz),
                    0.024,
                    BONE,
                    n=10,
                    ol=0,
                )
        for q in (0, 1):
            zz = Z(0.40) + q * 0.11
            r = 0.052
            tube(
                [
                    (0.62 * SX, s * 0.80 * k, zz),
                    (0.54 * SX, s * 1.0 * k, zz),
                    (-0.50 * SX, s * 1.0 * k, zz),
                    (-0.62 * SX, s * 1.0 * k, zz + 0.05),
                ],
                r,
                METAL,
            )
        # Rear stacks.
        for q in (0, 1):
            x = (-1.22 - q * 0.17) * SX
            tube(
                [(x, s * 0.56 * k, z0 - 0.05), (x, s * 0.56 * k, z0 + 0.42), (x - 0.11, s * 0.60 * k, z0 + 0.60)],
                0.055,
                METAL,
            )
            cylinder(
                (x - 0.108, s * 0.60 * k, z0 + 0.595), (x - 0.116, s * 0.602 * k, z0 + 0.61), 0.043, HOT, n=18, ol=0
            )
    # Light bar on roof edge.
    box((xt1 - 0.06, 0, z1 + 0.05), (0.09, wt * 1.5, 0.09), DARK)
    for i in range(4):
        y = (-0.375 + i * 0.25) * wt * 1.5 / 1.0
        cylinder((xt1 - 0.02, y, z1 + 0.05), (xt1 + 0.005, y, z1 + 0.05), 0.036, NEON, n=18, ol=0)
    # Missile pod rear + spoiler.
    box((-1.72 * SX, 0, z0 + 0.10), (0.62 * SX, 1.0 * k, 0.20), DARK)
    for s in (1, -1):
        P = (-1.66 * SX, s * 0.36 * k, z0 + 0.34)
        box(P, (0.62, 0.34, 0.30), ACCENT, (0, -0.14, 0), 0.015)
        for a in (-0.075, 0.075):
            for b in (-0.068, 0.068):
                c = Vector((P[0] + 0.31, P[1] + a, P[2] + 0.044 + b))
                cylinder(c - Vector((0.03, 0, 0)), c + Vector((0.012, 0, 0.002)), 0.057, DARK, n=18, ol=0)
                cylinder(c, c + Vector((0.05, 0, 0.007)), 0.04, TAIL, 0.004, n=16, ol=0)
    box((0, 0, Z(0.36)), (2.2, 1.2, 0.03), NEON, ol=0)

    return pack(before, "EMBER")


def ironhorn_shape():
    """The armoured truck with the horn, before its details."""
    b = set(bpy.data.objects)
    body = paint("bd", "2f7f9e", "8fe6ff")
    acc = paint("bdA", "e9853a", "ffd08a")
    keep = WHEELS.rim
    WHEELS.rim = acc
    WHEELS.radius, WHEELS.width, WHEELS.track = 0.70, 0.58, 1.06
    AX = 1.36
    box((-0.1, 0, 0.92), (4.3, 1.3, 0.40), DARK, ol=0)
    cargo = loft(
        [
            (-2.35, 0.98, 1.10, 0.92, 0.88, 1.35, 2.10),
            (-2.15, 1.04, 1.18, 1.0, 0.82, 1.35, 2.28),
            (-0.05, 1.04, 1.18, 1.0, 0.82, 1.35, 2.28),
            (0.06, 1.02, 1.15, 0.98, 0.84, 1.35, 2.22),
        ],
        body,
    )
    nose = loft(
        [
            (0.10, 1.02, 1.14, 1.0, 0.82, 1.25, 1.66),
            (1.35, 1.02, 1.14, 1.0, 0.82, 1.25, 1.64),
            (2.15, 0.98, 1.08, 0.90, 0.86, 1.22, 1.50),
            (2.28, 0.90, 1.0, 0.82, 0.92, 1.2, 1.42),
        ],
        body,
    )
    cut_wheel_arches(cargo, -AX, 0.72)
    cut_wheel_arches(nose, AX, 0.72)
    for x in (AX, -AX):
        add_flares(x, acc, 8, 172, 0.16, 5)
        for s in (1, -1):
            wheel(x, s, math.radians(-14) if x > 0 else 0)
    w, r_, l_ = frustum(0.12, 1.52, 0.20, 1.14, 0.98, 0.84, 1.60, 2.42, body)
    add_panel(w, GLASS, (0.07, 0.93, 0.16, 0.86))
    add_panel(r_, GLASS, (0.16, 0.86, 0.20, 0.82))
    add_panel(l_, GLASS, (0.14, 0.84, 0.20, 0.82))
    for i in range(3):
        v = 0.26 + i * 0.20
        add_panel(w, METAL, (0.03, 0.97, v, v + 0.08), 0.014, 0.04, ol=0.01)
    # Side plates and spikes.
    for s in (1, -1):
        for i in range(3):
            x = -1.92 + i * 0.70
            box((x, s * 1.10, 1.84), (0.60, 0.06, 0.52), METAL, (s * 0.20, 0, 0), 0.014)
            for a in (-0.22, 0.22):
                for c in (-0.18, 0.18):
                    cylinder(
                        (x + a, s * (1.10 - c * 0.2), 1.84 + c),
                        (x + a, s * (1.155 - c * 0.2), 1.84 + c),
                        0.026,
                        BONE,
                        n=10,
                        ol=0,
                    )
        for i in range(3):
            cylinder((-0.50 + i * 0.30, s * 1.13, 1.16), (-0.50 + i * 0.30, s * 1.46, 1.16), 0.075, BONE, 0.004, n=14)
        tube([(0.02, s * 1.06, 1.5), (0.02, s * 1.10, 2.75), (-0.14, s * 1.14, 2.98)], 0.085, METAL)
        cylinder((-0.13, s * 1.138, 2.97), (-0.146, s * 1.142, 2.99), 0.066, HOT, n=18, ol=0)
        cylinder((2.18, s * 0.66, 1.22), (2.32, s * 0.66, 1.22), 0.155, METAL)
        cylinder((2.31, s * 0.66, 1.22), (2.335, s * 0.66, 1.22), 0.118, HEAD, ol=0)
    box((2.27, 0, 1.18), (0.10, 0.88, 0.36), DARK, bevel=0.01)
    for i in range(7):
        box((2.33, -0.36 + i * 0.12, 1.18), (0.04, 0.045, 0.34), METAL, bevel=0.006, ol=0)
    # Ram plate and horns.
    for s in (1, -1):
        add_mesh(
            "plow",
            [
                (2.78, 0, 0.30),
                (2.46, s * 1.26, 0.30),
                (2.36, s * 1.26, 1.0),
                (2.60, 0, 0.98),
                (2.66, 0, 0.30),
                (2.34, s * 1.26, 0.30),
                (2.24, s * 1.26, 1.0),
                (2.48, 0, 0.98),
            ],
            [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (3, 2, 6, 7), (1, 5, 6, 2), (0, 3, 7, 4)],
            acc,
            0.016,
        )
        for y in (0.45, 0.90):
            tube([(2.0, s * y, 0.92), (2.45, s * y, 0.80)], 0.05, DARK)
        curved_tube(
            [(2.40, s * 1.02, 0.62), (2.66, s * 1.10, 0.66), (2.86, s * 1.12, 0.80), (2.96, s * 1.10, 0.99)],
            [0.13, 0.10, 0.06, 0.006],
            BONE,
        )
    curved_tube(
        [(2.42, 0, 0.84), (2.72, 0, 0.88), (2.98, 0, 1.04), (3.14, 0, 1.30), (3.20, 0, 1.62)],
        [0.30, 0.25, 0.18, 0.10, 0.008],
        BONE,
    )
    cylinder((2.44, 0, 0.84), (2.58, 0, 0.85), 0.36, METAL)
    box((1.10, 0, 2.47), (0.10, 1.3, 0.10), DARK)
    for i in range(4):
        cylinder((1.14, -0.45 + i * 0.30, 2.47), (1.165, -0.45 + i * 0.30, 2.47), 0.045, NEON, n=18, ol=0)
    box((-1.1, 0, 2.32), (1.6, 1.1, 0.10), DARK)
    for i in range(3):
        box((-1.6 + i * 0.5, 0, 2.38), (0.26, 1.2, 0.06), acc, ol=0.01)
    WHEELS.rim = keep
    return pack(b, "BADAK")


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


def ember(num="07", plate="EMBER"):
    P0 = ember_shape()
    for s_ in (1, -1):
        box((-2.05, s_ * 0.64, 1.0), (0.07, 0.40, 0.15), TAIL, (0, 0, 0), 0.02, P0, 0.015)
        tube([(-1.9, s_ * 0.55, 0.72), (-2.26, s_ * 0.55, 0.70)], 0.05, DARK, P0)
        cylinder((-2.0, s_ * 0.24, 0.60), (-2.32, s_ * 0.24, 0.58), 0.085, METAL, parent=P0)
        cylinder((-2.315, s_ * 0.24, 0.58), (-2.325, s_ * 0.24, 0.58), 0.06, HOT, parent=P0, ol=0)
    box((-2.05, 0, 0.98), (0.06, 0.72, 0.26), METAL, (0, 0, 0), 0.02, P0, 0.015)
    for q_ in (-0.28, 0.28):
        for z_ in (0.90, 1.06):
            cylinder((-2.07, q_, z_), (-2.10, q_, z_), 0.022, BONE, parent=P0, n=10, ol=0)
    cylinder((-2.26, -1.0, 0.70), (-2.26, 1.0, 0.70), 0.075, METAL, parent=P0)
    for i_ in range(5):
        cylinder((-2.30, -0.8 + i_ * 0.4, 0.70), (-2.62, -0.8 + i_ * 0.4, 0.70), 0.07, BONE, 0.004, parent=P0, n=14)
    block(P0, (-2.08, 0, 0.98), (0.012, 0.60, 0.17), WHITE, bev=0, ol=0)
    text(plate, (-2.092, 0, 0.98), 0.15, INK, (math.pi / 2, 0, -math.pi / 2), P0)
    for s_ in (1, -1):  # More detail at the back.
        for i_ in range(3):
            (
                box((-1.30 - 0.13 * i_, s_ * 0.02, 1.20), (0.05, 0.62, 0.03), METAL, (0, 0, 0), 0.008, P0, 0.008)
                if s_ > 0
                else None
            )
        text(num, (-0.02, s_ * 1.10, 0.90), 0.34, WHITE, (math.pi / 2, 0, 0 if s_ < 0 else math.pi), P0)
    for s_ in (1, -1):  # Pod, panel seams, bolts, jerry can.
        for a_ in (-0.085, 0.085):
            for d_ in (-0.075, 0.075):
                rod(P0, (-1.76, s_ * 0.40 + a_, 1.53 + d_), (-1.815, s_ * 0.40 + a_, 1.52 + d_), 0.055, DARK)
                rod(P0, (-1.80, s_ * 0.40 + a_, 1.522 + d_), (-1.82, s_ * 0.40 + a_, 1.518 + d_), 0.034, HOT, ol=0)
        block(P0, (-1.79, s_ * 0.40, 1.70), (0.03, 0.36, 0.03), BLACK, bev=0, ol=0)
        for z_ in (0.86, 1.12):
            block(P0, (-2.035, s_ * 0.64, z_), (0.012, 0.62, 0.012), BLACK, bev=0, ol=0)
        block(P0, (-2.035, s_ * 0.40, 0.98), (0.012, 0.012, 0.30), BLACK, bev=0, ol=0)
        for y_ in (0.36, 0.92):
            for z_ in (0.82, 1.10):
                rod(P0, (-2.02, s_ * y_, z_), (-2.06, s_ * y_, z_), 0.022, METAL, n=8, ol=0)
        block(P0, (-1.42, s_ * 0.92, 1.36), (0.10, 0.30, 0.05), BLACK, bev=0, ol=0)
        block(P0, (-1.0, s_ * 0.95, 1.42), (0.10, 0.30, 0.05), BLACK, bev=0, ol=0)
        block(P0, (-0.62, s_ * 0.42, 1.62), (0.52, 0.09, 0.012), ACCENT, bev=0, ol=0)
        for x_ in (-0.78, -0.62, -0.46):
            rod(P0, (x_, s_ * 0.30, 1.60), (x_, s_ * 0.30, 1.635), 0.02, METAL, n=8, ol=0)
    block(P0, (-1.42, 0, 1.33), (0.34, 0.30, 0.30), paint("jc", "3f7f4a", "a9e8b0"), ol=0.012, bev=0.03)
    block(P0, (-1.42, 0, 1.52), (0.20, 0.06, 0.05), METAL, ol=0.008)
    block(P0, (-1.595, 0, 1.33), (0.01, 0.22, 0.03), BLACK, bev=0, ol=0)
    rod(P0, (-1.15, 0.62, 1.25), (-1.30, 0.64, 2.75), 0.014, METAL, n=8, ol=0.004)
    add_mesh(
        "fl",
        [(-1.27, 0.64, 2.45), (-1.295, 0.64, 2.70), (-1.80, 0.70, 2.62), (-1.66, 0.68, 2.55), (-1.76, 0.70, 2.44)],
        [(0, 1, 2, 3, 4)],
        RED,
        0,
        1,
        P0,
        0.006,
    )

    # Front: hood, lights, roof, glass, hooks.
    for s in (1, -1):
        for x_ in (0.42, 0.75, 1.62):
            rod(
                P0,
                (x_, s * 0.72, 1.22 if x_ < 1 else 1.19),
                (x_, s * 0.72, 1.26 if x_ < 1 else 1.23),
                0.022,
                METAL,
                n=8,
                ol=0,
            )
        block(P0, (0.78, s * 0.30, 1.262), (0.46, 0.012, 0.01), BLACK, (0, 0.05, 0), 0, 0)
        for i in range(4):
            block(P0, (0.55 + i * 0.09, s * 0.62, 1.262), (0.035, 0.20, 0.022), BLACK, (0, 0.05, 0), 0.004, 0)
        fx_ = 2.26 * 0.88
        rod(P0, (fx_ + 0.045, s * 0.56, 0.87), (fx_ + 0.075, s * 0.56, 0.87), 0.05, LAMP, n=20, ol=0)
        for a_ in (-0.05, 0.05):
            block(P0, (fx_ + 0.085, s * 0.56 + a_, 0.87), (0.012, 0.014, 0.25), METAL, bev=0, ol=0)
        block(P0, (fx_ + 0.085, s * 0.56, 0.87), (0.012, 0.25, 0.014), METAL, bev=0, ol=0)
        rod(P0, (2.24, s * 0.30, 0.50), (2.42, s * 0.30, 0.47), 0.035, RED)
        lathe(
            [(-0.02, 0.05), (0.02, 0.05), (0.02, 0.085), (-0.02, 0.085)],
            (2.46, s * 0.30, 0.46),
            (0, 1, 0),
            RED,
            20,
            0,
            P0,
            0.008,
            True,
        )
        block(P0, (-0.02, s * 1.099, 0.90), (1.30 * 0.6, 0.004, 0.012), BLACK, bev=0, ol=0)
        for z_ in (0.55,):
            block(P0, (0.1, s * 1.03, 0.44), (1.0, 0.18, 0.05), METAL, ol=0.01)
        for i in range(6):
            block(P0, (-0.32 + i * 0.17, s * 1.03, 0.47), (0.05, 0.17, 0.012), BLACK, bev=0, ol=0)
        block(P0, (0.33, s * 0.97, 1.40), (0.10, 0.16, 0.12), DARK, ol=0.01)
        block(P0, (0.275, s * 0.97, 1.40), (0.01, 0.13, 0.09), GLASS, bev=0, ol=0)
        rod(P0, (0.33, s * 0.80, 1.33), (0.33, s * 0.92, 1.38), 0.018, METAL, n=8)
    block(P0, (2.03, 0, 1.09), (0.014, 0.40, 0.13), BLACK, ol=0)
    text(plate, (2.04, 0, 1.09), 0.105, WHITE, (math.pi / 2, 0, math.pi / 2), P0)
    block(P0, (-0.62, 0, 1.625), (0.34, 0.42, 0.03), METAL, ol=0.01)
    return P0


def ironhorn():
    p = ironhorn_shape()
    K = paint("ihA", "e9853a", "ffd08a")
    for s in (1, -1):
        r_ = (math.pi / 2, 0, 0 if s < 0 else math.pi)
        for x_ in (0.30, 1.22):
            block(p, (x_, s * 1.035, 1.52), (0.014, 0.02, 0.34), BLACK, (s * 0.05, 0, 0), 0, 0)
        block(p, (0.76, s * 1.04, 1.36), (0.94, 0.02, 0.014), BLACK, bev=0, ol=0)
        block(p, (0.46, s * 1.075, 1.55), (0.17, 0.05, 0.045), METAL, ol=0.008)
        block(p, (0.52, s * 1.18, 0.74), (0.62, 0.26, 0.06), METAL, ol=0.012)
        block(p, (0.52, s * 1.16, 0.52), (0.54, 0.22, 0.05), METAL, ol=0.012)
        for u in (-0.26, 0.26):
            block(p, (0.52 + u, s * 1.10, 0.66), (0.05, 0.06, 0.32), METAL, ol=0)
        for i in range(5):
            block(p, (0.30 + i * 0.11, s * 1.18, 0.775), (0.04, 0.24, 0.012), BLACK, bev=0, ol=0)
        block(p, (1.30, s * 1.22, 1.92), (0.10, 0.24, 0.34), DARK, ol=0.012)
        block(p, (1.245, s * 1.22, 1.92), (0.012, 0.19, 0.28), GLASS, bev=0, ol=0)
        rod(p, (1.30, s * 0.92, 1.86), (1.30, s * 1.14, 1.90), 0.022, METAL, n=8)
        rod(p, (1.30, s * 0.95, 2.05), (1.30, s * 1.14, 2.0), 0.018, METAL, n=8)
        text(
            "02",
            (-1.20, s * 1.150, 1.86),
            0.42,
            WHITE,
            (math.pi / 2 - 0.20 if s < 0 else math.pi / 2 - 0.20, 0, 0 if s < 0 else math.pi),
            p,
        )
        text("IRONHORN", (-1.28, s * 1.188, 1.33), 0.20, WHITE, r_, p)
        block(p, (-1.2, s * 1.17, 1.47), (2.1, 0.02, 0.014), BLACK, bev=0, ol=0)
        for i in range(8):
            rod(p, (-2.05 + i * 0.26, s * 1.165, 1.42), (-2.05 + i * 0.26, s * 1.195, 1.42), 0.022, METAL, n=8, ol=0)
        for i in range(3):
            block(p, (1.75 + i * 0.10, s * 0.62, 1.585 - 0.02 * i), (0.04, 0.42, 0.03), BLACK, (0, 0.13, 0), 0.005, 0)
        for x_ in (1.66, 2.12):
            rod(
                p,
                (x_, s * 0.90, 1.57 - 0.09 * (x_ > 2)),
                (x_, s * 0.90, 1.61 - 0.09 * (x_ > 2)),
                0.03,
                METAL,
                n=8,
                ol=0,
            )
        for y_ in (0.30, 0.62, 0.94):
            X = 2.79 - 0.32 * (y_ / 1.26)
            rod(p, (X - 0.02, s * y_, 0.40), (X + 0.025, s * y_, 0.40), 0.035, METAL, n=10, ol=0)
            rod(p, (X - 0.16, s * y_, 0.90), (X - 0.10, s * y_, 0.90), 0.035, METAL, n=10, ol=0)
        for z_ in (1.62, 1.78, 1.94):
            rod(p, (0.02, s * 1.075, z_), (0.02, s * 1.075, z_ + 0.05), 0.094, DARK, n=20, ol=0)
        block(p, (-2.42, s * 0.78, 1.55), (0.06, 0.24, 0.34), DARK, ol=0.01)
        block(p, (-2.455, s * 0.78, 1.62), (0.02, 0.18, 0.14), TAIL, bev=0, ol=0)
        block(p, (-2.455, s * 0.78, 1.46), (0.02, 0.18, 0.09), glowing("amb", "ffa62a", 3), bev=0, ol=0)
        for x_ in (-1.36, 1.36):
            block(p, (x_ - 0.82, s * 1.10, 0.42), (0.03, 0.50, 0.46), RUBBER, ol=0.01)
        rod(p, (2.33, s * 0.66, 1.22), (2.345, s * 0.66, 1.22), 0.06, LAMP, n=20, ol=0)
        for a_ in (-0.055, 0.055):
            block(p, (2.36, s * 0.66 + a_, 1.22), (0.012, 0.016, 0.27), METAL, bev=0, ol=0)
    for i, (x_, z_, r) in enumerate(((2.75, 0.90, 0.262), (2.95, 1.02, 0.205), (3.08, 1.20, 0.150))):
        lathe(
            [(-0.02, r), (0.02, r * 0.96)],
            (x_, 0, z_),
            ((0.95, 0, 0.3), (0.8, 0, 0.6), (0.5, 0, 0.86))[i],
            K,
            30,
            0,
            p,
            0.008,
        )
    block(p, (-0.62, 0, 2.40), (0.62, 0.62, 0.07), METAL, ol=0.012)
    block(p, (-0.62, 0, 2.45), (0.10, 0.34, 0.05), DARK, ol=0.008)
    rod(p, (-1.95, 0.0, 2.33), (-1.95, 0, 2.44), 0.20, METAL, n=28, bev=0.01)
    for q in range(8):
        t = q * math.pi / 4
        rod(
            p,
            (-1.95 + math.cos(t) * 0.15, math.sin(t) * 0.15, 2.44),
            (-1.95 + math.cos(t) * 0.15, math.sin(t) * 0.15, 2.46),
            0.018,
            DARK,
            n=8,
            ol=0,
        )
    for q in range(7):
        block(p, (-2.45, -0.34, 1.05 + q * 0.18), (0.03, 0.34, 0.03), METAL, bev=0, ol=0)
    for q in (-0.17, 0.17):
        rod(p, (-2.45, -0.34 + q, 0.95), (-2.45, -0.34 + q, 2.36), 0.022, METAL, n=8, ol=0.006)
    lathe(
        [(-0.13, 0.26), (-0.15, 0.34), (-0.12, 0.44), (0, 0.47), (0.12, 0.44), (0.15, 0.34), (0.13, 0.26)],
        (-2.52, 0.32, 1.62),
        (1, 0, 0),
        RUBBER,
        36,
        0,
        p,
        0.012,
        True,
    )
    rod(p, (-2.60, 0.32, 1.62), (-2.44, 0.32, 1.62), 0.24, K)
    block(p, (2.345, 0, 1.41), (0.012, 0.44, 0.10), BLACK, bev=0, ol=0)
    for i in range(3):
        block(p, (1.50 - 0.0, -0.5 + i * 0.5, 1.665), (0.012, 0.36, 0.02), BLACK, (0, -0.3, -0.35), 0, 0)
    return p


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
        text("09", (-0.30, s * 0.614, 0.92), 0.26, WHITE, (math.pi / 2 + (0.12), 0, 0 if s < 0 else math.pi), p)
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
    for o in list(bpy.data.objects):
        if o.parent is CAR:
            o.parent = p
    return p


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
