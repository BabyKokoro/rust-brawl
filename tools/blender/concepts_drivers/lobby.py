import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]
from figure import *
import cars, props, skyline
W, S, MODE = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
before = set(bpy.data.objects)
car = cars.ironhorn()
print("car", type(car), getattr(car, "name", None))
import guns
g0 = set(bpy.data.objects); G = empty((.42, 0, 2.17), 0, "gun"); guns.scattergun(G) if guns.scattergun.__code__.co_argcount else guns.scattergun()
for o in list(bpy.data.objects):
    if o not in g0 and o is not G and (o.parent is None or o.parent is CAR): o.parent = G
root = pack(before, "carroot"); 
root.rotation_euler = (0, 0, math.radians(15)); root.location = (-.35, .15, .42)
b2 = set(bpy.data.objects)
import cast
src = open("/tmp/drv/scene.py").read(); i = src.index("POSES = {"); j = src.index("P_ = POSES"); ns = {}; exec(src[i:j], ns); Q = ns["POSES"]["raze"]
h = cast.raze(Q["pose"], Q["look"]); man = pack(b2, "man"); man.scale = (h.size,)*3; man.rotation_euler = (0, 0, math.radians(Q["rz"])); man.location = Q["at"]; man.parent = root
# Stage
night = paint("night", "3a2f63", "7f74c8", rust=.2, wear=.6); pinkl = glowing("pinkl", "ff4fa8", 7)
lathe([(0, 5.1), (.30, 4.9), (.42, 4.75)], (0, 0, 0), (0, 0, 1), night, 96, 0, None, .02)
ring((0, 0, .425), (0, 0, 1), 4.05, .035, pinkl, 0); ring((0, 0, .15), (0, 0, 1), 5.06, .04, CYAN_LAMP, 0)
for i in range(48):
    a = 2*P*i/48; p = empty((0, 0, .425), a); block(p, (4.42, 0, 0), (.36, .30, .012), YELLOW if i % 2 else INK, (0, 0, .5), 0, 0)
bpy.ops.mesh.primitive_plane_add(size=90); bpy.context.object.data.materials.append(props.ground_material())
C = [paint("c%d" % i, c, l, rust=.6) for i, (c, l) in enumerate((("a8325e", "ff9ac0"), ("2f8f8a", "9ff0e4"), ("4152b8", "a9b8ff"), ("d0632a", "ffc08a"), ("6a3aa0", "c8a0ff")))]
for i, (x, y, z, yaw, k) in enumerate(((-7.6, -6.4, 0, 1.45, 0), (-8.2, 0.2, 0, 1.6, 1), (-7.4, 6.8, 0, 1.72, 2), (-7.9, -3.4, 2.62, 1.52, 3), (-7.8, 4.6, 2.62, 1.66, 4), (-2.2, -8.8, 0, .25, 2), (-1.6, 9.4, 0, -.3, 3), (-2.4, 9.5, 2.62, -.26, 0), (-2.8, -8.9, 2.62, .2, 1))):
    props.container(x, y, z, yaw, C[k], i)
random.seed(3); win = [glowing("w%d" % i, c, 1.2) for i, c in enumerate(("ffd36a", "5fe0ff", "ff8ac0"))]; tw = plain("tw", "191338", .9)
for i in range(16):
    y = -46 + 6.2*i + random.uniform(-1, 1); h = random.uniform(9, 24); x = -40 - random.uniform(0, 10); block(None, (x, y, h/2), (4, 4.6, h), tw, bev=0, ol=0)
    for a in range(5):
        for c in range(int(h/1.3)):
            if random.random() < .42: block(None, (x+2.02, y-1.7+.85*a, 1+1.3*c), (.04, .42, .6), random.choice(win), bev=0, ol=0)
for s in (1, -1):
    rod(None, (-4.6, s*6.6, .2), (-4.6, s*6.6, 5.6), .06, pinkl if s > 0 else CYAN_LAMP, ol=0); rod(None, (-6.2, s*2.1, 2.9), (-6.2, s*5.1, 2.9), .05, CYAN_LAMP if s > 0 else pinkl, ol=0)
for y in (-5.4, 5.6): props.barrier(-3.4, y, 1.6 if y > 0 else 1.5, 1)
evening_sky(.6, [(0, "c0408a"), (.12, "6a2f9c"), (.35, "2a1a5c"), (1, "120d30")])
aim_camera((12.0, -2.9, 2.55), (0, -.15, 1.12), 43)
add_light("AREA", (6, -6, 7), 950, "ffe9d6", 3, (0, -.6, 1)); add_light("AREA", (-4, -5, 4.5), 900, "28dcff", 2.5, (0, -1, 1)); add_light("AREA", (-3.5, 5.5, 4.5), 1200, "ff4fa8", 2.5, (0, .5, 1)); add_light("AREA", (7, 5, 2), 260, "8a7bff", 3, (0, 0, 1))
kit.scene.render.resolution_x = W; kit.scene.render.resolution_y = W*9//16; kit.scene.cycles.samples = S; kit.scene.render.filepath = "/tmp/drv/lobby.png"
bpy.ops.render.render(write_still=True)
