class_name Coliseo extends Plaza
# v380: Leyendas, la final: COLISEO CERRADO de día con jardines y agua, en espejo. Dos pisos de gradas del usuario (asientos vino) y arriba su galería de arcos;
# templo del trofeo detrás de la portería rival con una cascada y una estatua a cada lado, arco del triunfo al centro de cada costado, pantallas en las esquinas y torres corona.
# De Blender (tools/claude/arenas/leyendas_blender.py): fuente, cascada, enredadera, laurel, palma. Colores y mantas: coliseo_tex.py
const GC := "bac34119"; const AR := "1264f2de"; const AT := "e30f80bc"; const TC := "1a1b5a5b"; const TT := "d8499b5c"; const PS := "6600b13c"; const ES := "60c393e7"; const EP := "9b619885"
const VIVAS := {"fuente": 1, "cascada": 1, "enredadera": 1, "laurel": 1, "palma": 1}
const PIEL := {GC: "grada", AR: "arcos", AT: "arco", TC: "torre", TT: "templo", PS: "pantalla"}
const FILAS_C := [[.199, .127], [.090, .188], [-.016, .248], [-.122, .304]]   # fondo y alto de cada hilera de asientos
const LUMBRE := {AT: [[-.388, .200, .275, .9], [.388, .200, .275, .9]], TC: [[0.0, .865, 0.0, 1.7]]}
const PASOS := [[0.0, 3.0, 1.7], [3.0, 6.2, 4.6], [6.2, 8.6, 7.2], [8.6, 11.0, 10.0]]   # escalones de la cascada: de, a, alto
const AC := 5.3; const YC := 5.0; const YG := 9.7; const WA := -.16; const UC := 9.4   # alto de la grada, segundo piso, galería, nivel del agua y lugar de las cascadas
var llamas := {}; var chorro_x: Array = []
static func armar(a: Arena, d: Dictionary) -> void:
	var k := Coliseo.new(); k.ar = a; k.D = d; k.modelo = a.modelo; k.hacer()
func malla(id: String) -> Mesh:
	if not VIVAS.has(id): return super.malla(id)
	if not chicas.has(id): var n: Node = load("res://arenas/extra/leyendas/%s.glb" % id).instantiate(); chicas[id] = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; n.free()
	return chicas[id]
func piel(id: String) -> Texture2D:
	if PIEL.has(id): return load("res://arenas/extra/leyendas/t_%s.jpg" % PIEL[id])
	if id == ES or id == EP: var i := Image.create(4, 4, false, Image.FORMAT_RGB8); i.fill(c("oro")); return ImageTexture.create_from_image(i)
	return (malla(id).surface_get_material(0) as BaseMaterial3D).albedo_texture
func mate(id: String) -> ShaderMaterial:
	if not mt.has(id):
		var q: Array = {GC: [.95, 1.0], AR: [.95, 1.30], TT: [.95, 1.34], AT: [.95, 1.22], TC: [.95, 1.25], PS: [.95, 1.25], ES: [1.0, 1.55], "orilla": [.75, .98], "enredadera": [.95, 1.12], "laurel": [.95, 1.10], "seto": [.95, 1.0], "arbusto": [.95, 1.0], "palma": [.95, 1.12], "cascada": [.95, 1.24]}.get(id, [.95, 1.0])
		var m := pinta(piel(id), q[0], q[1], c("orilla") if id == "orilla" else Color.WHITE); m.set_shader_parameter("vidrio_k", 0.0); mt[id] = m
	return mt[id]
func coloca(id: String, u: float, s: float, w: float, h: float, d: float, y := 0.0) -> Transform3D:   # frente a s metros de la línea, de w x h x d metros
	var bb := malla(id).get_aabb(); var Q := en(u, s + d * .5); var S := Vector3(w / bb.size.x, h / bb.size.y, d / bb.size.z)
	var X := base((Q[0] as Vector3) + Vector3.UP * y, Q[1]) * Transform3D(Basis.from_scale(S), Vector3(-bb.get_center().x * S.x, -bb.position.y * S.y, -bb.get_center().z * S.z)); mete(id, X)
	for q in LUMBRE.get(id, []):
		var t: float = q[3]
		if not llamas.has(id): llamas[id] = [] as Array[Transform3D]
		llamas[id].append(Transform3D(Basis.from_scale(Vector3(t, t * 1.4, t)), X * Vector3(q[0], q[1], q[2])))
	return X
func trecho(u: float, w: float, s0: float, y: float, paso: float) -> void:   # tramo de grada curvado, con su gente
	dobla(GC, u, w * 1.05, s0, HO, AC, y)
	for j in FILAS_C.size():
		var ss: float = s0 + (.3294 - float(FILAS_C[j][0])) / .6587 * HO; var L := (P3(u + w * .5, ss, 0) - P3(u, ss, 0)).length() + (P3(u - w * .5, ss, 0) - P3(u, ss, 0)).length(); var n := int(L * .93 / paso)
		for i in n:
			var x := ((i + .5 + (.25 if j % 2 else -.25)) / n - .5) * .93
			if rng.randf() > .97: continue
			var E := en(u + x * w, ss); var p: Vector3 = E[0]; var f: Vector3 = E[1]; if torres.any(func(t): return Vector2(t.x - p.x, t.z - p.z).length() < t.y): continue
			ar.lugares_extra.append([p.x, y + float(FILAS_C[j][1]) / .5132 * AC + .02, p.z, atan2(-f.x, -f.z), 1])
func terraza(v: float) -> void:   # techo del arco: jardinera al frente y a los lados, y público (desde la cámara se veía como caja vacía)
	for i in 4: coloca("seto", v + (i - 1.5) * 2.35, 6.25, 2.5, .85, .8, 6.92)
	for q in [-1, 1]: for i in 2: coloca("arbusto", v + q * 4.35, 7.35 + i * 1.5, 1.15, 1.35, 1.15, 6.92)
	for j in 4:
		for i in 11:
			var E := en(v + (i - 5 + (.25 if j % 2 else -.25)) * .68, 7.45 + j * .74); var p: Vector3 = E[0]; var f: Vector3 = E[1]
			ar.lugares_extra.append([p.x, 7.0 + j * .16, p.z, atan2(-f.x, -f.z), 1])
func pantalla(u: float, s: float, e: float, y := 0.0) -> void:
	var X := coloca(PS, u, s, .825 * e, e, .349 * e, y); if ar.screen_vp == null: ar._screen_vp_solo()
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/pantalla_tripo.gdshader"); sm.set_shader_parameter("tex", (malla(PS).surface_get_material(0) as BaseMaterial3D).albedo_texture); sm.set_shader_parameter("vp", ar.screen_vp.get_texture())
	var fr := X.basis.z.normalized(); sm.set_shader_parameter("centro", X * Vector3(0, .608, 0)); sm.set_shader_parameter("der", X.basis.x.normalized()); sm.set_shader_parameter("arriba", Vector3.UP); sm.set_shader_parameter("frente", fr); sm.set_shader_parameter("w", .60 * e); sm.set_shader_parameter("h", .295 * e); sm.set_shader_parameter("umbral", .52)
	var mi := MeshInstance3D.new(); mi.mesh = malla(PS); mi.material_override = sm; mi.transform = X.translated(fr * .03); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func ci(u: float) -> float: return lerpf(2.95, 1.35, smoothstep(6.2, 9.8, minf(absf(u - U_RIVAL), absf(u - U_MIA))))   # orillas del canal
func co(u: float) -> float: return lerpf(4.35, 3.85, smoothstep(6.2, 9.8, minf(absf(u - U_RIVAL), absf(u - U_MIA))))
func hacer() -> void:
	rng.seed = 91; nz.seed = 5; nz.frequency = .11; ruta(); tx_mantas = "res://arenas/mantas_leyendas.png"; tx_ban = "res://arenas/banderin_leyendas.png"; my = YC + .22; mat = ShaderMaterial.new()
	for v in [0.0, largo * .5]:
		for q in [-1, 1]: var p := P3(v + q * 15.0, 18.6, 0); torres.append(Vector3(p.x, 3.2, p.z)); coloca(TC, v + q * 15.0, 15.4, 6.6, 15.0, 6.6, 3.6)
	var C0: Array = []   # tramos: [centro, ancho, con segundo piso]
	for v in [0.0, largo * .5]: for i in 5: C0.append([v + (i - 2) * 10.0, 10.0, true])
	for c0 in [120.5, 149.5]: for i in 4: C0.append([largo * c0 / 180.0 + (i - 1.5) * 2.75, 2.75, true])
	for i in 2: C0.append([U_MIA + (i - .5) * 9.0, 9.0, true]); C0.append([U_RIVAL + (i - .5) * 7.7, 7.7, false])
	for q in [-1, 1]: for i in 4: C0.append([U_RIVAL + q * (11.1 + (i + .5) * 2.225), 2.225, i > 0])
	for i in C0.size():
		var q: Array = C0[i]; if not i in [2, 7]: trecho(q[0], q[1], S1, 0.0, .60)
		if q[2]: trecho(q[0], q[1], S2, YC, .68)
	# galería de arcos que cierra arriba
	for v in [0.0, largo * .5]: for i in 5: dobla(AR, v + (i - 2) * 10.0, 10.1, S3 - .7, 2.4, 4.2, YG)
	for c0 in [30.5, 59.5, 120.5, 149.5]: for i in 4: dobla(AR, largo * c0 / 180.0 + (i - 1.5) * 2.75, 2.78, S3 - .7, 2.4, 4.2, YG)
	for i in 2: dobla(AR, U_MIA + (i - .5) * 9.0, 9.1, S3 - .7, 2.4, 4.2, YG)
	for q in [-1, 1]: for i in 2: dobla(AR, U_RIVAL + q * (8.4 + i * 3.6), 3.7, S3 - 1.0, 2.4, 5.0, 4.8)   # arcos que cierran detrás de cascadas y estatuas
	coloca(TT, U_RIVAL, 10.8, 16.6, 15.6, 13.0, 4.2)
	for q in [-1, 1]: coloca(ES, U_RIVAL + q * 12.4, 11.6, 5.2, 9.6, 4.4, 4.9); cascada(U_RIVAL + q * UC)
	for v in [0.0, largo * .5]:
		coloca(AT, v, S1 - .55, 10.4, 7.0, 6.4); terraza(v)
		for q in [-1, 1]:
			for x in [7.6, 12.4, 17.6, 22.4]: suelta("laurel", v + q * x, 4.30, .80)
			for x in [5.4, 15.0, 25.0]: suelta("enredadera", v + q * x, S2 - .16, 1.05, 0.0, YC + 1.32)
			for x in [5.0, 10.0, 20.0]: suelta("enredadera", v + q * x, S3 - .84, 1.25, 0.0, YG + 3.9)
			suelta("palma", v + q * 6.0, 4.25, 1.05); suelta("palma", v + q * 25.0, 4.25, 1.15, 2.1)
	for c0 in [30.5, 59.5, 120.5, 149.5]:
		var u: float = largo * c0 / 180.0; fuente(u); pantalla(u, 14.0, 13.5, 4.4)
		for q in [-1, 1]:
			suelta("laurel", u + q * 1.9, 4.25, .85); suelta("laurel", u + q * 3.4, 4.25, .80)
			if c0 > 90.0 or absf(u + q * 1.375 - U_RIVAL) > 13.4: suelta("enredadera", u + q * 1.375, S2 - .16, 1.1, 0.0, YC + 1.32)
			suelta("enredadera", u + q * 1.375, S3 - .84, 1.25, 0.0, YG + 3.9)
	for q in [-1, 1]: suelta("enredadera", U_MIA + q * 4.5, S2 - .16, 1.1, 0.0, YC + 1.32); suelta("enredadera", U_MIA + q * 7.0, S3 - .84, 1.25, 0.0, YG + 3.9)
	mantas()
	for k in [1, 2]: ((ar.get_child(ar.get_child_count() - k) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("ondea", .10 if k == 2 else .22)
	for v in [0.0, largo * .5]: for q in [-1, 1]: for x in [5.0, 10.0, 15.0, 20.0]: chorro(P3(v + q * x, 2.6, WA), .06, 12, 1.15, .16)
	piso(); junta([GC])
	for id in ins:
		multi(malla(id), ins[id], mate(id)); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id in [AT, "palma", "laurel", "fuente"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	petalos(); fuegos_c(); chorros()
	if ar.screen_cam: ar.screen_cam.cull_mask = 0xFFFFF ^ (1 << 9)
# ---- agua
func chorro(p: Vector3, r: float, n: int, alto: float, abre: float) -> void:   # n gotas que suben desde p
	for i in n: var a := rng.randf() * TAU; chorro_x.append([p + Vector3(cos(a), 0, sin(a)) * r, a, abre * rng.randf_range(.4, 1.0), rng.randf(), alto * rng.randf_range(.86, 1.0), rng.randf_range(.075, .13)])
func fuente(u: float) -> void:
	var e := .92; var p := P3(u, 2.62, WA - .1); suelta("fuente", u, 2.62, e, 0.0, WA - .1); chorro(p + Vector3.UP * 2.66 * e, .03, 34, .95, .34)
	for i in 8:   # chorritos de la orilla hacia el centro
		var a := i * TAU / 8.0 + .2; for k in 9: chorro_x.append([p + Vector3(cos(a) * 1.12, .62, sin(a) * 1.12) * e, a + PI, .95, k / 9.0, .82, .085])
	for i in 10: var a := i * TAU / 10.0; for k in 5: chorro_x.append([p + Vector3(cos(a) * .80, 1.62, sin(a) * .80) * e, a, .42, k / 5.0 + i * .13, .10, .08])
func chorros() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = chorro_x.size()
	for i in chorro_x.size(): var g: Array = chorro_x[i]; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(g[5])), g[0])); mm.set_instance_custom_data(i, Color(g[1], g[2], g[3], g[4]))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/chorro.gdshader"); m.render_priority = 2; ar.chorros_mat = m; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-50, -2, -36), Vector3(100, 20, 72)); mi.layers = 1 << 9; ar.add_child(mi)
var ag := SurfaceTool.new(); var ag_abierta := false
func cinta(A: Vector3, B: Vector3, C1: Vector3, D1: Vector3, ya: float, yb: float, wa: float, wb: float, ca: Color, cb: Color) -> void:   # A,B = orillas donde empieza; D1,C1 = donde termina
	if not ag_abierta: ag.begin(Mesh.PRIMITIVE_TRIANGLES); ag_abierta = true
	for k in [0, 1, 2, 0, 2, 3]: var f: bool = k >= 2; ag.set_color(cb if f else ca); ag.set_uv(Vector2((wb if k == 2 else 0.0) if f else (wa if k == 1 else 0.0), yb if f else ya)); ag.set_uv2(Vector2(wb if f else wa, 0)); ag.add_vertex([A, B, C1, D1][k])
func cascada(u: float) -> void:
	var bb := malla("cascada").get_aabb(); var s0 := 4.05; dobla("cascada", u, 3.3, s0, bb.size.z, bb.size.y, 0.0); var z0 := s0 + bb.end.z; var m := 1.02 / bb.size.x * 3.3; var R: Array = []   # [s, alto, cae, espuma]
	for i in range(PASOS.size() - 1, -1, -1):
		var a: float = PASOS[i][0]; var b: float = PASOS[i][1]; var h: float = PASOS[i][2]; var abajo: float = PASOS[i - 1][2] + .04 if i > 0 else WA
		R.append([z0 + b - .12, h + .05, 0.0, .9 if i < 3 else 0.0]); R.append([z0 + b - 1.0, h + .05, 0.0, .25]); R.append([z0 + a + .12, h + .05, .3, .2]); R.append([z0 + a - .10, h - .10, 1.0, .1]); R.append([z0 + a - .20, abajo + .5, 1.0, .5]); R.append([z0 + a - .26, abajo, 1.0, 1.0])
	var y := 0.0
	for i in R.size() - 1:
		var a: Array = R[i]; var b: Array = R[i + 1]; var pa := P3(u, a[0], a[1]); var pb := P3(u, b[0], b[1]); var y2 := y + (pb - pa).length(); var A1 := P3(u - m, a[0], a[1]); var B1 := P3(u + m, a[0], a[1]); var B2 := P3(u + m, b[0], b[1]); var A2 := P3(u - m, b[0], b[1])
		cinta(A1, B1, B2, A2, y, y2, (B1 - A1).length(), (B2 - A2).length(), Color(a[2], a[3], 0), Color(b[2], b[3], 0)); y = y2
	for k in 40: var p := P3(u + rng.randf_range(-m, m), z0 - .3, WA); chorro_x.append([p, rng.randf() * TAU, .5, rng.randf(), rng.randf_range(.15, .42), .10])   # salpicadura al pie
func piso() -> void:   # canal con corriente, banqueta y plaza de la misma piedra
	var n := 240; var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n
		losa(t, P3(a, -.02, .012), P3(b, -.02, .012), P3(b, ci(b) - .1, .05), P3(a, ci(a) - .1, .05), false)
		for r: Array in [[co(a), co(b), 12.0, 12.0], [12.0, 12.0, 31.0, 31.0], [31.0, 31.0, 80.0, 80.0]]: losa(t, P3(a, r[0], .06), P3(b, r[1], .06), P3(b, r[3], .06), P3(a, r[2], .06), false)
		losa(t, P3(a, ci(a) - .1, .05), P3(b, ci(b) - .1, .05), P3(b, ci(b) + .02, -.6), P3(a, ci(a) + .02, -.6), true); losa(t, P3(b, co(b), .06), P3(a, co(a), .06), P3(a, co(a) - .05, -.6), P3(b, co(b) - .05, -.6), true)
		var ga := 0.0; var gb := 0.0
		for q in [-1, 1]: ga = maxf(ga, smoothstep(2.4, .9, absf(a - U_RIVAL - q * UC))); gb = maxf(gb, smoothstep(2.4, .9, absf(b - U_RIVAL - q * UC)))
		var K := 142.05 / n; cinta(P3(a, ci(a) - .05, WA), P3(a, co(a) + .02, WA), P3(b, co(b) + .02, WA), P3(b, ci(b) - .05, WA), i * K, (i + 1) * K, co(a) - ci(a), co(b) - ci(b), Color(0, ga, 0), Color(0, gb, 0))
	var mi := MeshInstance3D.new(); mi.mesh = t.commit(); var m := pinta(load("res://arenas/empedrado.png"), .50, .86, c("piso")); m.set_shader_parameter("vidrio_k", 0.0); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
	var w := MeshInstance3D.new(); w.mesh = ag.commit(); var am := ShaderMaterial.new(); am.shader = load("res://shaders/agua_viva.gdshader"); am.set_shader_parameter("ruido", load("res://arenas/ruido.png")); am.set_shader_parameter("hondo", c("agua1")); am.set_shader_parameter("claro", c("agua2")); w.material_override = am; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(w)
	var k := 104
	for lado in 2:
		for i in k:
			var u := largo * (i + .5) / k; var f := func(x: float) -> Vector3: return P3(x, ci(x) - .08 if lado == 0 else co(x) + .08, 0)
			var d: Vector3 = f.call(u + .4) - f.call(u - .4); var L: float = (f.call(u + largo * .5 / k) - f.call(u - largo * .5 / k)).length()
			mete("orilla", Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)) * Basis.from_scale(Vector3(L * .5 * 1.01, .62, .80)), f.call(u) - Vector3.UP * .02))
func petalos() -> void:   # pétalos dorados que caen
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var m := ShaderMaterial.new(); m.shader = load("res://shaders/nevada.gdshader"); m.set_shader_parameter("col", Color("#ffd98a")); m.set_shader_parameter("cae", .8); m.render_priority = 3; var L: Array[Transform3D] = []
	for i in 130: L.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(.10, .18)), Vector3(rng.randf_range(-46, 46), rng.randf_range(0, 24), rng.randf_range(-32, 32))))
	multi(q, L, m); var g := ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D; g.custom_aabb = AABB(Vector3(-50, -2, -36), Vector3(100, 30, 72)); g.layers = 1 << 9
func fuegos_c() -> void:
	for id in llamas:
		for h in 2:
			var q := QuadMesh.new(); q.size = Vector2(1, 1); q.center_offset = Vector3(0, .5, 0) if h == 0 else Vector3(0, .35, 0); var m := ShaderMaterial.new(); m.shader = load("res://shaders/llama.gdshader"); m.set_shader_parameter("ruido", load("res://arenas/ruido.png")); m.set_shader_parameter("halo", float(h)); m.set_shader_parameter("fuerza", 1.0 if h == 0 else .45); m.render_priority = 2 - h
			if id == AT: m.set_shader_parameter("tono", Vector3(.16, .55, 1.0)); m.set_shader_parameter("azul", 1.0)
			var L: Array[Transform3D] = []; for X in llamas[id]: L.append(X if h == 0 else Transform3D(X.basis.scaled(Vector3(3.2, 2.4, 3.2)), X.origin))
			multi(q, L, m); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).extra_cull_margin = 4.0
