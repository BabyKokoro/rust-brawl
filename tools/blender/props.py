"""Loose things and obstacles that several maps can use."""

import math

from mathutils import Vector

from kit import (
    BLACK,
    CONCRETE,
    CRANE_PAINT,
    DARK,
    GLASS,
    INK,
    LAMP,
    RED,
    RED_LAMP,
    RUBBER,
    STEEL,
    WHITE,
    WOOD,
    YELLOW,
    add_mesh,
    block,
    color,
    color_ramp,
    cylinder,
    empty,
    glowing,
    lathe,
    mix,
    new_material,
    noise,
    rod,
    text,
    tube,
)

NAMES = ["SUNSET LINE", "IRONWAVE", "DOCK 7", "KRAKEN CO", "RED TIDE", "NOVA FREIGHT"]


def container(x, y, z, yaw, m, k=0, doors=True):
    p = empty((x, y, z), yaw, "cont")
    fr = m
    block(p, (0, 0, 1.32), (5.86, 2.30, 2.36), m, bev=0.01, ol=0)
    n = 30
    for i in range(n):  # Waves of the wall.
        u = -2.78 + 5.56 * i / (n - 1)
        for s in (1, -1):
            block(p, (u, s * 1.165, 1.32), (0.105, 0.075, 2.18), m, bev=0.02, ol=0, tp=1)
    for i in range(14):
        block(p, (-2.7 + 5.4 * i / 13, 0, 2.515), (0.16, 2.2, 0.05), m, bev=0.015, ol=0)
    for s in (1, -1):  # Frame.
        block(p, (0, s * 1.17, 0.10), (5.9, 0.13, 0.20), fr, ol=0.014)
        block(p, (0, s * 1.17, 2.53), (5.9, 0.13, 0.15), fr, ol=0.014)
        for u in (-2.93, 2.93):
            block(p, (u, s * 1.15, 1.3), (0.16, 0.17, 2.45), fr, ol=0.014)
        for u in (-0.9, 0.9):
            block(p, (u, s * 1.245, 0.10), (0.42, 0.02, 0.10), BLACK, ol=0)
    for u in (-2.93, 2.93):
        block(p, (u, 0, 0.10), (0.14, 2.3, 0.20), fr, ol=0.014)
        block(p, (u, 0, 2.53), (0.14, 2.3, 0.15), fr, ol=0.014)
        for s in (1, -1):
            for h in (0.09, 2.55):  # Corner locks.
                block(p, (u, s * 1.15, h), (0.24, 0.24, 0.19), STEEL, bev=0.02, ol=0.012)
                block(p, (u + (0.121 if u > 0 else -0.121), s * 1.15, h), (0.01, 0.12, 0.08), BLACK, ol=0)
                block(p, (u, s * 1.271, h), (0.12, 0.01, 0.08), BLACK, ol=0)
    for e in (-1, 1):  # Doors.
        u = e * 2.985
        for s in (1, -1):
            block(p, (u, s * 0.55, 1.32), (0.05, 1.04, 2.2), fr, bev=0.015, ol=0.008)
            for h in (0.62, 1.32, 2.02):
                block(p, (u + e * 0.03, s * 0.55, h), (0.03, 0.92, 0.44), m, bev=0.02, ol=0)
            for q in (0.26, 0.82):
                rod(p, (u + e * 0.085, s * q, 0.25), (u + e * 0.085, s * q, 2.42), 0.026, STEEL)
                for h in (0.32, 0.95, 1.7, 2.34):
                    block(p, (u + e * 0.08, s * q, h), (0.07, 0.12, 0.07), STEEL, ol=0)
                block(
                    p,
                    (u + e * 0.115, s * (q - 0.12 if q < 0.5 else q - 0.14), 1.08),
                    (0.03, 0.30, 0.05),
                    STEEL,
                    ol=0.006,
                )
            for h in (0.35, 1.0, 1.65, 2.3):
                block(p, (u + e * 0.045, s * 1.07, h), (0.06, 0.10, 0.13), STEEL, ol=0)
        r_ = (math.pi / 2, 0, e * math.pi / 2)
        text(f"RB {2047+k*131}", (u + e * 0.062, e * 0.54, 2.02), 0.17, WHITE, r_, p)
        text("MAX 30480 KG", (u + e * 0.062, e * 0.54, 1.80), 0.085, WHITE, r_, p)
        text("TARE 2200 KG", (u + e * 0.062, e * 0.54, 1.68), 0.085, WHITE, r_, p)
        block(p, (u + e * 0.06, -e * 0.54, 1.92), (0.006, 0.30, 0.30), YELLOW, (math.pi / 4, 0, 0), 0, 0)
        text("!", (u + e * 0.07, -e * 0.54, 1.92), 0.26, BLACK, r_, p)
    for s in (1, -1):
        r_ = (math.pi / 2, 0, 0 if s < 0 else math.pi)
        text(NAMES[k % 6], (s * 0.3 * -1, s * 1.215, 1.55), 0.62, WHITE, r_, p)
        text(f"RB {2047+k*131} 0", (-s * 2.1 * -1, s * 1.215, 2.2), 0.20, WHITE, r_, p)
        block(p, (0, s * 1.212, 1.12), (3.6, 0.006, 0.06), WHITE, ol=0)
    return p


def barrier(x, y, yaw, k=0):
    p = empty((x, y, 0), yaw)
    pr = [(-0.33, 0), (-0.33, 0.10), (-0.15, 0.36), (-0.11, 0.92), (0.11, 0.92), (0.15, 0.36), (0.33, 0.10), (0.33, 0)]
    n = 8
    V = [(l, a, z) for l in (-1.1, 1.1) for a, z in pr]
    add_mesh(
        "bar",
        V,
        [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(n, 2 * n))],
        CONCRETE,
        0.022,
        2,
        p,
        0.016,
    )
    for s in (1, -1):
        block(p, (0, s * 0.135, 0.66), (1.9, 0.03, 0.24), WHITE, (s * 0.07, 0, 0), 0.006, 0.008)
        for i in range(5):
            add_mesh(
                "r",
                [
                    (-0.95 + i * 0.4, s * 0.156, 0.55),
                    (-0.78 + i * 0.4, s * 0.156, 0.55),
                    (-0.62 + i * 0.4, s * 0.150, 0.77),
                    (-0.79 + i * 0.4, s * 0.150, 0.77),
                ],
                [(0, 1, 2, 3)],
                RED,
                0,
                1,
                p,
                0,
            )
        for u in (-1.0, 1.0):
            rod(p, (u, s * 0.13, 0.84), (u, s * 0.17, 0.84), 0.055, glowing("rf", "ffb52a", 2.5), n=16, ol=0)
        for u in (-0.55, 0.55):
            block(p, (u, s * 0.31, 0.07), (0.34, 0.06, 0.10), BLACK, ol=0)
    for u in (-0.6, 0.6):
        block(p, (u, 0, 0.94), (0.10, 0.05, 0.10), STEEL, ol=0.006)
    for u in (-1.12, 1.12):
        rod(p, (u, 0, 0.2), (u, 0, 0.8), 0.035, STEEL)


def tyres(x, y, n=3, yaw=0):
    for i in range(n):
        p = empty((x + 0.05 * math.sin(i * 2.1), y + 0.05 * math.cos(i * 1.7), 0.15 + i * 0.27), yaw + i)
        lathe(
            [
                (-0.10, 0.24),
                (-0.13, 0.28),
                (-0.135, 0.36),
                (-0.10, 0.43),
                (-0.05, 0.455),
                (0.05, 0.455),
                (0.10, 0.43),
                (0.135, 0.36),
                (0.13, 0.28),
                (0.10, 0.24),
            ],
            (0, 0, 0),
            (0, 0, 1),
            RUBBER,
            44,
            0,
            p,
            0.012,
            True,
        )
        for j in range(22):
            t = 2 * math.pi * j / 22
            block(
                p,
                (math.cos(t) * 0.455, math.sin(t) * 0.455, 0),
                (0.03, 0.075, 0.17),
                RUBBER,
                (0, 0, t + 0.25 * (j % 2)),
                0.006,
                0,
            )
        lathe([(-0.137, 0.30), (-0.139, 0.325), (-0.137, 0.33)], (0, 0, 0), (0, 0, 1), STEEL, 40, 0, p, 0)
        lathe([(0.136, 0.30), (0.139, 0.31), (0.136, 0.32)], (0, 0, 0), (0, 0, 1), STEEL, 40, 0, p, 0)


def crate(x, y, z, yaw, s=1.0, lab="FRAGILE"):
    p = empty((x, y, z), yaw)
    h = s / 2
    block(p, (0, 0, h), (s * 0.92,) * 3, WOOD, bev=0.01, ol=0)
    for e in (-1, 1):
        for q in range(5):
            u = (-0.4 + q * 0.2) * s
            block(p, (u, e * h * 0.94, h), (0.18 * s, 0.035, s * 0.86), WOOD, bev=0.008, ol=0)
            block(p, (e * h * 0.94, u, h), (0.035, 0.18 * s, s * 0.86), WOOD, bev=0.008, ol=0)
        for z_ in (0.07 * s, 0.93 * s):
            block(p, (0, e * h * 0.99, z_), (s, 0.05, 0.13 * s), WOOD, ol=0.012)
            block(p, (e * h * 0.99, 0, z_), (0.05, s, 0.13 * s), WOOD, ol=0.012)
        for u in (-1, 1):
            block(p, (u * h * 0.93, e * h * 1.0, h), (0.13 * s, 0.05, s * 0.76), WOOD, ol=0.01)
            block(p, (e * h * 1.0, u * h * 0.93, h), (0.05, 0.13 * s, s * 0.76), WOOD, ol=0.01)
        block(p, (0, e * h * 0.985, h), (0.11 * s, 0.03, s * 1.0), WOOD, (0, math.pi / 4, 0), 0.008, 0.008)
        for u in (-1, 1):
            for z_ in (0.07 * s, 0.93 * s):
                rod(p, (u * h * 0.93, e * h * 0.99, z_), (u * h * 0.93, e * h * 1.07, z_), 0.02 * s, STEEL, n=8, ol=0)
    for q in range(5):
        block(p, ((-0.4 + q * 0.2) * s, 0, s * 0.965), (0.18 * s, s * 0.92, 0.03), WOOD, bev=0.008, ol=0)
    text(lab, (0, -h * 1.055, h * 0.62), 0.13 * s, INK, (math.pi / 2, 0, 0), p)


def pallet(x, y, yaw):
    p = empty((x, y, 0), yaw)
    for i in range(6):
        block(p, (-0.5 + i * 0.2, 0, 0.135), (0.15, 1.0, 0.03), WOOD, bev=0.006, ol=0.008)
    for s in (-0.44, 0, 0.44):
        block(p, (0, s, 0.07), (1.15, 0.10, 0.09), WOOD, ol=0.008)


def ramp(x, y, yaw, L=7, Wd=4.6, h=2.2):
    p = empty((x, y, 0), yaw)
    a = math.atan2(h, L)
    D = math.hypot(L, h)
    q = empty((0, 0, 0.03), 0, "pl", p)
    q.rotation_euler = (0, -a, 0)
    block(q, (D / 2, 0, -0.05), (D, Wd, 0.09), STEEL, bev=0.015, ol=0.018)
    n = int(D / 0.38)
    for i in range(1, n):
        block(q, (i * 0.38, 0, 0.006), (0.07, Wd * 0.80, 0.022), STEEL, bev=0.008, ol=0)
    for s in (1, -1):
        block(q, (D / 2, s * (Wd / 2 - 0.10), 0.015), (D, 0.24, 0.025), YELLOW, ol=0)
        for i in range(int(D / 0.55)):
            add_mesh(
                "c",
                [
                    (i * 0.55, s * (Wd / 2 - 0.22), 0.031),
                    (i * 0.55 + 0.26, s * (Wd / 2 - 0.22), 0.031),
                    (i * 0.55 + 0.44, s * (Wd / 2 + 0.02), 0.031),
                    (i * 0.55 + 0.18, s * (Wd / 2 + 0.02), 0.031),
                ],
                [(0, 1, 2, 3)],
                BLACK,
                0,
                1,
                q,
                0,
            )
        for i in range(9):
            rod(
                q,
                (0.3 + i * (D - 0.6) / 8, s * (Wd / 2 - 0.32), 0),
                (0.3 + i * (D - 0.6) / 8, s * (Wd / 2 - 0.32), 0.035),
                0.03,
                CRANE_PAINT,
                n=8,
                ol=0,
            )
        block(p, (L / 2, s * (Wd / 2 - 0.06), 0.06), (L, 0.12, 0.12), CRANE_PAINT, ol=0.012)
        for i in range(1, 5):
            u = L * i / 4
            z_ = h * i / 4
            block(p, (u - 0.06, s * (Wd / 2 - 0.06), z_ / 2), (0.12, 0.12, max(0.05, z_ - 0.08)), CRANE_PAINT, ol=0.012)
            if i > 1:
                A_ = Vector((L * (i - 1) / 4, s * (Wd / 2 - 0.06), 0.1))
                B_ = Vector((u - 0.05, s * (Wd / 2 - 0.06), z_ - 0.14))
                rod(p, A_, B_, 0.045, CRANE_PAINT)
    block(p, (L - 0.03, 0, h / 2 - 0.05), (0.05, Wd - 0.2, h - 0.2), STEEL, bev=0.01, ol=0.012)
    for i in range(6):
        add_mesh(
            "c",
            [
                (L + 0.001, -Wd / 2 + 0.2 + i * 0.72, h * 0.30),
                (L + 0.001, -Wd / 2 + 0.52 + i * 0.72, h * 0.30),
                (L + 0.001, -Wd / 2 + 0.84 + i * 0.72, h * 0.62),
                (L + 0.001, -Wd / 2 + 0.52 + i * 0.72, h * 0.62),
            ],
            [(0, 1, 2, 3)],
            YELLOW,
            0,
            1,
            p,
            0,
        )


def ground_material():
    m, nt, b = new_material("gnd")
    L = nt.links.new
    tc = nt.nodes.new("ShaderNodeTexCoord")
    br = nt.nodes.new("ShaderNodeTexBrick")
    br.offset = 0
    br.inputs["Scale"].default_value = 1
    br.inputs["Brick Width"].default_value = 3.6
    br.inputs["Row Height"].default_value = 3.6
    br.inputs["Mortar Size"].default_value = 0.035
    br.inputs["Mortar Smooth"].default_value = 0.1
    br.inputs["Bias"].default_value = 0
    br.inputs["Color1"].default_value = color("5a4a86")
    br.inputs["Color2"].default_value = color("70609c")
    br.inputs["Mortar"].default_value = color("1c1633")
    L(tc.outputs["Object"], br.inputs["Vector"])
    cc = br.outputs["Color"]
    cc = mix(
        nt,
        1.0,
        cc,
        color_ramp(nt, noise(nt, 0.55, 4, 0.5), 0.44, 0.52, (0.72, 0.72, 0.80, 1), (1.05, 1.05, 1.05, 1)),
        "MULTIPLY",
    )
    cc = mix(
        nt,
        1.0,
        cc,
        color_ramp(nt, noise(nt, 4.5, 6, 0.65), 0.40, 0.46, (0.82, 0.82, 0.86, 1), (1, 1, 1, 1)),
        "MULTIPLY",
    )
    cc = mix(
        nt, 1.0, cc, color_ramp(nt, noise(nt, 34, 3, 0.7), 0.36, 0.44, (0.78, 0.78, 0.82, 1), (1, 1, 1, 1)), "MULTIPLY"
    )  # Gravel.
    v = nt.nodes.new("ShaderNodeTexVoronoi")
    v.feature = "DISTANCE_TO_EDGE"
    v.inputs["Scale"].default_value = 0.62
    nv = nt.nodes.new("ShaderNodeTexNoise")
    nv.inputs["Scale"].default_value = 2.2
    nv.inputs["Detail"].default_value = 5
    L(tc.outputs["Object"], nv.inputs["Vector"])
    va = nt.nodes.new("ShaderNodeVectorMath")
    va.operation = "MULTIPLY_ADD"
    va.inputs[1].default_value = (0.55,) * 3
    L(nv.outputs["Color"], va.inputs[0])
    L(tc.outputs["Object"], va.inputs[2])
    L(va.outputs[0], v.inputs["Vector"])
    cr = mix(
        nt,
        1.0,
        color_ramp(nt, v.outputs[0], 0.006, 0.013, (1, 1, 1, 1), (0, 0, 0, 1)),
        color_ramp(nt, noise(nt, 0.35, 2, 0.5), 0.50, 0.56),
        "MULTIPLY",
    )
    cc = mix(nt, cr, cc, color("1c1633"))
    cc = mix(
        nt,
        mix(nt, 1.0, color_ramp(nt, noise(nt, 0.8, 7, 0.6), 0.62, 0.67), (0.7, 0.7, 0.7, 1), "MULTIPLY"),
        cc,
        color("241c3c"),
    )  # Oil stains.
    pud = color_ramp(nt, noise(nt, 0.42, 3, 0.45), 0.585, 0.60)
    cc = mix(nt, mix(nt, 1.0, pud, (0.75,) * 3 + (1,), "MULTIPLY"), cc, color("2a2352"))
    L(cc, b.inputs["Base Color"])
    L(
        mix(
            nt,
            pud,
            color_ramp(nt, noise(nt, 7, 5, 0.6), 0.3, 0.7, (0.5, 0.5, 0.5, 1), (0.8, 0.8, 0.8, 1)),
            (0.05, 0.05, 0.05, 1),
        ),
        b.inputs["Roughness"],
    )
    b.inputs["Specular IOR Level"].default_value = 0.5
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Distance"].default_value = 0.03
    L(
        mix(nt, color_ramp(nt, noise(nt, 0.42, 3, 0.45), 0.54, 0.585), (0.5, 0.5, 0.5, 1), (0, 0, 0, 1)),
        bp.inputs["Strength"],
    )
    L(mix(nt, 0.4, noise(nt, 30, 5, 0.7), br.outputs["Color"]), bp.inputs["Height"])
    L(bp.outputs[0], b.inputs["Normal"])
    return m


def window_material(c, on):
    m, nt, b = new_material("win")
    L = nt.links.new
    tc = nt.nodes.new("ShaderNodeTexCoord")
    s = nt.nodes.new("ShaderNodeSeparateXYZ")
    L(tc.outputs["Object"], s.inputs[0])
    cb = nt.nodes.new("ShaderNodeCombineXYZ")
    L(s.outputs["X"], cb.inputs[0])
    L(s.outputs["Z"], cb.inputs[1])
    br = nt.nodes.new("ShaderNodeTexBrick")
    br.offset = 0
    br.inputs["Scale"].default_value = 1
    br.inputs["Brick Width"].default_value = 1.5
    br.inputs["Row Height"].default_value = 1.7
    br.inputs["Mortar Size"].default_value = 0.36
    br.inputs["Mortar Smooth"].default_value = 0
    br.inputs["Color1"].default_value = (0, 0, 0, 1)
    br.inputs["Color2"].default_value = (1, 1, 1, 1)
    br.inputs["Mortar"].default_value = (0, 0, 0, 1)
    L(cb.outputs[0], br.inputs["Vector"])
    base = mix(nt, br.outputs["Fac"], color("231640"), color(c))
    L(base, b.inputs["Base Color"])
    lit = color_ramp(nt, br.outputs["Color"], 0.72, 0.73)
    L(mix(nt, 1.0, lit, color(on), "MULTIPLY"), b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 1.5
    b.inputs["Roughness"].default_value = 0.6
    return m


def lamp(x, y, yaw, h=6.2):
    p = empty((x, y, 0), yaw)
    block(p, (0, 0, 0.22), (0.5, 0.5, 0.44), CONCRETE, ol=0.014, tp=0.8)
    rod(p, (0, 0, 0.4), (0, 0, h), 0.075, STEEL, 0.055)
    tube([(0, 0, h - 0.05), (0.5, 0, h + 0.22), (1.3, 0, h + 0.25)], 0.045, STEEL, p)
    block(p, (1.55, 0, h + 0.24), (0.75, 0.30, 0.13), STEEL, ol=0.012)
    block(p, (1.55, 0, h + 0.165), (0.62, 0.22, 0.02), LAMP, ol=0)
    for z_ in (1.2, 1.5):
        rod(p, (0, 0, z_), (0, 0, z_ + 0.12), 0.082, YELLOW, n=20, ol=0)
    block(p, (0.10, 0, 1.9), (0.12, 0.26, 0.36), STEEL, ol=0.01)


def bollard():
    lathe(
        [(0, 0.42), (0.06, 0.42), (0.12, 0.24), (0.52, 0.22), (0.60, 0.40), (0.74, 0.40), (0.80, 0.28)],
        (0, 0, 0),
        (0, 0, 1),
        STEEL,
        30,
        0,
        None,
        0,
    )
    for i in range(4):
        t = i * math.pi / 2 + 0.4
        cylinder(
            (math.cos(t) * 0.33, math.sin(t) * 0.33, 0.05),
            (math.cos(t) * 0.33, math.sin(t) * 0.33, 0.1),
            0.05,
            CRANE_PAINT,
            parent=None,
            n=14,
            ol=0,
        )
    lathe([(0.24, 0.235), (0.40, 0.232)], (0, 0, 0), (0, 0, 1), YELLOW, 30, 0, None, 0)


def gantry_crane():
    """A ship-to-shore crane. Cars can drive between its legs."""
    cr = empty((0, 0, 0))
    for sx in (-7, 7):
        for sy in (-5.5, 5.5):
            block(cr, (sx, sy, 9.5), (0.95, 0.95, 17), CRANE_PAINT)
            block(cr, (sx, sy, 0.8), (1.7, 2.4, 1.0), STEEL)
            for q in (-0.75, 0.75):
                rod(cr, (sx - 0.95, sy + q, 0.42), (sx + 0.95, sy + q, 0.42), 0.42, BLACK, n=24)
            for j in range(6):
                block(cr, (sx, sy, 1.6 + j * 0.46), (1.0, 1.0, 0.23), BLACK if j % 2 else YELLOW, bev=0)
            for z_ in (6, 12):
                block(cr, (sx, sy, z_), (1.2, 1.2, 0.3), STEEL)
        for z0_, z1_ in ((4.6, 9.4), (9.4, 14.4)):
            rod(cr, (sx, -5.1, z0_), (sx, 5.1, z1_), 0.17, CRANE_PAINT, n=12)
            rod(cr, (sx, 5.1, z0_), (sx, -5.1, z1_), 0.17, CRANE_PAINT, n=12)
            block(cr, (sx, 0, z1_), (0.5, 10.2, 0.5), CRANE_PAINT)
    for sy in (-5.5, 5.5):
        block(cr, (0, sy, 17.6), (26, 0.9, 1.2), CRANE_PAINT)
        for i in range(17):
            u = -12 + i * 1.42
            rod(cr, (u, sy - 0.48, 17.15), (u + 0.71, sy - 0.48, 18.1), 0.06, STEEL, n=8)
            rod(cr, (u + 0.71, sy - 0.48, 18.1), (u + 1.42, sy - 0.48, 17.15), 0.06, STEEL, n=8)
        for i in range(14):
            rod(cr, (-12.6 + i * 1.94, sy, 18.2), (-12.6 + i * 1.94, sy, 19.1), 0.04, STEEL, n=6)
        rod(cr, (-12.7, sy, 19.1), (12.7, sy, 19.1), 0.05, STEEL, n=6)
    for x_ in (-12.5, 12.5):
        block(cr, (x_, 0, 17.6), (0.6, 10.6, 0.8), CRANE_PAINT)
    for z_ in range(26):
        block(cr, (-7.65, -5.5, 3 + z_ * 0.5), (0.06, 0.5, 0.05), STEEL, bev=0)
    for q in (-0.27, 0.27):
        rod(cr, (-7.65, -5.5 + q, 2.6), (-7.65, -5.5 + q, 16.5), 0.035, STEEL, n=6)
    block(cr, (3.4, -5.0, 15.5), (2.8, 2.4, 2.3), CRANE_PAINT)
    block(cr, (3.4, -6.22, 15.7), (2.3, 0.06, 1.3), GLASS)
    block(cr, (3.4, -6.27, 15.7), (0.09, 0.05, 1.3), STEEL)
    block(cr, (-2, 0, 18.6), (3.6, 8, 1.4), STEEL)
    block(cr, (-2, 0, 11.2), (5.6, 2.2, 0.35), YELLOW)
    for q in (-1, 1):
        for r_ in (-0.8, 0.8):
            rod(cr, (-2 + q * 1.6, r_, 11.3), (-2 + q * 0.8, r_ * 0.6, 17.9), 0.04, BLACK, n=6)
    for s in (1, -1):
        text("DOCK 7", (0, -s * 5.97, 17.6), 0.95, INK, (math.pi / 2, 0, 0 if s > 0 else math.pi), cr)
    for sx in (-12.4, 12.4):
        for sy in (-5.5, 5.5):
            lathe([(0, 0.22), (0.36, 0.22), (0.46, 0.1)], (sx, sy, 18.2), (0, 0, 1), RED_LAMP, 16, 0, None, 0)
    for sx in (-4, 4):
        block(cr, (sx, -5.9, 16.9), (0.9, 0.35, 0.3), DARK)
        block(cr, (sx, -5.9, 16.73), (0.75, 0.28, 0.04), LAMP, bev=0)
