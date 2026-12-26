"""The gun of every car. Loaded by bake.py. Each one has its own outline, like its picture in the HUD.

Blender: +X is forward, Z is up, and zero is the point where the gun turns on the car.
"""
GOLD = paint('ggl', 'ffb52a', 'fff0a0', rust=.35)
BRASS = paint('gbr', 'd99a2b', 'ffe9a0', rust=.15)
GUNB = paint('ggb', '4a5496', 'aab4f0', rust=.3)
GUNL = paint('ggs', '8f98c4', 'e6ebff', rust=.3)
RUSTY = paint('gor', 'd8602c', 'ffc49a', rust=.6)
ACID = paint('gac', '7fc22c', 'e2ffa0', rust=.35)
PULSE = emis('gpu', '27e6ff', 6)


def ring(p, x, y, z, r, w, t, m, n=26):
    """A band around a barrel that points forward."""
    lathe([(-w / 2, r), (-w / 2, r + t), (w / 2, r + t), (w / 2, r)], (x, y, z), (1, 0, 0), m, n, 0, p, .008, True)


def gun_foot(p, r, m):
    lathe([(-.02, r), (.05, r), (.08, r * .84), (.08, .02)], (0, 0, 0), (0, 0, 1), DARK, 32, 0, p, .010)
    lathe([(.05, r * .74), (.12, r * .70)], (0, 0, 0), (0, 0, 1), m, 32, 0, p, .008)


def machine_gun():
    """Two long barrels in cooling jackets, fed with a brass belt from a drum."""
    p = E_((0, 0, 0)); gun_foot(p, .30, GUNL)
    for s in (1, -1): b_(p, (-.02, s * .20, .20), (.30, .05, .26), GUNB, bev=.02, ol=.012); c_(p, (-.02, s * .22, .28), (-.02, s * .25, .28), .06, GUNL, n=16, ol=.006)
    b_(p, (-.02, 0, .30), (.78, .32, .24), GUNB, bev=.03, ol=.014); b_(p, (-.10, 0, .435), (.46, .22, .05), GOLD, bev=.012, ol=.010)
    for i in range(4): b_(p, (-.28 + i * .10, 0, .465), (.04, .16, .015), DARK, bev=0, ol=0)
    b_(p, (-.46, 0, .29), (.14, .24, .18), GUNL, bev=.02, ol=.010)
    for s in (1, -1):
        y = s * .106
        c_(p, (.34, y, .30), (1.18, y, .30), .068, GUNL, n=26, ol=.010); c_(p, (1.15, y, .30), (1.52, y, .30), .036, DARK, n=18, ol=.008)
        for i in range(5):   # the holes of the jacket
            for a in (0, math.pi / 2, math.pi, -math.pi / 2): d = Vector((0, math.cos(a), math.sin(a))); o = Vector((.46 + i * .15, y, .30)) + d * .066; c_(p, o, o + d * .006, .026, BLK, n=10, ol=0)
        ring(p, .38, y, .30, .066, .06, .022, GOLD); ring(p, 1.17, y, .30, .066, .05, .018, GOLD)
        c_(p, (1.46, y, .30), (1.64, y, .30), .060, DARK, n=20, ol=.010); c_(p, (1.635, y, .30), (1.645, y, .30), .034, BLK, n=14, ol=0)
        for i in (0, 1): b_(p, (1.51 + i * .06, y, .30), (.025, .135, .05), BLK, bev=0, ol=0)
    lathe([(-.10, .05), (-.10, .20), (-.07, .225), (.07, .225), (.10, .20), (.10, .05)], (-.06, -.36, .24), (0, 1, 0), GOLD, 36, 0, p, .014)
    for i in range(6): a = i * math.pi / 3; c_(p, (-.06 + math.cos(a) * .14, -.462, .24 + math.sin(a) * .14), (-.06 + math.cos(a) * .14, -.470, .24 + math.sin(a) * .14), .028, DARK, n=10, ol=0)
    for i in range(6): t = i / 5; o = Vector((.02 + .06 * t, -.34 + .20 * t, .46 + .05 * math.sin(math.pi * t))); c_(p, o + Vector((-.07, 0, 0)), o + Vector((.05, 0, 0)), .024, BRASS, n=10, ol=.004); c_(p, o + Vector((.05, 0, 0)), o + Vector((.10, 0, 0)), .022, RUSTY, .006, n=10, ol=0)
    c_(p, (.10, .10, .44), (.10, .10, .56), .012, DARK, n=8, ol=0); lathe([(-.008, .035), (-.008, .050), (.008, .050), (.008, .035)], (.10, .10, .59), (1, 0, 0), DARK, 20, 0, p, .004, True)


def scattergun():
    """Four short, wide barrels behind a thick shield."""
    p = E_((0, 0, 0)); gun_foot(p, .34, RUSTY)
    b_(p, (-.06, 0, .26), (.62, .54, .36), RUSTY, bev=.04, ol=.016); b_(p, (-.06, 0, .455), (.42, .34, .05), GUNL, bev=.012, ol=.010)
    b_(p, (-.40, 0, .26), (.12, .40, .26), DARK, bev=.02, ol=.010)
    for s in (1, -1):
        b_(p, (-.08, s * .285, .26), (.40, .05, .24), GUNB, bev=.012, ol=.010)
        for i in (-1, 1): c_(p, (-.08 + i * .13, s * .305, .26), (-.08 + i * .13, s * .325, .26), .032, BONE, n=10, ol=.004)
        for i in range(4): c_(p, (-.26 + i * .10, s * .12, .47), (-.26 + i * .10, s * .12, .545), .034, REDD, n=12, ol=.005); c_(p, (-.26 + i * .10, s * .12, .468), (-.26 + i * .10, s * .12, .490), .037, BRASS, n=12, ol=0)
    mk('shield', [(.27, -.36, .06), (.27, .36, .06), (.27, .40, .30), (.27, .24, .50), (.27, -.24, .50), (.27, -.40, .30), (.33, -.36, .06), (.33, .36, .06), (.33, .40, .30), (.33, .24, .50), (.33, -.24, .50), (.33, -.40, .30)],
       [(5, 4, 3, 2, 1, 0), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)], GUNL, .015, 2, p, .014)
    for y, z in ((-.30, .13), (.30, .13), (-.32, .33), (.32, .33)): c_(p, (.33, y, z), (.35, y, z), .026, DARK, n=10, ol=0)
    for y in (-.125, .125):
        for z in (.155, .385):
            lathe([(.30, .098), (.82, .098), (.98, .128), (1.05, .128), (1.05, .100), (.70, .088)], (0, y, z), (1, 0, 0), GUNB, 32, 0, p, .012); c_(p, (.72, y, z), (.74, y, z), .09, BLK, n=24, ol=0)
            ring(p, .42, y, z, .096, .06, .022, RUSTY); ring(p, .78, y, z, .096, .04, .016, GUNL)
    b_(p, (.58, 0, .27), (.14, .46, .08), GUNL, bev=.012, ol=.008); b_(p, (.58, 0, .27), (.10, .08, .44), GUNL, bev=.012, ol=.008)


def pulse_blaster():
    """A slim energy gun: glowing coils around the barrel and three prongs that hold the spark."""
    p = E_((0, 0, 0)); gun_foot(p, .20, ACID)
    b_(p, (-.05, 0, .17), (.40, .24, .19), ACID, bev=.04, ol=.012, ); b_(p, (-.07, 0, .275), (.26, .13, .04), GUNB, bev=.010, ol=.008)
    b_(p, (-.07, 0, .30), (.18, .05, .012), PULSE, bev=0, ol=0)
    for s in (1, -1): b_(p, (-.06, s * .128, .17), (.22, .025, .07), GUNB, bev=.006, ol=.006); b_(p, (-.06, s * .143, .17), (.16, .010, .025), PULSE, bev=0, ol=0); c_(p, (-.24, s * .06, .16), (-.36, s * .07, .11), .028, GUNB, n=12, ol=.006)
    c_(p, (.14, 0, .17), (.64, 0, .17), .046, GUNB, n=22, ol=.010)
    for i in range(4):
        r = .092 - i * .010; x = .21 + i * .115
        ring(p, x, 0, .17, .044, .050, r - .044, GUNL); ring(p, x + .052, 0, .17, .044, .030, r - .056, PULSE)
    lathe([(.64, .040), (.68, .072), (.72, .060)], (0, 0, .17), (1, 0, 0), ACID, 26, 0, p, .010)
    for a in (math.pi / 2, math.pi / 2 + 2.094, math.pi / 2 - 2.094):
        d = Vector((0, math.cos(a), math.sin(a))); o = Vector((.68, 0, .17))
        c_(p, o + d * .055, o + d * .090 + Vector((.09, 0, 0)), .020, GUNL, .017, n=10, ol=.006); c_(p, o + d * .090 + Vector((.09, 0, 0)), o + d * .045 + Vector((.22, 0, 0)), .017, GUNL, .005, n=10, ol=.006)
    lathe([(.775, .004), (.79, .026), (.815, .036), (.84, .026), (.855, .004)], (0, 0, .17), (1, 0, 0), PULSE, 20, 0, p, 0)


GUNS = {"ember": machine_gun, "ironhorn": scattergun, "stinger": pulse_blaster}
