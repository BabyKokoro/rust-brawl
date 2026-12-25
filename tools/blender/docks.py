"""Everything that only Sunset Docks and the items need. Loaded by bake.py.

Blender: X right, Y away, Z up, in metres. In Godot the same point is (X, Z, -Y).
"""
TANKP = paint('tkp', 'cfcadd', 'ffffff', rust=.9)
SHED = paint('shd', '2f8f8a', '9ff0e4', rust=.8)
ROOF = paint('rfp', '4a6f9a', 'b4d8ff', rust=.8)
HULL = paint('hul', 'c8323a', 'ff9a8f', rust=.9)
HULD = paint('hud', '2a2448', '7f78c8', rust=.6)
SKYL = flat('skl', '9be9ff', .2)
GUNM = paint('gnm', '3c3a5c', '8f8cc8', rust=.2)


def hazard(p, x0, x1, y, w, z, m1=None, m2=None, along=True, step=1.5):
    """Yellow and black stripes on a flat top."""
    m1, m2 = m1 or YEL, m2 or BLK
    L = x1 - x0
    b_(p, ((x0 + x1) / 2, y, z - .01) if along else (y, (x0 + x1) / 2, z - .01), (L, w, .02) if along else (w, L, .02), m1, bev=0, ol=0)
    for i in range(int(L / step)):
        u = x0 + i * step + .12
        q = [(u, -w / 2), (u + step * .45, -w / 2), (u + step * .45 + w * .5, w / 2), (u + w * .5, w / 2)]
        q = [(min(a, x1), b) for a, b in q]
        mk('hz', [(a, y + b, z + .012) if along else (y + b, a, z + .012) for a, b in q], [(0, 1, 2, 3) if along else (3, 2, 1, 0)], m2, 0, 1, p, 0)


def quay():
    """Ten metres of harbour wall. The water side faces -Y."""
    p = E_((0, 0, 0))
    b_(p, (0, .75, -3.2), (10, 1.5, 6.4), CNC, bev=0, ol=0)
    b_(p, (0, .55, .06), (10, 1.5, .16), CNC, bev=0, ol=.02)
    hazard(p, -5, 5, .55, 1.2, .15)
    for x in (-5, 0): b_(p, (x + .12, -.03, -3.2), (.22, .10, 6.2), STEEL, bev=0, ol=0)
    for x in (-2.6, 2.4):
        lathe([(-.16, .42), (-.16, .80), (.16, .80), (.16, .42)], (x, -.18, -1.15), (0, 1, 0), RUB, 22, 0, p, .02, True)
        c_(p, (x, -.10, .10), (x, -.10, -.45), .035, STEEL, n=6, ol=0)


def deck():
    """The crane deck over the canal: 30 by 38 metres, 4.5 high."""
    p = E_((0, 0, 0)); X, Y, H = 30, 38, 4.5
    b_(p, (0, 0, H / 2 - .1), (X, Y, H - .2), CNC, bev=.12, ol=.03)
    b_(p, (0, 0, H - .06), (X - .5, Y - .5, .12), STEEL, bev=0, ol=0)
    for i in range(1, 6): b_(p, (-X / 2 + i * 5, 0, H + .005), (.10, Y - 1.4, .012), BLK, bev=0, ol=0)
    for i in range(1, 8): b_(p, (0, -Y / 2 + i * 4.75, H + .005), (X - 1.4, .10, .012), BLK, bev=0, ol=0)
    for s in (1, -1):
        hazard(p, -X / 2 + .3, X / 2 - .3, s * (Y / 2 - .75), 1.0, H + .012); hazard(p, -Y / 2 + 1.4, Y / 2 - 1.4, s * (X / 2 - .75), 1.0, H + .012, along=False)
        for i in range(7): b_(p, (s * (X / 2 + .06), -Y / 2 + 1.2 + i * 5.93, H / 2 - .1), (.28, .6, H - .4), STEEL, bev=0, ol=.02)
        for i in range(6): b_(p, (-X / 2 + 1.2 + i * 5.52, s * (Y / 2 + .06), H / 2 - .1), (.6, .28, H - .4), STEEL, bev=0, ol=.02)
    lathe([(H + .010, 4.6), (H + .022, 4.6), (H + .022, 4.1), (H + .010, 4.1)], (0, 0, 0), (0, 0, 1), YEL, 60, 0, p, 0, True)
    text('7', (0, 0, H + .02), 5.4, YEL, (0, 0, 0), p, ext=.002)


def gantry():
    """The harbour crane that stands across the canal. Its legs leave room beside the deck."""
    p = E_((0, 0, 0)); LX, LY, TOP = 22, 15, 25
    for sx in (-LX, LX):
        for sy in (-LY, LY):
            b_(p, (sx, sy, TOP / 2 + .6), (1.5, 1.5, TOP - 1.6), CRN, ol=.03); b_(p, (sx, sy, .95), (2.4, 3.6, 1.5), STEEL, ol=.03)
            for q in (-1.1, 1.1): c_(p, (sx - 1.3, sy + q, .55), (sx + 1.3, sy + q, .55), .55, BLK, n=20)
            for j in range(6): b_(p, (sx, sy, 2.0 + j * .8), (1.56, 1.56, .4), BLK if j % 2 else YEL, bev=0, ol=0)
            for z in (9, 17): b_(p, (sx, sy, z), (1.8, 1.8, .4), STEEL, ol=.02)
        for z0, z1 in ((7, 14.5), (14.5, 22)):
            c_(p, (sx, -LY + .6, z0), (sx, LY - .6, z1), .26, CRN, n=10); c_(p, (sx, LY - .6, z0), (sx, -LY + .6, z1), .26, CRN, n=10)
            b_(p, (sx, 0, z1), (.8, LY * 2 - 1, .8), CRN, ol=.02)
    for sy in (-LY, LY):
        b_(p, (4, sy, TOP + .4), (68, 1.4, 1.8), CRN, ol=.04)
        for i in range(23): u = -28.5 + i * 2.8; c_(p, (u, sy - .72, TOP - .3), (u + 1.4, sy - .72, TOP + 1.1), .09, STEEL, n=6, ol=0); c_(p, (u + 1.4, sy - .72, TOP + 1.1), (u + 2.8, sy - .72, TOP - .3), .09, STEEL, n=6, ol=0)
        for i in range(18): c_(p, (-29 + i * 3.88, sy, TOP + 1.3), (-29 + i * 3.88, sy, TOP + 2.5), .06, STEEL, n=6, ol=0)
        c_(p, (-29.4, sy, TOP + 2.5), (37.4, sy, TOP + 2.5), .08, STEEL, n=6)
        text('DOCK 7', (0, sy - math.copysign(.72, sy) * -1, TOP + .4), 1.5, INK, (math.pi / 2, 0, 0 if sy < 0 else math.pi), p)
    for i in range(8): b_(p, (-28 + i * 9.1, 0, TOP + .5), (.7, LY * 2, .9), CRN, ol=.02)
    b_(p, (9, 0, TOP + 1.9), (7, 9, 2.4), STEEL, ol=.04); b_(p, (9, -4.6, TOP + 1.9), (5, .12, 1.3), GLASS, ol=.02); b_(p, (9, 0, TOP + 3.3), (4, 5, .5), DARK, ol=.03)
    for a in (-1, 1):
        for b in (-1, 1): c_(p, (9 + a * 2.2, b * 1.0, 15.6), (9 + a * 1.4, b * .8, TOP + .8), .06, BLK, n=6, ol=0)
    b_(p, (9, 0, 15.45), (6.4, 2.6, .4), YEL, ol=.03)
    for sx in (-29.5, 37.5):
        for sy in (-LY, LY): lathe([(0, .35), (.6, .35), (.8, .15)], (sx, sy, TOP + 1.3), (0, 0, 1), REDL, 14, 0, p, 0)
    for sx in (-8, 20): b_(p, (sx, -LY - .8, TOP - .7), (1.4, .5, .45), DARK); b_(p, (sx, -LY - .8, TOP - .95), (1.2, .4, .06), LAMP, bev=0, ol=0)


def bridge():
    """A steel bridge of 25 metres along Y. The road is 12.4 metres wide."""
    p = E_((0, 0, 0)); W, L = 6.8, 12.5
    b_(p, (0, 0, -.22), (W * 2, L * 2, .5), STEEL, bev=0, ol=.03)
    for i in range(16): b_(p, (0, -L + .78 + i * 1.56, .035), (W * 2 - 1.2, .16, .03), BLK, bev=0, ol=0)
    for s in (1, -1):
        hazard(p, -W + .5, W - .5, s * (L - .5), .8, .06)
        b_(p, (s * W, 0, 4.0), (.55, L * 2, .55), CRN, ol=.03); b_(p, (s * W, 0, .25), (.6, L * 2, .6), CRN, ol=.03); b_(p, (s * (W - .15), 0, 1.0), (.10, L * 2, .30), YEL, bev=0, ol=.01)
        for i in range(7):
            u = -L + .3 + i * (L * 2 - .6) / 6; b_(p, (s * W, u, 2.1), (.38, .38, 3.5), CRN, bev=0, ol=.02); b_(p, (s * W, u, 4.0), (.7, .7, .7), STEEL, bev=0, ol=.02)
            if i < 6: v = u + (L * 2 - .6) / 6; c_(p, (s * W, u, .5 if i % 2 else 3.8), (s * W, v, 3.8 if i % 2 else .5), .15, CRN, n=8, ol=.02)
    for u in (-L + 4.4, 0, L - 4.4): b_(p, (0, u, 5.4), (W * 2 + .5, .5, .5), CRN, ol=.03)
    for u in (-L + 4.4, 0, L - 4.4):
        for s in (1, -1): b_(p, (s * W, u, 4.8), (.45, .45, 1.3), CRN, bev=0, ol=.02)
    for x in (-3, 3): b_(p, (x, 0, 5.08), (.8, .4, .16), DARK); b_(p, (x, 0, 4.98), (.7, .32, .05), LAMP, bev=0, ol=0)


def guard():
    """Ten metres of steel guard rail along X, one metre high."""
    p = E_((0, 0, 0))
    for x in (-4.8, -2.4, 0, 2.4, 4.8): b_(p, (x, 0, .5), (.18, .22, 1.0), STEEL, bev=0, ol=.012); b_(p, (x, 0, .06), (.42, .42, .08), CNC, bev=0, ol=0)
    for z in (.42, .84):
        b_(p, (0, 0, z), (9.96, .12, .24), CRN, bev=0, ol=.014)
        for s in (1, -1): b_(p, (0, s * .075, z), (9.96, .05, .08), CRN, bev=0, ol=0)
    for i in range(10):
        for s in (1, -1): b_(p, (-4.5 + i, s * .105, .84), (.42, .02, .20), BLK if i % 2 else YEL, bev=0, ol=0)


def shed_wall():
    """One panel of the warehouse: 7.7 wide, 10 high. The outside faces -Y."""
    p = E_((0, 0, 0)); W, H = 7.7, 10
    b_(p, (0, 0, H / 2), (W, .40, H), SHED, bev=0, ol=0)
    for i in range(12):
        for s in (1, -1): b_(p, (-W / 2 + .32 + i * .642, s * .24, H / 2), (.26, .12, H - .7), SHED, bev=0, ol=0)
    b_(p, (0, 0, H), (W, .9, .55), CRN, bev=0, ol=.03); b_(p, (0, 0, .3), (W, .7, .6), CNC, bev=0, ol=.02)
    for x in (-W / 2, W / 2): b_(p, (x, 0, H / 2), (.34, .74, H), STEEL, bev=0, ol=.02)
    for x in (-1.9, 1.9):
        for s in (1, -1): b_(p, (x, s * .30, 6.9), (1.9, .10, 1.5), STEEL, bev=0, ol=.015); b_(p, (x, s * .34, 6.9), (1.65, .06, 1.25), SKYL, bev=0, ol=0); b_(p, (x, s * .38, 6.9), (.08, .04, 1.25), STEEL, bev=0, ol=0)


def shed_gate():
    """The frame over a wide door: two panels wide, 15.4 metres, open to 7 metres high."""
    p = E_((0, 0, 0)); W, H = 15.4, 10
    for x in (-W / 2 + .3, W / 2 - .3):
        b_(p, (x, 0, H / 2), (.8, 1.0, H), CRN, bev=0, ol=.03)
        for j in range(5): b_(p, (x, 0, .5 + j * 1.1), (.84, 1.04, .55), BLK if j % 2 else YEL, bev=0, ol=0)
    b_(p, (0, 0, 8.6), (W, .5, 2.8), SHED, bev=0, ol=.02); b_(p, (0, 0, H), (W, 1.0, .6), CRN, bev=0, ol=.03); b_(p, (0, 0, 7.15), (W, .9, .5), CRN, bev=0, ol=.03)
    for s in (1, -1): text('WAREHOUSE 3', (0, -s * .27, 8.65), 1.7, WHT, (math.pi / 2, 0, 0 if s > 0 else math.pi), p)
    for i in range(6): c_(p, (-5 + i * 2, -.5, 7.6), (-5 + i * 2, -.9, 7.45), .05, STEEL, n=6, ol=0); b_(p, (-5 + i * 2, -.95, 7.38), (.5, .3, .10), LAMP if i % 2 else DARK, bev=0, ol=0)


def shed_roof():
    """One roof strip of 7.7 by 47 metres along Y, standing on its own truss."""
    p = E_((0, 0, 0)); W, L = 7.7, 47.2
    for s in (1, -1):
        b_(p, (0, s * L / 4, 1.55), (W, L / 2 + .3, .22), ROOF, (-s * .085, 0, 0), 0, .03)
        for j in range(9): b_(p, (-W / 2 + .45 + j * .85, s * L / 4, 1.70), (.18, L / 2, .10), ROOF, (-s * .085, 0, 0), 0, 0)
        for v in (6.5, 16.5): b_(p, (0, s * v, 1.95 + (11.8 - v) * .085 * 1.0), (3.0, 5.6, .16), STEEL, (-s * .085, 0, 0), 0, .02); b_(p, (0, s * v, 2.03 + (11.8 - v) * .085), (2.6, 5.2, .10), SKYL, (-s * .085, 0, 0), 0, 0)
    b_(p, (0, 0, 2.62), (W, .8, .25), STEEL, bev=0, ol=.02)
    _truss(p, -W / 2); lathe([(0, .55), (.5, .55), (.8, .9), (1.0, .2)], (1.9, 0, 2.7), (0, 0, 1), STEEL, 20, 0, p, .02)


def _truss(p, x):
    L = 47.2
    b_(p, (x, 0, .1), (.35, L, .4), STEEL, bev=0, ol=.02)
    for i in range(12):
        u = -L / 2 + i * L / 12; m = u + L / 24; v = u + L / 12
        top = lambda y: .5 + 2.0 * (1 - abs(y) / (L / 2)) + .4
        c_(p, (x, u, .2), (x, m, top(m)), .10, STEEL, n=6, ol=0); c_(p, (x, m, top(m)), (x, v, .2), .10, STEEL, n=6, ol=0)
        if i < 11: c_(p, (x, m, top(m)), (x, m + L / 12, top(m + L / 12)), .13, STEEL, n=6, ol=.01)


def shed_truss():
    """An open part of the roof: only the truss is left."""
    p = E_((0, 0, 0)); _truss(p, 0)


def tank():
    """A fuel tank with a radius of 10.5 metres and 14.6 high, with a stair around it."""
    p = E_((0, 0, 0)); r = 10.5
    lathe([(0, r + 1.0), (.5, r + 1.0), (.5, r)], (0, 0, 0), (0, 0, 1), CNC, 88, 0, p, .03)
    lathe([(.4, r), (12.6, r), (14.0, r * .80), (14.6, r * .28), (14.7, .2)], (0, 0, 0), (0, 0, 1), TANKP, 96, 0, p, .04)
    for z in (3.4, 6.8, 10.2): lathe([(-.10, r + .02), (-.10, r + .14), (.10, r + .14), (.10, r + .02)], (0, 0, z), (0, 0, 1), STEEL, 80, 0, p, 0, True)
    lathe([(4.6, r + .04), (5.6, r + .04)], (0, 0, 0), (0, 0, 1), REDD, 80, 0, p, 0); lathe([(14.5, 1.1), (15.2, 1.1), (15.4, .8)], (0, 0, 0), (0, 0, 1), REDD, 26, 0, p, .02)
    for i in range(32):
        t = -2.5 + i * .054; d = Vector((math.cos(t), math.sin(t), 0)); b_(p, d * (r + .62) + Vector((0, 0, .8 + i * .38)), (1.1, .52, .10), STEEL, (0, 0, t), 0, 0)
        if i % 3 == 0: c_(p, d * (r + 1.12) + Vector((0, 0, .8 + i * .38)), d * (r + 1.12) + Vector((0, 0, 1.9 + i * .38)), .04, YEL, n=6, ol=0)
    for i in range(24): t = i * 2 * math.pi / 24; d = Vector((math.cos(t), math.sin(t), 0)); c_(p, d * (r - .4) + Vector((0, 0, 12.6)), d * (r - .4) + Vector((0, 0, 13.8)), .05, STEEL, n=6, ol=0)
    lathe([(13.75, r - .34), (13.87, r - .34), (13.87, r - .46), (13.75, r - .46)], (0, 0, 0), (0, 0, 1), STEEL, 64, 0, p, 0, True)
    for a in (-math.pi / 2, math.pi / 2, 0): text('FUEL', (math.cos(a) * (r + .10), math.sin(a) * (r + .10), 8.6), 2.9, INK, (math.pi / 2, 0, a + math.pi / 2), p)
    for i in range(26):   # a warning band near the ground
        t = i * 2 * math.pi / 26; d = Vector((math.cos(t), math.sin(t), 0)); b_(p, d * (r + .03) + Vector((0, 0, 1.3)), (.08, 1.25, .8), YEL if i % 2 else BLK, (0, 0, t), 0, 0)


def pipes():
    """Eight metres of double fuel pipe along X, 1.7 high."""
    p = E_((0, 0, 0))
    for y, r, m, z in ((-.35, .42, REDD, 1.15), (.55, .28, CRN, 1.0)):
        c_(p, (-4, y, z), (4, y, z), r, m, n=22, ol=.02)
        for x in (-3.9, 0, 3.9): lathe([(-.09, r), (-.09, r + .12), (.09, r + .12), (.09, r)], (x, y, z), (1, 0, 0), STEEL, 22, 0, p, .01, True)
    for x in (-2.4, 2.4): b_(p, (x, .1, .36), (.6, 1.9, .72), CNC, bev=0, ol=.02)
    c_(p, (1.2, -.35, 1.5), (1.2, -.35, 2.0), .08, STEEL, n=8); lathe([(-.05, .30), (-.05, .38), (.05, .38), (.05, .30)], (1.2, -.35, 2.0), (0, 0, 1), YEL, 22, 0, p, .01, True); b_(p, (1.2, -.35, 2.0), (.66, .06, .05), YEL, bev=0, ol=0); b_(p, (1.2, -.35, 2.0), (.06, .66, .05), YEL, bev=0, ol=0)


def truck():
    """A parked truck along X, 13 metres. The container on its back is a prop of its own."""
    p = E_((0, 0, 0)); m = paint('trk', 'd98a2b', 'ffe0a0', rust=.5)
    b_(p, (5.0, 0, 1.95), (2.3, 2.5, 2.5), m, bev=.10, ol=.03); b_(p, (6.35, 0, 1.35), (.6, 2.45, 1.3), m, bev=.08, ol=.02); b_(p, (6.13, 0, 2.55), (.10, 2.1, .85), GLASS, bev=0, ol=.01)
    for s in (1, -1): b_(p, (5.2, s * 1.26, 2.5), (1.2, .05, .8), GLASS, bev=0, ol=.01); b_(p, (6.66, s * .82, 1.15), (.06, .42, .26), LAMP, bev=0, ol=0); c_(p, (3.7, s * .95, 1.2), (3.7, s * .95, 4.0), .12, STEEL, n=12, ol=.01); b_(p, (6.0, s * 1.5, 2.55), (.12, .3, .5), DARK, bev=0, ol=.01)
    b_(p, (6.67, 0, 1.55), (.05, 1.5, .5), BLK, bev=0, ol=0); b_(p, (6.72, 0, .75), (.16, 2.5, .35), STEEL, bev=0, ol=.02)
    for i in range(4): b_(p, (6.70, 0, 1.38 + i * .11), (.05, 1.4, .04), STEEL, bev=0, ol=0)
    b_(p, (-1.4, 0, 1.0), (10.0, 2.5, .28), GUNM, bev=0, ol=.02); b_(p, (-.4, 0, .72), (11.4, .9, .36), DARK, bev=0, ol=0)
    for x in (-5.2, -3.9, 2.6, 5.4):
        for s in (1, -1): c_(p, (x, s * .82, .55), (x, s * 1.24, .55), .55, RUB, n=22, ol=.02); c_(p, (x, s * 1.24, .55), (x, s * 1.27, .55), .27, STEEL, n=12, ol=0)
    for s in (1, -1): b_(p, (-6.42, s * .9, .95), (.05, .4, .2), TAIL, bev=0, ol=0)


def tug():
    """A small tug boat, 15 metres along X. Zero is the water line."""
    p = E_((0, 0, 0)); o = paint('tgo', 'e08a2a', 'ffd49a', rust=.6)
    V = [(-6, -2.3, -.9), (3.6, -2.3, -.9), (7.4, 0, -.9), (3.6, 2.3, -.9), (-6, 2.3, -.9), (-6.6, -2.8, 1.3), (4.2, -2.8, 1.6), (9.0, 0, 2.3), (4.2, 2.8, 1.6), (-6.6, 2.8, 1.3)]
    mk('tg', V, [(0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (4, 0, 5, 9), (5, 6, 7, 8, 9)], o, 0, 1, p, .04)
    b_(p, (-1.2, 0, 2.5), (5.0, 3.2, 2.2), TANKP, bev=.08, ol=.03); b_(p, (-.4, 0, 4.4), (3.0, 2.9, 1.7), TANKP, bev=.08, ol=.03); b_(p, (1.12, 0, 4.5), (.06, 2.4, .8), GLASS, bev=0, ol=.01)
    for s in (1, -1): b_(p, (-.4, s * 1.46, 4.5), (2.2, .06, .8), GLASS, bev=0, ol=.01)
    lathe([(0, .62), (2.6, .55), (2.6, .4)], (-2.9, 0, 3.6), (0, 0, 1), REDD, 26, 0, p, .02); c_(p, (-.4, 0, 5.2), (-.4, 0, 8.0), .07, STEEL, n=8); b_(p, (-.4, 0, 7.2), (.08, 1.6, .08), STEEL, bev=0, ol=0); lathe([(0, .12), (.25, .10)], (-.4, 0, 8.0), (0, 0, 1), REDL, 10, 0, p, 0)
    for i in range(7):
        for s in (1, -1): lathe([(-.10, .20), (-.12, .42), (.12, .42), (.10, .20)], (-5.6 + i * 1.6, s * 2.85, .8), (0, 1, 0), RUB, 16, 0, p, .01, True)


def ship():
    """The hull and the bridge of the cargo ship, 190 metres along X. Zero is the water line."""
    p = E_((0, 0, 0))
    def ring(z, g): return [(-92 + g, -15 + g * .4, z), (60, -15 + g * .4, z), (84 - g, -6, z), (94 - g, 0, z), (84 - g, 6, z), (60, 15 - g * .4, z), (-92 + g, 15 - g * .4, z)]
    side = [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)]
    mk('h1', ring(-1, 3) + ring(4, 1), side, HULL, 0, 1, p, .1); mk('h2', ring(4, 1) + ring(11, 0), side + [tuple(range(7, 14))], HULD, 0, 1, p, .1)
    for s in (1, -1): text('KRAKEN CO', (0, -s * 15.1, 7.4), 5.2, WHT, (math.pi / 2, 0, 0 if s > 0 else math.pi), p, ext=.02)
    b_(p, (-74, 0, 18), (16, 24, 14), TANKP, bev=.15, ol=.1); b_(p, (-74, 0, 27.4), (14, 30, 5), TANKP, bev=.15, ol=.1); b_(p, (-66.9, 0, 27.9), (.2, 27, 2), GLASS, bev=0, ol=.03)
    for s in (1, -1):
        b_(p, (-74, s * 15.1, 27.9), (12, .2, 2), GLASS, bev=0, ol=.03)
        for z in (14, 18, 22):
            for i in range(6): b_(p, (-80 + i * 2.4, s * 12.05, z), (1.3, .15, 1.3), LAMP if (i * 3 + z) % 5 else GLASS, bev=0, ol=0)
    lathe([(0, 2.6), (8, 2.4), (8, 2)], (-82, 2, 29.5), (0, 0, 1), HULL, 30, 0, p, .08); c_(p, (-74, 0, 30), (-74, 0, 40), .3, STEEL, n=8); b_(p, (-74, 0, 37), (.3, 8, .3), STEEL, bev=0, ol=0); lathe([(0, .5), (.8, .4)], (-74, 0, 40), (0, 0, 1), REDL, 10, 0, p, 0)
    c_(p, (86, 0, 11), (86, 0, 19), .25, STEEL, n=8)
    cargo = [paint('cg%d' % i, *c, rust=.5) for i, c in enumerate((('c4344a', 'ff9aa8'), ('2f8f8a', '9ff0e4'), ('d98a2b', 'ffe0a0'), ('3f62b8', 'a9c6ff'), ('8a4fc0', 'dcb4ff')))]
    pick = random.Random(5)
    for i in range(14):
        if i % 5 == 4: continue
        for j in range(3):
            for k in range(pick.choice((2, 3, 3, 4))):
                for y in ((j - 1) * 9.2 - 2.1, (j - 1) * 9.2 + 2.1): b_(p, (-56 + i * 8.6, y, 12.8 + k * 3.55), (8.1, 3.4, 3.4), cargo[pick.randrange(5)], bev=0, ol=.05)


def buoy():
    p = E_((0, 0, 0)); lathe([(-.6, .9), (.5, 1.2), (1.1, .8), (3.2, .25)], (0, 0, 0), (0, 0, 1), REDD, 22, 0, p, .03); lathe([(1.5, .72), (2.2, .52)], (0, 0, 0), (0, 0, 1), WHT, 22, 0, p, 0); lathe([(3.2, .22), (3.6, .18)], (0, 0, 0), (0, 0, 1), REDL, 12, 0, p, 0)


def fuel_drum():
    """An explosive drum. Its flame sign and yellow rings tell it apart from a normal barrel."""
    m = paint('fdr', 'ef2b2b', 'ffb0a0', rust=.35); p = E_((0, 0, 0))
    lathe([(0, .28), (.015, .305), (.04, .305), (.055, .285), (.27, .285), (.285, .31), (.315, .31), (.33, .285), (.57, .285), (.585, .31), (.615, .31), (.63, .285), (.85, .285), (.865, .305), (.89, .305), (.90, .285), (.90, .26), (.875, .255)], (0, 0, 0), (0, 0, 1), m, 40, 0, p, .012)
    for z in (.285, .585): lathe([(z, .313), (z + .03, .313)], (0, 0, 0), (0, 0, 1), YEL, 40, 0, p, 0)
    c_(p, (.13, .05, .87), (.13, .05, .905), .045, STEEL)
    for a in (-1.57, .52, 2.6):
        d = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-d.y, d.x, 0)); o = d * .292 + Vector((0, 0, .45))
        mk('sg', [o + t * x + Vector((0, 0, z)) for x, z in ((0, .125), (-.125, 0), (0, -.125), (.125, 0))], [(0, 1, 2, 3)], YEL, 0, 1, p, 0)
        mk('fl', [o + d * .006 + t * x + Vector((0, 0, z)) for x, z in ((0, .09), (-.03, .03), (-.05, .035), (-.055, -.02), (-.03, -.06), (.03, -.06), (.055, -.02), (.04, .02), (.02, .005))], [tuple(range(9))], BLK, 0, 1, p, 0)


# ---------- items. Every model is centred on its own middle, so it turns straight above the pad.

ITEM = {n: (paint('p_' + n, c, l, rust=.12), emis('g_' + n, c, 5)) for n, c, l in
        (('homing_missile', 'ff5a2a', 'ffc2a0'), ('mine', 'ffc21a', 'fff0a8'), ('repair_kit', '58f095', 'd6ffe4'), ('turbo_cell', '22c8ff', 'c4f6ff'), ('heavy_rocket', 'c04bff', 'eec6ff'))}
WHM = paint('whm', 'e9e6f2', 'ffffff', rust=.12)
PLAIN = flat('pln', 'f6f2ff')


def fins(e, r, z0, z1, span, m, n=4):
    for i in range(n):
        t = i * 2 * math.pi / n + math.pi / 4; d = Vector((math.cos(t), math.sin(t), 0)); k = d.cross(Vector((0, 0, 1))) * .022
        a = [d * r * .9 + Vector((0, 0, z0)), d * span + Vector((0, 0, z0 - .06)), d * span + Vector((0, 0, z0 + (z1 - z0) * .45)), d * r * .9 + Vector((0, 0, z1))]
        mk('fin', [v - k for v in a] + [v + k for v in a], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], m, 0, 1, e, .012)


def item_homing_missile(parent=None):
    """One missile, pointing up. The game shows two of them on a pad."""
    m, g = ITEM['homing_missile']; e = E_((0, 0, 0), 0, 'm', parent)
    lathe([(-.56, .08), (-.54, .115), (.26, .115), (.30, .10)], (0, 0, 0), (0, 0, 1), WHM, 32, 0, e, .012); lathe([(.29, .112), (.40, .098), (.50, .066), (.56, .022)], (0, 0, 0), (0, 0, 1), m, 32, 0, e, .012)
    for z in (-.10, -.38): lathe([(0, .119), (.07, .119)], (0, 0, z), (0, 0, 1), m, 32, 0, e, 0)
    c_(e, (0, 0, .555), (0, 0, .60), .035, CYN, ol=0); fins(e, .115, -.54, -.22, .30, m); fins(e, .115, .06, .20, .20, GUNM); c_(e, (0, 0, -.64), (0, 0, -.55), .075, GUNM); c_(e, (0, 0, -.645), (0, 0, -.63), .055, HOT, ol=0)


def item_mine():
    m, g = ITEM['mine']; p = E_((0, 0, -.06))
    lathe([(-.20, .30), (-.18, .44), (-.06, .54), (.06, .54), (.16, .42), (.20, .26)], (0, 0, 0), (0, 0, 1), GUNM, 40, 0, p, .014); lathe([(-.05, .545), (.05, .545)], (0, 0, 0), (0, 0, 1), m, 40, 0, p, 0)
    for i in range(8):
        t = i * math.pi / 4; b_(p, (math.cos(t) * .548, math.sin(t) * .548, 0), (.012, .10, .105), BLK, (0, 0, t), 0, 0)
        d = Vector((math.cos(t + .39), math.sin(t + .39), 0)); c_(p, d * .50 + Vector((0, 0, .02)), d * .74 + Vector((0, 0, .05)), .055, BONE, .004, n=14, ol=.01)
    lathe([(.19, .24), (.26, .22), (.27, .18)], (0, 0, 0), (0, 0, 1), m, 32, 0, p, .010); lathe([(.26, .12), (.31, .11), (.35, .06), (.36, .01)], (0, 0, 0), (0, 0, 1), REDL, 24, 0, p, 0)
    for i in range(4): t = i * math.pi / 2; c_(p, (math.cos(t) * .33, math.sin(t) * .33, .15), (math.cos(t) * .33, math.sin(t) * .33, .20), .035, STEEL, n=10, ol=.004)


def item_repair_kit():
    m, g = ITEM['repair_kit']; p = E_((0, 0, -.05))
    b_(p, (0, 0, -.12), (.92, .46, .46), m, bev=.03, ol=.016); b_(p, (0, 0, .15), (.96, .50, .12), m, bev=.02, ol=.016); b_(p, (0, 0, .085), (.97, .51, .022), BLK, bev=0, ol=0)
    for s in (-1, 1):
        for q in (-1, 1): b_(p, (s * .27, q * .262, .07), (.10, .03, .17), STEEL, ol=.008)
        c_(p, (s * .22, 0, .20), (s * .22, 0, .34), .028, STEEL)
        f = E_((0, s * .238, -.13), 0, 'w', p); f.rotation_euler = (0, -.75, 0); b_(f, (0, 0, 0), (.09, .02, .30), PLAIN, bev=0, ol=0)   # a spanner on both sides
        for u in (-1, 1): lathe([(-.010, .045), (-.010, .098), (.010, .098), (.010, .045)], (0, 0, u * .175), (0, 1, 0), PLAIN, 26, 0, f, 0, True); b_(f, (0, s * .004, u * .245), (.07, .03, .09), m, bev=0, ol=0)
    c_(p, (-.25, 0, .34), (.25, 0, .34), .038, RUB)


def item_turbo_cell():
    m, g = ITEM['turbo_cell']; e = E_((0, 0, -.03))
    lathe([(-.50, .10), (-.47, .22), (-.40, .27), (.22, .27), (.34, .20), (.40, .09)], (0, 0, 0), (0, 0, 1), m, 40, 0, e, .014); lathe([(-.26, .275), (.06, .275)], (0, 0, 0), (0, 0, 1), PLAIN, 40, 0, e, 0)
    for z in (-.30, .10): lathe([(-.025, .27), (-.025, .30), (.025, .30), (.025, .27)], (0, 0, z), (0, 0, 1), GUNM, 40, 0, e, .008, True)
    c_(e, (0, 0, .38), (0, 0, .50), .06, STEEL); lathe([(-.03, .05), (-.03, .13), (.03, .13), (.03, .05)], (0, 0, .53), (0, 0, 1), REDD, 20, 0, e, .010, True)
    z = [(-.05, .13), (.05, .13), (.012, .02), (.075, .02), (-.045, -.17), (-.005, -.04), (-.075, -.04)]
    for a in (0, 2.094, 4.189): d = Vector((math.sin(a), -math.cos(a), 0)); t = Vector((-d.y, d.x, 0)); mk('bolt', [d * .281 + t * x + Vector((0, 0, y - .10)) for x, y in z], [tuple(range(7))[::-1]], ITEM['mine'][1], 0, 1, e, 0)


def item_heavy_rocket():
    m, g = ITEM['heavy_rocket']; e = E_((0, 0, 0))
    lathe([(-.62, .13), (-.58, .22), (-.50, .24), (.22, .24), (.40, .20), (.56, .12), (.66, .03)], (0, 0, 0), (0, 0, 1), GUNM, 44, 0, e, .014)
    lathe([(.23, .243), (.41, .203), (.57, .123), (.67, .03), (.69, .004)], (0, 0, 0), (0, 0, 1), m, 44, 0, e, .010); lathe([(-.40, .245), (-.28, .245)], (0, 0, 0), (0, 0, 1), m, 44, 0, e, 0); lathe([(-.20, .245), (-.16, .245)], (0, 0, 0), (0, 0, 1), WHT, 44, 0, e, 0)
    fins(e, .24, -.60, -.14, .50, m); lathe([(-.72, .19), (-.62, .13)], (0, 0, 0), (0, 0, 1), STEEL, 32, 0, e, .012); lathe([(-.725, .14), (-.72, .13)], (0, 0, 0), (0, 0, 1), HOT, 32, 0, e, 0)
    for side in (-math.pi / 2, math.pi / 2):   # an angry face on both sides
        for s in (-1, 1):
            a = side + s * .48; d = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-d.y, d.x, 0)); mk('eye', [d * .230 + t * (s * k * .015) + Vector((0, 0, .33 + h)) for k, h in ((-3, -.005), (3, .045), (2, -.035), (-2.4, -.05))], [(0, 1, 2, 3)], PLAIN, 0, 1, e, 0)
        for i in range(7):
            a = side + (i - 3) * .24; d = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-d.y, d.x, 0)); mk('th', [d * .249 + t * .028 + Vector((0, 0, .20)), d * .249 - t * .028 + Vector((0, 0, .20)), d * .251 + Vector((0, 0, .12))], [(0, 1, 2)], PLAIN, 0, 1, e, 0)


def item_pad():
    """The round plate below every item. The game colours its light."""
    p = E_((0, 0, 0)); r = 1.5; white = emis('g_pad', 'ffffff', 5)
    lathe([(0, r), (.07, r), (.13, r - .14), (.13, r - .46), (.08, r - .50), (.08, .05)], (0, 0, 0), (0, 0, 1), STEEL, 64, 0, p, .02)
    lathe([(.131, r - .17), (.140, r - .17), (.140, r - .36), (.131, r - .36)], (0, 0, 0), (0, 0, 1), white, 64, 0, p, 0, True)
    lathe([(.082, .55), (.090, .55), (.090, .46), (.082, .46)], (0, 0, 0), (0, 0, 1), white, 40, 0, p, 0, True)
    for i in range(6): t = i * math.pi / 3; b_(p, (math.cos(t) * r, math.sin(t) * r, .07), (.22, .34, .14), CRN, (0, 0, t), 0, .015); b_(p, (math.cos(t) * .86, math.sin(t) * .86, .085), (.5, .07, .02), GUNM, (0, 0, t), 0, 0)


DOCKS = {
    "guard": guard,
    "quay": quay, "deck": deck, "gantry": gantry, "bridge": bridge, "shed_wall": shed_wall, "shed_gate": shed_gate, "shed_roof": shed_roof, "shed_truss": shed_truss,
    "tank": tank, "pipes": pipes, "truck": truck, "tug": tug, "ship": ship, "buoy": buoy, "fuel_drum": fuel_drum, "item_pad": item_pad,
    "ramp_big": lambda: ramp2(0, 0, -math.pi / 2, 20, 12, 4.5), "ramp_jump": lambda: ramp2(0, 0, -math.pi / 2, 14, 11, 3.4),
    "item_homing_missile": item_homing_missile, "item_mine": item_mine, "item_repair_kit": item_repair_kit, "item_turbo_cell": item_turbo_cell, "item_heavy_rocket": item_heavy_rocket,
}
