"""TALON, the eagle: a long-range car with a beak, claws and two wings of steel feathers."""

import math

import bpy
from mathutils import Vector

from car_parts import add_flares, cut_wheel_arches, plate, set_wheels, wheel
from kit import (
    BLACK,
    BONE,
    CAR,
    CYAN_LAMP,
    DARK,
    GLASS,
    INK,
    METAL,
    RED,
    RED_LAMP,
    TAIL,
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
    text,
    tube,
)

P = math.pi


def talon():
    b = set(bpy.data.objects)
    body = paint("ta", "eee6d6", "ffffff", rust=0.35)
    navy = paint("tn", "2b3f7c", "7f9cf0")
    gold = paint("tg", "f4b126", "fff0a0")
    feath = paint("tf", "6a4030", "c99a72")
    eye = glowing("te", "ffd21a", 7)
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
    set_wheels(0.68, 0.60, 1.04, gold)
    add_flares(AXR, navy, 8, 172, 0.12, 20)
    for s in (1, -1):
        wheel(AXR, s, 0)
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
            n = d.cross(up).normalized()
            for side in (1, -1):  # The quill and the rivets of every feather.
                cylinder(
                    o + d * 0.06 + n * side * 0.022, o + d * L * 0.93 + n * side * 0.022, 0.014, METAL, 0.005, n=6, ol=0
                )
                for q in (0.30, 0.52):
                    at = o + d * L * q + up * 0.45 + n * side * 0.016
                    cylinder(at, at + n * side * 0.008, 0.014, DARK, n=6, ol=0)
            cylinder(
                o + d * 0.10 + Vector((0.0, s * -0.02, 0)),
                o + d * 0.10 + Vector((0.03, 0, 0.05)),
                0.03,
                BONE,
                n=10,
                ol=0,
            )
        # Intakes and side numbers.
        box((-0.30, s * 0.985, 0.80), (0.80, 0.05, 0.24), navy, bevel=0.012)
        for i in range(4):
            box((-0.56 + i * 0.17, s * 1.015, 0.80), (0.05, 0.03, 0.17), DARK, (0, 0.4, 0), 0.004, ol=0)
        text("21", (0.52, s * 0.955, 0.80), 0.30, INK, (P / 2 + 0.05, 0, 0 if s < 0 else P), CAR)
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
    add_details(body, navy, gold, feath)
    return pack(b, "TALON")


HOOD = [(-0.40, 1.12, 0.74), (0.80, 1.00, 0.64), (1.70, 0.86, 0.42), (2.15, 0.76, 0.26)]


def hood_at(x):
    """Height and half width of the flat top of the nose."""
    for (x0, z0, w0), (x1, z1, w1) in zip(HOOD, HOOD[1:]):
        if x <= x1:
            t = (x - x0) / (x1 - x0)
            return z0 + (z1 - z0) * t, w0 + (w1 - w0) * t
    return HOOD[-1][1:]


def bolt(at, way, r=0.020, m=METAL):
    at, way = Vector(at), Vector(way).normalized()
    cylinder(at, at + way * 0.014, r, m, r * 0.8, n=8, ol=0)


def add_details(body, navy, gold, feath):
    """Rivets, seams, vents, cables and lamps: what makes the car look built instead of drawn."""
    slope = 0.10
    # Hood: a gold spine, feather marks, louvres and rivets.
    for x0, x1 in ((0.02, 0.62), (0.68, 1.24), (1.30, 1.92)):
        (z0, _), (z1, _) = hood_at(x0), hood_at(x1)
        plate(
            [(x0, -0.055, z0 + 0.012), (x0, 0.055, z0 + 0.012), (x1, 0.045, z1 + 0.012), (x1, -0.045, z1 + 0.012)],
            0.024,
            gold,
            0.006,
        )
    for s in (1, -1):
        for i in range(4):  # Painted feathers that point forward.
            x = 0.34 + i * 0.36
            z, w = hood_at(x)
            z2, w2 = hood_at(x + 0.30)
            q = [
                (x, s * 0.09, z),
                (x + 0.30, s * (0.13 + 0.02 * i), z2),
                (x + 0.02, s * w * 0.62, z),
                (x - 0.10, s * w * 0.58, hood_at(x - 0.10)[0]),
            ]
            plate([(a, b, c + 0.010) for a, b, c in q], 0.010, (navy, feath)[i % 2], 0, 0)
        for i in range(5):
            x = 0.98 + i * 0.085
            z, w = hood_at(x)
            block(CAR, (x, s * w * 0.76, z + 0.010), (0.034, 0.15, 0.022), BLACK, (0, slope, 0), 0.004, 0)
        for i in range(8):
            x = 0.10 + i * 0.24
            z, w = hood_at(x)
            bolt((x, s * (w - 0.045), z), (0.1, 0, 1))
        # A gold rim and rivets on the wheel covers.
        for x, r, track, width, th in ((1.42, 0.60, 1.02, 0.50, 0.11), (-1.34, 0.68, 1.04, 0.60, 0.12)):
            outer = (r * 1.13 + th) * 0.985
            edge = track + width * 0.42
            arc = [math.radians(16 + i * 8) for i in range(19)]
            curved_tube(
                [(x + math.cos(a) * outer, s * edge, r + math.sin(a) * outer) for a in arc], [0.022] * 19, gold, n=8
            )
            for i in range(7):
                a = math.radians(30 + i * 20)
                at = (x + math.cos(a) * outer, s * (edge - 0.075), r + math.sin(a) * outer)
                bolt(at, (math.cos(a), 0, math.sin(a)), 0.026, BONE)
        # Side: a step with grip, a seam, a gold line and three small feathers behind the front wheel.
        block(CAR, (0.10, s * 1.00, 0.44), (1.26, 0.20, 0.06), METAL, ol=0.012)
        for i in range(8):
            block(CAR, (-0.44 + i * 0.155, s * 1.00, 0.475), (0.05, 0.18, 0.012), BLACK, bev=0, ol=0)
        for i in range(3):
            cylinder(
                (-0.30 + i * 0.40, s * 1.09, 0.44),
                (-0.30 + i * 0.40, s * 1.27, 0.44),
                0.038,
                BONE,
                0.004,
                n=12,
                ol=0.006,
            )
        block(CAR, (0.24, s * 0.985, 0.62), (1.02, 0.012, 0.035), gold, bev=0, ol=0)
        for i in range(3):
            x = 0.92 - i * 0.17
            plate(
                [
                    (x, s * 0.965, 0.96 - i * 0.02),
                    (x - 0.10, s * 1.00, 0.86),
                    (x - 0.46, s * 1.05, 0.90 + i * 0.015),
                    (x - 0.20, s * 0.98, 1.00),
                ],
                0.022,
                (navy, body, feath)[i],
                0.008,
            )
        for x in (-0.76, 0.10, 0.82):
            bolt((x, s * 0.955, 0.70), (0, s, 0))
        # Beak: nostril slits, a seam and rivets where it meets the head.
        plate(
            [(2.30, s * 0.262, 0.70), (2.72, s * 0.150, 0.60), (2.72, s * 0.152, 0.585), (2.30, s * 0.265, 0.68)],
            0.02,
            BLACK,
            0,
            0,
        )
        for z in (0.66, 0.76, 0.86):
            bolt((2.06, s * 0.352, z), (0.1, s, 0), 0.018, DARK)
        # Claws: steel rings on every toe.
        for i in (-1, 0, 1):
            lathe(
                [(-0.022, 0.070), (-0.022, 0.088), (0.022, 0.088), (0.022, 0.070)],
                (2.41, s * (0.86 + i * 0.165), 0.455),
                (1, 0, 0),
                METAL,
                14,
                0,
                CAR,
                0.004,
                True,
            )
        cylinder((1.76, s * 0.62, 0.62), (2.16, s * 0.83, 0.50), 0.030, METAL, n=10, ol=0.006)
        # Cockpit: roof rails, hinges and a mirror.
        tube(
            [(-0.92, s * 0.50, 1.50), (-0.92, s * 0.52, 1.60), (-0.16, s * 0.50, 1.60), (-0.10, s * 0.50, 1.50)],
            0.024,
            METAL,
        )
        block(CAR, (0.34, s * 0.86, 1.22), (0.09, 0.17, 0.11), navy, ol=0.010)
        block(CAR, (0.290, s * 0.86, 1.22), (0.01, 0.14, 0.08), GLASS, bev=0, ol=0)
        cylinder((0.34, s * 0.72, 1.12), (0.34, s * 0.82, 1.19), 0.018, METAL, n=8)
        for x in (-0.80, -0.50, -0.20):
            bolt((x, s * 0.40, 1.495), (0, 0, 1))
        # Turbine housings behind the cockpit, with a gold lip and dark blades.
        lathe(
            [(-0.40, 0.13), (-0.36, 0.17), (0.30, 0.19), (0.36, 0.17)],
            (-1.52, s * 0.34, 1.24),
            (1, 0, 0.05),
            navy,
            30,
            0,
            CAR,
            0.012,
        )
        lathe(
            [(0.32, 0.165), (0.32, 0.205), (0.40, 0.205), (0.40, 0.165)],
            (-1.52, s * 0.34, 1.24),
            (1, 0, 0.05),
            gold,
            30,
            0,
            CAR,
            0.008,
            True,
        )
        lathe([(0.362, 0.17), (0.366, 0.02)], (-1.52, s * 0.34, 1.24), (1, 0, 0.05), BLACK, 26, 0, CAR, 0)
        for i in range(8):
            a = 2 * math.pi * i / 8
            block(
                CAR,
                (-1.145, s * 0.34 + math.cos(a) * 0.09, 1.262 + math.sin(a) * 0.09),
                (0.012, 0.13, 0.026),
                METAL,
                (a, 0, 0),
                0,
                0,
            )
        for x in (-1.72, -1.50, -1.28):
            lathe(
                [(-0.014, 0.176), (-0.014, 0.198), (0.014, 0.198), (0.014, 0.176)],
                (x, s * 0.34, 1.23),
                (1, 0, 0.05),
                METAL,
                24,
                0,
                CAR,
                0.004,
                True,
            )
        tube(
            [(-1.10, s * 0.10, 1.16), (-1.24, s * 0.12, 1.42), (-1.44, s * 0.22, 1.46), (-1.56, s * 0.28, 1.40)],
            0.026,
            (RED, YELLOW)[s > 0],
        )
        # Rear: lamps like small feathers, a mesh, rivets and a spiked bumper.
        for i in range(3):
            y = s * (0.50 + i * 0.13)
            plate(
                [(-2.125, y, 0.98 - i * 0.02), (-2.125, y + s * 0.09, 0.96 - i * 0.02), (-2.115, y + s * 0.05, 0.80)],
                0.03,
                TAIL,
                0.004,
                0.004,
            )
        block(CAR, (-2.115, s * 0.62, 0.66), (0.012, 0.22, 0.10), BLACK, bev=0, ol=0)
        for z in (0.62, 0.66, 0.70):
            block(CAR, (-2.122, s * 0.62, z), (0.010, 0.21, 0.010), METAL, bev=0, ol=0)
        for z in (0.58, 0.98):
            bolt((-2.11, s * 0.42, z), (-1, 0, 0))
        for y in (0.30, 0.62, 0.92):
            cylinder((-2.24, s * y, 0.47), (-2.50, s * y, 0.47), 0.055, BONE, 0.004, n=12, ol=0.008)
        tube([(-1.90, s * 0.58, 0.52), (-2.20, s * 0.58, 0.47)], 0.045, DARK)
        cylinder((0.60, s * 0.42, 0.36), (-1.20, s * 0.42, 0.36), 0.05, METAL, n=12, ol=0.006)
    cylinder((-2.21, -1.02, 0.47), (-2.21, 1.02, 0.47), 0.062, METAL, n=20)
    block(CAR, (-2.125, 0, 0.92), (0.03, 0.46, 0.17), navy, ol=0.008)
    block(CAR, (-2.145, 0, 0.92), (0.012, 0.42, 0.13), WHITE, bev=0, ol=0)
    text("TALON", (-2.155, 0, 0.92), 0.115, INK, (P / 2, 0, -P / 2), CAR)
    text("TALON", (1.10, 0.0, hood_at(1.10)[0] + 0.028), 0.055, INK, (0, slope, P / 2), CAR)
    # Between the turbines: an engine block with fins, and a range finder on a short mast.
    block(CAR, (-1.48, 0, 1.18), (0.62, 0.26, 0.20), METAL, ol=0.012)
    for i in range(6):
        block(CAR, (-1.72 + i * 0.096, 0, 1.30), (0.030, 0.24, 0.06), DARK, bev=0, ol=0)
    cylinder((-1.16, 0.0, 1.20), (-1.16, 0.0, 1.62), 0.020, METAL, n=8, ol=0.004)
    block(CAR, (-1.16, 0, 1.66), (0.10, 0.20, 0.10), navy, ol=0.008)
    for y in (0.055, -0.055):
        cylinder((-1.108, y, 1.66), (-1.100, y, 1.66), 0.030, CYAN_LAMP, n=14, ol=0)
    cylinder((-1.30, -0.62, 1.18), (-1.46, -0.66, 2.35), 0.012, METAL, n=6, ol=0.004)
    lathe([(0, 0.02), (0.02, 0.035), (0.06, 0.02)], (-1.46, -0.66, 2.34), (0, 0, 1), RED_LAMP, 12, 0, CAR, 0)
