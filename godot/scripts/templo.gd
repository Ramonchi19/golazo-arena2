class_name Templo extends Colinas
# v372: Desierto de noche armado SOLO con las piezas de Tripo del usuario: gradas de piedra con fogatas (dos pisos), túneles con gente encima,
# templo detrás de la portería rival, arcos con reflectores, pantallas que transmiten, muros rotos y palmeras. Por código: piso, luces y flamas.
const GR := "ad3d4e7e"; const TU := "bc664a1d"; const AC := "305d1d8c"; const TE := "d5c17b7a"; const PA := "60873fd4"; const MU := "c036caa5"; const PL := "874f2ee8"
const FILAS_P := [[.12, .245], [-.045, .355], [-.165, .468], [-.30, .468]]   # fondo y alto de cada fila (medidas de la pieza)
const FG := {GR: [[-.375, .22, .31], [.38, .22, .31]], TU: [[-.35, .20, .27], [.35, .19, .27]], AC: [[-.19, .54, .08], [.19, .54, .08]], TE: [[-.31, .18, .13], [.31, .18, .13], [-.43, .18, 0], [.43, .18, 0]], PA: [[-.18, .44, .06], [.18, .44, .06]], MU: [[-.38, .12, .09], [.37, .12, .09]]}
var llamas: Array[Transform3D] = []
static func armar(a: Arena, d: Dictionary) -> void:
	var k := Templo.new(); k.ar = a; k.D = d; k.modelo = a.modelo; k.hacer()

func mate(id: String) -> ShaderMaterial:
	if not mt.has(id):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/pieza.gdshader"); var P := ar.prof; var pal := id == PL
		m.set_shader_parameter("tex", (malla(id).surface_get_material(0) as BaseMaterial3D).albedo_texture); m.set_shader_parameter("matas", load("res://arenas/pasto_matas.png")); m.set_shader_parameter("verde", c("palma")); m.set_shader_parameter("medio", .30)
		m.set_shader_parameter("hs", ar._c(P.hs)); m.set_shader_parameter("hg", ar._c(P.hg)); m.set_shader_parameter("hi", P.hem_i); m.set_shader_parameter("sc", ar._c(P.sc)); m.set_shader_parameter("si", float(P.sun_i) * float(D.sol_k))
		m.set_shader_parameter("verde_k", 1.0 if pal else 0.0); m.set_shader_parameter("sat_t", float(D.sat)); m.set_shader_parameter("luz_t", {MU: .86, TE: .92}.get(id, 1.0) * float(D.luz_t) * (float(D.get("grada_k", 1.0)) if id == GR or id == TU else 1.0)); m.set_shader_parameter("tinta", c("tinta")); m.set_shader_parameter("rebote", c("rebote")); m.set_shader_parameter("rebote_k", float(D.rebote_k))
		var f := PackedVector4Array(); for q in FG.get(id, []): f.append(Vector4(q[0], q[1], q[2], 1.0))
		m.set_shader_parameter("fg_n", f.size()); f.resize(4); m.set_shader_parameter("fg", f); mt[id] = m
	return mt[id]
func pieza(id: String, X0: Transform3D, w: float, h: float, d: float) -> Transform3D:   # la pieza con su frente en z = d/2 de X0, de ancho w, alto h y hondo d
	var bb := malla(id).get_aabb(); var S := Vector3(w / bb.size.x, h / bb.size.y, d / bb.size.z); var X := X0 * Transform3D(Basis.from_scale(S), Vector3(-bb.get_center().x * S.x, -bb.position.y * S.y, -bb.get_center().z * S.z)); mete(id, X)
	for q in FG.get(id, []): var t := clampf(w * .055, .45, 1.15); llamas.append(Transform3D(Basis.from_scale(Vector3(t, t * 1.5, t)), X * Vector3(q[0], q[1] - .015, q[2])))
	return X
func sitio(u: float, s: float, d: float, y := 0.0) -> Transform3D: var Q := en(u, s + d * .5); return base((Q[0] as Vector3) + Vector3.UP * y, Q[1])
func gradap(u: float, s: float, w: float, h: float, d: float, y := 0.0) -> void:
	var X0 := sitio(u, s, d, y); var X := pieza(GR, X0, w, h, d); var nn := X0.basis.z
	for f in FILAS_P:
		for m in 2:   # dos hileras por escalón, salteadas
			var x := -w * .5 + .70 + m * .29
			while x < w * .5 - .60:
				var p := X * Vector3(x / w, f[1], f[0]) + nn * (.24 - .50 * m); if rng.randf() < .96: ar.lugares_extra.append([p.x, p.y + .02, p.z, atan2(nn.x, nn.z), 1])
				x += .58
func cimiento(u: float, s: float, w: float, h: float, d: float) -> void:   # bulto de piedra debajo del segundo piso
	var bb := malla(GR).get_aabb(); var S := Vector3(w / bb.size.x, h / bb.size.y, d / bb.size.z); mete(GR, sitio(u, s, d) * Transform3D(Basis.from_scale(S), Vector3(0, 0, 0)))
func pantalla(X0: Transform3D, h: float) -> void:
	var bb := malla(PA).get_aabb(); var e := h / bb.size.y; var X := pieza(PA, X0, bb.size.x * e, h, bb.size.z * e)
	if ar.screen_vp == null: ar._screen_vp_solo()
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/pantalla_tripo.gdshader"); sm.set_shader_parameter("tex", (malla(PA).surface_get_material(0) as BaseMaterial3D).albedo_texture); sm.set_shader_parameter("vp", ar.screen_vp.get_texture())
	sm.set_shader_parameter("centro", X * Vector3(0, .752, 0)); sm.set_shader_parameter("der", X0.basis.x.normalized()); sm.set_shader_parameter("arriba", Vector3.UP); sm.set_shader_parameter("frente", X0.basis.z.normalized()); sm.set_shader_parameter("w", .53 * e); sm.set_shader_parameter("h", .32 * e); sm.set_shader_parameter("umbral", .27)
	var mi := MeshInstance3D.new(); mi.mesh = malla(PA); mi.material_override = sm; mi.transform = X.translated(X0.basis.z.normalized() * .03); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func palmera(u: float, s: float, e: float, y := 0.0) -> void: mete(PL, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * e), P3(u, s, y)))

func hacer() -> void:
	rng.seed = 31; nz.seed = 4; nz.frequency = .11; ruta(); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/costa.gdshader"); var P := ar.prof
	mat.set_shader_parameter("ruido", load("res://arenas/ruido.png")); mat.set_shader_parameter("matas", load("res://arenas/pasto_matas.png"))
	mat.set_shader_parameter("hs", ar._c(P.hs)); mat.set_shader_parameter("hg", ar._c(P.hg)); mat.set_shader_parameter("hi", P.hem_i); mat.set_shader_parameter("sc", ar._c(P.sc)); mat.set_shader_parameter("si", P.sun_i)
	mat.set_shader_parameter("luz", .8); mat.set_shader_parameter("sol_k", .5); mat.set_shader_parameter("rebote", c("rebote")); mat.set_shader_parameter("rebote_k", .5); mat.set_shader_parameter("acento", c("acento")); mat.set_shader_parameter("acento_k", .3)
	abre(); suelo(); cierra()
	for v in [0.0, largo * .5]:
		# de izquierda a derecha: gradas, túnel con gente encima, gradas, ruinas con pantalla, gradas, túnel
		gradap(v - 25.0, 2.7, 10.4, 4.3, 6.9); cimiento(v - 25.0, 9.2, 10.4, 5.2, 7.0); gradap(v - 25.0, 9.2, 10.4, 4.6, 7.0, 4.9)
		pieza(TU, sitio(v - 14.6, 2.7, 5.6), 10.0, 4.9, 5.6); gradap(v - 14.6, 4.3, 9.6, 4.2, 6.2, 4.6); cimiento(v - 14.6, 5.6, 9.6, 4.7, 6.0)
		gradap(v - 4.4, 2.7, 10.2, 4.0, 6.9); cimiento(v - 4.4, 9.2, 10.2, 6.2, 7.0); gradap(v - 4.4, 9.2, 10.2, 4.6, 7.0, 5.9)
		pieza(MU, sitio(v + 5.6, 2.8, 2.0), 9.4, 2.7, 2.0); pantalla(sitio(v + 5.6, 8.6, 3.0), 13.0); palmera(v + 2.6, 6.6, 7.4); palmera(v + 8.8, 6.0, 6.4); palmera(v + 7.6, 12.0, 9.0); pieza(MU, sitio(v + 5.6, 13.0, 4.0), 12.0, 6.5, 4.0)
		gradap(v + 15.6, 2.7, 10.2, 4.4, 6.9); cimiento(v + 15.6, 9.2, 10.2, 5.4, 7.0); gradap(v + 15.6, 9.2, 10.2, 4.6, 7.0, 5.1)
		pieza(TU, sitio(v + 25.8, 2.7, 5.6), 9.8, 4.4, 5.6); gradap(v + 25.8, 4.3, 9.4, 4.0, 6.2, 4.1); cimiento(v + 25.8, 5.6, 9.4, 4.2, 6.0)
		for t in [[-14.6, 13.0, 9.0, 17.0], [25.6, 13.0, 9.0, 16.0]]: pieza(AC, sitio(v + t[0], t[1], 3.4), t[2], t[3], 3.4)
		for t in [[-26.0, 20.0, 24.0, 9.0], [-2.0, 21.0, 26.0, 11.0], [20.0, 20.0, 24.0, 8.0]]: pieza(MU, sitio(v + t[0], t[1], 7.0), t[2], t[3], 7.0)
	# esquinas: muro roto, palmeras y arco con reflectores
	for e in [32.6, 57.4, 122.6, 147.4]:
		var u: float = largo * e / 180.0; var r: float = 1.0 if e < 90.0 else .8
		pieza(MU, sitio(u, 3.4, 1.8), 6.4, 2.3, 1.8); pieza(AC, sitio(u, 9.0, 3.4), 9.0 * r, 17.0 * r, 3.4); palmera(u - 2.4, 6.6, 6.2); palmera(u + 2.6, 7.2, 7.4); palmera(u, 15.0, 9.5)
	# portería rival: el templo y gradas a los lados
	pieza(TE, sitio(U_RIVAL, 4.4, 9.0), 21.0, 15.5, 9.0)
	for s in [-1, 1]: gradap(U_RIVAL + s * 15.6, 6.4, 9.6, 5.0, 7.0); palmera(U_RIVAL + s * 9.2, 3.2, 5.6); pieza(MU, sitio(U_RIVAL + s * 8.0, 3.0, 1.4), 4.6, 1.7, 1.4)
	# mi portería: gradas bajas para no estorbar la vista
	gradap(U_MIA, 4.0, 13.5, 2.5, 6.4)
	for s in [-1, 1]: gradap(U_MIA + s * 12.6, 4.6, 9.4, 3.2, 6.6); palmera(U_MIA + s * 7.6, 3.4, 4.6); pieza(MU, sitio(U_MIA + s * 9.0, 14.0, 5.0), 16.0, 5.0, 5.0)
	for i in 26: palmera(largo * (i + rng.randf()) / 26.0, rng.randf_range(24.0, 40.0), rng.randf_range(8.0, 13.0))
	for id in ins:
		multi(malla(id), ins[id], mate(id)); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	fuegos_vivos()
func fuegos_vivos() -> void:
	for h in 2:
		var q := QuadMesh.new(); q.size = Vector2(1, 1); q.center_offset = Vector3(0, .5, 0) if h == 0 else Vector3(0, .35, 0); var m := ShaderMaterial.new(); m.shader = load("res://shaders/llama.gdshader"); m.set_shader_parameter("ruido", load("res://arenas/ruido.png")); m.set_shader_parameter("halo", float(h)); m.render_priority = 2 - h
		var L: Array[Transform3D] = []; for X in llamas: L.append(Transform3D(X.basis.scaled(Vector3(1.05, 1.0, 1.05)) if h == 0 else X.basis.scaled(Vector3(4.6, 3.1, 4.6)), X.origin))
		multi(q, L, m); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).extra_cull_margin = 4.0
func suelo() -> void:   # orilla de losas de arena y piso de arena
	var n := 240; var t1 := c("orilla"); var t2 := c("arena")
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n
		cara(P3(a, -.02, .012), P3(b, -.02, .012), P3(b, 1.3, .012), P3(a, 1.3, .012), t1.darkened(.10 if (i / 3) % 2 else 0.0), T_TIERRA, 1.0, .95)
		cara(P3(a, 1.3, .012), P3(b, 1.3, .012), P3(b, 1.36, -.0), P3(a, 1.36, .0), t1.darkened(.5), T_TIERRA)
		cara(P3(a, 1.36, .008), P3(b, 1.36, .008), P3(b, 9.0, .008), P3(a, 9.0, .008), t2, T_TIERRA, .95, .75); cara(P3(a, 9.0, .008), P3(b, 9.0, .008), P3(b, 80.0, .008), P3(a, 80.0, .008), t2, T_TIERRA, .75, .5)
