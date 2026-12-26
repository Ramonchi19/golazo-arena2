import bpy,numpy as np,math
from mathutils import Vector,noise
bpy.ops.wm.read_factory_settings(use_empty=True)
def vor(p,e,s=0): 
    d,_=noise.voronoi(Vector(p)*e+Vector((s,s*.7,s*.3))); return d[0],d[1]-d[0]
def malla(n,V,F,C):
    me=bpy.data.meshes.new(n); me.from_pydata(V,[],F); me.update(); ca=me.color_attributes.new('Color','FLOAT_COLOR','POINT')
    for i,c in enumerate(C): ca.data[i].color=c
    me.color_attributes.active_color=ca; me.polygons.foreach_set('use_smooth',[True]*len(F)); m=bpy.data.materials.new(n); me.materials.append(m)
    o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o)
# cráter: anillo de rocas apretadas, pared interior oscura, orilla de afuera que se pierde en el pasto
seg,ani=96,20; V=[];C=[];F=[]
for i in range(ani+1):
    t=i/ani; r0=.52+t*.78
    for j in range(seg):
        a=j/seg*2*math.pi; q=(math.cos(a),math.sin(a),0)
        n=noise.noise(Vector(q)*2.3)*.10+noise.noise(Vector(q)*5.1)*.05
        r=r0*(1+n*(.4+.8*t)); p=(math.cos(a)*r,math.sin(a)*r,0)
        P=Vector(p); W=Vector((noise.noise(P*2.6),noise.noise(P*2.6+Vector((7,1,3))),0))*.22
        d,e=vor(P+W,2.5); d2,e2=vor(P+W*2,5.6,3); cres=1-abs(noise.noise(P*4.2+W*3))*2.2
        bola=.55*max(0,1-d*1.25)+.25*max(0,1-d2*2)+.30*max(0,cres); g=min(1,.35+e*2.4)*min(1,.6+e2*2.5)
        alto=.72+.75*noise.noise(Vector(q)*1.7+Vector((3,3,0)))
        per=math.exp(-((t-.33)/.17)**2)+.30*math.exp(-((t-.60)/.20)**2)
        h=.012+per*alto*(.09+.20*bola); h*=min(1,(1-t)*5)
        V.append((p[0]+noise.noise(P*7)*.05,p[1]+noise.noise(P*7+Vector((5,5,5)))*.05,max(.004,h)))
        luz=(.45+.55*g)*(.42+2.6*h); luz*=.30+.70*min(1,t*3.0)
        c=[.42*luz+.03,.315*luz+.024,.235*luz+.018]; C.append((*c,1 if t<.74+.1*noise.noise(P*5) else max(0,min(1,(1-t)/.24))*(.55+.45*g)))
for i in range(ani):
    for j in range(seg):
        k=(j+1)%seg; F.append((i*seg+j,(i+1)*seg+j,(i+1)*seg+k,i*seg+k))
malla('crater',V,F,C)
for s in range(3):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=1); o=bpy.context.object; me=o.data; V=[];C=[]
    esc=((1.15,.85,.8),(.9,1.2,.75),(1,.95,1.1))[s]
    for v in me.vertices:
        q=v.co.copy(); d,e=vor(q,.95,3+s*4.1); k=.90+.16*min(1,e*1.6)+.07*noise.noise(q*4+Vector((s,0,0)))
        V.append(tuple(q[i]*k*esc[i] for i in range(3))); l=.35+.75*min(1,e*1.8)+.2*noise.noise(q*6); C.append((.36*l+.03,.29*l+.025,.24*l+.02,1))
    F=[tuple(p.vertices) for p in me.polygons]; bpy.data.objects.remove(o); malla('roca%d'%s,V,F,C)
bpy.ops.export_scene.gltf(filepath='/home/claude/ramonchi19/golazo-arena2/godot/vfx/rocas.glb',export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=True)
