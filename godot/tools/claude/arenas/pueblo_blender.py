# Piezas CHICAS del Pueblo hechas en Blender (v376): arbusto en maceta, seto con flores, piedra de orilla y empedrado.
# Se esculpe una versión con miles de hojas/piedras, se hace otra ligera y se le "hornea" encima la pintura con sus sombras (como las piezas de Tripo).
# uso: python3 pueblo_blender.py SALIDA
import bpy,bmesh,sys,math,random
from mathutils import Vector,Matrix,noise
OUT=sys.argv[-1]
def limpia():
    bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=24;s.view_settings.view_transform='Raw';s.world=bpy.data.worlds.new('w')
def lin(h): c=[int(h[i:i+2],16)/255 for i in(1,3,5)];return[x/12.92 if x<=.04045 else((x+.055)/1.055)**2.4 for x in c]
def pintura():   # color por vértice x sombra de contacto x luz de arriba
    m=bpy.data.materials.new('p');m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear()
    o=n.new('ShaderNodeOutputMaterial');e=n.new('ShaderNodeEmission');a=n.new('ShaderNodeVertexColor');a.layer_name='col';ao=n.new('ShaderNodeAmbientOcclusion');ao.inputs['Distance'].default_value=AO_D;ao.samples=12
    r=n.new('ShaderNodeMapRange');r.inputs['From Min'].default_value=.15;r.inputs['From Max'].default_value=.95;r.inputs['To Min'].default_value=.34;r.inputs['To Max'].default_value=1.0
    g=n.new('ShaderNodeNewGeometry');sp=n.new('ShaderNodeSeparateXYZ');r2=n.new('ShaderNodeMapRange');r2.inputs['From Min'].default_value=-1;r2.inputs['To Min'].default_value=.72;r2.inputs['To Max'].default_value=1.12
    mu=n.new('ShaderNodeMath');mu.operation='MULTIPLY';vm=n.new('ShaderNodeVectorMath');vm.operation='SCALE'
    l.new(ao.outputs['AO'],r.inputs[0]);l.new(g.outputs['Normal'],sp.inputs[0]);l.new(sp.outputs['Z'],r2.inputs[0]);l.new(r.outputs[0],mu.inputs[0]);l.new(r2.outputs[0],mu.inputs[1]);l.new(a.outputs['Color'],vm.inputs[0]);l.new(mu.outputs[0],vm.inputs['Scale']);l.new(vm.outputs[0],e.inputs['Color']);l.new(e.outputs[0],o.inputs['Surface']);return m
class Alta:
    def __init__(s): s.v=[];s.f=[];s.c=[]
    def add(s,V,F,col):
        k=len(s.v);s.v+=[tuple(p) for p in V]
        for f in F: s.f.append([i+k for i in f]);s.c.append(col if not callable(col) else col(f))
    def bm(s,b,M,col):
        b.verts.ensure_lookup_table();s.add([M@v.co for v in b.verts],[[v.index for v in f.verts] for f in b.faces],col)
    def obj(s,nom,suave=False):
        m=bpy.data.meshes.new(nom);m.from_pydata(s.v,[],s.f);a=m.color_attributes.new('col','FLOAT_COLOR','CORNER');i=0
        for f,c in zip(m.polygons,s.c):
            for _ in f.loop_indices: a.data[i].color=(*c,1);i+=1
        o=bpy.data.objects.new(nom,m);bpy.context.collection.objects.link(o);m.materials.append(pintura());return o
def var(c,r,k=.16): t=1+r.uniform(-k,k);return[min(1,x*t*(1+r.uniform(-.05,.05))) for x in c]
def hoja(A,p,n,r,t,col):   # hojita gordita doblada, casi pegada al volumen
    n=n.normalized();x=n.orthogonal().normalized();x=Matrix.Rotation(r.uniform(0,6.28),3,n)@x;y=n.cross(x);q=n*r.uniform(.25,.75)
    P=[p-x*t*.5,p-y*t*.34+q*t*.12,p+x*t*.62+q*t*.5,p+y*t*.34+q*t*.12,p+q*t*.30+n*t*.12,p-n*t*.2];A.add(P,[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(1,0,5),(2,1,5),(3,2,5),(0,3,5)],col)
def flor(A,p,n,r,t,col,cen):
    n=n.normalized();x=n.orthogonal().normalized();y=n.cross(x);g=r.uniform(0,6.28)
    for i in range(5):
        a=g+i*1.2566;d=x*math.cos(a)+y*math.sin(a);e=n.cross(d);c=p+n*t*.30;A.add([c,c+d*t*.5-e*t*.34+n*t*.10,c+d*t*.95-e*t*.16+n*t*.16,c+d*t*.95+e*t*.16+n*t*.16,c+d*t*.5+e*t*.34+n*t*.10,c-n*t*.5+d*t*.4],[(0,1,2,3,4),(1,0,5),(2,1,5),(3,2,5),(4,3,5),(0,4,5)],col)
    b=bmesh.new();bmesh.ops.create_icosphere(b,subdivisions=1,radius=t*.24);A.bm(b,Matrix.Translation(p+n*t*.42),cen)
def follaje(A,forma,N,t,r,flores):   # forma(u,v)->punto,normal
    V=[lin(h) for h in('#3f8f34','#4fa43c','#62b545','#357d33')]
    for i in range(N): p,n=forma(r);p=p+n*.05*noise.noise(p*3.1);hoja(A,p,(n+Vector([r.uniform(-.4,.4) for _ in'xyz'])),r,t*r.uniform(.8,1.25),var(r.choice(V),r,.14))
    puestas=[];k=0
    while len(puestas)<flores and k<4000:
        k+=1;p,n=forma(r)
        if n.z<-.35 or any((p-q).length<t*2.5 for q in puestas): continue
        puestas.append(p);c,ce=[('#fff4ea','#ffc83c'),('#ff7a5c','#ffe08a'),('#ffd24a','#e8803a')][len(puestas)%3];flor(A,p+n*t*.25,n,r,t*.92,lin(c),lin(ce))
def bola(c,R,ap=1.0):
    def f(r):
        n=Vector([r.gauss(0,1) for _ in'xyz']).normalized();p=Vector((n.x*R,n.y*R,n.z*R*ap));return p+Vector(c),Vector((n.x,n.y,n.z/ap)).normalized()
    return f
def caja(a,b,c,R):
    def f(r):
        while True:
            q=Vector((r.uniform(-a,a),r.uniform(-b,b),r.uniform(0,c)));k=r.choice('xxyyzzz')
            if k=='z': q.z=c
            elif k=='x': q.y=b*r.choice((-1,1))
            else: q.x=a*r.choice((-1,1))
            i=Vector((max(-a+R,min(a-R,q.x)),max(-b+R,min(b-R,q.y)),min(c-R,q.z)));d=q-i
            if d.length>1e-4: n=d.normalized();return i+n*R,n
    return f
def torno(A,perf,col,seg=40,M=Matrix()):
    V=[];F=[]
    for z,R in perf:
        for i in range(seg): a=i*2*math.pi/seg;w=1+.018*noise.noise(Vector((math.cos(a)*2,math.sin(a)*2,z*5)));V.append(M@Vector((R*w*math.cos(a),R*w*math.sin(a),z)))
    for j in range(len(perf)-1):
        for i in range(seg): F.append((j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i))
    F.append(tuple(range(seg))[::-1]);F.append(tuple((len(perf)-1)*seg+i for i in range(seg)));A.add(V,F,col)
def ligera(alta,vox,tri,extra=0.0):   # versión ligera: volumen soldado + menos triángulos, conserva la silueta gordita
    bpy.ops.object.select_all(action='DESELECT');o=alta.copy();o.data=alta.data.copy();bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True)
    for t,kw in(('REMESH',dict(mode='VOXEL',voxel_size=vox)),('SMOOTH',dict(factor=.5,iterations=3))):
        m=o.modifiers.new(t,t);[setattr(m,k,v) for k,v in kw.items()];bpy.ops.object.modifier_apply(modifier=m.name)
    m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,tri/max(1,sum(len(f.vertices)-2 for f in o.data.polygons)));bpy.ops.object.modifier_apply(modifier='d');return o
def hornea(alta,baja,nom,tam,ex):
    bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=baja;baja.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT');bpy.ops.object.shade_smooth()
    im=bpy.data.images.new(nom,tam,tam);m=bpy.data.materials.new(nom);m.use_nodes=True;n=m.node_tree.nodes;t=n.new('ShaderNodeTexImage');t.image=im;m.node_tree.links.new(t.outputs[0],n['Principled BSDF'].inputs['Base Color']);n.active=t;baja.data.materials.clear();baja.data.materials.append(m)
    for a in list(baja.data.color_attributes): baja.data.color_attributes.remove(a)
    alta.select_set(True);bpy.context.view_layer.objects.active=baja;bpy.ops.object.bake(type='EMIT',use_selected_to_active=True,cage_extrusion=ex,max_ray_distance=ex*3,margin=10);alta.select_set(False)
    im.pack();print('PIEZA',nom,len(baja.data.polygons));bpy.ops.export_scene.gltf(filepath=OUT+'/'+nom+'.glb',use_selection=True,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=92)
# 1. arbusto de dos bolas en maceta de barro
limpia();AO_D=.16;r=random.Random(5);A=Alta();ba=lin('#c0673c')
torno(A,[(0,.26),(.03,.29),(.30,.37),(.46,.42),(.47,.47),(.60,.49),(.62,.46),(.60,.41),(.52,.40)],ba);torno(A,[(.5,.0001),(.53,.40)],lin('#5a3a26'))
torno(A,[(.5,.075),(.8,.06),(1.0,.065)],lin('#7a4e30'),12);torno(A,[(1.3,.06),(1.75,.06)],lin('#7a4e30'),12)
for c,R,N,f in(((0,0,1.17),.50,1500,11),((0,0,1.98),.335,760,6)):
    b=bmesh.new();bmesh.ops.create_icosphere(b,subdivisions=3,radius=R*.95);A.bm(b,Matrix.Translation(c),lin('#2c6a2c'));follaje(A,bola(c,R,.94),N,.115,r,f)
a=A.obj('alta');hornea(a,ligera(a,.032,1500),'arbusto',512,.07)
# 2. seto bajo con flores
limpia();r=random.Random(9);A=Alta();b=bmesh.new();bmesh.ops.create_cube(b,size=1);A.bm(b,Matrix.Translation((0,0,.27))@Matrix.Diagonal((1.88,.62,.56,1)),lin('#2c6a2c'));follaje(A,caja(1.0,.37,.62,.20),2100,.12,r,17)
a=A.obj('alta');hornea(a,ligera(a,.034,900),'seto',512,.07)
# 3. piedra de la orilla: tres sillares gastados que se repiten
limpia();AO_D=.10;r=random.Random(3);A=Alta();x=-1.0
for w,c in((.70,'#eadbc6'),(.58,'#dcc8b2'),(.72,'#e6d2c2')):
    b=bmesh.new();bmesh.ops.create_cube(b,size=1);bmesh.ops.scale(b,vec=(w-.035,.52,.30),verts=b.verts);bmesh.ops.bevel(b,geom=b.edges[:],offset=.055,segments=3,affect='EDGES',profile=.6);bmesh.ops.subdivide_edges(b,edges=b.edges[:],cuts=3,use_grid_fill=True);sd=Vector((x*7,0,3))
    for v in b.verts: v.co+=v.normal*(.020*noise.noise(v.co*4+sd)+.010*noise.noise(v.co*11+sd))
    A.bm(b,Matrix.Translation((x+w/2,0,.15))@Matrix.Rotation(r.uniform(-.02,.02),4,'Z'),lin(c));x+=w
A2=A;b=bmesh.new();bmesh.ops.create_cube(b,size=1);A.bm(b,Matrix.Translation((0,0,.10))@Matrix.Diagonal((1.98,.44,.2,1)),lin('#8a7462'))
a=A.obj('alta');hornea(a,ligera(a,.022,420),'orilla',256,.04)
# 4. empedrado repetible de 4 x 4 m (se retrata desde arriba)
limpia();AO_D=.16;r=random.Random(12);A=Alta();S=4.0;filas=[.62,.72,.60,.70,.66,.70];y=0;C=['#e2cfb8','#d8c0a8','#e8d8c4','#dcc6b4','#d2bca6']
for h in filas:
    ws=[];q=0
    while q<S-.45: w=min(r.uniform(.62,1.12),S-q);w=S-q if S-q-w<.5 else w;ws.append(w);q+=w
    x=r.uniform(0,.5)
    for w in ws:
        b=bmesh.new();bmesh.ops.create_cube(b,size=1);bmesh.ops.scale(b,vec=(w-.055,h-.055,.2),verts=b.verts);bmesh.ops.bevel(b,geom=b.edges[:],offset=.06,segments=3,affect='EDGES');bmesh.ops.subdivide_edges(b,edges=b.edges[:],cuts=3,use_grid_fill=True);sd=Vector((x*5,y*5,1))
        for v in b.verts: v.co+=v.normal*(.022*noise.noise(v.co*3+sd)+.010*noise.noise(v.co*9+sd))
        cl=var(lin(r.choice(C)),r,.07);z=r.uniform(-.02,.02)
        for dx in(-S,0,S):
            for dy in(-S,0,S):
                if -.6<x+dx+w and x+dx<S+.6 and -.6<y+dy+h and y+dy<S+.6: A.bm(b,Matrix.Translation((x+dx+w/2,y+dy+h/2,z)),cl)
        x+=w
    y+=h
A.add([(-1,-1,.03),(5,-1,.03),(5,5,.03),(-1,5,.03)],[(0,1,2,3)],lin('#9a8068'));A.obj('piso');s=bpy.context.scene;ca=bpy.data.cameras.new('c');ca.type='ORTHO';ca.ortho_scale=S;o=bpy.data.objects.new('c',ca);o.location=(S/2,S/2,5);s.collection.objects.link(o);s.camera=o
s.render.resolution_x=s.render.resolution_y=1024;s.view_settings.view_transform='Standard';s.cycles.samples=32;s.render.filepath=OUT+'/empedrado.png';bpy.ops.render.render(write_still=True)
