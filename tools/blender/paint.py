def mapn(nt,sx,sy,sz,detail=4,rough=.55):
    tc=nt.nodes.new('ShaderNodeTexCoord'); m=nt.nodes.new('ShaderNodeMapping'); m.inputs['Scale'].default_value=(sx,sy,sz)
    n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=1; n.inputs['Detail'].default_value=detail; n.inputs['Roughness'].default_value=rough
    nt.links.new(tc.outputs['Object'],m.inputs[0]); nt.links.new(m.outputs[0],n.inputs['Vector']); return n.outputs[0]
def paint(name,c,light,metal=0.0,rough=.4,coat=0,wear=1.0,rust=.5,grime=1.0):
    # cat bergaya lukisan: gradasi, bercak, goresan, aliran karat, debu bawah, tepi terkelupas
    m,nt,b=newmat(name); L=nt.links.new; base=hexc(c); lum=.3*base[0]+.6*base[1]+.1*base[2]
    g=nt.nodes.new('ShaderNodeNewGeometry'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); L(g.outputs['Position'],s.inputs[0])
    dark=tuple(x*.50 for x in base[:3])+(1,)
    cc=ramp(nt,s.outputs['Z'],.1,1.5,dark,base)
    cc=mix(nt,1.0,cc,ramp(nt,noise(nt,1.9,3,.5),.46,.52,(.80,.80,.84,1),(1.04,1.04,1.04,1)),'MULTIPLY')
    cc=mix(nt,1.0,cc,ramp(nt,noise(nt,11,5,.6),.40,.47,(.84,.84,.87,1),(1,1,1,1)),'MULTIPLY')
    st_=ramp(nt,mapn(nt,7,7,.55,4),.60,.66)                       # aliran karat vertikal
    cc=mix(nt,mix(nt,1.0,st_,(.62*rust,)*3+(1,),'MULTIPLY'),cc,hexc('6b2f1c'))
    scr=ramp(nt,mapn(nt,3,3,55,2),.70,.72)                         # goresan tipis
    cc=mix(nt,mix(nt,1.0,scr,(.45*wear,)*3+(1,),'MULTIPLY'),cc,hexc(light))
    e=edge(nt,.03); ch=mix(nt,1.0,e,ramp(nt,noise(nt,16,5,.7),.36,.44),'MULTIPLY')
    cc=mix(nt,ch,cc,hexc(light))
    chip=ramp(nt,noise(nt,7.5,8,.75),.685,.70)                     # cat terkelupas
    cc=mix(nt,mix(nt,1.0,chip,(.75*wear,)*3+(1,),'MULTIPLY'),cc,hexc('4a3a44'))
    L(cc,b.inputs['Base Color']); L(ramp(nt,noise(nt,5,6,.6),.35,.7,(.34,.34,.34,1),(.66,.66,.66,1)),b.inputs['Roughness']); b.inputs['Specular IOR Level'].default_value=.42
    bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.22; bp.inputs['Distance'].default_value=.012; L(noise(nt,22,6,.65),bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
    return m
