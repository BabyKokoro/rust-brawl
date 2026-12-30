"""A driver from head to boots, for the lobby and the result: python3 stand.py raze 640 64

The garage and the radio use the portraits of cast.py. tools/ui/prepare_people.py cuts all of them for the game."""
import sys; who, W, S = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
from cast import *
P_ = dict(
 raze=dict(pose={"spine04": [("y", 2)], "neck02": [("y", 4)], "head": [("z", -10)],
   "upperarm01.L": (.42, .42, -1, 0), "lowerarm01.L": (.55, -1.0, .10, 60), "upperarm01.R": (.38, -.42, -1, 0), "lowerarm01.R": (.75, 1.0, .22, -60),
   "upperleg01.L": (.05, .22, -1), "lowerleg01.L": (-.02, .08, -1), "upperleg01.R": (.10, -.22, -1), "lowerleg01.R": (0, -.08, -1)}, look=(0, 0)),
 slick=dict(pose={"spine04": [("x", 5)], "neck02": [("x", -4)], "head": [("z", -12), ("x", -5)],
   "upperarm01.L": (-.35, .80, -1), "lowerarm01.L": (.32, -.62, -.62), "upperarm01.R": (.10, -.38, -1), "lowerarm01.R": (.40, .02, -1),
   "upperleg01.L": (.05, .16, -1), "lowerleg01.L": (-.02, .02, -1), "upperleg01.R": (.18, -.14, -1), "lowerleg01.R": (-.05, -.02, -1)}, look=(0, 0)),
 warden=dict(pose={"upperarm01.L": (.15, .35, -1), "lowerarm01.L": (.30, -.12, -1), "upperarm01.R": (.60, -.62, .02), "lowerarm01.R": (.12, .62, .95, 0), "neck02": [("z", 6)], "head": [("z", 6)],
   "upperleg01.L": (.12, .14, -1), "lowerleg01.L": (-.02, .04, -1), "upperleg01.R": (-.10, -.12, -1), "lowerleg01.R": (-.12, -.02, -1)}, look=(0, .05)),
 magpie=dict(pose={"spine04": [("x", -4)], "neck02": [("z", -6)], "head": [("x", 6), ("y", 2)],
   "upperarm01.L": (-.40, .80, -1), "lowerarm01.L": (.32, -.62, -.62), "upperarm01.R": (-.40, -.80, -1), "lowerarm01.R": (.32, .62, -.62),
   "upperleg01.L": (.12, .16, -1), "lowerleg01.L": (-.05, .02, -1), "upperleg01.R": (0, -.10, -1), "lowerleg01.R": (-.02, 0, -1)}, look=(0, 0)))[who]
h = CAST[who](P_["pose"], P_["look"])
if h.size != 1: CAR.scale = (h.size,)*3; bpy.context.view_layer.update()
kit.PICTURE.width, kit.PICTURE.height, kit.PICTURE.samples, kit.PICTURE.path = W, W*2, S, f"/tmp/drv/stand_{who}.png"
evening_sky(.6, [(0, "6a4a9c"), (.4, "4a3a8a"), (1, "2a2460")]); scene.render.film_transparent = True; t = h.eye[2]*h.size
aim_camera((6, -1.7, 1.45), (0, 0, .97), 105); scene.render.image_settings.color_mode = "RGBA"; f = (0, 0, t-.45)
add_light("AREA", (2.2, -2.2, t+1.3), 150, "fff0dc", .9, f); add_light("AREA", (-1.5, 1.9, t+.7), 130, RIMC[who], .8, f); add_light("AREA", (-1.4, -2.0, t+.3), 40, "ff4fa8", .8, f); add_light("AREA", (2.6, 1.4, t-.2), 34, "7fb0ff", 1.4, f); add_light("AREA", (2.4, -1.0, .5), 26, "c9b8ff", 1.2, (0, 0, .4))
bpy.ops.render.render(write_still=True)
