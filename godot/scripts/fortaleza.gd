class_name Fortaleza extends Plaza
# v379: Tundra de noche: ESTADIO CERRADO de hielo, en espejo. Gradas de hielo del usuario en dos pisos toda la vuelta, puerta de colmillos al centro de cada costado,
# castillo de picos detrás de la portería rival, torres con fogata, pantallas nevadas en las esquinas y corona de picos de hielo.
# De Blender (tools/claude/arenas/tundra_blender.py): picos_a, picos_b, cristales, pino, tempano. Mantas: mantas_tundra.py; hielo y nieve del piso: fortaleza_tex.py
const GI := "cc58d9ed"; const PC := "d46dfe0f"; const TF := "106eddfb"; const CP := "59e854ad"; const PV := "09087b8d"
const FRIAS := {"picos_a": 1, "picos_b": 1, "cristales": 1, "pino": 1, "tempano": 1}
const FILAS_H := [[.225, .160], [.105, .195], [-.025, .260], [-.145, .330], [-.250, .455]]   # fondo y alto de cada escalón
const FUEGO := {PC: [[-.188, .088, .345, .8], [.229, .088, .345, .8]], TF: [[0.0, .905, 0.0, 1.9]]}
const AH := 4.7; const YH := 4.3; const YP := 8.3
var llamas: Array[Transform3D] = []
static func armar(a: Arena, d: Dictionary) -> void:
	var k := Fortaleza.new(); k.ar = a; k.D = d; k.modelo = a.modelo; k.hacer()
func malla(id: String) -> Mesh:
	if not FRIAS.has(id): return super.malla(id)
	if not chicas.has(id): var n: Node = load("res://arenas/extra/tundra/%s.glb" % id).instantiate(); chicas[id] = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; n.free()
	return chicas[id]
func mate(id: String) -> ShaderMaterial:
	if not mt.has(id):
		var q: Array = {GI: [.90, .92, c("hielo")], PC: [.95, .92, Color.WHITE], TF: [.95, 1.12, Color.WHITE], CP: [.95, 1.30, Color.WHITE], PV: [.95, .92, Color.WHITE], "orilla": [.25, 1.05, c("orilla")], "picos_a": [1.0, 1.22, Color.WHITE], "picos_b": [1.0, 1.22, Color.WHITE]}.get(id, [1.0, .92, Color.WHITE])
		var m := pinta((malla(id).surface_get_material(0) as BaseMaterial3D).albedo_texture, q[0], q[1], q[2]); m.set_shader_parameter("vidrio_k", 0.0)
		var f := PackedVector4Array(); for w in FUEGO.get(id, []): f.append(Vector4(w[0], w[1], w[2], 1.0))
		m.set_shader_parameter("fg_n", f.size()); f.resize(4); m.set_shader_parameter("fg", f); mt[id] = m
	return mt[id]
func planta(id: String, u: float, s: float, w: float, h: float, d: float, y := 0.0) -> Transform3D:   # la pieza con su frente a s metros de la línea, de w x h x d metros
	var bb := malla(id).get_aabb(); var Q := en(u, s + d * .5); var S := Vector3(w / bb.size.x, h / bb.size.y, d / bb.size.z)
	var X := base((Q[0] as Vector3) + Vector3.UP * y, Q[1]) * Transform3D(Basis.from_scale(S), Vector3(-bb.get_center().x * S.x, -bb.position.y * S.y, -bb.get_center().z * S.z)); mete(id, X)
	for q in FUEGO.get(id, []): var t: float = q[3]; llamas.append(Transform3D(Basis.from_scale(Vector3(t, t * 1.4, t)), X * Vector3(q[0], q[1], q[2])))
	return X
func trecho(u: float, w: float, s0: float, y: float, paso: float, filas: int) -> void:   # tramo de grada de hielo, curvado, con su gente
	dobla(GI, u, w, s0, HO, AH, y)
	for j in filas:
		var ss: float = s0 + (.317 - float(FILAS_H[j][0])) / .634 * HO; var L := (P3(u + w * .5, ss, 0) - P3(u, ss, 0)).length() + (P3(u - w * .5, ss, 0) - P3(u, ss, 0)).length(); var n := int(L * .95 / paso)
		for i in n:
			var x := ((i + .5 + (.25 if j % 2 else -.25)) / n - .5) * .95
			if rng.randf() > .97: continue
			var E := en(u + x * w, ss); var p: Vector3 = E[0]; var f: Vector3 = E[1]; if torres.any(func(t): return Vector2(t.x - p.x, t.z - p.z).length() < t.y): continue
			ar.lugares_extra.append([p.x, y + float(FILAS_H[j][1]) / .473 * AH + .02, p.z, atan2(-f.x, -f.z), 1])
func torre_fuego(u: float, s: float, h: float, y: float) -> void:
	var p := P3(u, s + h * .30, y); torres.append(Vector3(p.x, h * .30, p.z)); planta(TF, u, s, h * .632, h, h * .596, y)
func pantalla(u: float, s: float, e: float, y := 0.0) -> void:
	var X := planta(PV, u, s, .724 * e, e, .316 * e, y); if ar.screen_vp == null: ar._screen_vp_solo()
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/pantalla_tripo.gdshader"); sm.set_shader_parameter("tex", (malla(PV).surface_get_material(0) as BaseMaterial3D).albedo_texture); sm.set_shader_parameter("vp", ar.screen_vp.get_texture())
	var fr := X.basis.z.normalized(); sm.set_shader_parameter("centro", X * Vector3(0, .70, 0)); sm.set_shader_parameter("der", X.basis.x.normalized()); sm.set_shader_parameter("arriba", Vector3.UP); sm.set_shader_parameter("frente", fr); sm.set_shader_parameter("w", .50 * e); sm.set_shader_parameter("h", .33 * e); sm.set_shader_parameter("umbral", .20)
	var mi := MeshInstance3D.new(); mi.mesh = malla(PV); mi.material_override = sm; mi.transform = X.translated(fr * .03); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func corona() -> void:   # picos de hielo alternados por toda la vuelta, en espejo desde el centro de cada lado
	for v in [0.0, largo * .5]: for i in 10: dobla("picos_a" if i in [0, 2, 4, 5, 7, 9] else "picos_b", v + (i - 4.5) * 5.0, 5.2, S3 - .6, 2.4, 5.0, YP)
	for c0 in [30.5, 59.5, 120.5, 149.5]: for i in 4: dobla("picos_b" if i in [0, 3] else "picos_a", largo * c0 / 180.0 + (i - 1.5) * 2.75, 2.85, S3 - .6, 2.4, 5.0, YP)
	for i in 4: dobla("picos_a" if i in [1, 2] else "picos_b", U_MIA + (i - 1.5) * 4.5, 4.7, S3 - .6, 2.4, 4.4, YP)
func hacer() -> void:
	rng.seed = 73; nz.seed = 5; nz.frequency = .11; ruta(); tx_mantas = "res://arenas/mantas_tundra.png"; tx_ban = "res://arenas/banderin_tundra.png"; my = YH + .55; mat = ShaderMaterial.new()
	for v in [0.0, largo * .5]: for q in [-1, 1]: torre_fuego(v + q * 15.0, 15.6, 13.5, 3.4)
	for q in [-1, 1]: torre_fuego(U_RIVAL + q * 12.4, 12.8, 16.0, 3.0)
	var P0: Array = []   # tramos de la vuelta: [centro, ancho]
	for v in [0.0, largo * .5]: for i in 5: P0.append([v + (i - 2) * 10.0, 10.0])
	for c0 in [30.5, 59.5, 120.5, 149.5]: for i in 4: P0.append([largo * c0 / 180.0 + (i - 1.5) * 2.75, 2.75])
	for v in [U_RIVAL, U_MIA]: for i in 2: P0.append([v + (i - .5) * 9.0, 9.0])
	for i in P0.size():
		var q: Array = P0[i]; if not i in [2, 7]: trecho(q[0], q[1], S1, 0.0, .66, 4)   # arriba del primer piso no hay gente: ahí corre la franja de mantas
		
		if absf(float(q[0]) - U_RIVAL) > 9.0: trecho(q[0], q[1], S2, YH, .72, 5)
	for v in [0.0, largo * .5]:
		planta(PC, v, S1 - .5, 10.4, 5.5, 6.6); dobla(GI, v, 10.4, 9.6, 3.0, 5.0, 0.0)   # la puerta de colmillos ocupa el tramo del centro; detrás, hielo que cierra el hueco
		for q in [-1, 1]:
			for x in [10.0, 20.0]: suelta("cristales", v + q * x, 3.95, .62)
			suelta("pino", v + q * 15.0, 3.75, .80)
	for c0 in [30.5, 59.5, 120.5, 149.5]:
		var u: float = largo * c0 / 180.0; suelta("pino", u, 3.7, 1.0)
		for q in [-1, 1]: suelta("cristales", u + q * 2.9, 3.95, .55)
		pantalla(u, 14.6, 13.5, 4.2)
	corona(); mantas()
	planta(CP, U_RIVAL, 10.6, 22.0, 14.4, 9.0, 3.9)
	piso()
	junta([GI])
	for id in ins:
		multi(malla(id), ins[id], mate(id)); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id in [PC, "pino", "cristales"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nevada()
	if ar.screen_cam: ar.screen_cam.cull_mask = 0xFFFFF ^ (1 << 9)
	for h in 2:   # fuego vivo encima de los braseros
		var q := QuadMesh.new(); q.size = Vector2(1, 1); q.center_offset = Vector3(0, .5, 0) if h == 0 else Vector3(0, .35, 0); var m := ShaderMaterial.new(); m.shader = load("res://shaders/llama.gdshader"); m.set_shader_parameter("ruido", load("res://arenas/ruido.png")); m.set_shader_parameter("halo", float(h)); m.render_priority = 2 - h
		var L: Array[Transform3D] = []; for X in llamas: L.append(X if h == 0 else Transform3D(X.basis.scaled(Vector3(4.2, 3.0, 4.2)), X.origin))
		multi(q, L, m); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).extra_cull_margin = 4.0
func nevada() -> void:   # nieve que cae: 420 copos en un solo dibujo
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var m := ShaderMaterial.new(); m.shader = load("res://shaders/nevada.gdshader"); m.render_priority = 3; var L: Array[Transform3D] = []
	for i in 420: L.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(.10, .22)), Vector3(rng.randf_range(-46, 46), rng.randf_range(0, 24), rng.randf_range(-32, 32))))
	multi(q, L, m); var g := ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-50, -2, -36), Vector3(100, 30, 72)); g.layers = 1 << 9
func piso() -> void:   # nieve alrededor y canal congelado (superficie, orillas y pedazos de hielo a la misma distancia)
	for h in 2:
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 240
		for i in n:
			var a := largo * i / n; var b := largo * (i + 1) / n; var ca := canal(a); var cb := canal(b)
			if h == 0:
				losa(t, P3(a, -.02, .02), P3(b, -.02, .02), P3(b, cb - .1, .05), P3(a, ca - .1, .05), false)
				for r: Array in [[ca + AN, cb + AN, 12.0, 12.0], [12.0, 12.0, 31.0, 31.0], [31.0, 31.0, 80.0, 80.0]]: losa(t, P3(a, r[0], .06), P3(b, r[1], .06), P3(b, r[3], .06), P3(a, r[2], .06), false)
				losa(t, P3(a, ca - .1, .05), P3(b, cb - .1, .05), P3(b, cb + .02, -.3), P3(a, ca + .02, -.3), true); losa(t, P3(b, cb + AN, .06), P3(a, ca + AN, .06), P3(a, ca + AN - .05, -.3), P3(b, cb + AN - .05, -.3), true)
			else: losa(t, P3(a, ca - .05, -.13), P3(b, cb - .05, -.13), P3(b, cb + AN + .05, -.13), P3(a, ca + AN + .05, -.13), false)
		var mi := MeshInstance3D.new(); mi.mesh = t.commit(); var m := pinta(load("res://arenas/nieve_piso.png" if h == 0 else "res://arenas/hielo_piso.png"), 1.0, .92 if h == 0 else .84, c("nieve") if h == 0 else Color.WHITE); m.set_shader_parameter("vidrio_k", 0.0); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
	var k := 104
	for lado in 2:
		for i in k:
			var o := -.10 if lado == 0 else AN + .10; var u := largo * (i + .5) / k; var p := P3(u, canal(u) + o, 0); var d := P3(u + .4, canal(u + .4) + o, 0) - P3(u - .4, canal(u - .4) + o, 0); var L := (P3(largo * (i + 1.0) / k, canal(u) + o, 0) - P3(largo * float(i) / k, canal(u) + o, 0)).length()
			mete("orilla", Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)) * Basis.from_scale(Vector3(L * .5 * 1.01, .62, .80)), p - Vector3.UP * .02))
	for i in 40: var u := largo * (i + .5) / 40; var e := [.46, .34, .40, .30][i % 4] as float; mete("tempano", Transform3D(Basis(Vector3.UP, i * 2.4) * Basis.from_scale(Vector3(e, .7, e)), P3(u, canal(u) + AN * (.42 if i % 2 else .58), -.12)))
