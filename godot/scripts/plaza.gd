class_name Plaza extends Colinas
# v377: Pueblo de día: ESTADIO CERRADO, en espejo. Las gradas de Tripo del usuario se doblan siguiendo la curva (dobla) y dan la vuelta en dos pisos; arriba cierra
# una muralla con corredor y tejado (v378, quitó las casas) y entre los dos pisos corre la franja de mantas; torres en el orden de su referencia (dos grandes al centro y dos chicas a cada lado), ayuntamiento detrás de la portería rival.
# De Blender: torres (tools/claude/arenas/torres_blender.py), arbusto, seto, piedra de orilla y empedrado (pueblo_blender.py)
const GP := "be68abd7"; const TJ := "f1eeea7b"; const FR := "dcee2ea3"; const AY := "048aa51b"; const CM := "aba98e59"; const PN := "e15f803c"
const CHICAS := {"arbusto": 1, "seto": 1, "orilla": 1, "torre_grande": 1, "torre_chica": 1, "muralla": 1}
const FILAS_P2 := [[.235, .155], [.16, .205], [.075, .247], [-.007, .295], [-.09, .338], [-.17, .39]]   # fondo y alto de cada fila de la grada
var chicas := {}; var dob := {}; var torres: Array[Vector3] = []; var tx_mantas := "res://arenas/mantas.png"; var tx_ban := "res://arenas/banderin.png"; var my := 5.12   # my: altura de la franja de mantas
static func armar(a: Arena, d: Dictionary) -> void:
	var k := Plaza.new(); k.ar = a; k.D = d; k.modelo = a.modelo; k.hacer()
func malla(id: String) -> Mesh:
	if not CHICAS.has(id): return super.malla(id)
	if not chicas.has(id): var n: Node = load("res://arenas/extra/pueblo/%s.glb" % id).instantiate(); chicas[id] = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; n.free()
	return chicas[id]
func pinta(tex: Texture2D, sat: float, luz: float, tinta := Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/pieza.gdshader"); var P := ar.prof; m.set_shader_parameter("tex", tex); m.set_shader_parameter("verde_k", 0.0)
	m.set_shader_parameter("hs", ar._c(P.hs)); m.set_shader_parameter("hg", ar._c(P.hg)); m.set_shader_parameter("hi", P.hem_i); m.set_shader_parameter("sc", ar._c(P.sc)); m.set_shader_parameter("si", float(P.sun_i))
	m.set_shader_parameter("sat_t", sat); m.set_shader_parameter("luz_t", luz); m.set_shader_parameter("tinta", tinta); m.set_shader_parameter("vidrio_k", .85); return m
func mate(id: String) -> ShaderMaterial:
	if not mt.has(id):
		var q: Array = {GP: [.62, .90, c("cantera")], TJ: [.80, .95, Color.WHITE], AY: [.76, 1.0, Color.WHITE], CM: [.72, .98, Color.WHITE], "orilla": [1.0, .92, Color.WHITE], "muralla": [.78, 1.24, Color.WHITE], "torre_grande": [.78, 1.32, Color.WHITE], "torre_chica": [.78, 1.32, Color.WHITE], "arbusto": [.95, .90, Color.WHITE], "seto": [.95, .90, Color.WHITE]}.get(id, [.9, 1.0, Color.WHITE])
		mt[id] = pinta((malla(id).surface_get_material(0) as BaseMaterial3D).albedo_texture, q[0], q[1], q[2])
	return mt[id]
func pieza(id: String, u: float, s: float, w: float, ky := 1.0, y := 0.0) -> Transform3D:   # frente de la pieza a s metros de la línea, ancho w
	var bb := malla(id).get_aabb(); var e := w / bb.size.x; var Q := en(u, s + bb.size.z * e * .5); var X := base((Q[0] as Vector3) + Vector3.UP * y, Q[1]) * Transform3D(Basis.from_scale(Vector3(e, e * ky, e)), Vector3(0, -bb.position.y * e * ky, -bb.get_center().z * e)); mete(id, X); return X
func tribuna(u: float, s: float, w: float, ky := .8, y := 0.0) -> void:
	var X := pieza(GP, u, s, w, ky, y); var nn := X.basis.z.normalized(); var n := int(w * .91 / .57)
	for j in FILAS_P2.size():
		for i in n:
			var x := ((i + .5 + (.25 if j % 2 else -.25)) / n - .5) * .91
			if absf(x) < .045 or rng.randf() > .97: continue   # pasillo del centro
			var p := X * Vector3(x, FILAS_P2[j][1], FILAS_P2[j][0]); ar.lugares_extra.append([p.x, p.y + .02, p.z, atan2(nn.x, nn.z), 1])
func sentido(u: float) -> float: return signf((P3(u + .1, 0, 0) - P3(u - .1, 0, 0)).dot(base(en(u, 0)[0], en(u, 0)[1]).basis.x))
func dobla(id: String, u: float, w: float, s0: float, d: float, h: float, y: float) -> void:   # la pieza ocupa w metros de la vuelta y se curva con ella (frente +z)
	if not dob.has(id): dob[id] = [[], 0]
	var A := malla(id).surface_get_arrays(0); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]; var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var bb := malla(id).get_aabb(); var D: Array = dob[id]; var k0: int = D[1]; var sg := sentido(u); var cx := bb.get_center().x
	var v2 := PackedVector3Array(); var n2 := PackedVector3Array(); v2.resize(V.size()); n2.resize(V.size())
	for i in V.size():
		var q := V[i]; var uu := u + sg * clampf((q.x - cx) / bb.size.x, -.5, .5) * w; var ss := s0 + (bb.end.z - q.z) / bb.size.z * d; var E := en(uu, ss); var f: Vector3 = E[1]; var tx := Vector3.UP.cross(-f).normalized()
		v2[i] = (E[0] as Vector3) + Vector3.UP * (y + (q.y - bb.position.y) / bb.size.y * h); var m := Vector3(N[i].x * bb.size.x / w, N[i].y * bb.size.y / h, N[i].z * bb.size.z / d); n2[i] = (tx * m.x + Vector3.UP * m.y - f * m.z).normalized()
	var J := PackedInt32Array(); J.resize(I.size())
	for i in I.size(): J[i] = I[i]
	(D[0] as Array).append([v2, n2, A[Mesh.ARRAY_TEX_UV], J]); D[1] = k0 + V.size()
func tramo(u: float, w: float, s0: float, y: float, paso: float) -> void:   # un tramo de grada con su gente
	dobla(GP, u, w, s0, HO, AL, y)
	for j in FILAS_P2.size():
		var ss: float = s0 + (.299 - float(FILAS_P2[j][0])) / .5957 * HO; var L := (P3(u + w * .5, ss, 0) - P3(u, ss, 0)).length() + (P3(u - w * .5, ss, 0) - P3(u, ss, 0)).length(); var n := int(L * .93 / paso)
		for i in n:
			var x := ((i + .5 + (.25 if j % 2 else -.25)) / n - .5) * .93
			if absf(x) < .55 / L or rng.randf() > .97: continue
			var E := en(u + x * w, ss); var p: Vector3 = E[0]; var f: Vector3 = E[1]; if torres.any(func(t): return Vector2(t.x - p.x, t.z - p.z).length() < t.y): continue
			ar.lugares_extra.append([p.x, y + float(FILAS_P2[j][1]) / .5962 * AL + .02, p.z, atan2(-f.x, -f.z), 1])
func torreta(id: String, u: float, s: float, e: float, y: float) -> void:
	var p := P3(u, s, y); torres.append(Vector3(p.x, 1.62 * e if id == "torre_grande" else 1.3 * e, p.z)); suelta(id, u, s, e, 0.0, y)
func muralla() -> void:   # tramos de ~5 m por toda la vuelta; detrás del ayuntamiento no hace falta
	for v in [0.0, largo * .5]: for i in 10: dobla("muralla", v + (i - 4.5) * 5.0, 5.3, S3, 2.4, MH, MY)
	for c0 in [30.5, 59.5, 120.5, 149.5]: for i in 8: dobla("muralla", largo * c0 / 180.0 + (i - 3.5) * 1.375, 1.4575, S3, 2.4, MH, MY)
	for i in 4: dobla("muralla", U_MIA + (i - 1.5) * 4.5, 4.77, S3, 2.4, MH, MY)
	for q in [-1, 1]: dobla("muralla", U_RIVAL + q * 6.75, 4.77, S3, 2.4, MH, MY)
func tela(tex: String, C: Array) -> void:   # C: cuadros [4 puntos, 4 uv]
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in C:
		var P: Array = q[0]; var U: Array = q[1]; var n: Vector3 = q[2]; var dos: bool = (P[1] - P[0]).cross(P[2] - P[0]).dot(n) > 0.0
		for k in ([0, 2, 1, 0, 3, 2] if dos else [0, 1, 2, 0, 2, 3]): t.set_normal(n); t.set_uv(U[k]); t.add_vertex(P[k])
	var m := pinta(load(tex), .92, .96); m.set_shader_parameter("vidrio_k", 0.0); var mi := MeshInstance3D.new(); mi.mesh = t.commit(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func mantas() -> void:   # franja de mantas en el frente del segundo piso y banderines colgados
	var n := 288; var s := S2 - .32; var tot := 0.0; var A: Array[float] = [0.0]
	for i in n: tot += (P3(largo * (i + 1) / n, s, 0) - P3(largo * i / n, s, 0)).length(); A.append(tot)
	var rep := roundf(tot / 24.0) / tot; var C := []
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n; var f: Vector3 = -(en((a + b) * .5, s)[1] as Vector3); var u0 := A[i] * rep; var u1 := A[i + 1] * rep
		C.append([[P3(a, s, my), P3(b, s, my), P3(b, s + .06, my + .90), P3(a, s + .06, my + .90)], [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)], f])
		C.append([[P3(a, s + .06, my + .90), P3(b, s + .06, my + .90), P3(b, s + .40, my + .90), P3(a, s + .40, my + .90)], [Vector2(u0, .04), Vector2(u1, .04), Vector2(u1, .01), Vector2(u0, .01)], Vector3.UP])
	tela(tx_mantas, C); var B := []; var us: Array[float] = []
	for v in [0.0, largo * .5]: for x in [-20.0, -10.0, 10.0, 20.0]: us.append(v + x)
	for c0 in [30.5, 59.5, 120.5, 149.5]: for x in [-2.75, 0.0, 2.75]: us.append(largo * c0 / 180.0 + x)
	for u in us:
		var E := en(u, s - .10); var f: Vector3 = -(E[1] as Vector3); var tx := Vector3.UP.cross(f).normalized(); var o: Vector3 = E[0]; var p := func(x: float, y: float) -> Vector3: return o + tx * x + Vector3.UP * y
		B.append([[p.call(-.5, my - .77), p.call(0.0, my - .37), p.call(0.0, my + 1.0), p.call(-.5, my + 1.0)], [Vector2(0, 1), Vector2(.5, .78), Vector2(.5, 0), Vector2(0, 0)], f]); B.append([[p.call(0.0, my - .37), p.call(.5, my - .77), p.call(.5, my + 1.0), p.call(0.0, my + 1.0)], [Vector2(.5, .78), Vector2(1, 1), Vector2(1, 0), Vector2(.5, 0)], f])
	tela(tx_ban, B)
func de_lado(id: String, u: float, s: float, e: float, ky := 1.0, y := 0.0) -> Transform3D:   # piezas cuyo frente es -x (tejabán y pantalla)
	var bb := malla(id).get_aabb(); var Q := en(u, s); var X := base((Q[0] as Vector3) + Vector3.UP * (y - bb.position.y * e * ky), Q[1]) * Transform3D(Basis(Vector3.UP, PI * .5) * Basis.from_scale(Vector3(e, e * ky, e)), Vector3.ZERO); mete(id, X); return X
func pantalla(u: float, s: float, e: float, y := 0.0) -> void:
	var X := de_lado(PN, u, s, e, 1.0, y); if ar.screen_vp == null: ar._screen_vp_solo()
	var fr := -X.basis.x.normalized(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/pantalla_tripo.gdshader"); sm.set_shader_parameter("tex", (malla(PN).surface_get_material(0) as BaseMaterial3D).albedo_texture); sm.set_shader_parameter("vp", ar.screen_vp.get_texture())
	sm.set_shader_parameter("centro", X * Vector3(-.06, .61, -.03)); sm.set_shader_parameter("der", X.basis.z.normalized()); sm.set_shader_parameter("arriba", Vector3.UP); sm.set_shader_parameter("frente", fr); sm.set_shader_parameter("w", .571 * e); sm.set_shader_parameter("h", .357 * e); sm.set_shader_parameter("umbral", .30)
	var mi := MeshInstance3D.new(); mi.mesh = malla(PN); mi.material_override = sm; mi.transform = X.translated(fr * .03); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func suelta(id: String, u: float, s: float, e: float, giro := 0.0, y := 0.0) -> void: var Q := en(u, s); mete(id, Transform3D(base(Q[0], Q[1]).basis * Basis(Vector3.UP, giro) * Basis.from_scale(Vector3.ONE * e), (Q[0] as Vector3) + Vector3.UP * y))

func canal(u: float) -> float:   # dónde empieza el canal: pegado en los costados, por detrás de la red en las porterías
	var d := minf(absf(u - U_RIVAL), absf(u - U_MIA)); return lerpf(3.0, 1.55, smoothstep(6.2, 9.4, d))
const HO := 6.3; const AL := 5.2; const S1 := 4.7; const S2 := 10.7; const Y2 := 4.1; const S3 := 17.0   # hondo y alto de la grada; dónde empieza cada piso y la muralla
const MY := 8.0; const MH := 5.4   # altura y alto de la muralla
const AN := 1.35   # ancho del canal
func junta(con_sombra: Array) -> void:   # une todos los tramos curvados de cada pieza en una sola malla
	for id in dob:
		var G := {}   # v398: por cuadros de terreno, para no dibujar la grada que queda fuera de la cámara
		for q in dob[id][0]:
			var ce: AABB = AABB(q[0][0], Vector3.ZERO).expand(q[0][q[0].size() / 2]).expand(q[0][q[0].size() - 1]); var k := Reparte.celda(ce.get_center()); G[k] = G.get(k, []) + [q]
		for k in G:
			var pv := PackedVector3Array(); var pn := PackedVector3Array(); var pu := PackedVector2Array(); var pi := PackedInt32Array()
			for q in G[k]:
				var k0 := pv.size(); var ix: PackedInt32Array = q[3]
				for i in ix.size(): ix[i] += k0
				pv.append_array(q[0]); pn.append_array(q[1]); pu.append_array(q[2]); pi.append_array(ix)
			var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = pv; A[Mesh.ARRAY_NORMAL] = pn; A[Mesh.ARRAY_TEX_UV] = pu; A[Mesh.ARRAY_INDEX] = pi; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
			var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mate(id); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id in con_sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func hacer() -> void:
	rng.seed = 51; nz.seed = 5; nz.frequency = .11; ruta(); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/costa.gdshader"); var P := ar.prof
	mat.set_shader_parameter("ruido", load("res://arenas/ruido.png")); mat.set_shader_parameter("matas", load("res://arenas/pasto_matas.png")); mat.set_shader_parameter("capas", load("res://arenas/capas.png"))
	mat.set_shader_parameter("hs", ar._c(P.hs)); mat.set_shader_parameter("hg", ar._c(P.hg)); mat.set_shader_parameter("hi", P.hem_i); mat.set_shader_parameter("sc", ar._c(P.sc)); mat.set_shader_parameter("si", P.sun_i)
	mat.set_shader_parameter("luz", 1.0); mat.set_shader_parameter("sol_k", 1.0); mat.set_shader_parameter("rebote_k", 0.0); mat.set_shader_parameter("acento_k", 0.0); mat.set_shader_parameter("verde", c("pasto")); mat.set_shader_parameter("musgo", c("pasto"))
	abre(); suelo(); cierra(); empedrado()
	# torres primero (la gente las rodea)
	for v in [0.0, largo * .5]:
		for q in [-1, 1]: torreta("torre_grande", v + q * 7.6, 18.6, 2.45, 2.6); torreta("torre_chica", v + q * 16.6, 18.4, 2.15, 2.6); torreta("torre_chica", v + q * 24.6, 18.4, 2.15, 1.6)
	var P0: Array = []   # tramos de la vuelta: [centro, ancho, esquina]
	for v in [0.0, largo * .5]: for i in 5: P0.append([v + (i - 2) * 10.0, 10.0])
	for c0 in [30.5, 59.5, 120.5, 149.5]: for i in 4: P0.append([largo * c0 / 180.0 + (i - 1.5) * 2.75, 2.75])
	for v in [U_RIVAL, U_MIA]: for i in 2: P0.append([v + (i - .5) * 9.0, 9.0])
	for q in P0:
		tramo(q[0], q[1], S1, 0.0, .64)
		if absf(float(q[0]) - U_RIVAL) > 9.0: tramo(q[0], q[1], S2, Y2, .76)   # el centro de ese lado es del ayuntamiento
	for v in [0.0, largo * .5]:
		de_lado(TJ, v, 13.9, 11.2, .56, Y2 + .5)   # palco del centro
		for q in [-1, 1]:
			for x in [5.0, 15.0, 25.0]: suelta(FR, v + q * x, 3.95, 5.0)
			for x in [2.5, 7.5, 12.5, 17.5]: suelta("seto", v + q * x, 3.75, .85)
	for c0 in [30.5, 59.5, 120.5, 149.5]:
		var u: float = largo * c0 / 180.0
		for q in [-1, 1]: suelta("arbusto", u + q * 2.6, 3.85, 1.15)
		pantalla(u, 16.5, 13.0, 4.6)
	muralla(); mantas()
	pieza(AY, U_RIVAL, 11.4, 22.0, 1.0, 4.6)
	for q in [-1, 1]: pieza(CM, U_RIVAL + q * 11.4, 15.6, 6.2, 1.0, 3.0)
	junta([GP])
	for id in ins:
		multi(malla(id), ins[id], mate(id)); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id in [AY, CM, PN, "orilla", "torre_grande", "torre_chica"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if ar.screen_cam: ar.screen_cam.cull_mask = 0xFFFFF ^ (1 << 9)   # la pantalla dibuja la mitad del público (es chiquita, no se nota)
	fuegos = []; agua(); var rio: ShaderMaterial = (ar.get_child(ar.get_child_count() - 1) as MeshInstance3D).material_override
	rio.set_shader_parameter("hondo", c("agua1")); rio.set_shader_parameter("medio", c("agua2")); rio.set_shader_parameter("veta", c("agua3"))
func suelo() -> void:   # franja de pasto entre la línea y el canal, y pradera alrededor del pueblo
	var n := 360
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n; var ca := canal(a) - .30; var cb := canal(b) - .30
		cara(P3(a, -.02, .012), P3(b, -.02, .012), P3(b, cb, .03), P3(a, ca, .03), Color.WHITE, 13.0, 1.0, 1.0)
		cara(P3(a, 31.0, .05), P3(b, 31.0, .05), P3(b, 80.0, .05), P3(a, 80.0, .05), Color.WHITE, 13.0, 1.0, .9)
	for k in 2:   # sillares de las dos orillas
		var m := 104
		for i in m:
			var u := largo * (i + .5) / m; var s := canal(u) + (-.10 if k == 0 else AN + .10); var p := P3(u, s, 0.0); var q := P3(u + .4, canal(u + .4) + (-.10 if k == 0 else AN + .10), 0.0); var p0 := P3(u - .4, canal(u - .4) + (-.10 if k == 0 else AN + .10), 0.0); var d := (q - p0); var L := (P3(largo * (i + 1.0) / m, s, 0) - P3(largo * float(i) / m, s, 0)).length()
			mete("orilla", Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)) * Basis.from_scale(Vector3(L * .5 * 1.01, .62, .80)), p - Vector3.UP * .02))
func empedrado() -> void:
	for h in 2:
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 240
		for i in n:
			var a := largo * i / n; var b := largo * (i + 1) / n
			if h == 0: for r: Array in [[canal(a) + AN, canal(b) + AN, 12.0, 12.0], [12.0, 12.0, 31.0, 31.0]]: losa(t, P3(a, r[0], .06), P3(b, r[1], .06), P3(b, r[3], .06), P3(a, r[2], .06), false)
			else:
				losa(t, P3(a, canal(a) - .1, .05), P3(b, canal(b) - .1, .05), P3(b, canal(b) + .02, AGUA - .2), P3(a, canal(a) + .02, AGUA - .2), true); losa(t, P3(b, canal(b) + AN, .06), P3(a, canal(a) + AN, .06), P3(a, canal(a) + AN - .05, AGUA - .2), P3(b, canal(b) + AN - .05, AGUA - .2), true)
		var mi := MeshInstance3D.new(); mi.mesh = t.commit(); mi.material_override = pinta(load("res://arenas/empedrado.png"), .62, .78 if h == 0 else .55, c("piso")); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func losa(t: SurfaceTool, a: Vector3, b: Vector3, q: Vector3, d: Vector3, pared: bool) -> void:
	var n := (d - a).cross(b - a).normalized(); if not pared: n = Vector3.UP
	var dos := (b - a).cross(q - a).dot(n) > 0.0
	for p: Vector3 in ([a, q, b, a, d, q] if dos else [a, b, q, a, q, d]): t.set_normal(n); t.set_uv(Vector2(p.x + p.z, p.y * 1.0) / 4.0 if pared else Vector2(p.x, p.z) / 4.0); t.add_vertex(p)
