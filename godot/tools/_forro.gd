extends SceneTree
# v361: calcula la faja interior de la cintura. FORROS = {id: [y de la orilla de abajo, y de arriba]} en fracción de la altura
const NA := 28
const FORROS := {"turbo": [.50, .52], "zurdito": [.47, .50], "malabares": [.41, .42], "ciclon": [.50, .52], "vampira": [.52, .55], "remiendo": [.46, .51], "momia": [.505, .515], "zombi": [.49, .50], "goblin": [.42, .46], "duende": [.40, .41], "hongo": [.51, .55], "campeon": [.445, .455]}
var n := 0; var ts := {}
func _init():
	for id in FORROS:
		var f := "res://models/%s_forro.bin" % id
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		var t := Titan.new(); root.add_child(t); ts[id] = t
func _process(_d):
	n += 1
	if n == 1:
		for id in ts: ts[id].setup(id)
		return false
	for id in ts: hacer(id, ts[id])
	return true
func hacer(id: String, t: Titan) -> void:
	var mi: MeshInstance3D = t.skel.find_children("*", "MeshInstance3D", true, false)[0]; var a := mi.mesh.surface_get_arrays(0); var bb := mi.get_aabb(); var H := bb.size.y; var y0 := bb.position.y
	var P: PackedVector3Array = a[0]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var UV: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var nb := B.size() / P.size()
	var mal := {}
	for b in mi.skin.get_bind_count():
		var s := t.skel.get_bone_name(mi.skin.get_bind_bone(b)) if mi.skin.get_bind_bone(b) >= 0 else String(mi.skin.get_bind_name(b))
		if s.contains("Arm") or s.contains("Hand") or s.contains("Shoulder"): mal[b] = 1
	var brazo := PackedByteArray(); brazo.resize(P.size())
	for v in P.size():
		var s := 0.0
		for q in nb:
			if mal.has(B[v * nb + q]): s += W[v * nb + q]
		brazo[v] = 1 if s > .25 else 0
	var ki: Dictionary = Titan.kitinfo()[id]; var ylim: Array = FORROS[id]; var an := []
	for lv in [ylim[0] - .045, ylim[1] + .055]:
		var y: float = y0 + lv * H; var R := []; R.resize(NA); var pts := []
		for f in I.size() / 3:
			for q in 3:
				var u := I[f * 3 + q]; var v := I[f * 3 + (q + 1) % 3]
				if brazo[u] or brazo[v] or (P[u].y - y) * (P[v].y - y) > 0 or P[u].y == P[v].y: continue
				var k := (y - P[u].y) / (P[v].y - P[u].y); pts.append([P[u].lerp(P[v], k), u if k < .5 else v])
		var ce := Vector3.ZERO; var lo := Vector3(9, 9, 9); var hi := -lo
		for p in pts: lo = lo.min(p[0]); hi = hi.max(p[0])
		ce = (lo + hi) * .5
		for p in pts:
			var d: Vector3 = p[0] - ce; var j := posmod(roundi(atan2(d.x, d.z) / TAU * NA), NA); var r := Vector2(d.x, d.z).length()
			if R[j] == null or r > R[j][0]: R[j] = [r, p[1]]
		for j in NA:   # huecos: el vecino más cercano
			if R[j] == null:
				for s in range(1, NA): 
					var o = R[(j + s) % NA]
					if o != null and o.size() == 2: R[j] = [o[0], o[1], 1]; break
		var S := []
		for j in NA: S.append([(R[j][0] * 2.0 + R[(j + 1) % NA][0] + R[(j + NA - 1) % NA][0]) / 4.0 * .90, R[j][1], ce])
		an.append(S)
	var F := {"p": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "c": PackedFloat32Array(), "col": PackedColorArray(), "i": PackedInt32Array(), "n0": P.size()}
	var yc: float = lerpf(float(ki["box"][2]), float(ki["knee"]), .25)
	# un solo punto de la textura, limpio, para toda la faja
	var mk: Image = load("res://kits/%s_mask.png" % id).get_image(); if mk.is_compressed(): mk.decompress()
	var al: Image = (mi.get_surface_override_material(0).get_shader_parameter("tex") as Texture2D).get_image(); if al.is_compressed(): al.decompress()
	var px := func(im: Image, uv: Vector2) -> Color: return im.get_pixel(clampi(int(fposmod(uv.x, 1.0) * im.get_width()), 0, im.get_width() - 1), clampi(int(fposmod(uv.y, 1.0) * im.get_height()), 0, im.get_height() - 1))
	var cand := []
	for v in P.size():
		if not brazo[v] and P[v].y > y0 + (ylim[0] - .12) * H and P[v].y < y0 + ylim[0] * H:
			var c: Color = px.call(mk, UV[v])
			if c.r > .5: cand.append([absf(px.call(al, UV[v]).srgb_to_linear().get_luminance() - float(ki["ref"])), UV[v]])
	cand.sort_custom(func(x, z): return x[0] < z[0]); var uvc: Vector2 = cand[cand.size() / 5][1] if cand.size() else UV[an[0][0][1]]
	# cáscara del short: piezas sueltas que terminan en la orilla de la cintura
	var ll := {}; var pa := PackedInt32Array(); pa.resize(P.size())
	for v in P.size():
		var k := Vector3i((P[v] * 20000.0).round()); if not ll.has(k): ll[k] = v
		pa[v] = ll[k]
	var raiz := func(v: int) -> int:
		while pa[v] != v: pa[v] = pa[pa[v]]; v = pa[v]
		return v
	for f in I.size() / 3:
		for q in 2:
			var x: int = raiz.call(I[f * 3 + q]); var y: int = raiz.call(I[f * 3 + q + 1]); if x != y: pa[x] = y
	var alto := {}
	for v in P.size(): var r: int = raiz.call(v); alto[r] = maxf(alto.get(r, -1e9), P[v].y)
	var sh := {}
	for A in an[0]:
		var r: int = raiz.call(A[1]); if alto[r] < y0 + (ylim[1] + .03) * H: sh[r] = 1
	var liso := PackedInt32Array()
	for v in P.size():
		if P[v].y > float(ki["box"][2]) and sh.has(raiz.call(v)): liso.append(v)
	F["liso"] = liso; F["yc"] = yc
	for j3 in 3:
		for j in NA:
			var th := TAU * j / NA; var di := Vector3(sin(th), 0, cos(th)); var A = an[0][j]; var C = an[1][j]; var k := j3 * .5
			F.p.append((A[2] + di * A[0]).lerp(C[2] + di * C[0], k)); F.n.append(di); F.uv.append(uvc); F.c.append_array(PackedFloat32Array([(di * A[0]).x, lerpf(y0 + (ylim[0] - .045) * H, y0 + (ylim[1] + .055) * H, k), (di * A[0]).z, di.z])); F.col.append(Color(.72, .72, .72, 0))
			var w := {}
			for q in nb: w[B[A[1] * nb + q]] = w.get(B[A[1] * nb + q], 0.0) + W[A[1] * nb + q] * (1 - k); w[B[C[1] * nb + q]] = w.get(B[C[1] * nb + q], 0.0) + W[C[1] * nb + q] * k
			var ks := w.keys(); ks.sort_custom(func(x, z): return w[x] > w[z]); var su := 0.0
			for q in mini(nb, ks.size()): su += w[ks[q]]
			for q in nb: F.b.append(ks[q] if q < ks.size() else 0); F.w.append(w[ks[q]] / su if q < ks.size() else 0.0)
	for r in 2:
		for j in NA:
			var p := r * NA + j; var q := r * NA + (j + 1) % NA
			F.i.append_array(PackedInt32Array([p, p + NA, q, q, p + NA, q + NA]))
	var f := FileAccess.open("res://models/%s_forro.bin" % id, FileAccess.WRITE); f.store_buffer(var_to_bytes(F)); f.close(); print("FORRO ", id, " ", F.p.size(), " nb", nb, " candidatos ", cand.size(), " liso ", liso.size())
