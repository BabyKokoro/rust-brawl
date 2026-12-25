"""Models and renders the War Face app icon.

Usage: python3 tools/blender/logo.py 1024 128 /tmp/logo.png, then tools/blender/icons.py /tmp/logo.png
Needs: pip install bpy
"""
import bpy, sys, math, random
from mathutils import Vector, Matrix, Euler
SIZE, SPP, OUT = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
import addon_utils; addon_utils.enable('cycles', default_set=True)
sc=bpy.context.scene; col=sc.collection; random.seed(4)
def hexc(h):
    c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)+(1,)
def mat(name,c,metal=0,rough=.35,edge=None,wear=0,coat=0,under='3a1d14'):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; L=nt.links.new
    b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.12
    b.inputs['Base Color'].default_value=hexc(c)
    if not wear: return m
    tc=nt.nodes.new('ShaderNodeTexCoord')
    def noise(s,d=10,r=.65):
        n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=s; n.inputs['Detail'].default_value=d; n.inputs['Roughness'].default_value=r; L(tc.outputs['Object'],n.inputs['Vector']); return n.outputs[0]
    def ramp(src,a,z,inv=False):
        r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=a; e[1].position=z
        if inv: e[0].color=(1,1,1,1); e[1].color=(0,0,0,1)
        L(src,r.inputs[0]); return r.outputs[0]
    def mixc(f,a,z):
        n=nt.nodes.new('ShaderNodeMix'); n.data_type='RGBA'; L(f,n.inputs[0])
        for s,v in((n.inputs[6],a),(n.inputs[7],z)):
            if isinstance(v,tuple): s.default_value=v
            else: L(v,s)
        return n.outputs[2]
    def mul(a,z):
        n=nt.nodes.new('ShaderNodeMath'); n.operation='MULTIPLY'; L(a,n.inputs[0]); L(z,n.inputs[1]); return n.outputs[0]
    bv=nt.nodes.new('ShaderNodeBevel'); bv.samples=8; bv.inputs['Radius'].default_value=.035
    g=nt.nodes.new('ShaderNodeNewGeometry'); d=nt.nodes.new('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; L(bv.outputs[0],d.inputs[0]); L(g.outputs['Normal'],d.inputs[1])
    ed=ramp(d.outputs['Value'],.86,.98,True); chip=mul(ed,ramp(noise(9),.40,.52)); spots=ramp(noise(3.2),.70-.12*wear,.72-.12*wear)
    n1=ramp(noise(5),.3,.75); dark=tuple(x*.55 for x in hexc(c)[:3])+(1,)
    base=mixc(n1,dark,hexc(c)); rust=mixc(ramp(noise(22),.35,.65),hexc(under),hexc('a34a1c'))
    cc=mixc(spots,base,rust); cc=mixc(chip,cc,hexc(edge or 'e8e2dc')); L(cc,b.inputs['Base Color'])
    mx=nt.nodes.new('ShaderNodeMath'); mx.operation='MAXIMUM'; L(chip,mx.inputs[0]); mx.inputs[1].default_value=metal; L(mx.outputs[0],b.inputs['Metallic'])
    r=nt.nodes.new('ShaderNodeMapRange'); L(spots,r.inputs[0]); r.inputs[3].default_value=rough; r.inputs[4].default_value=.85; L(r.outputs[0],b.inputs['Roughness'])
    bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.25; bp.inputs['Distance'].default_value=.02; L(noise(14),bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
    return m
def emis(name,c,s):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=hexc(c); b.inputs['Emission Color'].default_value=hexc(c); b.inputs['Emission Strength'].default_value=s; return m
OR=mat('or','f2701c',0,.32,'ffe1b0',.55,.6); YE=mat('ye','ffb21e',0,.32,'fff0c0',.35,.6); ST=mat('st','c9ccd6',.85,.33,'ffffff',.35); DK=mat('dk','2a2636',.6,.42,'8b86a8',.2); RB=mat('rb','15131c',0,.62); CH=mat('ch','f2f3f8',.9,.2)
BONEM=mat('bone','fff2dc',0,.4,'ffffff',.7); RED=mat('red','c22a26',0,.3,'ffc9b0',.45,.6); CY=emis('cy','00b8ff',3.2); WARM=emis('warm','ffd58a',9); HOT=emis('hot','ff5a1e',6)
def ob(me,m,name='o'):
    o=bpy.data.objects.new(name,me); col.objects.link(o); me.materials.clear(); me.materials.append(m); return o
def bev(o,w,seg=4):
    b=o.modifiers.new('b','BEVEL'); b.width=w; b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=.5
    for p in o.data.polygons: p.use_smooth=True
    w_=o.modifiers.new('w','WEIGHTED_NORMAL'); w_.keep_sharp=True
    return o
def poly(pts,y0,y1,m,b=.03):          # extruded XZ outline (counter clockwise seen from the front, -Y)
    n=len(pts); v=[(x,y0,z) for x,z in pts]+[(x,y1,z) for x,z in pts]
    f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    me=bpy.data.meshes.new('p'); me.from_pydata(v,[],f); me.update()
    import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    return bev(ob(me,m),b)
def box(c,s,m,rot=(0,0,0),b=.03):
    o=poly([(-s[0]/2,-s[2]/2),(s[0]/2,-s[2]/2),(s[0]/2,s[2]/2),(-s[0]/2,s[2]/2)],-s[1]/2,s[1]/2,m,b); o.location=c; o.rotation_euler=rot; return o
def cone(p,d,r,l,m,r2=.0,n=28):
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r2,depth=l); o=bpy.context.object; d=Vector(d).normalized()
    o.rotation_euler=d.to_track_quat('Z','Y').to_euler(); o.location=Vector(p)+d*l/2; o.data.materials.append(m)
    for q in o.data.polygons: q.use_smooth=len(q.vertices)<5
    if r2: bev(o,min(r2,r)*.18,3)
    return o
def bolt(x,y,z,r=.055,m=None): cone((x,y,z),(0,-1,0),r,.045,m or CH,r*.86,6)
def ring(c,R,r,m,axis=(0,1,0),seg=96):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=seg,minor_segments=20,location=c); o=bpy.context.object; o.rotation_euler=Vector(axis).to_track_quat('Z','Y').to_euler(); o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth=True
    return o
def concept_face():
    # War Face: slanted headlights, a steel grille and a bumper full of teeth
    poly([(-1.14,-.38),(1.14,-.38),(1.26,.10),(1.02,.62),(.54,.80),(-.54,.80),(-1.02,.62),(-1.26,.10)],-.1,.75,OR,.10)
    poly([(-.42,.26),(.42,.26),(.49,.98),(.28,1.15),(-.28,1.15),(-.49,.98)],-.20,.6,YE,.08)      # hood scoop
    poly([(-.30,.56),(.30,.56),(.33,.90),(.19,1.02),(-.19,1.02),(-.33,.90)],-.27,-.1,RB,.035)
    for i in range(3): box((0,-.29,.65+.12*i),(.54-.05*i,.07,.045),CH,b=.018)
    box((0,-.21,.40),(.13,.05,.22),RED,b=.015)
    for s in (-1,1):
        q=[(s*.40,.12),(s*1.06,.24),(s*1.12,.62),(s*.44,.32)]; q=q if s>0 else q[::-1]
        c=(sum(p[0] for p in q)/4,sum(p[1] for p in q)/4)
        big=[(c[0]+(x-c[0])*1.18,c[1]+(z-c[1])*1.40) for x,z in q]
        poly(big,-.22,.05,DK,.04); poly(q,-.28,-.12,CY,.03)
        # a small dark pupil makes the lamp look angry
        cone((s*.71,-.265,.325),(0,-1,0),.105,.03,DK,.10,36); cone((s*.71,-.29,.325),(0,-1,0),.058,.02,WARM,.055,30)
        brow=[(s*.28,.36),(s*.38,.25),(s*1.22,.60),(s*1.22,.84)]; brow=brow if s>0 else brow[::-1]
        poly(brow,-.44,.10,YE,.055)
        for a in (.42,.72,1.04): bolt(s*a,-.44,.37+(a-.42)*.58,.05)
        # war paint on the cheek
        for k in range(2): poly([(s*(.62+.16*k),-.02),(s*(.70+.16*k),-.02),(s*(.78+.16*k),-.30),(s*(.70+.16*k),-.30)][::s],-.125,-.05,BONEM,.006)
        # tyre with fat blocks
        poly([(s*1.02,-.92),(s*1.46,-.92),(s*1.52,-.80),(s*1.52,.02),(s*1.44,.12),(s*1.02,.12)][::s],-.02,.75,RB,.07)
        for k in range(5): box((s*1.29,-.05,-.78+.19*k),(.44,.10,.10),DK,(0,s*.30,0),b=.025)
        for k in range(3):
            p=(s*(.66+.18*k),.10,.76-.05*k); d=(s*.42,-.05,1); cone(p,d,.085,.42-.06*k,ST,.070); e=Vector(p)+Vector(d).normalized()*(.42-.06*k); cone(e-Vector(d).normalized()*.03,d,.092,.05,DK,.088); cone(e+Vector(d).normalized()*.012,d,.058,.02,HOT,.055)
    poly([(-.90,-.36),(.90,-.36),(.98,.08),(-.98,.08)],-.22,.1,DK,.045)
    for i in range(9): box((-.76+.19*i,-.26,-.14),(.075,.10,.38),CH,b=.025)
    poly([(-1.42,-.70),(1.42,-.70),(1.52,-.47),(1.38,-.26),(-1.38,-.26),(-1.52,-.47)],-.50,.0,ST,.07)
    for i in range(6): bolt(-1.15+.46*i,-.50,-.37,.055,DK)
    for i in range(7):
        x=-1.20+.40*i; cone((x,-.40,-.62),(0,-.42,-1),.145,.50 if i%2==0 else .36,CH)
    for s in (-1,1): cone((s*1.44,-.25,-.47),(s*1,-.35,.12),.11,.34,CH)

concept_face()
# backdrop: sunset panel with a low sun
def back():
    sunm=bpy.data.materials.new('sun'); sunm.use_nodes=True; nt=sunm.node_tree; nt.nodes.clear(); L=nt.links.new
    g=nt.nodes.new('ShaderNodeNewGeometry'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); L(g.outputs['Position'],s.inputs[0]); mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=SUN[1]-1.95; mr.inputs[2].default_value=SUN[1]+1.4; L(s.outputs['Z'],mr.inputs[0])
    r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].color=hexc('ff4f5e'); e[1].color=hexc('ffd257'); k=e.new(.45); k.color=hexc('ff9438'); L(mr.outputs[0],r.inputs[0])
    em=nt.nodes.new('ShaderNodeEmission'); L(r.outputs[0],em.inputs[0]); o=nt.nodes.new('ShaderNodeOutputMaterial'); L(em.outputs[0],o.inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=14,location=(0,2.6,0),rotation=(math.pi/2,0,0)); o=bpy.context.object
    m=bpy.data.materials.new('bg'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); L=nt.links.new
    g=nt.nodes.new('ShaderNodeNewGeometry'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); L(g.outputs['Position'],s.inputs[0])
    mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=-2.3; mr.inputs[2].default_value=2.3; L(s.outputs['Z'],mr.inputs[0])
    r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].color=hexc('c2264f'); e[1].color=hexc('140c38'); e[1].position=1
    for p,c in ((.30,'8a2280'),(.60,'3f1c86')): k=e.new(p); k.color=hexc(c)
    L(mr.outputs[0],r.inputs[0]); em=nt.nodes.new('ShaderNodeEmission'); L(r.outputs[0],em.inputs[0]); em.inputs[1].default_value=.95
    out=nt.nodes.new('ShaderNodeOutputMaterial'); L(em.outputs[0],out.inputs[0]); o.data.materials.append(m)
    sx,sz=SUN; bpy.ops.mesh.primitive_circle_add(vertices=128,radius=1.95,fill_type='NGON',location=(sx,2.5,sz),rotation=(math.pi/2,0,0)); bpy.context.object.data.materials.append(sunm)
pos,tgt=(1.7,-8.0,.65),(0,0,.0)
k=(2.5-pos[1])/(tgt[1]-pos[1]); SUN=(pos[0]+(tgt[0]-pos[0])*k,pos[2]+(tgt[2]-pos[2])*k+.25)
back()
def area(loc,e,c,size,tgt=(0,0,0)):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.color=hexc(c)[:3]; l.size=size; o=bpy.data.objects.new('l',l); col.objects.link(o); o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); o.visible_camera=False
area((-2.6,-4.2,4.2),420,'fff1dd',2.4); area((3.8,-2.2,.6),230,'ff5fa8',1.6); area((-4,-1.4,-1.2),170,'35c8ff',1.6); area((0,1.6,3.6),330,'ffb067',2.2); area((0,-6,-3.2),170,'ffd9c0',4); area((.6,-7.5,2.2),130,'ffffff',5)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=hexc('8a6cc0'); w.node_tree.nodes['Background'].inputs[1].default_value=.7
cam=bpy.data.cameras.new('c'); cam.lens=74; co=bpy.data.objects.new('c',cam); col.objects.link(co)
co.location=pos; co.rotation_euler=(Vector(tgt)-Vector(pos)).to_track_quat('-Z','Y').to_euler(); sc.camera=co
r=sc.render; r.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=SPP; sc.cycles.use_adaptive_sampling=True; sc.cycles.adaptive_threshold=.03; sc.cycles.max_bounces=6
try: sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'
except Exception as x: print('nodenoise',x)
r.resolution_x=r.resolution_y=SIZE; r.filepath=OUT; sc.view_settings.view_transform='Khronos PBR Neutral'; sc.view_settings.exposure=-.25
bpy.ops.render.render(write_still=True)
