# Losas de cancha para el súper tiro de los pesados: pasto arriba, tierra quebrada abajo, cada una distinta. Y piedras.
# Color: r = pasto, g = qué tan abajo (0 arriba, 1 punta de abajo)
import bpy, bmesh, sys, math, random
from mathutils import Vector as V, noise
bpy.ops.wm.read_factory_settings(use_empty=True); C=bpy.context; random.seed(11); OUT=sys.argv[-1]; todo=[]
def sale(n,vs,fs,top,gr):
    m=bpy.data.meshes.new(n); m.from_pydata(vs,[],fs); m.update(); o=bpy.data.objects.new(n,m); C.collection.objects.link(o)
    b=bmesh.new(); b.from_mesh(m); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(m); b.free()
    ca=m.color_attributes.new('Col','FLOAT_COLOR','CORNER'); m.color_attributes.active_color=ca; m.color_attributes.render_color_index=0
    for p in m.polygons:
        p.use_smooth=False; t=1 if all(i in top for i in p.vertices) else 0
        for l in p.loop_indices: z=m.vertices[m.loops[l].vertex_index].co.z; ca.data[l].color=(t,max(0,min(1,-z/gr)),0,1)
    print('TRI',n,sum(len(p.vertices)-2 for p in m.polygons)); todo.append(o)
for k in range(6):
    n=random.choice([7,8,9]); lar=random.uniform(.50,.62); an=random.uniform(.34,.48); g=random.uniform(.34,.50); S=V((k*9.1,k*3.7,2)); vs=[];fs=[]
    R=[]
    for i in range(n):   # contorno quebrado: esquinas, no redondo
        a=i/n*math.tau+random.uniform(-.22,.22); q=random.uniform(.74,1.16); R.append((math.cos(a)*lar*q,math.sin(a)*an*q))
    anillos=[(0,1.0,0),(0,.985,.045),(1,.93,.35),(2,.70,.72)]   # orilla de pasto, pared, pared rota
    top=set()
    for h,(t,e,z) in enumerate(anillos):
        for i,(x,y) in enumerate(R):
            p=V((x,y,0))*e; d=noise.noise_vector(V((x*2.6,y*2.6,z*3))+S)*(.0 if h<2 else .17*h/2); zz=-g*z*(1+.5*noise.noise(V((x*3,y*3,5))+S)*(h>1)); vs.append((p.x+d.x,p.y+d.y,zz+(.035*noise.noise(V((x*4,y*4,0))+S) if h==0 else 0)))
    ce=len(vs); vs.append((0,0,.05)); top=set(range(n))|{ce}; fo=len(vs); vs.append((random.uniform(-.12,.12),random.uniform(-.1,.1),-g*1.08))
    for i in range(n):
        j=(i+1)%n; fs.append((ce,i,j))
        for h in range(3): a=h*n; b=(h+1)*n; fs+= [(a+i,b+i,b+j),(a+i,b+j,a+j)]
        fs.append((3*n+i,fo,3*n+j))
    sale('losa%d'%k,vs,fs,top,g)
for k in range(3):
    b=bmesh.new()
    for i in range(16): d=V((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))).normalized(); b.verts.new((d.x*.5*random.uniform(.8,1.15),d.y*.38*random.uniform(.8,1.15),d.z*.34*random.uniform(.8,1.15)))
    bmesh.ops.convex_hull(b,input=b.verts); bmesh.ops.delete(b,geom=[v for v in b.verts if not v.link_faces],context='VERTS'); b.verts.index_update(); vs=[v.co[:] for v in b.verts]; fs=[[v.index for v in f.verts] for f in b.faces]; b.free(); sale('roca%d'%k,vs,fs,set(),.5)
for o in todo: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_normals=True,export_materials='NONE',export_vertex_color='ACTIVE',export_texcoords=False,export_yup=True)
