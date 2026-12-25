# Pasa el esqueleto Mixamo del titán original a un aspecto hecho en Tripo.
# 1) empalma el aspecto con el original (altura, pies, centro)
# 2) pone el esqueleto en la pose del aspecto (ángulo de brazos y piernas) y la deja como pose de reposo
# 3) copia los pesos del cuerpo original al aspecto (cara más cercana, interpolado)
# 4) ropa separada del cuerpo (faldas, capas, sacos largos): pesos hacia cadera/columna para que no se estire
# 5) exporta glb con esqueleto + malla (sin animación: el juego usa las del titán original)
import bpy, bmesh, sys, math, mathutils
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
ORIG, SKIN, OUT = args[0], args[1], args[2]
OPT = dict(a.split("=") for a in args[3:]) if len(args) > 3 else {}
ROPA = float(OPT.get("ropa", "1"))        # fuerza de la regla de ropa separada
CARAS = int(OPT.get("caras", "0"))        # 0 = sin reducir

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ORIG)
A = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE'][0]
MO = [o for o in bpy.context.scene.objects if o.type == 'MESH' and len(o.vertex_groups) > 0]
for o in [o for o in bpy.context.scene.objects if o.type == 'MESH' and len(o.vertex_groups) == 0]: bpy.data.objects.remove(o, do_unlink=True)
for a in bpy.data.actions: pass
A.animation_data_clear() if A.animation_data else None
A.data.pose_position = 'REST'
for pb in A.pose.bones: pb.matrix_basis = Matrix.Identity(4)
bpy.context.view_layer.update()
antes = set(bpy.context.scene.objects)
bpy.ops.import_scene.gltf(filepath=SKIN)
nuevos = [o for o in bpy.context.scene.objects if o not in antes]
MS = max([o for o in nuevos if o.type == 'MESH'], key=lambda o: len(o.data.vertices))
for o in nuevos:
    if o is not MS and o.type != 'MESH': pass
# deja la malla del aspecto sin padre y con transformación aplicada
mw = MS.matrix_world.copy(); MS.parent = None; MS.matrix_world = mw
bpy.ops.object.select_all(action='DESELECT'); MS.select_set(True); bpy.context.view_layer.objects.active = MS
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

def caja(objs):
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for o in objs:
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
    return mn, mx

def hueso(n):
    for b in A.pose.bones:
        if b.name.endswith(":" + n) or b.name == n: return b
    return None

def wpos(pb, cola=False):
    return A.matrix_world @ (pb.tail if cola else pb.head)

# --- 1) empalmar ---
omn, omx = caja(MO); smn, smx = caja([MS])
k = (omx.z - omn.z) / (smx.z - smn.z)
oc = Vector(((omn.x + omx.x) / 2, (omn.y + omx.y) / 2, omn.z))
sc = Vector(((smn.x + smx.x) / 2, (smn.y + smx.y) / 2, smn.z))
me = MS.data
for v in me.vertices: v.co = (v.co - sc) * k + oc
me.update()
H = omx.z - omn.z
# afinar escala y profundidad: que el cuerpo original (sin brazos) quede pegado a la superficie del aspecto
import random
bmS = bmesh.new(); bmS.from_mesh(me); bvhS = BVHTree.FromBMesh(bmS)
mo0 = MO[0]; nm0 = {g.index: g.name for g in mo0.vertex_groups}
pts = []
for v in mo0.data.vertices:
    if not v.groups: continue
    g = max(v.groups, key=lambda g: g.weight); n = nm0[g.group]
    if any(x in n for x in ["Arm", "Hand", "Shoulder"]): continue
    pts.append(mo0.matrix_world @ v.co)
random.seed(1); pts = random.sample(pts, min(2500, len(pts)))
pie = Vector((oc.x, oc.y, omn.z))
mejor = (1e9, 1.0, 0.0)
for si in range(70, 141, 2):
    sk_ = si / 100.0
    for yi in range(-8, 9, 2):
        dy = yi * H / 100.0
        ds = []
        for p in pts:
            q = (p - pie - Vector((0, dy, 0))) / sk_ + pie
            r = bvhS.find_nearest(q)
            ds.append(r[3] * sk_ if r[3] is not None else H)
        ds.sort(); c = sum(ds[: int(len(ds) * 0.9)]) / int(len(ds) * 0.9)
        if c < mejor[0]: mejor = (c, sk_, dy)
# refinar
c0, s0, y0 = mejor
for si in range(-6, 7):
    sk_ = s0 + si * 0.004
    for yi in range(-4, 5):
        dy = y0 + yi * H * 0.003
        ds = []
        for p in pts:
            q = (p - pie - Vector((0, dy, 0))) / sk_ + pie
            r = bvhS.find_nearest(q)
            ds.append(r[3] * sk_ if r[3] is not None else H)
        ds.sort(); c = sum(ds[: int(len(ds) * 0.9)]) / int(len(ds) * 0.9)
        if c < mejor[0]: mejor = (c, sk_, dy)
bmS.free()
_, SK, DY = mejor
for v in me.vertices: v.co = (v.co - pie) * SK + pie + Vector((0, DY, 0))
me.update()
verts = [MS.matrix_world @ v.co for v in me.vertices]
print("altura", H, "escala bbox", k, "ajuste", SK, "profundidad", DY / H, "error", mejor[0] / H)

# --- 2) pose del aspecto ---
bpy.context.view_layer.objects.active = A
bpy.ops.object.mode_set(mode='POSE')
A.data.pose_position = 'POSE'

def girar(pb, ang, eje):
    # gira el hueso pb alrededor de su cabeza, en el eje del mundo
    M = A.matrix_world @ pb.matrix
    h = M.translation.copy()
    R = Matrix.Translation(h) @ Matrix.Rotation(ang, 4, eje) @ Matrix.Translation(-h)
    pb.matrix = A.matrix_world.inverted() @ (R @ M)
    bpy.context.view_layer.update()

def punta(pts, s, z0):
    xs = [s * p.x for p in pts if p.z > z0]
    if not xs: return None
    m = max(xs); sel = [p for p in pts if p.z > z0 and s * p.x > m - (m) * 0.08]
    return sum(sel, Vector()) / len(sel) if sel else None
OV = [o.matrix_world @ v.co for o in MO for v in o.data.vertices]
def angulo_brazo(lado):
    s = 1 if lado == "Left" else -1
    ph = wpos(hueso(lado + "Arm"))
    z0 = omn.z + H * 0.25
    ps = punta(verts, s, z0); po = punta(OV, s, z0)
    if ps is None or po is None: return None
    a_sk = math.atan2(ps.z - ph.z, s * (ps.x - ph.x))
    a_or = math.atan2(po.z - ph.z, s * (po.x - ph.x))
    return a_sk - a_or, 1

# la mano del aspecto: punto más lejano del brazo
for lado in ["Left", "Right"]:
    r = angulo_brazo(lado)
    if r:
        d, n = r
        s = 1 if lado == "Left" else -1
        print(lado, "brazo delta", math.degrees(d), n)
        girar(hueso(lado + "Arm"), d * s, Vector((0, -1, 0)) if True else None)

def pies(lado):
    s = 1 if lado == "Left" else -1
    sel = [v for v in verts if v.z < omn.z + H * 0.06 and s * v.x > 0]
    return sum(sel, Vector()) / len(sel) if sel else None
for lado in ["Left", "Right"]:
    s = 1 if lado == "Left" else -1
    up = hueso(lado + "UpLeg"); ft = hueso(lado + "Foot")
    p = pies(lado)
    if p is None: continue
    hu = wpos(up); fo = wpos(ft)
    a_sk = math.atan2(s * (p.x - hu.x), hu.z - p.z)
    a_or = math.atan2(s * (fo.x - hu.x), hu.z - fo.z)
    d = a_sk - a_or
    print(lado, "pierna delta", math.degrees(d))
    girar(up, d * s, Vector((0, -1, 0)))

# malla de referencia: el cuerpo original llevado a la pose del aspecto (mezcla de huesos calculada aquí)
bpy.ops.object.mode_set(mode='OBJECT')
DEF = {}
for pb in A.pose.bones:
    DEF[pb.name] = (A.matrix_world @ pb.matrix @ pb.bone.matrix_local.inverted() @ A.matrix_world.inverted())
REF = []
for o in MO:
    m = o.data.copy()
    nm = {g.index: g.name for g in o.vertex_groups}
    for v in m.vertices:
        w0 = o.matrix_world @ v.co
        acc = Vector((0, 0, 0)); tw = 0.0
        for g in v.groups:
            n = nm[g.group]
            if n in DEF and g.weight > 0: acc += (DEF[n] @ w0) * g.weight; tw += g.weight
        v.co = acc / tw if tw > 1e-6 else w0
    r = bpy.data.objects.new("REF_" + o.name, m); bpy.context.scene.collection.objects.link(r)
    for g in o.vertex_groups: r.vertex_groups.new(name=g.name)
    REF.append(r)
bpy.ops.object.select_all(action='DESELECT')
for r in REF: r.select_set(True)
bpy.context.view_layer.objects.active = REF[0]
if len(REF) > 1: bpy.ops.object.join()
R = REF[0]

for o in MO: bpy.data.objects.remove(o, do_unlink=True)
if OPT.get("dbg"):
    sc_ = bpy.context.scene; sc_.render.engine = 'BLENDER_WORKBENCH'; sc_.display.shading.color_type = 'OBJECT'
    MS.color = (1, 0.3, 0.3, 1); R.color = (0.2, 0.6, 1, 1)
    sc_.render.resolution_x = 700; sc_.render.resolution_y = 700
    camo = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc_.collection.objects.link(camo); sc_.camera = camo
    camo.data.type = 'ORTHO'; camo.data.ortho_scale = H * 1.15
    camo.location = Vector((0, -5 * (1 if True else 1), omn.z + H * 0.5)); camo.rotation_euler = (math.radians(90), 0, 0)
    sc_.display.shading.show_xray = True; sc_.display.shading.xray_alpha = 0.5
    sc_.render.filepath = OPT["dbg"]; bpy.ops.render.render(write_still=True)

# --- reducción (opcional) antes de copiar pesos ---
if CARAS > 0 and len(me.polygons) > CARAS:
    md = MS.modifiers.new("dec", 'DECIMATE'); md.ratio = CARAS / len(me.polygons); md.use_collapse_triangulate = True
    md.delimit = {'UV', 'SEAM'}
    bpy.context.view_layer.objects.active = MS; bpy.ops.object.modifier_apply(modifier=md.name)

# --- 2b) borrar lo escondido bajo faldas y faldones (piernas que nadie ve y que se asoman al moverse) ---
cadz = wpos(hueso("Hips")).z; rodz = (wpos(hueso("LeftLeg")).z + wpos(hueso("RightLeg")).z) / 2
bmx = bmesh.new(); bmx.from_mesh(me); bmx.verts.ensure_lookup_table(); bmx.normal_update()
tree = BVHTree.FromBMesh(bmx)
borrar = []
for v in bmx.verts:
    if not (rodz - H * 0.15 < v.co.z < cadz): continue
    n = v.normal
    if n.length < 0.5: continue
    hit = tree.ray_cast(v.co + n * H * 0.003, n, H * 0.12)
    if hit[0] is not None: borrar.append(v)
print("vértices escondidos borrados", len(borrar))
if borrar and OPT.get("esconder", "1") == "1":
    bmesh.ops.delete(bmx, geom=borrar, context='VERTS')
    bmx.to_mesh(me); me.update()
bmx.free()

# --- 3) copiar pesos ---
for g in R.vertex_groups: MS.vertex_groups.new(name=g.name)
dt = MS.modifiers.new("dt", 'DATA_TRANSFER'); dt.object = R
dt.use_vert_data = True; dt.data_types_verts = {'VGROUP_WEIGHTS'}; dt.vert_mapping = 'POLYINTERP_NEAREST'
dt.layers_vgroup_select_src = 'ALL'; dt.layers_vgroup_select_dst = 'NAME'
bpy.context.view_layer.objects.active = MS
bpy.ops.object.modifier_apply(modifier=dt.name)

# --- 3c) dedos: la mano del aspecto no coincide con la del original; los dedos se mueven con la mano ---
import re
for l in ["Left", "Right"]:
    gh = [g for g in MS.vertex_groups if g.name.endswith(l + "Hand")]
    if not gh: continue
    gh = gh[0]
    dedos = [g for g in MS.vertex_groups if re.search(l + r"Hand(Thumb|Index|Middle|Ring|Pinky)\d", g.name)]
    di = {g.index for g in dedos}
    for v in me.vertices:
        w = sum(g.weight for g in v.groups if g.group in di)
        if w > 0:
            for g in list(v.groups):
                if g.group in di: MS.vertex_groups[g.group].remove([v.index])
            gh.add([v.index], w, 'ADD')

# --- 4) clasificar: brazo de verdad / ropa suelta (capa, pelo largo, faldón) ---
from mathutils.kdtree import KDTree
from mathutils.geometry import intersect_point_line
bm = bmesh.new(); bm.from_mesh(R.data); bm.transform(R.matrix_world)
bvh = BVHTree.FromBMesh(bm)
def gname(n):
    for g in MS.vertex_groups:
        if g.name.endswith(":" + n) or g.name == n: return g.name
def lado_de(n):
    for l in ["Left", "Right"]:
        if (l + "Arm") in n or (l + "ForeArm") in n or (l + "Hand") in n: return l
    return None
fr = 1.0 if (wpos(hueso("LeftToeBase")).y - wpos(hueso("LeftFoot")).y) > 0 else -1.0   # dirección "adelante" en y
SEG = {}
for l in ["Left", "Right"]:
    a0 = wpos(hueso(l + "Arm")); f0 = wpos(hueso(l + "ForeArm")); h0 = wpos(hueso(l + "Hand"))
    h1 = h0 + (h0 - f0).normalized() * (h0 - f0).length * 1.0
    SEG[l] = [(a0, f0), (f0, h0), (h0, h1)]
PT = {}
for l_ in ["Left", "Right"]:
    PT[l_] = punta([MS.matrix_world @ v.co for v in me.vertices], 1 if l_ == "Left" else -1, omn.z + H * 0.25)
def dmano(p, l):
    x = SEG[l][1][0]; y = PT[l] if PT[l] is not None else SEG[l][2][1]
    q, t = intersect_point_line(p, x, y); t = min(1.05, max(0, t)); q = x + (y - x) * t
    return (p - q).length
def dseg(p, l):
    best = 1e9
    for (x, y) in SEG[l]:
        q, t = intersect_point_line(p, x, y); t = min(1, max(0, t)); q = x + (y - x) * t
        best = min(best, (p - q).length)
    return best
# radio del brazo del original
rn = {g.index: g.name for g in R.vertex_groups}
RAD = {}
for l in ["Left", "Right"]:
    ds = []
    for v in R.data.vertices:
        if not v.groups: continue
        n = rn[max(v.groups, key=lambda g: g.weight).group]
        if n.endswith(l + "ForeArm"): ds.append(dseg(R.matrix_world @ v.co, l))
    ds.sort(); RAD[l] = ds[int(len(ds) * 0.9)] if ds else H * 0.04
print("radio brazo", {k: v / H for k, v in RAD.items()})
CH = [gname(n) for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]]
CZ = [wpos(hueso(n)).z for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]]
def cadena(z):
    if z <= CZ[0]: return {CH[0]: 1.0}
    for i in range(len(CZ) - 1):
        if z <= CZ[i + 1]:
            t = (z - CZ[i]) / max(CZ[i + 1] - CZ[i], 1e-6); return {CH[i]: 1 - t, CH[i + 1]: t}
    return {CH[-1]: 1.0}
cad = CZ[0]
POLY_LADO = []
for pl in bm.faces:
    vv = R.data.vertices[pl.verts[0].index]
    POLY_LADO.append(lado_de(rn[max(vv.groups, key=lambda g: g.weight).group]) if vv.groups else None)
CX = wpos(hueso("Hips")).x
SX = {L_: abs(wpos(hueso(L_ + "Arm")).x - CX) for L_ in ["Left", "Right"]}
rod = (wpos(hueso("LeftLeg")).z + wpos(hueso("RightLeg")).z) / 2
cambia = {}
nb = 0; nc = 0; nf = 0
for v in me.vertices:
    if not v.groups: continue
    co = MS.matrix_world @ v.co
    loc, nor, idx, d = bvh.find_nearest(co)
    if d is None: continue
    dom = MS.vertex_groups[max(v.groups, key=lambda g: g.weight).group].name
    l = lado_de(dom)
    f = 0.0; dest = None
    off = co - loc
    atras = (-fr * off.y) / max(d, 1e-6)
    es_brazo = False
    lr = POLY_LADO[idx]
    for L_ in ["Left", "Right"]:
        if lr == L_ and dseg(co, L_) < max(RAD[L_] * 2.2, H * 0.085) and (co.x - CX) * (1 if L_ == "Left" else -1) > 0: es_brazo = True
    if es_brazo:
        pass
    elif d > H * 0.012 and atras > 0.3 and co.z > rod - H * 0.05:
        f = min(1.0, (d - H * 0.012) / (H * 0.02)) * min(1.0, (atras - 0.3) / 0.4); dest = cadena(co.z); nc += 1
        if co.z < cad:   # la capa se separa un poco hacia atrás abajo, para que las piernas no la atraviesen
            k_ = min(1.0, (cad - co.z) / max(cad - omn.z, 1e-6)) * f
            v.co.y += -fr * H * 0.06 * k_
    elif l is not None:
        f = 1.0; dest = cadena(co.z); nb += 1
    elif co.z < cad and co.z > rod - H * 0.12 and d > H * 0.02:
        f = min(1.0, (d - H * 0.02) / (H * 0.03)); dest = {CH[0]: 1.0}; nf += 1
    f *= ROPA
    if f > 0.01 and dest: cambia[v.index] = (f, dest)
print("fuera del brazo", nb, "atrás (capa/pelo)", nc, "faldón", nf)
for i, (f, dest) in cambia.items():
    v = me.vertices[i]
    pesos = {MS.vertex_groups[g.group].name: g.weight for g in v.groups}
    nuevo = {n: w * (1 - f) for n, w in pesos.items()}
    for n, w in dest.items(): nuevo[n] = nuevo.get(n, 0.0) + w * f
    for g in list(v.groups): MS.vertex_groups[g.group].remove([v.index])
    for n, w in nuevo.items():
        if w > 1e-4: MS.vertex_groups[n].add([v.index], w, 'REPLACE')
# suavizado de pesos en la zona tocada (evita rasgaduras en el borde)
vec = [[] for _ in me.vertices]
for e in me.edges:
    a_, b_ = e.vertices; vec[a_].append(b_); vec[b_].append(a_)
zona = set(cambia.keys())
for _ in range(2): zona |= {n for i in list(zona) for n in vec[i]}
gn = {g.index: g.name for g in MS.vertex_groups}
W = {i: {gn[g.group]: g.weight for g in me.vertices[i].groups} for i in zona}
for it in range(4):
    W2 = {}
    for i in zona:
        acc = dict(W[i]); k_ = 1.0
        for n in vec[i]:
            src = W.get(n) or {gn[g.group]: g.weight for g in me.vertices[n].groups}
            for b_, w in src.items(): acc[b_] = acc.get(b_, 0.0) + w
            k_ += 1
        W2[i] = {b_: w / k_ for b_, w in acc.items()}
    W = W2
for i, ws in W.items():
    v = me.vertices[i]
    for g in list(v.groups): MS.vertex_groups[g.group].remove([i])
    for n, w in ws.items():
        if w > 1e-3: MS.vertex_groups[n].add([i], w, 'REPLACE')
# --- 4b) manos limpias: lo que está afuera del hombro y pegado al brazo, solo con huesos de ese brazo ---
nl = 0
for v in me.vertices:
    co = MS.matrix_world @ v.co
    for L_ in ["Left", "Right"]:
        sg = 1 if L_ == "Left" else -1
        if sg * (co.x - CX) <= SX[L_] * 1.0: continue
        if dseg(co, L_) > max(RAD[L_] * 2.2, H * 0.085) and not (dmano(co, L_) < max(RAD[L_] * 1.6, H * 0.095) and sg * (co.x - CX) > SX[L_] * 1.3): continue
        ws = {MS.vertex_groups[g.group].name: g.weight for g in v.groups}
        arm = {n: w for n, w in ws.items() if lado_de(n) == L_}
        if len(arm) == len(ws): continue
        if not arm:
            (x, y) = min(SEG[L_][:2], key=lambda xy: (intersect_point_line(co, xy[0], xy[1])[0] - co).length)
            arm = {gname(L_ + ("Arm" if x == SEG[L_][0][0] else "ForeArm")): 1.0}
        t = sum(arm.values())
        for g in list(v.groups): MS.vertex_groups[g.group].remove([v.index])
        for n, w in arm.items(): MS.vertex_groups[n].add([v.index], w / t, 'REPLACE')
        nl += 1
print("manos limpiadas", nl)
if OPT.get("dbgm"):
    import collections
    cc = collections.Counter()
    for v in me.vertices:
        co = MS.matrix_world @ v.co
        dd = (co - SEG["Left"][1][1]).length
        if dd < H * 0.13:
            ws = {MS.vertex_groups[g.group].name.split(":")[-1]: round(g.weight, 1) for g in v.groups if g.weight > 0.05}
            cc[(round(dd / H, 2) > 0.08, str(sorted(ws.items())))] += 1
    for k, n in cc.most_common(12): print("DBGM", n, k)
    print("DBGM SX", SX, "CX", CX, "h0", SEG["Left"][1][1], "PT", PT["Left"], "RAD", RAD)
    hx = [ (MS.matrix_world @ v.co) for v in me.vertices if any(MS.vertex_groups[g.group].name.endswith("Hips") and g.weight > 0.2 for g in v.groups) and any(MS.vertex_groups[g.group].name.endswith("LeftHand") for g in v.groups)]
    print("DBGM mixtos", len(hx), [tuple(round(c, 3) for c in p) for p in hx[:6]], [round(dmano(p, "Left") / H, 3) for p in hx[:6]], [round(dseg(p, "Left") / H, 3) for p in hx[:6]])
bpy.data.objects.remove(R, do_unlink=True)
# limpia pesos y normaliza (máx 4 huesos)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.context.view_layer.objects.active = MS; MS.select_set(True)
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)

# --- desdoblar: de la pose del aspecto a la pose de reposo del esqueleto (inversa de la mezcla de huesos) ---
names = {g.index: g.name for g in MS.vertex_groups}
for v in me.vertices:
    M = Matrix(((0,0,0,0),(0,0,0,0),(0,0,0,0),(0,0,0,0))); tw = 0.0
    for g in v.groups:
        n = names[g.group]
        if n in DEF and g.weight > 0: M += DEF[n] * g.weight; tw += g.weight
    if tw < 1e-6: continue
    M = M * (1.0 / tw)
    if abs(M.to_3x3().determinant()) < 0.6:
        gd = max((g for g in v.groups if names[g.group] in DEF), key=lambda g: g.weight)
        M = DEF[names[gd.group]]
    try: v.co = MS.matrix_world.inverted() @ (M.inverted() @ (MS.matrix_world @ v.co))
    except ValueError: pass
me.update()
for pb in A.pose.bones: pb.matrix_basis = Matrix.Identity(4)
A.data.pose_position = 'REST'
bpy.context.view_layer.update()

# normales: las de Tripo ya no sirven después de mover vértices; se recalculan suaves
bpy.ops.object.select_all(action='DESELECT'); MS.select_set(True); bpy.context.view_layer.objects.active = MS
try: bpy.ops.mesh.customdata_custom_splitnormals_clear()
except Exception as e: print("normales", e)
try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
except Exception: bpy.ops.object.shade_smooth()

# --- 5) amarrar y exportar ---
MS.parent = A; MS.matrix_parent_inverse = A.matrix_world.inverted()
am = MS.modifiers.new("Armature", 'ARMATURE'); am.object = A
MS.name = "Aspecto"
bpy.ops.object.select_all(action='DESELECT')
A.select_set(True); MS.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_animations=False, export_skins=True,
    export_image_format='JPEG', export_jpeg_quality=90, export_yup=True)
print("OK", OUT, len(me.polygons))
