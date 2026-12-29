# Piezas CHICAS de Leyendas hechas en Blender (v380): fuente, cascada de piedra con musgo, enredadera, laurel en maceta y palma.
# Se esculpe una versión con miles de hojas/piedras, se hace otra ligera y se le "hornea" encima la pintura con sus sombras (como las piezas de Tripo).
# uso: python3 leyendas_blender.py SALIDA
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


PI,PO,MU,OR=lin('#dcc3a0'),lin('#c4a680'),lin('#6f8f3c'),lin('#c2944a')
def piedra(A,x0,x1,y0,y1,z0,z1,r,musgo=.35,col=None,b=.07):   # sillar gastado con musgo arriba
    m=bmesh.new();bmesh.ops.create_cube(m,size=1)
    for v in m.verts: v.co=Vector((x0+(v.co.x+.5)*(x1-x0),y0+(v.co.y+.5)*(y1-y0),z0+(v.co.z+.5)*(z1-z0)))
    bmesh.ops.bevel(m,geom=m.edges[:],offset=min(b,(x1-x0)*.3,(y1-y0)*.3,(z1-z0)*.3),segments=2,affect='EDGES',profile=.6);bmesh.ops.subdivide_edges(m,edges=[e for e in m.edges if e.calc_length()>.4],cuts=2,use_grid_fill=True)
    for v in m.verts: v.co+=Vector([.03*noise.noise(v.co*1.7+Vector((k*9,0,0))) for k in range(3)])
    base=var(col or r.choice((PI,PI,PO)),r,.09);m.normal_update();V=[tuple(v.co) for v in m.verts];m.verts.index_update()
    for f in m.faces:
        c=f.calc_center_median();k=noise.noise(c*1.3)+.35*noise.noise(c*4);A.add([V[v.index] for v in f.verts],[tuple(range(len(f.verts)))],var(MU,r,.12) if f.normal.z>.45 and k>.32-musgo or (musgo>.3 and c.z>z1-.22 and k>.30) else [min(1,x*(1+.10*k)) for x in base])
AO_D=.45
# fuente de tres platos
limpia();r=random.Random(3);A=Alta()
torno(A,[(0,1.20),(.10,1.22),(.42,1.16),(.50,1.28),(.64,1.30),(.66,1.12),(.46,1.02)],PI,56);torno(A,[(.3,.34),(.55,.30),(.75,.20),(1.15,.17),(1.35,.26),(1.42,.30)],PO,28)
torno(A,[(1.36,.22),(1.44,.52),(1.56,.80),(1.66,.84),(1.68,.72),(1.56,.60)],PI,44);torno(A,[(1.5,.18),(1.7,.13),(2.0,.11),(2.12,.18)],PO,24);torno(A,[(2.10,.14),(2.16,.34),(2.26,.48),(2.33,.49),(2.34,.40),(2.24,.32)],PI,36);torno(A,[(2.2,.10),(2.42,.12),(2.52,.17),(2.62,.12),(2.70,.03)],OR,20)
for i in range(16): a=i*math.pi/8;b=bmesh.new();bmesh.ops.create_icosphere(b,subdivisions=2,radius=.085);A.bm(b,Matrix.Translation((1.27*math.cos(a),1.27*math.sin(a),.57)),OR)
a=A.obj('alta',True);hornea(a,ligera(a,.045,1700),'fuente',512,.07)
# cascada: escalones de piedra; frente hacia -y (se voltea al exportar igual que las demás). x -1.5..1.5, y 0 (frente) .. 11, z 0..10
limpia();AO_D=.6;r=random.Random(9);A=Alta();ESC=[(0,3.0,1.7),(3.0,6.2,4.6),(6.2,8.6,7.2),(8.6,11,10)]
for y0,y1,h in ESC:
    n=max(2,int(h/.85));
    for j in range(n):
        for i in range(3): piedra(A,-1.05+i*.70,-.35+i*.70,y0+.02*j,y0+.9,h*j/n,h*(j+1)/n-.02,r,.10)
    piedra(A,-1.1,1.1,y0+.5,y1+.2,h-.45,h-.05,r,.2)
    for s in(-1,1):
        hh=h+.75;n2=max(2,int(hh/.8))
        for j in range(n2): w=.10*(j%2);x0,x1=sorted((s*(1.0-w*.3),s*1.52));piedra(A,x0,x1,y0-.12+w,y0+.95,hh*j/n2,hh*(j+1)/n2-.02,r,.42 if j==n2-1 else .16)
        x0,x1=sorted((s*1.02,s*1.5));piedra(A,x0,x1,y0+.8,y1+.1,h-.6,h+.42,r,.5)
        for q in range(3):
            c=(s*r.uniform(1.12,1.42),y0+r.uniform(.1,.8),hh+.05);follaje(A,bola(c,.30,.7),70,.17,r,2 if q==0 else 0)
a=A.obj('alta');hornea(a,ligera(a,.10,3200),'cascada',1024,.14)
# enredadera colgada: 3 m de ancho
limpia();AO_D=.22;r=random.Random(12);A=Alta();T=[]
for i in range(13): x=-1.42+i*.237+r.uniform(-.05,.05);T.append((x,(.55+.95*abs(math.sin(i*1.9+.4)))*r.uniform(.8,1.1)))
def cortina(r):
    x,l=r.choice(T);t=r.random()**1.25;R=.17*(1-t*.72);n=Vector((r.gauss(0,1),-abs(r.gauss(0,1))-.15,r.gauss(0,.5))).normalized();return Vector((x+.05*math.sin(t*5+x*3),0,-t*l))+Vector((n.x*R*1.2,n.y*R*1.1,n.z*R)),n
follaje(A,cortina,1500,.165,r,26);follaje(A,caja(1.5,.17,.24,.10),420,.17,r,9);a=A.obj('alta');hornea(a,ligera(a,.040,900),'enredadera',512,.08)
# laurel en maceta
limpia();AO_D=.3;r=random.Random(6);A=Alta();torno(A,[(0,.30),(.06,.34),(.14,.30),(.42,.40),(.50,.47),(.60,.47),(.60,.36),(.52,.34)],PI,32);torno(A,[(.5,.07),(1.25,.06)],lin('#6b4a30'),12);follaje(A,bola((0,0,.62),.33,.5),160,.15,r,5);follaje(A,bola((0,0,1.55),.60,.95),640,.165,r,0);follaje(A,bola((0,0,2.32),.36,.95),260,.15,r,0)
a=A.obj('alta');hornea(a,ligera(a,.042,900),'laurel',512,.07)
# palma: tronco con anillos y hojas gorditas dobladas
limpia();AO_D=.35;r=random.Random(21);A=Alta();L=Alta();cx=lambda z:.26*math.sin(z*.42)
for T_,seg,pas in((A,18,46),(L,7,7)):
    V=[];F=[]
    for j in range(pas+1):
        z=3.6*j/pas;R=(.21-.075*z/3.6)*(1+(.13*(1-((z*3.2)%1)) if T_ is A else .05))+(.10*max(0,1-z*2.2))
        for i in range(seg): a=i*6.2832/seg;V.append((cx(z)+R*math.cos(a),R*math.sin(a),z))
    F=[(j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i) for j in range(pas) for i in range(seg)];T_.add(V,F,lambda f,s=seg:var(lin('#8a6440'),r,.10))
for k in range(12):
    an=k*2.39996;up=[.95,.55,.18][k%3];LG=1.75+.2*math.sin(k*2);top=Vector((cx(3.6),0,3.58))
    for T_,n in((A,22),(L,6)):
        V=[]
        for i in range(n+1):
            t=i/n;d=Vector((math.cos(an),math.sin(an),0));p=top+d*LG*t+Vector((0,0,up*t-1.65*t*t));lat=Vector((-d.y,d.x,0));w=.36*math.sin(math.pi*min(1,.10+t*.93))**.7
            if T_ is A: w*=.80+.20*(1-abs(((t*9)%1)*2-1))
            V+=[tuple(p+lat*w-Vector((0,0,.20*w/.36+.02))),tuple(p+Vector((0,0,.05))),tuple(p-lat*w-Vector((0,0,.20*w/.36+.02))),tuple(p-Vector((0,0,.06)))]
        F=[];[F.extend(((4*i,4*i+1,4*i+5,4*i+4),(4*i+1,4*i+2,4*i+6,4*i+5),(4*i+3,4*i,4*i+4,4*i+7),(4*i+2,4*i+3,4*i+7,4*i+6))) for i in range(n)];cv=lin(r.choice(('#5da53a','#74b845','#4b9236')))
        T_.add(V,F,lambda f,c=cv,n=n:[x*(.72+.55*(min(f)//4)/n)*(1.0 if (min(f)//4)%2 else .88) for x in c])
for i in range(4): b=bmesh.new();bmesh.ops.create_icosphere(b,subdivisions=2,radius=.13);M=Matrix.Translation((cx(3.6)+.20*math.cos(i*1.6),.20*math.sin(i*1.6),3.42));A.bm(b,M,lin('#e0a23a'));b=bmesh.new();bmesh.ops.create_icosphere(b,subdivisions=1,radius=.13);L.bm(b,M,lin('#e0a23a'))
hornea(A.obj('alta'),L.obj('baja'),'palma',512,.10)
