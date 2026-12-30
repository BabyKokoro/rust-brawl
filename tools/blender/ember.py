"""EMBER, the harbour buggy: first its shape, then all the details."""

import math

import bpy
from mathutils import Vector

from car_parts import WHEELS, plate, wheel
from kit import (
    ACCENT,
    BLACK,
    BODY,
    BONE,
    DARK,
    GLASS,
    HEAD,
    HOT,
    INK,
    LAMP,
    METAL,
    NEON,
    RED,
    TAIL,
    WHITE,
    add_mesh,
    add_panel,
    block,
    box,
    cylinder,
    lathe,
    loft,
    pack,
    paint,
    rod,
    text,
    tube,
)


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
