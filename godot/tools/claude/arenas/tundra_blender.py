# Piezas CHICAS de la Tundra hechas en Blender (v379): picos_a y picos_b (tramos de 5 m), cristales, pino nevado y témpano. Colores de las piezas de Tripo.
# Se esculpe una versión con miles de hojas/piedras, se hace otra ligera y se le "hornea" encima la pintura con sus sombras (como las piezas de Tripo).
# uso: python3 tundra_blender.py SALIDA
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


HI=['#7db0de','#8dbce6','#6ea2d6','#9cc8ec'];NIE='#e6f2fa'
def suelta_caras(alta):   # versión ligera facetada: cada cara con sus propios vértices
    B=Alta()
    for f,c in zip(alta.f,alta.c): B.add([alta.v[i] for i in f],[tuple(range(len(f)))],c)
    return B
def cristal(A,L,x,y,z,R,H,inc,ang,r,nieve=0.0,lados=6):   # A detallada (cantos gastados), L ligera
    M=Matrix.Translation((x,y,z))@Matrix.Rotation(ang,4,'Z')@Matrix.Rotation(inc,4,'X')@Matrix.Rotation(r.uniform(0,1),4,'Z');q=[r.uniform(.85,1.15) for _ in range(lados)];pu=(R*r.uniform(-.25,.25),R*r.uniform(-.25,.25),H);hh=r.uniform(.62,.76)
    b=bmesh.new();V=[[b.verts.new((R*k*q[i]*math.cos(i*2*math.pi/lados),R*k*q[i]*math.sin(i*2*math.pi/lados),h)) for i in range(lados)] for k,h in((1.0,0),(.86,H*hh*r.uniform(.94,1.06)))];p=b.verts.new(pu)
    for i in range(lados): j=(i+1)%lados;b.faces.new((V[0][i],V[0][j],V[1][j],V[1][i]));b.faces.new((V[1][i],V[1][j],p))
    b.faces.new(V[0][::-1]);b.verts.ensure_lookup_table();b.verts.index_update();co=[v.co.copy() for v in b.verts];fs=[tuple(v.index for v in f.verts) for f in b.faces];base=lin(r.choice(HI));cl=[1.22,1.0,.86,.78,.90,1.10]
    L.add([M@v for v in co],fs[:-1],base)
    bmesh.ops.bevel(b,geom=b.edges[:],offset=R*.10,segments=2,affect='EDGES',profile=.6);bmesh.ops.subdivide_edges(b,edges=[e for e in b.edges if e.calc_length()>R*.7],cuts=2,use_grid_fill=True);b.verts.index_update()
    sn=lin(NIE)
    def col(f):
        c=sum((Vector(A2[i]) for i in f),Vector())/len(f);t=max(0,min(1,c.z/H));a=int((math.atan2(c.y,c.x)/(2*math.pi)%1)*lados);k=cl[a%6]*(.74+.42*t);vet=.10*noise.noise(Vector((c.x*5,c.y*5,c.z*1.4)))
        if nieve and t>1-nieve+.10*noise.noise(c*4): return sn
        return [min(1,v*(k+vet)) for v in base]
    A2=[tuple(v.co+v.normal*.02*noise.noise(v.co*5)) for v in b.verts];F=[tuple(v.index for v in f.verts) for f in b.faces];k0=len(A.v);A.v+=[tuple(M@Vector(v)) for v in A2]
    for f in F: A.f.append([i+k0 for i in f]);A.c.append(col(f))
def monton(A,L,W,y0,y1,h,r,sem,nx=40,ny=12):   # banco de nieve a lo largo, con las dos orillas a la misma altura para que se repita
    def z(x,y):
        t=(y-y0)/(y1-y0);b=math.sin(math.pi*min(1,max(0,t)))**.6;w=2*math.pi*x/W;return h*b*(.72+.20*math.sin(w+sem)+.14*math.sin(2*w+sem*2.1)+.10*math.sin(3*w+1.3*sem+t*2))
    for T,a,c in((A,nx,ny),(L,14,4)):
        V=[(-W/2+W*i/a,y0+(y1-y0)*j/c,z(-W/2+W*i/a,y0+(y1-y0)*j/c)) for j in range(c+1) for i in range(a+1)];T.add(V,[(j*(a+1)+i,j*(a+1)+i+1,(j+1)*(a+1)+i+1,(j+1)*(a+1)+i) for j in range(c) for i in range(a)],lin(NIE))
def hornea_facetas(A,L,nom,tam,ex): hornea(A.obj('alta'),suelta_caras(L).obj('baja'),nom,tam,ex)
AO_D=.45
for nom,sem,PIC in(('picos_a',11,[(-2.05,.1,.42,2.6,.10),(-1.45,-.1,.60,4.0,-.05),(-.75,.15,.44,2.9,.12),(-.15,-.15,.34,1.8,-.2),(.45,.1,.50,3.1,.05),(1.15,0,.68,4.9,.03),(1.80,.15,.46,3.0,-.12),(2.30,-.1,.34,1.9,.15)]),('picos_b',23,[(-2.2,0,.40,2.0,.12),(-1.6,.1,.50,2.9,-.08),(-.9,-.1,.40,2.1,.1),(-.3,.1,.62,3.7,-.04),(.35,-.05,.42,2.4,.14),(.95,.15,.36,1.7,-.15),(1.55,-.1,.52,3.3,.06),(2.2,.1,.42,2.3,-.1)])):
    limpia();r=random.Random(sem);A=Alta();L=Alta()
    for x,y,R,H,inc in PIC:
        cristal(A,L,x,y,-.1,R,H,r.uniform(-.06,.10),r.uniform(-.3,.3)+(0 if inc>0 else 3.1),r,.16 if H>2.8 else 0);cristal(A,L,x+r.uniform(-.3,.3),y-.42,-.1,R*.5,H*r.uniform(.30,.45),r.uniform(.08,.30),r.uniform(-.5,.5),r)
    monton(A,L,5.0,-1.15,1.0,.75,r,sem);hornea_facetas(A,L,nom,1024,.07)
limpia();r=random.Random(5);A=Alta();L=Alta()   # cristales para la orilla
for i,(x,y,R,H) in enumerate(((0,0,.30,1.7),(-.36,.05,.20,1.05),(.36,-.02,.22,1.2),(.08,-.34,.17,.70),(-.22,-.28,.14,.5),(.62,.10,.13,.6))): cristal(A,L,x,y,-.05,R,H,.10+.12*(i>0),math.atan2(x,-y) if i else 0,r,.14 if i in(0,2) else 0)
monton(A,L,2.0,-.62,.55,.26,r,3);hornea_facetas(A,L,'cristales',512,.05)
limpia();r=random.Random(8);A=Alta();L=Alta()   # témpano plano
for T,sub in((A,3),(L,1)):
    n=9;rr=random.Random(4);q=[rr.uniform(.78,1.1) for _ in range(n)];N=n*sub;V=[]
    for k,h in((.94,-.16),(1.0,.06),(.90,.13)):
        for i in range(N): t=i/sub;a=int(t);u=t-a;w=q[a%n]*(1-u)+q[(a+1)%n]*u;V.append((k*w*math.cos(t*2*math.pi/n),k*w*.78*math.sin(t*2*math.pi/n),h))
    V.append((0,0,.15));F=[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for j in range(2) for i in range(N)]+[(2*N+i,2*N+(i+1)%N,3*N) for i in range(N)];T.add(V,F,lambda f:lin(NIE) if min(f)>=N else lin('#8cc4ea'))
hornea_facetas(A,L,'tempano',256,.05)
limpia();AO_D=.30;r=random.Random(14);A=Alta();torno(A,[(0,.17),(.7,.12)],lin('#6a4128'),14)   # pino nevado
for k,(z0,R,H) in enumerate(((.42,1.05,1.05),(1.02,.86,1.0),(1.62,.66,.92),(2.18,.45,.95))):
    n=11-k;fa=r.uniform(0,6);seg=n*8;V=[];F=[];C=[];M=9
    for j in range(M+1):
        t=j/M
        for i in range(seg):
            a=i*2*math.pi/seg;p=abs(((a+fa)*n/(2*math.pi))%1-.5)*2;pi_=(1-p)**.7;q=R*(1-t)**.85*(1-.24*(1-pi_)*(1-t)**.5);z=z0+H*t-(.17*pi_)*(1-t)**2.2;V.append((q*math.cos(a),q*math.sin(a),z))
    for j in range(M):
        for i in range(seg): F.append((j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i))
    b0=len(V);V.append((0,0,z0+.22));F+=[(( i+1)%seg,i,b0) for i in range(seg)]
    def col(f,V=V,seg=seg,M=M,k=k):
        j=min(f)//seg;a=(min(f)%seg)*6.283/seg
        if max(f)==len(V)-1 or j==0: return lin('#1f5a4a')
        nv=.42+.20*noise.noise(Vector((math.cos(a)*3,math.sin(a)*3,k*3)))
        return lin(NIE) if j/M>nv else var(lin('#2f7a62'),r,.10)
    A.add(V,F,col)
a=A.obj('alta');hornea(a,ligera(a,.034,1300),'pino',512,.07)
