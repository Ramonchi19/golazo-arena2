# Torres del Pueblo hechas en Blender (v377), con los colores y el estilo del campanario de Tripo del usuario.
# Se esculpe una versión con miles de hojas/piedras, se hace otra ligera y se le "hornea" encima la pintura con sus sombras (como las piezas de Tripo).
# uso: python3 torres_blender.py SALIDA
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

# ---- torres
PIEDRA=['#e0a066','#e8b07a','#d6935a','#ecbb8a'];YESO=lin('#e9c95f');CANTO=lin('#d08048');TEJA=['#bf4a22','#c95628','#b04020','#d1622f'];VID=[1.45,1.28,.66];MAD=lin('#6d4630')
def bloque(A,R,ang,z,w,h,g,col,r,bis=.05,ru=.018,cur=True):   # sillar curvo: w a lo largo, h alto, g grueso; pegado a un cilindro de radio R
    b=bmesh.new();bmesh.ops.create_cube(b,size=1);bmesh.ops.scale(b,vec=(w,g,h),verts=b.verts);bmesh.ops.bevel(b,geom=b.edges[:],offset=min(bis,w*.3,h*.3,g*.3),segments=2,affect='EDGES',profile=.6);bmesh.ops.subdivide_edges(b,edges=[e for e in b.edges if e.calc_length()>.16],cuts=2,use_grid_fill=True);sd=Vector((ang*9,z*5,R))
    for v in b.verts:
        n=v.normal.copy() if v.normal.length>0 else Vector((0,1,0));c=v.co+n*ru*(1.2*noise.noise(v.co*4+sd)+.6*noise.noise(v.co*10+sd));a=ang+(c.x/R if cur else 0);q=R+c.y
        v.co=Vector((q*math.sin(a)+(c.x*math.cos(a) if not cur else 0),-q*math.cos(a)+(c.x*math.sin(a) if not cur else 0),z+c.z))
    A.bm(b,Matrix(),col)
def anillo(A,R,z0,z1,cols,r,ancho=.55,g=.22,sal=0.0):   # hiladas de sillares
    n=max(1,round((z1-z0)/.42));h=(z1-z0)/n
    for k in range(n):
        m=max(6,round(2*math.pi*R/ancho));o=(k%2)*.5+r.uniform(-.1,.1)
        for i in range(m): bloque(A,R+sal,(i+o)*2*math.pi/m,z0+(k+.5)*h,2*math.pi*R/m-.035,h-.035,g*r.uniform(.92,1.1),var(lin(r.choice(cols)),r,.08),r)
    torno(A,[(z0,R),(z1,R)],lin('#94613c'),40)
def cil(A,R0,R1,z0,z1,col,n=9):
    torno(A,[(z0+(z1-z0)*k/n,R0+(R1-R0)*k/n) for k in range(n+1)],col,48)
def ventana(A,R,ang,z,w,h,r):   # vidrio encendido con marco de cantera y arco
    P=[(-w/2,0),(w/2,0),(w/2,h-w/2)]+[(w/2*math.cos(t),h-w/2+w/2*math.sin(t)) for t in[math.pi*k/10 for k in range(1,10)]]+[(-w/2,h-w/2)];f=lambda x,y,zz:Vector(((R+y)*math.sin(ang+x/R),-(R+y)*math.cos(ang+x/R),z+zz))
    A.add([f(x,.055,q) for x,q in P]+[f(x,-.1,q) for x,q in P],[tuple(range(len(P)))]+[(i,(i+1)%len(P),len(P)+(i+1)%len(P),len(P)+i) for i in range(len(P))],VID)
    bloque(A,R,ang,z-.07,w+.34,.13,.30,CANTO,r,.03,.006);q=.13
    for s in(-1,1):
        for k in range(3): hh=(h-w/2)/3;bloque(A,R,ang+s*(w/2+q/2)/R,z+(k+.5)*hh,q,hh-.012,.24,var(CANTO,r,.08),r,.025,.006)
    for k in range(7):
        t=math.pi*(k+.5)/7;cx=(w/2+q/2)*math.cos(t);cz=h-w/2+(w/2+q/2)*math.sin(t);b=bmesh.new();bmesh.ops.create_cube(b,size=1);bmesh.ops.scale(b,vec=(math.pi*(w/2+q/2)/7-.008,.24,q*(1.25 if k==3 else 1)),verts=b.verts);bmesh.ops.bevel(b,geom=b.edges[:],offset=.022,segments=2,affect='EDGES');bmesh.ops.rotate(b,cent=(0,0,0),matrix=Matrix.Rotation(-(t-math.pi/2),3,'Y'),verts=b.verts)
        for v in b.verts: v.co=f(v.co.x+cx,v.co.y,v.co.z+cz)
        A.bm(b,Matrix(),var(CANTO,r,.08))
    for x,zz,ww,hh in((0,h/2,.035,h),(0,h*.45,w,.035)): bloque(A,R,ang+x/R,z+zz,ww,hh,.15,MAD,r,.008,.0)
def cornisa(A,R,z,g,h,r,men=0):
    cil(A,R+g*.55,R+g*.75,z,z+h*.35,CANTO,2);cil(A,R+g,R+g*1.05,z+h*.35,z+h,CANTO,3)
    for i in range(men): bloque(A,R,2*math.pi*i/men,z-.13,.17,.26,g*1.7,var(CANTO,r,.08),r,.04,.008)
def tejado(A,R,z,H,r,filas=9,vuelo=.10):   # tejas de barro una por una, con brinquitos
    cil(A,R*.98,.04,z,z+H,lin('#7d2c1c'),10);L=math.hypot(R,H);pen=math.atan2(H,R);esc=lambda t:R*(1-t)**.92
    for k in range(filas):
        t=k/filas;q=esc(t)+.02;zz=z+H*t;m=max(7,round(2*math.pi*q/.34));lg=L/filas*1.42
        for i in range(m):
            a=2*math.pi*(i+(k%2)*.5)/m+r.uniform(-.03,.03);w=2*math.pi*q/m*1.02;b=bmesh.new();bmesh.ops.create_grid(b,x_segments=5,y_segments=4,size=.5);g=bmesh.ops.extrude_face_region(b,geom=b.faces[:]);[setattr(v,'co',v.co+Vector((0,0,-.09))) for v in g['geom'] if isinstance(v,bmesh.types.BMVert)]
            c=var(lin(r.choice(TEJA)),r,.10);inc=r.uniform(-.05,.05);S=max(.25,esc(min(1,t+1.42/filas))/max(q,.01))
            for v in b.verts:
                x,y,h=v.co;u=y+.5;x*=w*(1-(1-S)*u);h=h+.115*math.cos(x/w*math.pi)*(1.1-.35*u)+(.055*(1-u))+.012*noise.noise(Vector((x*6+a*9,y*4,k)));x+=inc*(u-.5)*.3
                d=-vuelo*(1-u)*(1 if k==0 else .35)+u*lg;rr=q-d*math.cos(pen)+h*math.sin(pen);v.co=Vector((rr*math.sin(a)+x*math.cos(a),-rr*math.cos(a)+x*math.sin(a),zz+d*math.sin(pen)+h*math.cos(pen)))
            bmesh.ops.recalc_face_normals(b,faces=b.faces);A.bm(b,Matrix(),c)
def punta(A,z,col,col2,r,L=1.0):   # bola, asta y banderín de dos puntas
    torno(A,[(z-.25,.13),(z,.10),(z+.08,.16),(z+.2,.17),(z+.3,.10),(z+.36,.05)],lin('#d9a441'),16);torno(A,[(z+.2,.042),(z+1.35,.038),(z+1.36,.075),(z+1.46,.075),(z+1.5,.02)],lin('#d9a441'),10)
    N=12
    for s0,s1,c in((0,.5,col),(.5,1,col2)):
        V=[];F=[]
        for j in range(N+1):
            t=j/N;y=.10*math.sin(t*5.2)*t**.6;x=.03+t*.95*L
            for zz in(s0,s1): xx=x-(.30*L*(1-abs(zz-.5)*2))*t**3;V+=[(xx,y-.035,z+.72+zz*.56),(xx,y+.035,z+.72+zz*.56)]
        for j in range(N): a=j*4;F+=[(a,a+4,a+6,a+2),(a+1,a+3,a+7,a+5),(a,a+1,a+5,a+4),(a+2,a+6,a+7,a+3)]
        F+=[(0,2,3,1),(N*4,N*4+1,N*4+3,N*4+2)];A.add(V,F,col if c==col else col2)
def arcos(A,R,z,h,n,r):   # mirador: columnas y arcos abiertos
    g=.24;pa=2*math.pi/n
    for i in range(n):
        for k in range(3): hh=h*.62/3;bloque(A,R,(i+.5)*pa,z+(k+.5)*hh,.30,hh-.015,g,var(lin(r.choice(PIEDRA)),r,.06),r,.035,.008)
        bloque(A,R,(i+.5)*pa,z+h*.62+.03,.42,.11,g*1.4,CANTO,r,.03,.005);V=[];F=[];N=14;mid=pa*R/2-.13
        for j in range(N+1):
            x=-pa*R/2+pa*R*j/N;sb=z+h*.62+(math.sqrt(max(0,1-(x/mid)**2))*h*.27 if abs(x)<mid else 0)
            for y in(-g/2,g/2):
                for zz in(sb,z+h): a=i*pa+x/R;V.append(((R+y)*math.sin(a),-(R+y)*math.cos(a),zz))
        for j in range(N): a=j*4;F+=[(a+2,a+3,a+7,a+6),(a,a+4,a+5,a+1),(a,a+2,a+6,a+4),(a+1,a+5,a+7,a+3)]
        A.add(V,F,YESO)
def yeso(A,R0,R1,z0,z1,r,parches):   # muro de yeso con ladrillos que asoman
    cil(A,R0,R1,z0,z1,YESO,14)
    for _ in range(parches):
        a=r.uniform(0,6.28);z=r.uniform(z0+.35,z1-.35);R=R0+(R1-R0)*(z-z0)/(z1-z0)
        for k in range(r.choice((2,3))): bloque(A,R-.045,a+(k%2)*.13/R+r.uniform(-.05,.05),z+k*.17,.30,.145,.16,var(lin(r.choice(PIEDRA)),r,.06),r,.03,.006)
import os
cual=os.environ.get('TORRE','')
AO_D=.30
if cual in('','grande'):
    limpia();r=random.Random(21);A=Alta()
    anillo(A,1.30,0,.45,PIEDRA,r,.62,.30);anillo(A,1.10,.45,1.95,PIEDRA,r,.60,.26);cornisa(A,1.10,1.95,.16,.20,r);yeso(A,1.06,1.00,2.15,4.55,r,7)
    for i in range(4): ventana(A,1.04,i*math.pi/2,2.65,.46,1.0,r)
    for i in range(4): ventana(A,1.25,i*math.pi/2+math.pi/4,.85,.36,.74,r)
    cornisa(A,1.00,4.55,.30,.26,r,14);torno(A,[(4.78,.9),(4.84,1.22)],lin('#c98a55'),40);arcos(A,1.06,4.82,1.45,8,r);cornisa(A,1.04,6.27,.26,.20,r);tejado(A,1.62,6.42,2.75,r,10);punta(A,9.15,lin('#2fb3a4'),lin('#f6ead2'),r,1.15)
    a=A.obj('alta');hornea(a,ligera(a,.042,5200),'torre_grande',1024,.09)
if cual in('','chica'):
    limpia();r=random.Random(33);A=Alta()
    anillo(A,.92,0,.40,PIEDRA,r,.55,.26);anillo(A,.76,.40,2.65,PIEDRA,r,.52,.24);cornisa(A,.76,2.65,.13,.17,r);yeso(A,.73,.72,2.82,4.0,r,3)
    for i in range(3): ventana(A,.90,i*2.0944,1.25,.32,.84,r)
    cornisa(A,.72,4.0,.30,.22,r,11);yeso(A,.92,.92,4.2,5.15,r,2)
    for i in range(6): ventana(A,.92,i*math.pi/3,4.38,.30,.60,r)
    cornisa(A,.90,5.12,.20,.16,r);tejado(A,1.34,5.24,2.95,r,10);punta(A,8.15,lin('#e8803a'),lin('#f6ead2'),r,.95)
    a=A.obj('alta');hornea(a,ligera(a,.036,4000),'torre_chica',1024,.08)
# ---- muralla (v378): tramo recto de 5 m que se repite; frente en -y. Base de sillares, corredor con arcos y tejado de una agua
def caja_b(A,x,y,z,w,d,h,col,r,bis=.04,ru=.014):
    b=bmesh.new();bmesh.ops.create_cube(b,size=1);bmesh.ops.scale(b,vec=(w,d,h),verts=b.verts);bmesh.ops.bevel(b,geom=b.edges[:],offset=min(bis,w*.3,d*.3,h*.3),segments=2,affect='EDGES',profile=.6);bmesh.ops.subdivide_edges(b,edges=[e for e in b.edges if e.calc_length()>.16],cuts=2,use_grid_fill=True);sd=Vector((x*9,y*5,z*7))
    for v in b.verts:
        n=v.normal.copy();v.co+=n*ru*(1.2*noise.noise(v.co*4+sd)+.6*noise.noise(v.co*10+sd))
    A.bm(b,Matrix.Translation((x,y,z)),col)
def hiladas(A,W,y,z0,z1,g,r):
    n=round((z1-z0)/.40);h=(z1-z0)/n;m=7;w=W/m
    for k in range(n):
        xs=[(-W/2+(i+.5)*w,w) for i in range(m)] if k%2==0 else [(-W/2+w/4,w/2)]+[(-W/2+(i+1)*w,w) for i in range(m-1)]+[(W/2-w/4,w/2)]
        for x,ww in xs: caja_b(A,x,y,z0+(k+.5)*h,ww-.035,g*r.uniform(.92,1.12),h-.035,var(lin(r.choice(PIEDRA)),r,.08),r,.05,.018)
    caja_b(A,0,y+.1,(z0+z1)/2,W+.3,g*.7,z1-z0,lin('#94613c'),r,.001,0)
def tramo_muralla(W=5.0):
    r=random.Random(44);A=Alta();hiladas(A,W,0,0,1.6,.44,r);caja_b(A,0,-.06,1.70,W+.3,.66,.20,CANTO,r,.05,.008)
    for i in range(14): caja_b(A,-W/2+(i+.5)*W/14,-.24,1.52,.16,.24,.18,var(CANTO,r,.08),r,.04,.006)
    caja_b(A,0,.95,2.5,W+.3,.12,1.9,lin('#4a2f2c'),r,.001,0);caja_b(A,0,.4,1.78,W+.3,1.2,.10,lin('#a87850'),r,.001,0)   # fondo oscuro y piso del corredor
    n=4;pa=W/n
    for i in range(n):
        cx=-W/2+(i+.5)*pa
        for k in range(3): caja_b(A,cx,-.02,1.80+(k+.5)*.30,.30,.32,.285,var(lin(r.choice(PIEDRA)),r,.06),r,.035,.010)
        caja_b(A,cx,-.02,2.75,.42,.42,.11,CANTO,r,.03,.005)
        for q in range(2): caja_b(A,cx+pa/2+(q-.5)*.47,0,2.0,.455,.20,.38,var(lin(r.choice(PIEDRA)),r,.06),r,.04,.012)   # pretil entre columnas
        caja_b(A,cx+pa/2,0,2.22,pa-.30,.30,.08,CANTO,r,.03,.004)
    V=[];F=[];N=56;mid=pa/2-.15
    for j in range(N+1):
        x=-W/2+W*j/N;d=(x+W/2+pa/2)%pa-pa/2;d=abs(d);sb=2.80+(math.sqrt(max(0,1-(d/mid)**2))*.40 if d<mid else 0)
        for y in(-.15,.15):
            for zz in(sb,3.42): V.append((x,y,zz))
    for j in range(N): a=j*4;F+=[(a+2,a+3,a+7,a+6),(a,a+4,a+5,a+1),(a,a+2,a+6,a+4),(a+1,a+5,a+7,a+3)]
    F+=[(0,1,3,2),(N*4,N*4+2,N*4+3,N*4+1)];A.add(V,F,YESO);caja_b(A,0,-.12,3.44,W+.3,.34,.13,CANTO,r,.03,.006)
    # tejado: de la orilla (y -.62, z 3.45) a la cumbre (y 1.0, z 4.45)
    Y0,Z0,Y1,Z1=-.62,3.46,1.0,4.46;L=math.hypot(Y1-Y0,Z1-Z0);dy,dz=(Y1-Y0)/L,(Z1-Z0)/L;A.add([(sx*(W/2+.15),yy,zz) for sx in(-1,1) for yy,zz in((Y0+.1,Z0-.06),(Y1,Z1-.06),(Y1,Z0-.12),(Y0+.1,Z0-.12))],[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(0,3,2,1),(4,5,6,7)],lin('#7d2c1c'))
    f=5;m=14;w=W/m;lg=L/f*1.40
    for k in range(f):
        for i in range(-1,m+1+(k%2)):
            x0=-W/2+(i+.5-(k%2)*.5)*w;b=bmesh.new();bmesh.ops.create_grid(b,x_segments=5,y_segments=4,size=.5);g=bmesh.ops.extrude_face_region(b,geom=b.faces[:]);[setattr(v,'co',v.co+Vector((0,0,-.09))) for v in g['geom'] if isinstance(v,bmesh.types.BMVert)];c=var(lin(r.choice(TEJA)),r,.10)
            for v in b.verts:
                x,y,h=v.co;u=y+.5;x*=w*1.04;h=h+.115*math.cos(x/w*math.pi)*(1.1-.3*u)+.055*(1-u)+.012*noise.noise(Vector((x*6+i*3,y*4,k)));d=k*L/f+u*lg-.04;v.co=Vector((max(-W/2-.15,min(W/2+.15,x0+x)),Y0+d*dy-h*dz,Z0+d*dz+h*dy))
            bmesh.ops.recalc_face_normals(b,faces=b.faces);A.bm(b,Matrix(),c)
    for i in range(-1,10): caja_b(A,max(-W/2-.02,min(W/2+.02,-W/2+(i+.5)*W/9)),Y1+.02,Z1+.09,(W/9-.02 if 0<=i<9 else .26),.30,.20,var(lin(r.choice(TEJA)),r,.1),r,.09,.012)   # cumbrera
    return A
if cual in('','muralla'):
    limpia();A=tramo_muralla();a=A.obj('uno');b=ligera(a,.045,1700);bpy.data.objects.remove(a)
    B=Alta()
    for dx in(-5.0,0,5.0): B.add([(x+dx,y,z) for x,y,z in A.v],A.f,None);B.c=B.c[:-len(A.f)]+A.c   # con vecinos (cada tramo se encima .15 m), para que las uniones no salgan sombreadas
    a=B.obj('alta');hornea(a,b,'muralla',1024,.09)
