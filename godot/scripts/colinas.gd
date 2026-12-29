class_name Colinas extends Costa
# v368: Entrenamiento armado SOLO con las piezas de Tripo del usuario: bloques de tierra y pasto, gradas de madera, árboles y faroles,
# escalonados y pegados a la cancha, con público en las gradas y encima de los bloques. Por código solo van el piso y dónde se para la gente.
const A := "7592f1b0"; const B := "d809308f"; const G := "46ad2c34"; const AR1 := "c6c52260"; const AR2 := "75a2a07c"; const FA := "dcee2ea3"
# filas de la grada (fondo, altura) en medidas de la pieza
const FILAS_G := [[.31, .16], [.13, .30], [-.05, .43], [-.22, .56]]
var mt := {}; var ins := {}; var altos := {}; var cajas := {}
static func armar(a: Arena, d: Dictionary) -> void:
	var k := Colinas.new(); k.ar = a; k.D = d; k.modelo = a.modelo; k.hacer()

func mate(id: String) -> ShaderMaterial:
	if not mt.has(id):
		var m0: BaseMaterial3D = malla(id).surface_get_material(0); var m := ShaderMaterial.new(); m.shader = load("res://shaders/pieza.gdshader"); var P := ar.prof
		m.set_shader_parameter("tex", m0.albedo_texture); m.set_shader_parameter("matas", load("res://arenas/pasto_matas.png")); m.set_shader_parameter("verde", c("verde"))
		m.set_shader_parameter("hs", ar._c(P.hs)); m.set_shader_parameter("hg", ar._c(P.hg)); m.set_shader_parameter("hi", P.hem_i); m.set_shader_parameter("sc", ar._c(P.sc)); m.set_shader_parameter("si", P.sun_i)
		m.set_shader_parameter("sat_t", {G: float(D.sat_madera), FA: 1.0}.get(id, float(D.sat_tierra))); m.set_shader_parameter("verde_k", 0.0 if id == FA else 1.0)
		if id == AR1 or id == AR2: m.set_shader_parameter("verde", c("copa" if id == AR1 else "copa2")); m.set_shader_parameter("medio", .34)
		m.set_shader_parameter("luz_t", {G: 1.0, FA: 1.0}.get(id, float(D.luz_t))); mt[id] = m
	return mt[id]
func rejilla(id: String) -> PackedFloat32Array:   # alto de la tapa del bloque en una cuadrícula de 24 x 24
	if altos.has(id): return altos[id]
	var F := malla(id).get_faces(); var bb := malla(id).get_aabb(); cajas[id] = bb; var R0 := PackedFloat32Array(); R0.resize(576); R0.fill(bb.position.y)
	for i in range(0, F.size(), 3):
		if absf((F[i + 1] - F[i]).cross(F[i + 2] - F[i]).normalized().y) < .5: continue
		for q in [F[i], F[i + 1], F[i + 2], (F[i] + F[i + 1] + F[i + 2]) / 3.0]:
			var a := clampi(int((q.x - bb.position.x) / bb.size.x * 24.0), 0, 23); var b := clampi(int((q.z - bb.position.z) / bb.size.z * 24.0), 0, 23); R0[b * 24 + a] = maxf(R0[b * 24 + a], q.y)
	altos[id] = R0; return R0
func mete(id: String, X: Transform3D) -> void:
	if not ins.has(id): ins[id] = [] as Array[Transform3D]
	(ins[id] as Array[Transform3D]).append(X)

# bloque: centro u, frente s, ancho, hondo, altura de la tapa, filas de público; giro = cuartos de vuelta para que no se repita la misma cara
func bloque(u: float, s: float, w: float, d: float, h: float, filas: int, id := A, giro := 0) -> void:
	var R0 := rejilla(id); var bb: AABB = cajas[id]; var Q := en(u, s + d * .5); var X0 := base(Q[0], Q[1]); var lado := giro % 2 == 1
	if id == B: lado = not lado
	var sx := (d if lado else w) / bb.size.x; var sz := (w if lado else d) / bb.size.z; var hy: float = bb.position.y + (.492 if id == "e243339b" else bb.size.y * .93); var hund := .35; var sy := (h + hund) / (hy - bb.position.y)
	var rot := Basis(Vector3.UP, PI * .5 * (giro + (1 if id == B else 0))); var ce := bb.get_center()
	var X := X0 * Transform3D(rot, Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), Vector3.ZERO) * Transform3D(Basis(), Vector3(-ce.x, -bb.position.y - hund / sy, -ce.z)); mete(id, X)
	var iv := X.affine_inverse(); var nn: Vector3 = Q[1]
	for f in int(ceil(filas * 1.4)):   # v373: hileras más juntas y salteadas
		var x := -w * .5 + .70 + (f % 2) * .30 + rng.randf() * .1
		while x < w * .5 - .55:
			var p := X0 * Vector3(x, 0, d * .5 - .70 - f * .64); var l := iv * p; var a := clampi(int((l.x - bb.position.x) / bb.size.x * 24.0), 0, 23); var b := clampi(int((l.z - bb.position.z) / bb.size.z * 24.0), 0, 23)
			var y := minf((X * Vector3(l.x, R0[b * 24 + a], l.z)).y, h + .16 if id == "e243339b" else 99.0)
			if y > h - .8 and rng.randf() < .95: ar.lugares_extra.append([p.x, y - .02, p.z, atan2(-nn.x, -nn.z), 1])
			x += .62
func grada(u: float, s: float, w: float, h: float, y := 0.0) -> void:   # tu grada de madera, llena
	var bb := malla(G).get_aabb(); var e := w / bb.size.x; var d := bb.size.z * e; var ey := h / bb.size.y; var Q := en(u, s + d * .5); var X0 := base((Q[0] as Vector3) + Vector3.UP * y, Q[1]); var nn: Vector3 = Q[1]
	mete(G, X0 * Transform3D(Basis.from_scale(Vector3(e, ey, e)), Vector3.ZERO))
	for f in FILAS_G:
		for m in 2:
			var x := -w * .5 + .62 + m * .31
			while x < w * .5 - .55:
				if rng.randf() < .95: var p := X0 * Vector3(x, f[1] * ey, f[0] * e + .24 - m * .48); ar.lugares_extra.append([p.x, p.y + .03, p.z, atan2(-nn.x, -nn.z), 1])
				x += .62
func arbol(u: float, s: float, y: float, e: float, id := AR1) -> void: mete(id, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * e), P3(u, s, y)))

func hacer() -> void:
	rng.seed = 23; nz.seed = 9; nz.frequency = .11; ruta(); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/costa.gdshader"); var P := ar.prof
	for k in {"ruido": "ruido", "matas": "pasto_matas"}: mat.set_shader_parameter(k, load("res://arenas/%s.png" % {"ruido": "ruido", "matas": "pasto_matas"}[k]))
	mat.set_shader_parameter("hs", ar._c(P.hs)); mat.set_shader_parameter("hg", ar._c(P.hg)); mat.set_shader_parameter("hi", P.hem_i); mat.set_shader_parameter("sc", ar._c(P.sc)); mat.set_shader_parameter("si", P.sun_i)
	mat.set_shader_parameter("luz", 1.0); mat.set_shader_parameter("sol_k", 1.0); mat.set_shader_parameter("rebote_k", 0.0); mat.set_shader_parameter("acento_k", 0.0); mat.set_shader_parameter("verde", c("verde"))
	abre(); suelo(); cierra()
	for v in [0.0, largo * .5]:
		# primer escalón: bloques bajos con gente y gradas de madera entre ellos
		bloque(v - 27.2, 2.7, 8.4, 4.6, 1.5, 3, A, 0); grada(v - 18.6, 2.9, 8.2, 4.6); bloque(v - 10.4, 2.6, 7.8, 4.4, 1.25, 3, A, 2)
		grada(v - 2.2, 2.9, 8.2, 4.6); bloque(v + 6.0, 2.7, 7.8, 4.8, 1.7, 3, A, 1); grada(v + 14.2, 2.9, 8.2, 4.6); bloque(v + 22.9, 2.6, 8.8, 4.6, 1.35, 3, A, 3)
		# segundo escalón: más altos, detrás de los bloques bajos y de las gradas
		bloque(v - 27.4, 6.9, 8.6, 5.0, 3.9, 3, B, 0); bloque(v - 10.2, 6.6, 8.8, 5.2, 3.4, 3, A, 1); bloque(v + 6.2, 7.0, 8.8, 5.2, 4.2, 3, A, 0); bloque(v + 23.0, 6.8, 9.2, 5.0, 3.6, 3, B, 2)
		bloque(v - 18.8, 9.8, 9.4, 6.0, 5.4, 3, A, 3); bloque(v - 2.0, 9.8, 9.4, 6.0, 5.9, 3, A, 2); bloque(v + 14.6, 9.8, 9.2, 6.0, 5.2, 3, A, 0)
		# tercero: los más altos, uno con grada encima
		bloque(v - 28.0, 11.4, 10.5, 9.0, 7.0, 0, A, 2); bloque(v - 9.8, 11.3, 9.6, 9.0, 6.4, 0, A, 0); grada(v - 9.8, 12.0, 7.4, 4.0, 6.3); bloque(v + 6.4, 11.7, 9.8, 9.0, 7.6, 0, A, 3); bloque(v + 23.6, 11.3, 10.8, 9.0, 6.7, 0, A, 1); grada(v + 23.2, 12.0, 7.4, 4.0, 6.6)
		bloque(v - 18.6, 15.2, 11.0, 10.0, 9.2, 0, B, 1); bloque(v - 1.6, 15.4, 11.0, 10.0, 9.8, 0, B, 1); bloque(v + 15.0, 15.2, 11.0, 10.0, 8.8, 0, B, 1)
		for t in [[-29.5, 14.8, 6.8, 7.0], [-19.8, 17.6, 9.0, 8.4], [-1.0, 18.0, 9.6, 8.6], [5.6, 14.6, 7.4, 7.2], [16.4, 17.6, 8.6, 8.2], [28.6, 14.8, 6.5, 7.4]]: arbol(v + t[0], t[1], t[2], t[3], AR1 if int(t[0]) % 2 else AR2)
		for u in [-23.0, -6.4, 10.1, 18.5]: farol(v + u, 2.2)
	# esquinas: bloques altos que cierran los huecos
	for e in [30.6, 59.4, 120.6, 149.4]:
		var u: float = largo * e / 180.0; bloque(u, 4.2, 8.6, 5.0, 2.7, 3, A, int(e) % 4); bloque(u, 9.0, 12.0, 7.0, 5.0, 3, A, int(e * 3) % 4); bloque(u, 15.0, 17.0, 10.0, 8.0, 0, A, int(e * 2) % 4); arbol(u + 1.5, 19.0, 7.8, 8.0, AR2); arbol(u - 2.0, 17.5, 7.8, 6.4, AR1)
	# detrás de las porterías
	for t in [[-13.2, 7.6], [13.2, 7.6]]: bloque(U_RIVAL + t[0], 2.9, t[1], 4.6, 1.5, 3, A, 1); bloque(U_MIA + t[0], 2.9, t[1], 4.6, 1.3, 3, A, 2)
	bloque(U_RIVAL, 3.6, 13.4, 4.4, 1.5, 3, B, 0); bloque(U_RIVAL - 13.6, 7.0, 9.4, 5.4, 3.8, 3, A, 0); bloque(U_RIVAL + 13.6, 7.0, 9.4, 5.4, 3.8, 3, A, 3); bloque(U_RIVAL, 7.8, 17.0, 9.0, 2.9, 0, B, 2)
	grada(U_RIVAL - 4.3, 8.2, 8.2, 4.4, 2.8); grada(U_RIVAL + 4.3, 8.2, 8.2, 4.4, 2.8); bloque(U_RIVAL - 14.0, 11.8, 10.4, 9.0, 6.6, 0, A, 2); bloque(U_RIVAL + 14.0, 11.8, 10.4, 9.0, 6.6, 0, A, 1); bloque(U_RIVAL, 15.6, 17.0, 9.0, 7.0, 0, B, 0)
	bloque(U_MIA, 3.4, 13.4, 4.4, 1.2, 4, B, 0); bloque(U_MIA - 13.6, 7.0, 9.4, 5.4, 2.6, 3, A, 3); bloque(U_MIA + 13.6, 7.0, 9.4, 5.4, 2.6, 3, A, 0); bloque(U_MIA, 7.4, 17.0, 7.0, 2.2, 3, B, 2)
	for s in [-1, 1]: arbol(U_RIVAL + s * 14.5, 14.6, 6.4, 7.6, AR2 if s > 0 else AR1); arbol(U_RIVAL + s * 6.0, 19.0, 6.8, 7.4); arbol(U_MIA + s * 15.0, 13.8, .0, 6.4, AR1); farol(U_RIVAL + s * 8.0, 2.4); farol(U_MIA + s * 8.0, 2.4)
	for i in 34: arbol(largo * (i + rng.randf()) / 34.0, rng.randf_range(27.0, 44.0), 0.0, rng.randf_range(9.0, 14.0), AR1 if i % 2 else AR2)
	for id in ins:
		multi(malla(id), ins[id], mate(id)); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
func farol(u: float, s: float, esc := 5.2) -> void: var Q := en(u, s); mete(FA, Transform3D(base(Q[0], Q[1]).basis * Basis.from_scale(Vector3.ONE * esc), Q[0]))
func suelo() -> void:   # caminito de tierra en la orilla y pasto debajo de los bloques
	var n := 240; var t1 := c("tierra"); var g := Color.WHITE
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n; var sa := .95 + ruido(a, 1.0, 1.8) * .5; var sb := .95 + ruido(b, 1.0, 1.8) * .5
		cara(P3(a, -.02, .012), P3(b, -.02, .012), P3(b, sb + .1, .012), P3(a, sa + .1, .012), t1, T_TIERRA, 1.0, .86)
		cara(P3(a, sa, .05), P3(b, sb, .05), P3(b, 5.0, .05), P3(a, 5.0, .05), g, 13.0, 1.0, 1.0); cara(P3(a, sa, .05), P3(b, sb, .05), P3(b, sb - .05, .0), P3(a, sa - .05, .0), g, 13.0, .55, .45)
		cara(P3(a, 5.0, .05), P3(b, 5.0, .05), P3(b, 70.0, .05), P3(a, 70.0, .05), g, 13.0, 1.0, .8)
