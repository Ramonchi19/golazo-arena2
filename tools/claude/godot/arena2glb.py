#!/usr/bin/env python3
"""Convierte el volcado de la arena (dump_arena.js) a un GLB para Godot.
uso: arena2glb.py arena.json salida.glb [salida_extra.json]
- colores de material en sRGB -> lineales (glTF); vértices de color también.
- MeshBasicMaterial -> KHR_materials_unlit. Transparente -> BLEND, alphaTest -> MASK, doble cara.
- Repetición de textura -> KHR_texture_transform. Aditivos: nombre con '_add' (Godot los pone en modo suma).
- sprites, luces de punto, cielo y niebla van al .json extra (Godot los arma)."""
import json, sys, base64, struct, numpy as np
src, out = sys.argv[1], sys.argv[2]
extra = sys.argv[3] if len(sys.argv) > 3 else None
d = json.load(open(src))
def lin(c): return [((x/12.92) if x <= .04045 else ((x+.055)/1.055)**2.4) for x in c]
bin_ = bytearray(); J = {"asset": {"version": "2.0", "generator": "golazo arena2glb"}, "scene": 0, "scenes": [{"nodes": []}],
    "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": [], "buffers": [], "images": [], "textures": [], "samplers": [],
    "extensionsUsed": ["KHR_materials_unlit", "KHR_texture_transform"]}
def add_view(data, target=None):
    global bin_
    while len(bin_) % 4: bin_ += b'\0'
    off = len(bin_); bin_ += data
    v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
    if target: v["target"] = target
    J["bufferViews"].append(v); return len(J["bufferViews"]) - 1
def add_acc(arr, typ, ctype, target=None, minmax=False):
    bv = add_view(arr.tobytes(), target)
    a = {"bufferView": bv, "componentType": ctype, "count": int(arr.shape[0]), "type": typ}
    if minmax: a["min"] = arr.min(0).tolist(); a["max"] = arr.max(0).tolist()
    J["accessors"].append(a); return len(J["accessors"]) - 1
tex_ix = {}
for uid, t in d["tex"].items():
    png = base64.b64decode(t["png"].split(",", 1)[1])
    J["images"].append({"bufferView": add_view(png), "mimeType": "image/png"})
    J["samplers"].append({"wrapS": 10497 if t["wrap"] else 33071, "wrapT": 10497 if t["wrap"] else 33071,
        "magFilter": 9728 if t["near"] else 9729, "minFilter": 9728 if t["near"] else 9987})
    J["textures"].append({"source": len(J["images"]) - 1, "sampler": len(J["samplers"]) - 1})
    tex_ix[uid] = (len(J["textures"]) - 1, t)
mat_ix = {}
def material(m):
    if m is None: m = {"type": "MeshLambertMaterial", "color": [1, 1, 1], "map": None, "op": 1, "tr": False, "at": 0, "side": 0, "vc": False, "em": [0, 0, 0], "emi": 1, "add": 0, "dw": 1}
    key = json.dumps(m, sort_keys=True)
    if key in mat_ix: return mat_ix[key]
    pbr = {"baseColorFactor": lin(m["color"]) + [m["op"] if m["tr"] else 1], "metallicFactor": 0, "roughnessFactor": 1}
    if m["map"] and m["map"] in tex_ix:
        ti, t = tex_ix[m["map"]]; ref = {"index": ti}
        if t["rep"] != [1, 1] or t["off"] != [0, 0]: ref["extensions"] = {"KHR_texture_transform": {"scale": t["rep"], "offset": t["off"]}}
        pbr["baseColorTexture"] = ref
    M = {"pbrMetallicRoughness": pbr, "name": m["type"] + ("_add" if m["add"] else "") + ("_nodw" if not m["dw"] else "")}
    if m["type"] == "MeshBasicMaterial" or m["type"] == "SpriteMaterial": M["extensions"] = {"KHR_materials_unlit": {}}
    if m["side"] == 2: M["doubleSided"] = True
    if m["tr"] and not m["at"]: M["alphaMode"] = "BLEND"
    elif m["at"]: M["alphaMode"] = "MASK"; M["alphaCutoff"] = m["at"]
    em = [x * m.get("emi", 1) for x in lin(m["em"])]
    if max(em) > 0: M["emissiveFactor"] = [min(1, x) for x in em]
    J["materials"].append(M); mat_ix[key] = len(J["materials"]) - 1; return mat_ix[key]
geo_acc = {}
def geo(gid, fy=1):
    if (gid, fy) in geo_acc: return geo_acc[(gid, fy)]
    g = d["geo"][gid]
    P = np.frombuffer(base64.b64decode(g["p"]), "<f4").reshape(-1, 3).copy()
    # mallas sin índices (las piezas que la web junta en una sola): se juntan los vértices repetidos y se indexa (pesa mucho menos)
    REMAP = None
    if "i" not in g and P.shape[0] > 3000:
        cols = [P] + [np.frombuffer(base64.b64decode(g[k]), "<f4").reshape(P.shape[0], -1) for k in ("n", "u", "c") if k in g]
        allv = np.ascontiguousarray(np.hstack(cols).astype("<f4"))
        _, first, inv = np.unique(allv.view(np.dtype((np.void, allv.dtype.itemsize * allv.shape[1]))).ravel(), return_index=True, return_inverse=True)
        REMAP = (first, inv.astype("<u4"))
        P = P[first]
    A = {"POSITION": add_acc(P, "VEC3", 5126, 34962, True)}
    if "n" in g:
        N = np.frombuffer(base64.b64decode(g["n"]), "<f4").reshape(-1, 3).copy()
        if REMAP is not None: N = N[REMAP[0]]
        l = np.linalg.norm(N, axis=1, keepdims=True); l[l == 0] = 1; A["NORMAL"] = add_acc((N / l).astype("<f4"), "VEC3", 5126, 34962)
    if "u" in g:
        U = np.frombuffer(base64.b64decode(g["u"]), "<f4").reshape(-1, 2).copy(); 
        if REMAP is not None: U = U[REMAP[0]].copy()
        if fy: U[:, 1] = 1 - U[:, 1]   # textura con flipY (three): v hacia arriba; glTF: hacia abajo
        A["TEXCOORD_0"] = add_acc(U.astype("<f4"), "VEC2", 5126, 34962)
    if "c" in g:
        C = np.frombuffer(base64.b64decode(g["c"]), "<f4").reshape(-1, 3).copy()
        if REMAP is not None: C = C[REMAP[0]]
        C = np.where(C <= .04045, C / 12.92, ((C + .055) / 1.055) ** 2.4).astype("<f4"); A["COLOR_0"] = add_acc(C, "VEC3", 5126, 34962)
    I = np.frombuffer(base64.b64decode(g["i"]), "<u4").copy() if "i" in g else (REMAP[1] if REMAP is not None else np.arange(P.shape[0], dtype="<u4"))
    geo_acc[(gid, fy)] = (A, I, g.get("g") or [], P.shape[0]); return geo_acc[(gid, fy)]
mesh_ix = {}
skipped = {}
for it in d["items"]:
    if any(m and m.get("type") in ("ShaderMaterial", "RawShaderMaterial") for m in it["m"]):
        skipped[it.get("nm") or it["g"][:8]] = 1; continue   # shader propio de la web: se porta a mano
    m0 = next((m for m in it["m"] if m and m.get("map") in d["tex"]), None)
    fy = d["tex"][m0["map"]].get("fy", 1) if m0 else 1
    A, I, groups, nv = geo(it["g"], fy)
    mats = [material(m) for m in it["m"]]
    key = (it["g"], fy, tuple(mats), "vc" if any(m and m.get("vc") for m in it["m"]) else "", tuple(it["ic"]) if it.get("ic") else None)
    if key not in mesh_ix:
        prims = []
        parts = groups if (groups and len(mats) > 1) else [[0, len(I), 0]]
        for st, cnt, mi in parts:
            cnt = min(cnt, len(I) - st) if cnt != float("inf") else len(I) - st
            sub = I[st:st + cnt]
            if len(sub) == 0: continue
            attrs = dict(A)
            if not it["m"][min(mi, len(it["m"]) - 1)] or not it["m"][min(mi, len(it["m"]) - 1)].get("vc"): attrs.pop("COLOR_0", None)
            prims.append({"attributes": attrs, "indices": add_acc(sub.astype("<u4"), "SCALAR", 5125, 34963), "material": mats[min(mi, len(mats) - 1)]})
        mi_ = len(J["meshes"])
        if it.get("ic"):   # color por instancia: material propio multiplicado
            for p in prims:
                M = json.loads(json.dumps(J["materials"][p["material"]])); f = M["pbrMetallicRoughness"]["baseColorFactor"]; ic = lin(it["ic"])
                M["pbrMetallicRoughness"]["baseColorFactor"] = [f[0]*ic[0], f[1]*ic[1], f[2]*ic[2], f[3]]; J["materials"].append(M); p["material"] = len(J["materials"]) - 1
        J["meshes"].append({"primitives": prims}); mesh_ix[key] = mi_
    node = {"mesh": mesh_ix[key], "matrix": it["w"]}
    if it.get("nm"): node["name"] = it["nm"]
    J["nodes"].append(node); J["scenes"][0]["nodes"].append(len(J["nodes"]) - 1)
while len(bin_) % 4: bin_ += b'\0'
J["buffers"].append({"byteLength": len(bin_)})
for k in ["images", "textures", "samplers"]:
    if not J[k]: del J[k]
js = json.dumps(J, separators=(",", ":")).encode()
while len(js) % 4: js += b" "
with open(out, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
    f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
    f.write(struct.pack("<II", len(bin_), 0x004E4942)); f.write(bin_)
if extra:
    ex = {k: d.get(k) for k in ["spr", "lights", "sky", "fog", "luz", "cam", "players", "ball"]}
    for s in ex["spr"] or []:
        m = s["m"]
        if m and m.get("map") in d["tex"]: m["png"] = d["tex"][m["map"]]["png"]
    json.dump(ex, open(extra, "w"))
print("saltados (shader propio):", len(skipped))
print("nodos", len(J["nodes"]), "mallas", len(J["meshes"]), "materiales", len(J["materials"]), "MB", round(len(bin_) / 1e6, 1))
