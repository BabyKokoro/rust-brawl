"""Renders the 360 degree city backdrop used around the arena.

Usage: python3 tools/blender/skyline.py [width] [samples]
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
WIDTH = int(sys.argv[1]) if len(sys.argv) > 1 else 4096; SAMPLES = sys.argv[2] if len(sys.argv) > 2 else "48"
LOW, HIGH = -5.0, 40.0                                 # degrees shown above and below the horizon
sys.argv = ["x", "stylized", str(WIDTH), str(WIDTH // 2), SAMPLES, "/tmp/skyline.png"]
exec(open(HERE + "/props.py").read())
bpy.data.objects["ground"].hide_render = True
random.seed(4)
m, nt, b = newmat("sea"); nt.links.new(ramp(nt, noise(nt, .05, 4, .5), .47, .54, hexc("33276b"), hexc("74479c")), b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .25
mk("sea", [(-900, -900, -4), (900, -900, -4), (900, 900, -4), (-900, 900, -4)], [(0, 1, 2, 3)], m, 0, 1, None, 0)
WM = [winmat(c, l) for c, l in (("4a2c78", "ffcf6a"), ("5d3590", "ff9ad0"), ("40266e", "ffcf6a"))]; RF = flat("roof", "3a2262")
for ring, (count, dist, hs) in enumerate(((84, 230, (10, 16, 22, 30, 42)), (96, 310, (22, 34, 48, 64)))):
    for i in range(count):
        a = 2 * math.pi * (i + random.random() * .5) / count; d = dist + random.random() * 40; h = random.choice(hs); w_ = 11 + random.random() * 9
        e = E_((math.cos(a) * d, math.sin(a) * d, -4), a + math.pi / 2)
        o = b_(e, (0, 0, h / 2), (w_, 8, h), WM[(i + ring) % 3], bev=0, ol=.18); b_(e, (0, 0, h), (w_ + .6, 8.6, .7), RF, bev=0, ol=0)
        if i % 3 == 0: c_(e, (0, 0, h), (0, 0, h + 8), .2, RF, n=6, ol=0); b_(e, (0, 0, h + 8), (.9, .9, .9), REDL, bev=0, ol=0)
        elif i % 3 == 1: b_(e, (w_ * .2, 0, h + 1.6), (w_ * .35, 4, 3), RF, bev=0, ol=.1)
for a, s_ in ((1.2, 2.6), (2.6, 2.2), (4.1, 2.8), (5.5, 2.3)):  # harbour cranes
    e = E_((math.cos(a) * 170, math.sin(a) * 170, -4), a + math.pi / 2); e.scale = (s_,) * 3
    for sx in (-4, 4):
        for sy in (-2.5, 2.5): b_(e, (sx, sy, 6), (.7, .7, 12), CRN, ol=.05)
        c_(e, (sx, -2.5, 2), (sx, 2.5, 7), .16, CRN); c_(e, (sx, 2.5, 7), (sx, -2.5, 12), .16, CRN); b_(e, (sx, 0, 12), (.8, 5.6, .8), CRN, ol=.05)
    b_(e, (-3, 0, 12.8), (24, 1, 1), CRN, ol=.05); b_(e, (0, 0, 15), (.7, .7, 4), CRN, ol=.05); c_(e, (0, 0, 17), (-14, 0, 13.2), .1, STEEL, ol=0); c_(e, (0, 0, 17), (8, 0, 13.2), .1, STEEL, ol=0); b_(e, (5, 0, 13.8), (3, 2.2, 1.8), STEEL, ol=.04)
lathe([(0, 26), (.2, 26)], (0, 520, 42), (0, -1, 0), emis("sun", "ffe09a", 1.5), 96, 0, None, 0)
w = bpy.data.worlds.new("w"); w.use_nodes = True; sc.world = w; nt = w.node_tree; bg = nt.nodes["Background"]
tc = nt.nodes.new("ShaderNodeTexCoord"); s = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(tc.outputs["Generated"], s.inputs[0]); r = nt.nodes.new("ShaderNodeValToRGB"); e = r.color_ramp.elements
e[0].position = 0; e[0].color = hexc("ffb35c"); e[1].position = .75; e[1].color = hexc("1a1440")
for p, c in ((.07, "ff7a5a"), (.20, "d13c86"), (.42, "5a2a92")): q = e.new(p); q.color = hexc(c)
nt.links.new(s.outputs["Z"], r.inputs[0]); nt.links.new(r.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .95
light("SUN", (90, 400, 170), 3.0, "ffb070", .012, (0, 0, 0)); light("SUN", (-40, -80, 80), 1.6, "ffe2cc", .07, (0, 0, 0))
co = shoot((0, 0, 2), (0, 100, 2), 30); co.data.type = "PANO"
for t in (co.data, getattr(co.data, "cycles", None)):
    if t is not None and hasattr(t, "panorama_type"): t.panorama_type = "EQUIRECTANGULAR"
sc.render.use_border = True; sc.render.use_crop_to_border = True; sc.render.border_min_x = 0; sc.render.border_max_x = 1
sc.render.border_min_y = (LOW + 90) / 180; sc.render.border_max_y = (HIGH + 90) / 180
bpy.ops.render.render(write_still=True)
from PIL import Image
os.makedirs(ROOT + "/assets/textures", exist_ok=True); Image.open("/tmp/skyline.png").convert("RGB").save(ROOT + "/assets/textures/skyline.png")
