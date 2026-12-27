import sys; from cast import *
import cars, guns, talon as tal
who, W, S = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
def V3(*a): return a
POSES = {
 # Leans back against the horned bumper, arms crossed.
 "raze": dict(car=("ironhorn", (.5, 2.17)), pose={"spine04": [("y", -4)], "neck02": [("y", 8)], "head": [("z", -8)],
   "upperarm01.L": (.42, .42, -1, 0), "lowerarm01.L": (.55, -1.0, .10, 60), "upperarm01.R": (.38, -.42, -1, 0), "lowerarm01.R": (.75, 1.0, .22, -60),
   "upperleg01.L": (.42, .10, -1), "lowerleg01.L": (.30, .02, -1), "upperleg01.R": (.52, -.05, -1), "lowerleg01.R": (.18, .30, -1), "root": [("y", -9)]}, at=(3.02, -.95, .0), rz=-14, cam=((9.2, -4.6, 2.0), (1.2, -.35, 1.12), 58), look=(-.05, 0)),
 # Sleeps on the hood with his hands behind his head.
 "slick": dict(car=("stinger", (.98, .70)), pose={"root": [("y", -72)], "upperarm01.L": (-.35, 1, .55, 0), "lowerarm01.L": (-.55, -1, .25, 0), "upperarm01.R": (-.35, -1, .55, 0), "lowerarm01.R": (-.55, 1, .25, 0), "neck02": [("y", 22)], "head": [("y", 16)],
   "upperleg01.L": (.85, .10, .52), "lowerleg01.L": (.62, .02, -1), "upperleg01.R": (1, -.12, .02), "lowerleg01.R": (1, .30, .10)}, at=(-.38, .35, .61), rz=90, cam=((7.2, -6.2, 3.1), (.1, 0, 1.0), 57), look=(0, 0)),
 # Stands on the back and looks into the distance.
 "warden": dict(car=("talon", (-.52, 1.16)), pose={"upperarm01.L": (.15, .35, -1), "lowerarm01.L": (.30, -.12, -1), "upperarm01.R": (.60, -.62, .02), "lowerarm01.R": (.12, .62, .95, 0), "neck02": [("z", 14)], "head": [("z", 10)],
   "upperleg01.L": (.12, .14, -1), "lowerleg01.L": (-.02, .04, -1), "upperleg01.R": (-.10, -.12, -1), "lowerleg01.R": (-.12, -.02, -1)}, at=(.55, -1.75, .0), rz=-18, cam=((9.0, -4.8, 1.7), (.3, -.3, 1.25), 52), look=(0, .05)),
 # Sits on the fender and swings her legs.
 "magpie": dict(car=("ember", (-.26, 1.32)), pose={"root": [("y", -6)], "upperarm01.L": (-.35, .55, -1), "lowerarm01.L": (-.10, .18, -1), "upperarm01.R": (.45, -.45, -1), "lowerarm01.R": (.95, .25, .42), "neck02": [("z", -8)], "head": [("x", 7), ("y", 3)],
   "upperleg01.L": (1, .10, -.10), "lowerleg01.L": (.25, .02, -1), "upperleg01.R": (1, -.10, .02), "lowerleg01.R": (.55, .25, -.85)}, at=(1.40, -1.0, .47), rz=-50, cam=((8.6, -5.0, 2.2), (.3, -.2, 1.05), 55), look=(0, 0)),
}
P_ = POSES[who]; before = set(bpy.data.objects); name, (gx, gz) = P_["car"]
(tal.talon if name == "talon" else getattr(cars, name))(); g0 = set(bpy.data.objects); G = empty((gx, 0, gz)); guns.GUNS[name]()
for o in list(bpy.data.objects):
    if o not in g0 and o is not G and (o.parent is None or o.parent is CAR): o.parent = G
pack(before, "car"); b2 = set(bpy.data.objects); h = CAST[who](P_["pose"], P_["look"]); k = h.size
hip = h.at("root"); man = pack(b2, "man"); print("hip", tuple(round(a, 2) for a in hip), "feet", h.v[GROUPS_IDX["body"], 2].min(), "min x", h.v[:, 0].min())
man.scale = (k,)*3; man.rotation_euler = (0, 0, math.radians(P_["rz"])); man.location = P_["at"]
night = paint("night", "3a2f63", "7f74c8", rust=.2, wear=.6)
lathe([(-.42, 4.6), (-.12, 4.4), (0, 4.25)], (0, 0, 0), (0, 0, 1), night, 96, 0, None, .02); ring((0, 0, .004), (0, 0, 1), 3.75, .03, glowing("pinkl", "ff4fa8", 6), 0); ring((0, 0, -.27), (0, 0, 1), 4.56, .035, CYAN_LAMP, 0)
evening_sky(.6, [(0, "6a4a9c"), (.4, "4a3a8a"), (1, "2a2460")]); scene.render.film_transparent = True
kit.PICTURE.width, kit.PICTURE.height, kit.PICTURE.samples, kit.PICTURE.path = W, W*3//4, S, f"/tmp/drv/p_{who}.png"
a, b, l = P_["cam"]; aim_camera(a, b, l); scene.render.image_settings.color_mode = "RGBA"
add_light("AREA", (6, -6, 7), 950, "fff0dc", 3, (0, 0, 1)); add_light("AREA", (-4, 5, 4.5), 900, RIMC[who], 2.5, (0, 0, 1)); add_light("AREA", (-3.5, -5.5, 3.5), 380, "ff4fa8", 2.5, (0, 0, 1)); add_light("AREA", (7, 4, 2), 200, "7fb0ff", 3, (0, 0, 1))
bpy.ops.render.render(write_still=True)
