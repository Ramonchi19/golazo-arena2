class_name Claro extends Colinas
# v374: Bosque encantado de noche, armado SOLO con las piezas de Tripo del usuario: bloques de piedra con musgo, gradas de troncos y árboles gigantes
# pegados a la cancha, con sus frutos y huecos encendidos. El árbol mayor va detrás de la portería rival, con un arroyo enfrente.
const PI1 := "e243339b"; const TR := "89f8991a"; const AG1 := "9f70569f"; const AG2 := "1d3d6c88"; const AC1 := "70aaf517"
const FILAS_T := [[.30, .285], [.12, .405], [-.06, .495], [-.24, .61]]
const HO1 := "32031cfc"; const HO2 := "c91c0b51"   # v375: tus hongos morados y azules, detrás de las porterías (los pidió de regreso)
const HUECOS := {AG1: [[-.117, .29, .20], [.103, .214, .25]], AG2: [[.03, .33, .16], [-.164, .23, .17]]}
var luces: Array[Transform3D] = []
static func armar(a: Arena, d: Dictionary) -> void:
	var k := Claro.new(); k.ar = a; k.D = d; k.modelo = a.modelo; k.hacer()
func mate(id: String) -> ShaderMaterial:
	if not mt.has(id):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/pieza.gdshader"); var P := ar.prof; var gr := HUECOS.has(id)
		m.set_shader_parameter("tex", (malla(id).surface_get_material(0) as BaseMaterial3D).albedo_texture); m.set_shader_parameter("matas", load("res://arenas/pasto_matas.png"))
		m.set_shader_parameter("hs", ar._c(P.hs)); m.set_shader_parameter("hg", ar._c(P.hg)); m.set_shader_parameter("hi", P.hem_i); m.set_shader_parameter("sc", ar._c(P.sc)); m.set_shader_parameter("si", float(P.sun_i) * float(D.sol_k))
		m.set_shader_parameter("verde", c("musgo") if id == PI1 or id == TR else c("copa" if gr else "copa2")); m.set_shader_parameter("medio", {PI1: .10, TR: .20, AC1: .16}.get(id, .12))
		m.set_shader_parameter("sat_t", {TR: float(D.sat_tronco), PI1: 1.0}.get(id, .58)); m.set_shader_parameter("luz_t", {PI1: float(D.luz_piedra), TR: .85}.get(id, 1.05)); m.set_shader_parameter("tinta", c("tinta_piedra") if id == PI1 else Color.WHITE)
		m.set_shader_parameter("rebote", c("rebote")); m.set_shader_parameter("rebote_k", float(D.rebote_k))
		if id == HO1 or id == HO2: m.set_shader_parameter("verde_k", 0.0); m.set_shader_parameter("sat_t", .92); m.set_shader_parameter("luz_t", .98); m.set_shader_parameter("brilla_k", 1.5)
		if gr:
			var f := PackedVector4Array(); for q in HUECOS[id]: f.append(Vector4(q[0], q[1], q[2], 1.0))
			m.set_shader_parameter("fg_n", f.size()); f.resize(4); m.set_shader_parameter("fg", f); m.set_shader_parameter("calor_r", 16.0); m.set_shader_parameter("fuego_col", Color(2.4, 1.65, .42)); m.set_shader_parameter("calor_k", .62)
		mt[id] = m
	return mt[id]
func troncos(u: float, s: float, w: float, h: float, y := 0.0) -> void:   # tu grada de troncos, llena
	var bb := malla(TR).get_aabb(); var e := w / bb.size.x; var ez := e * .82; var d := bb.size.z * ez; var ey := h / bb.size.y; var Q := en(u, s + d * .5); var X0 := base((Q[0] as Vector3) + Vector3.UP * y, Q[1]); var nn: Vector3 = Q[1]
	mete(TR, X0 * Transform3D(Basis.from_scale(Vector3(e, ey, ez)), Vector3.ZERO))
	for f in FILAS_T:
		for m in 2:
			var x := -w * .5 + .6 + m * .3
			while x < w * .5 - .5:
				if rng.randf() < .96: var p := X0 * Vector3(x, f[1] * ey, f[0] * ez + .22 - m * .46); ar.lugares_extra.append([p.x, p.y + .03, p.z, atan2(-nn.x, -nn.z), 1])
				x += .60
func gigante(u: float, s: float, e: float, id: String, giro := 0.0) -> void:   # el frente (huecos) mira a la cancha
	var Q := en(u, s); var X := Transform3D(base(Q[0], Q[1]).basis * Basis(Vector3.UP, giro) * Basis.from_scale(Vector3.ONE * e), (Q[0] as Vector3) - Vector3.UP * .02 * e); mete(id, X)
	for q in HUECOS[id]: luces.append(Transform3D(Basis.from_scale(Vector3.ONE * e * .16), X * Vector3(q[0], q[1], q[2] + .03)))
	for i in 5: var a := i * 1.256 + .5; luces.append(Transform3D(Basis.from_scale(Vector3.ONE * e * .13), X * Vector3(cos(a) * .36, .52 + .10 * sin(i * 2.4), sin(a) * .34)))
func hongo(u: float, s: float, e: float, id: String, giro := 0.0, y := 0.0) -> void:
	var Q := en(u, s); mete(id, Transform3D(base(Q[0], Q[1]).basis * Basis(Vector3.UP, giro) * Basis.from_scale(Vector3.ONE * e), (Q[0] as Vector3) + Vector3.UP * (y - .02 * e)))
func ch(u: float, s: float, e: float, y := 0.0) -> void: arbol(u, s, y, e, AC1)

func hacer() -> void:
	rng.seed = 41; nz.seed = 14; nz.frequency = .11; ruta(); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/costa.gdshader"); var P := ar.prof
	mat.set_shader_parameter("ruido", load("res://arenas/ruido.png")); mat.set_shader_parameter("matas", load("res://arenas/pasto_matas.png")); mat.set_shader_parameter("capas", load("res://arenas/capas.png"))
	mat.set_shader_parameter("hs", ar._c(P.hs)); mat.set_shader_parameter("hg", ar._c(P.hg)); mat.set_shader_parameter("hi", P.hem_i); mat.set_shader_parameter("sc", ar._c(P.sc)); mat.set_shader_parameter("si", P.sun_i)
	mat.set_shader_parameter("luz", .75); mat.set_shader_parameter("sol_k", .6); mat.set_shader_parameter("rebote", c("rebote")); mat.set_shader_parameter("rebote_k", .5); mat.set_shader_parameter("acento", c("acento")); mat.set_shader_parameter("acento_k", .18); mat.set_shader_parameter("verde", c("musgo")); mat.set_shader_parameter("musgo", c("musgo"))
	abre(); suelo(); cierra(); var A2 := PI1
	for v in [0.0, largo * .5]:
		troncos(v - 27.0, 2.8, 8.2, 4.7); bloque(v - 18.2, 2.7, 8.8, 4.6, 1.5, 4, A2, 0); gigante(v - 9.0, 8.6, 14.0, AG1); bloque(v - 9.0, 2.7, 6.6, 2.6, .8, 2, A2, 2)
		troncos(v - .8, 2.8, 8.4, 4.7); bloque(v + 7.8, 2.7, 8.4, 4.6, 1.6, 4, A2, 2); troncos(v + 16.2, 2.8, 8.2, 4.7); gigante(v + 25.6, 8.8, 14.5, AG2); bloque(v + 25.4, 2.7, 7.2, 2.6, .85, 2, A2, 0)
		bloque(v - 26.8, 8.8, 9.6, 5.6, 5.4, 4, A2, 0); bloque(v - 17.4, 7.0, 7.6, 5.4, 3.7, 4, A2, 2); bloque(v - .6, 8.8, 9.0, 5.6, 5.5, 4, A2, 0); bloque(v + 8.0, 7.0, 8.4, 5.4, 3.8, 4, A2, 2); bloque(v + 16.6, 8.8, 8.8, 5.6, 5.2, 4, A2, 0)
		bloque(v - 18.0, 12.0, 11.0, 8.0, 6.6, 0, A2, 2); troncos(v - 17.8, 12.4, 7.6, 4.2, 6.5); bloque(v + 7.4, 12.0, 11.0, 8.0, 6.8, 0, A2, 0); troncos(v + 7.6, 12.4, 7.6, 4.2, 6.7)
		bloque(v - 28.0, 14.2, 12.0, 9.0, 8.4, 0, A2, 2); bloque(v - 1.4, 14.2, 11.0, 9.0, 8.8, 0, A2, 2); bloque(v + 17.6, 14.2, 11.0, 9.0, 8.2, 0, A2, 0)
		for t in [[-29.0, 17.0, 8.0, 8.3], [-22.6, 13.8, 7.0, 6.5], [-2.8, 17.4, 9.0, 8.7], [2.4, 16.0, 7.6, 8.7], [18.4, 17.0, 8.6, 8.1], [13.0, 14.6, 6.4, 5.0]]: ch(v + t[0], t[1], t[2], t[3])
		for t in [[-22.0, 29.0, 25.0, AG2], [-6.0, 31.0, 28.0, AG1], [11.0, 29.0, 26.0, AG2], [27.0, 31.0, 27.0, AG1]]: gigante(v + t[0], t[1], t[2], t[3])
	for e in [31.5, 58.5, 121.5, 148.5]:   # esquinas
		var u: float = largo * e / 180.0; var r: float = 1.0 if e < 90.0 else .75
		bloque(u, 3.6, 9.4, 5.0, 2.4 * r, 4, A2, int(e) % 2 * 2); bloque(u, 8.4, 12.5, 6.4, 5.0 * r, 4, A2, 0); bloque(u, 14.6, 17.0, 9.0, 7.6 * r, 0, A2, 2); ch(u - 3.0, 17.0, 9.5, 7.3 * r); ch(u + 3.2, 16.4, 7.5, 7.3 * r); gigante(u, 27.0, 24.0, AG1 if int(e) % 2 else AG2)
	# portería rival: arroyo, árbol mayor y gente entre las raíces
	gigante(U_RIVAL, 16.0, 26.0, AG1); for s in [-1, 1]:
		bloque(U_RIVAL + s * 14.8, 2.9, 8.4, 4.6, 1.5, 4, A2, 1 + s); troncos(U_RIVAL + s * 14.6, 7.4, 8.4, 4.6, .9); bloque(U_RIVAL + s * 14.6, 7.4, 9.6, 8.0, 1.0, 0, A2, 0); bloque(U_RIVAL + s * 2.6, 3.2, 1.6, 1.3, .16, 0, A2, 0)
	bloque(U_RIVAL + 5.6, 3.5, 1.4, 1.2, .14, 0, A2, 2); bloque(U_RIVAL - 6.2, 3.4, 1.7, 1.4, .18, 0, A2, 2)
	hongo(U_RIVAL - 8.3, 6.5, 5.2, HO1, .3); hongo(U_RIVAL + 8.4, 6.5, 5.2, HO2, -.3); hongo(U_RIVAL - 6.5, 2.0, 1.9, HO2, .5); hongo(U_RIVAL + 6.6, 2.0, 1.9, HO1, -.4); hongo(U_RIVAL - 9.8, 11.5, 7.6, HO2, .4); hongo(U_RIVAL + 10.0, 11.5, 7.6, HO1, -.4)
	# mi portería: todo bajo para no tapar
	bloque(U_MIA, 3.5, 13.4, 4.4, 1.1, 5, A2, 0); bloque(U_MIA, 7.6, 17.0, 6.0, 2.1, 5, A2, 2)
	for s in [-1, 1]: bloque(U_MIA + s * 13.0, 2.9, 8.8, 4.6, 1.3, 4, A2, 1 + s); bloque(U_MIA + s * 13.6, 7.2, 9.6, 5.4, 2.6, 4, A2, 0); ch(U_MIA + s * 9.0, 14.6, 6.4); ch(U_MIA + s * 17.0, 13.6, 7.4)
	hongo(U_MIA - 7.7, 3.2, 2.9, HO2, .3); hongo(U_MIA + 7.7, 3.2, 2.9, HO1, -.3); hongo(U_MIA - 8.6, 9.6, 5.0, HO1, .2); hongo(U_MIA + 8.6, 9.6, 5.0, HO2, -.2)
	for i in 40: ch(largo * (i + rng.randf()) / 40.0, rng.randf_range(24.0, 40.0), rng.randf_range(11.0, 17.0))
	for id in ins:
		multi(malla(id), ins[id], mate(id)); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if HUECOS.has(id) or id == AC1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var q := QuadMesh.new(); q.size = Vector2.ONE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/llama.gdshader"); m.set_shader_parameter("halo", 1.0); m.set_shader_parameter("fuerza", 2.6); m.set_shader_parameter("tono", Color(1.0, .74, .26)); m.render_priority = 1
	multi(q, luces, m); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).extra_cull_margin = 4.0
	fuegos = []; for s in [-6.0, 0.0, 6.0]: var p := P3(U_RIVAL + s, 4.0, 1.0); fuegos.append(Vector4(p.x, p.y, p.z, .8))
	agua(); yerbas()
func yerbas() -> void:   # helechos y flores en la orilla
	var L := [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	for i in 150:
		var u := rng.randf() * largo; if not libre(u, 1.4): continue
		var k := 2 if i % 6 == 0 else i % 2; (L[k] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(.55, .95)), P3(u, rng.randf_range(1.7, 2.5), .02)))
	for i in 3: multi(mata_malla(i), L[i], mat)
func suelo() -> void:   # veredita de tierra, musgo y el arroyo detrás de la portería rival
	var n := 360; var t1 := c("tierra"); var g := Color.WHITE
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n; var sa := 1.05 + ruido(a, 1.0, 1.8) * .5; var sb := 1.05 + ruido(b, 1.0, 1.8) * .5; var um := absf((a + b) * .5 - U_RIVAL)
		cara(P3(a, -.02, .012), P3(b, -.02, .012), P3(b, sb + .1, .012), P3(a, sa + .1, .012), t1, T_TIERRA, 1.0, .86)
		cara(P3(a, sa, .05), P3(b, sb, .05), P3(b, sb - .05, .0), P3(a, sa - .05, .0), g, 13.0, .55, .45); var s1 := 5.0
		if um < 11.0:
			var ga := 2.5 + ruido(a, 2.0, 2.2) * .35; var gb := 2.5 + ruido(b, 2.0, 2.2) * .35; var ha := 5.4 + ruido(a, 5.0, 2.0) * .5; var hb := 5.4 + ruido(b, 5.0, 2.0) * .5
			cara(P3(a, sa, .05), P3(b, sb, .05), P3(b, gb, .05), P3(a, ga, .05), g, 13.0, 1.0, 1.0); cara(P3(a, ga, .05), P3(b, gb, .05), P3(b, gb + .35, AGUA - .2), P3(a, ga + .35, AGUA - .2), t1, T_TIERRA, .8, .4)
			cara(P3(a, ha - .5, AGUA - .2), P3(b, hb - .5, AGUA - .2), P3(b, hb, .05), P3(a, ha, .05), t1, T_TIERRA, .4, .8); cara(P3(a, ha, .05), P3(b, hb, .05), P3(b, 6.4, .05), P3(a, 6.4, .05), g, 13.0, 1.0, 1.0); s1 = 6.4
		else: cara(P3(a, sa, .05), P3(b, sb, .05), P3(b, s1, .05), P3(a, s1, .05), g, 13.0, 1.0, 1.0)
		cara(P3(a, s1, .05), P3(b, s1, .05), P3(b, 80.0, .05), P3(a, 80.0, .05), g, 13.0, .9, .55)
