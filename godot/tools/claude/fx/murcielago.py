# Murciélago de la Vampira: cuerpo orgánico (remesh), alas con brazo, dedos y membrana con curvas. Mira a +Y, arriba +Z.
# UV1 = (peso ala de adentro, peso ala de afuera) para aletear en el shader; color = tinte; alfa 0 = ojos encendidos
import bpy, math, sys
import numpy as np
from mathutils import Vector as V, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True); C=bpy.context
OUT=sys.argv[-1]
def obj(n,vs,fs):
    m=bpy.data.meshes.new(n); m.from_pydata(vs,[],fs); m.update(); o=bpy.data.objects.new(n,m); C.collection.objects.link(o); return o
def act(o):
    for x in C.selected_objects: x.select_set(False)
    o.select_set(True); C.view_layer.objects.active=o
def esf(c,r,rot=(0,0,0),s=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=s,ring_count=s//2,radius=1,location=c,rotation=rot); o=C.object; o.scale=r; return o
def junta(L):
    for x in C.selected_objects: x.select_set(False)
    for x in L: x.select_set(True)
    C.view_layer.objects.active=L[0]; bpy.ops.object.join(); return C.object
def modif(o,t,**k):
    act(o); m=o.modifiers.new('m',t)
    for a,b in k.items(): setattr(m,a,b)
    bpy.ops.object.modifier_apply(modifier='m')
def smooth(a,b,x): t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
# ---- cuerpo ----
L=[esf((0,.02,0),(.135,.24,.125)),esf((0,.15,.015),(.155,.15,.145)),esf((0,-.20,-.01),(.085,.14,.075)),esf((0,.355,.055),(.150,.145,.140)),esf((0,.475,.015),(.070,.060,.055)),esf((0,.25,.04),(.13,.10,.125))]
for s in(-1,1):
    L+=[esf((s*.115,.10,.03),(.07,.09,.06)),esf((s*.055,-.32,-.015),(.028,.055,.025)),esf((s*.075,.415,.0),(.055,.055,.045))]
cu=junta(L); act(cu); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
modif(cu,'REMESH',mode='VOXEL',voxel_size=.016); modif(cu,'SMOOTH',factor=.5,iterations=12); modif(cu,'DECIMATE',ratio=.05)
# ---- orejas: hojas ahuecadas con punta ----
def oreja(s):
    vs=[];fs=[];n=4;m=2
    b=V((s*.085,.335,.155)); ej=V((s*.42,-.16,.90)).normalized(); an=V((1,0,0)); an=(an-ej*an.dot(ej)).normalized(); fr=ej.cross(an); fr=fr if fr.y>0 else -fr
    for cara in(0,1):
        for i in range(n+1):
            t=i/n; w=.078*(math.sin(math.pi*min(1,.30+.70*t))**.8)*(1 if t<.999 else 0)+.002
            for j in range(m+1):
                u=j/m*2-1; h=.045*(1-u*u)*(1-t*.6)*(-1)+(.0 if cara==0 else -.016*(1-t))
                vs.append(tuple(b+ej*(t*.27)+an*(u*w)+fr*h))
        o0=cara*(n+1)*(m+1)
        for i in range(n):
            for j in range(m):
                a=o0+i*(m+1)+j; q=(a,a+1,a+m+2,a+m+1); fs.append(q if cara==0 else q[::-1])
    return obj('or',vs,fs)
# ---- tubos (huesos) ----
def tubo(P,R,k=5):
    vs=[];fs=[]
    for i,p in enumerate(P):
        d=(V(P[min(i+1,len(P)-1)])-V(P[max(i-1,0)])).normalized(); x=d.cross(V((0,0,1))).normalized(); y=x.cross(d)
        for j in range(k): a=j/k*math.tau; vs.append(tuple(V(p)+(x*math.cos(a)+y*math.sin(a))*R[i]))
    for i in range(len(P)-1):
        for j in range(k): a=i*k+j; b=i*k+(j+1)%k; fs.append((a,b,b+k,a+k))
    fs.append(tuple(range(k))[::-1]); fs.append(tuple((len(P)-1)*k+j for j in range(k))); return obj('tu',vs,fs)
def bez(a,b,c,t): a,b,c=V(a),V(b),V(c); return a*(1-t)**2+b*2*t*(1-t)+c*t*t
S=(.10,.13,.045);E_=(.40,.03,.075);W=(.60,.315,.07)
F=[lambda t:bez(W,(.98,.42,.06),(1.22,.10,-.02),t),lambda t:bez(W,(.98,.16,.07),(1.06,-.36,-.03),t),lambda t:bez(W,(.72,.02,.075),(.69,-.56,-.03),t)]
def brazo(t): return bez(W,E_,S,t) if False else (V(W).lerp(V(E_),t/.55) if t<.55 else V(E_).lerp(V((.055,.13,.045)),(t-.55)/.45))
def brazo_s(t): return sum((brazo(max(0,min(1,t+d)))for d in(-.12,-.06,0,.06,.12)),V((0,0,0)))/5
def cuerpo(t): return bez((.055,.13,.045),(.05,-.06,.03),(.03,-.33,-.01),t)
def panel(f,nx,ny):
    vs=[tuple(f(i/nx,j/ny)) for j in range(ny+1) for i in range(nx+1)]; fs=[(a,a+1,a+nx+2,a+nx+1) for j in range(ny) for i in range(nx) for a in[j*(nx+1)+i]]; return obj('pa',vs,fs)
def dedos(a,b,ca):
    def f(s,t):
        t=.02+.98*t; p=a(t).lerp(b(t),s); c=ca*math.sin(math.pi*s)**.85*t**2.2; p=p.lerp(V(W),c); p.z+=.085*math.sin(math.pi*s)*math.sin(math.pi*min(1,t*.85))*t; return p
    return f
def interior(s,t):   # s: de dedo 3 a cuerpo; t: del brazo a la orilla
    ar=brazo_s(s); ab=F[2](1).lerp(cuerpo(1),s); ab.y+=.20*math.sin(math.pi*s)**.85; iz=F[2](t); de=cuerpo(t)
    p=ar*(1-t)+ab*t+iz*(1-s)+de*s-(V(W)*(1-s)*(1-t)+V((.055,.13,.045))*s*(1-t)+F[2](1)*(1-s)*t+cuerpo(1)*s*t); p.z+=.10*math.sin(math.pi*s)*math.sin(math.pi*t*.85); return p
def frente(s,t): a=V(W).lerp(V(S),s); a.y-=.075*math.sin(math.pi*s); return a.lerp(brazo_s(s),t)
def ala():
    so='--sombra' in sys.argv; M=[panel(dedos(F[0],F[1],.34),*((3,1) if so else (5,4))),panel(dedos(F[1],F[2],.30),*((3,1) if so else (5,4))),panel(interior,*((4,1) if so else (7,4))),panel(frente,5,1)]
    me=junta(M); act(me); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.004); bpy.ops.object.mode_set(mode='OBJECT')
    H=[tubo([V(S)-V((.05,0,0)),S,V(S).lerp(V(E_),.5),E_],[.046,.044,.034,.032]),tubo([E_,V(E_).lerp(V(W),.3),V(E_).lerp(V(W),.7),W],[.033,.033,.024,.028])]
    for f,r in((F[0],.022),(F[1],.019),(F[2],.019)): H.append(tubo([f(i/4) for i in range(5)],[r*(1-.72*i/4) for i in range(5)],4))
    H.append(tubo([W,V(W)+V((-.005,.06,.03)),V(W)+V((.02,.115,.015)),V(W)+V((.045,.14,-.02))],[.022,.019,.012,.002],4))
    return me,junta(H)
me,hu=ala()
def espejo(o):
    act(o); bpy.ops.object.duplicate(); q=C.object
    for v in q.data.vertices: v.co.x*=-1
    q.data.flip_normals(); return q
PZ=[(cu,'cuerpo'),(junta([oreja(-1),oreja(1)]),'oreja'),(me,'mem'),(espejo(me),'mem'),(hu,'hueso'),(espejo(hu),'hueso')]
oj=junta([esf((s*.070,.465,.100),(.036,.024,.030),(0,0,-s*.5),6) for s in(-1,1)]); act(oj); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); PZ.append((oj,'ojo'))
co=junta([tubo([(s*.030,.512,-.010),(s*.031,.520,-.045),(s*.030,.522,-.072)],[.013,.010,.001],5) for s in(-1,1)]); PZ.append((co,'colmillo'))
def col(t,p,nz):
    x=abs(p.x)
    if t=='cuerpo':
        k=.55+.45*smooth(-.10,.16,p.z); r=smooth(.05,.17,p.y)*(1-smooth(.24,.31,p.y)); return (.125*k+.07*r*k,.085*k+.02*r,.150*k+.04*r,1)
    if t=='oreja': return (.21,.075,.15,1)
    if t=='hueso': k=1-.35*smooth(.6,1.2,x); return (.085*k,.055*k,.10*k,1)
    if t=='ojo': return (1,.20,.06,0)
    if t=='colmillo': return (.9,.86,.76,1)
    d=V((x,p.y)).__sub__(V((.45,.08))).length; k=smooth(.05,.75,d); return (.105+.30*k**3,.028+.004*k,.085+.020*k,1)
for o,t in PZ:
    m=o.data; print('PZ',t,[round(f(v.co[i] for v in m.vertices),3) for i in range(3) for f in(min,max)],o.location[:])
    for p in m.polygons: p.use_smooth=True
    for l in list(m.uv_layers): m.uv_layers.remove(l)
    uv=m.uv_layers.new(name='UVMap'); ca=m.color_attributes.new('Col','FLOAT_COLOR','CORNER')
    for l in m.loops:
        p=m.vertices[l.vertex_index].co; x=abs(p.x); ala_=t in('mem','hueso')
        uv.data[l.index].uv=(-1,0) if t=='ojo' else ((smooth(.05,.15,x) if ala_ else 0),(smooth(.50,.74,x) if ala_ else 0)); ca.data[l.index].color=col(t,p,0)
    m.color_attributes.active_color=ca; m.color_attributes.render_color_index=0
if '--sombra' in sys.argv:
    for o,t in PZ:
        if t in('hueso','ojo','colmillo'): bpy.data.objects.remove(o)
    PZ=[q for q in PZ if q[1] in('cuerpo','oreja','mem')]; modif(PZ[0][0],'DECIMATE',ratio=.14)
o=junta([p for p,_ in PZ]); o.name='murcielago'; act(o)
print('TRI',sum(len(p.vertices)-2 for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_normals=True,export_materials='NONE',export_vertex_color='ACTIVE',export_yup=True)
