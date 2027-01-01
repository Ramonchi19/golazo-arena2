# Bola de nieve del Yeti: bola con bultos y hielo encajado, la misma bola partida en trozos, trozos sueltos, bloques de hielo y montón.
# Color: r = hielo (0 nieve, 1 hielo), g = qué tan hundido (sombra)
import bpy, sys, math, random
from mathutils import Vector as V, noise, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True); C=bpy.context; random.seed(7); OUT=sys.argv[-1]
def act(o):
    for x in C.selected_objects: x.select_set(False)
    o.select_set(True); C.view_layer.objects.active=o
def modif(o,t,**k):
    act(o); m=o.modifiers.new('m',t)
    for a,b in k.items(): setattr(m,a,b)
    bpy.ops.object.modifier_apply(modifier='m')
def pinta(o,f):
    m=o.data
    for c in list(m.color_attributes): m.color_attributes.remove(c)
    ca=m.color_attributes.new('Col','FLOAT_COLOR','CORNER')
    for p in m.polygons:
        for i in p.loop_indices: r,g=f(m.vertices[m.loops[i].vertex_index].co,p); ca.data[i].color=(r,g,0,1)
    m.color_attributes.active_color=ca; m.color_attributes.render_color_index=0
def bulto(d,s): return .085*noise.noise(d*1.7+s)+.060*noise.noise(d*3.6+s*2)+.028*noise.noise(d*8.0+s*3)
def bola(n,r,s,tri,sub=5):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1); o=C.object; o.name=n
    for v in o.data.vertices: d=v.co.normalized(); v.co=d*(1+bulto(d,s)*1.75)*r
    modif(o,'DECIMATE',ratio=tri/len(o.data.polygons)); 
    for p in o.data.polygons: p.use_smooth=True
    return o
S=V((3.1,8.2,1.7)); h_=lambda d: max(0,min(1,.35-bulto(d.normalized(),S)*4.2))
def casco(n,pts,bisel=.03):
    import bmesh
    b=bmesh.new()
    for p in pts: b.verts.new(p)
    bmesh.ops.convex_hull(b,input=b.verts); bmesh.ops.delete(b,geom=[v for v in b.verts if not v.link_faces],context='VERTS'); m=bpy.data.meshes.new(n); b.to_mesh(m); b.free(); o=bpy.data.objects.new(n,m); C.collection.objects.link(o)
    if bisel: modif(o,'BEVEL',width=bisel,segments=1)
    for p in o.data.polygons: p.use_smooth=False
    return o
def hielo(n,l,a,al):   # bloque partido: prisma chueco con una punta rota
    P=[]
    for z in(-1,1):
        k=5; g=random.random()*6
        for i in range(k): t=g*.1+i/k*math.tau+random.uniform(-.3,.3); q=random.uniform(.7,1.1)*(1 if z<0 else random.uniform(.45,.85)); P.append((math.cos(t)*a*q,math.sin(t)*al*q,z*l*random.uniform(.75,1.05)))
    return casco(n,P,.018)
todo=[]
B=bola('bola',1.0,S,1300)
# ---- partir la misma bola en trozos (celdas al azar) ----
sem=[]
while len(sem)<15:
    d=V((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))).normalized()*random.uniform(.30,.80)
    if all((d-q).length>.42 for q in sem): sem.append(d)
import bmesh
for i,a in enumerate(sem):
    o=B.copy(); o.data=B.data.copy(); o.name='parte%02d'%i; C.collection.objects.link(o); b=bmesh.new(); b.from_mesh(o.data); tapa=b.faces.layers.int.new('tapa')
    for j,q in enumerate(sem):
        if i==j: continue
        n=(q-a); g=b.verts[:]+b.edges[:]+b.faces[:]; r=bmesh.ops.bisect_plane(b,geom=g,plane_co=(a+q)/2+n.normalized()*(-.006),plane_no=n.normalized(),clear_outer=True)
        e=[x for x in r['geom_cut'] if isinstance(x,bmesh.types.BMEdge)]
        if e:
            f=bmesh.ops.holes_fill(b,edges=e,sides=0)['faces']
            for x in f: x[tapa]=1; x.smooth=False
    if len(b.faces)<4: b.free(); bpy.data.objects.remove(o); continue
    # la cara rota no es plana: se subdivide y se arruga
    F=[f for f in b.faces if f[tapa]]; R=bmesh.ops.triangulate(b,faces=F); F=[f for f in b.faces if f[tapa]]; bmesh.ops.subdivide_edges(b,edges=list({e for f in F for e in f.edges if all(x[tapa] for x in e.link_faces)}),cuts=1,use_grid_fill=True)
    for v in b.verts:
        if all(f[tapa] for f in v.link_faces): v.co+=V((noise.noise(v.co*5),noise.noise(v.co*5+V((9,0,0))),noise.noise(v.co*5+V((0,9,0)))))*.07
    ce=sum((v.co for v in b.verts),V((0,0,0)))/len(b.verts)
    for v in b.verts: v.co-=ce
    ca=[f[tapa] for f in b.faces]; b.to_mesh(o.data); b.free(); o.location=ce
    pinta(o,lambda co,p,ca=ca,ce=ce:((.42,.55) if ca[p.index] else (0,h_(co+ce)))); todo.append(o)
# ---- hielo encajado en la bola entera ----
L=[]
for i in range(12):
    d=V((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))).normalized(); h=hielo('h',random.uniform(.30,.46),random.uniform(.17,.26),random.uniform(.12,.18)); h.matrix_world=Matrix.Translation(d*.98)@(d+V((random.uniform(-.7,.7),random.uniform(-.7,.7),random.uniform(-.7,.7)))*.8).to_track_quat('Z','Y').to_matrix().to_4x4(); act(h); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); pinta(h,lambda co,p:(1,.2)); L.append(h)
pinta(B,lambda co,p:(0,h_(co)))
act(B)
for h in L: h.select_set(True)
bpy.ops.object.join(); todo.append(B)
for i in range(3): h=hielo('hielo%d'%i,random.uniform(.34,.46),random.uniform(.28,.38),random.uniform(.20,.30)); pinta(h,lambda co,p:(1,.2)); todo.append(h)
for i in range(3):   # trozos sueltos de nieve apretada
    s=V((i*7.3+2,i*3.1,5)); o=bola('trozo%d'%i,.5,s,120,4)
    for v in o.data.vertices: v.co.x*=[1.15,.8,1.0][i]; v.co.z*=[.62,.9,.75][i]; v.co+=V((noise.noise(v.co*2.6+s),noise.noise(v.co*2.6-s),0))*.16
    modif(o,'DECIMATE',ratio=.9); pinta(o,lambda co,p,s=s:(0,max(0,min(1,.45-bulto(co.normalized(),s)*4)))); todo.append(o)
def monton():
    vs=[];fs=[];nr,na=11,30
    for i in range(nr+1):
        for j in range(na): r=i/nr; a=j/na*math.tau; q=V((math.cos(a)*r,math.sin(a)*r,0)); bo=1+.20*noise.noise(V((math.cos(a),math.sin(a),0))*1.9+S); z=(1-r*r)**1.25*.55+(.16*noise.noise(q*3.1+S)+.09*noise.noise(q*7+S))*(1-r**3); vs.append((q.x*bo,q.y*bo,max(0,z) if i<nr else -.04))
    for i in range(nr):
        for j in range(na): a=i*na+j; b=i*na+(j+1)%na; fs.append((a,a+na,b+na,b))
    m=bpy.data.meshes.new('monton'); m.from_pydata(vs,[],fs); m.update(); o=bpy.data.objects.new('monton',m); C.collection.objects.link(o); act(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.002); bpy.ops.object.mode_set(mode='OBJECT')
    if sum(p.normal.z*p.area for p in o.data.polygons)<0: o.data.flip_normals()
    for p in o.data.polygons: p.use_smooth=True
    pinta(o,lambda co,p:(0,max(0,min(1,.18-noise.noise(co*3.1+S)*.9)))); return o
todo.append(monton())
for o in todo: print('TRI',o.name,sum(len(p.vertices)-2 for p in o.data.polygons))
for x in C.selected_objects: x.select_set(False)
for o in todo: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_normals=True,export_materials='NONE',export_vertex_color='ACTIVE',export_texcoords=False,export_yup=True)
