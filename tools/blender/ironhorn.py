"""IRONHORN, the heavy ram with a horn."""

import math

import bpy

from car_parts import WHEELS, add_flares, cut_wheel_arches, wheel
from kit import (
    BLACK,
    BONE,
    DARK,
    GLASS,
    HEAD,
    HOT,
    LAMP,
    METAL,
    NEON,
    RUBBER,
    TAIL,
    WHITE,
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
