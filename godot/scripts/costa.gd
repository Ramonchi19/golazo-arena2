class_name Costa extends Club
# v364: caleta pirata de noche. Todo se arma pegado a la cancha, que es lo que se ve en el partido: caminito de tierra, rocas con musgo,
# matas, un río oscuro que rodea la cancha, público sobre repisas de roca y muelles, chozas, cascadas y el barco detrás de la portería rival.
# s = metros hacia afuera desde la línea; u = metros a lo largo (0 = centro del costado z+, hacia x+; 45 = portería rival; 90; 135 = la mía)
const T_ROCA := 1.0; const T_TABLA := 2.0; const T_TRONCO := 3.0; const T_HOJA := 4.0; const T_TELA := 5.0; const T_FOCO2 := 6.0; const T_TIERRA := 7.0; const T_CUERDA := 8.0; const T_PAJA := 9.0; const T_FRENTE := 10.0; const T_PISO2 := 11.0
const AGUA := -0.85
var nz := FastNoiseLite.new(); var fuegos := PackedVector4Array(); var rng := RandomNumberGenerator.new(); var modelo: Node; var tintes := {}
var U_RIVAL := 0.0; var U_MIA := 0.0

static func armar(a: Arena, d: Dictionary) -> void:
	var k := Costa.new(); k.ar = a; k.D = d; k.modelo = a.modelo; k.hacer()

func ruta() -> void:
	hx = Sim.L; hz = Sim.HW; R = Sim.CR; var ax := hx - R; var az := hz - R; var q := R * PI / 2.0
	tr = [["r", Vector3(0, 0, hz), Vector3(1, 0, 0), Vector3(0, 0, 1), ax], ["c", Vector3(ax, 0, az), PI / 2.0, -1.0, q], ["r", Vector3(hx, 0, az), Vector3(0, 0, -1), Vector3(1, 0, 0), az * 2.0], ["c", Vector3(ax, 0, -az), 0.0, -1.0, q],
		["r", Vector3(ax, 0, -hz), Vector3(-1, 0, 0), Vector3(0, 0, -1), ax * 2.0], ["c", Vector3(-ax, 0, -az), -PI / 2.0, -1.0, q], ["r", Vector3(-hx, 0, -az), Vector3(0, 0, 1), Vector3(-1, 0, 0), az * 2.0], ["c", Vector3(-ax, 0, az), -PI, -1.0, q],
		["r", Vector3(-ax, 0, hz), Vector3(1, 0, 0), Vector3(0, 0, 1), ax]]
	largo = 0.0
	for t in tr: largo += float(t[4])
	U_RIVAL = largo * .25; U_MIA = largo * .75
func P3(u: float, s: float, y: float) -> Vector3: return (en(u, s)[0] as Vector3) + Vector3.UP * y
func ruido(u: float, k: float, f := 1.0) -> float:   # ruido que cierra la vuelta
	var a := TAU * u / largo; return nz.get_noise_3d(cos(a) * 28.6 * f, sin(a) * 28.6 * f, k * 17.0)
func cara(a: Vector3, b: Vector3, c2: Vector3, d2: Vector3, col: Color, tipo: float, ao0 := 1.0, ao1 := 1.0, uv0 := Vector2.ZERO, uv1 := Vector2.ONE, arriba := true) -> void:
	var n := (b - a).cross(d2 - a).normalized()
	if (arriba and n.y < 0.0): n = -n
	quad(a, b, c2, d2, n, n, col, tipo, uv0, uv1, ao0, ao1, fposmod(a.x * .31 + a.z * .17, 1.0))
func palo(a: Vector3, b: Vector3, r0: float, r1: float, col: Color, tipo := T_TRONCO, lados := 8, tapas := true) -> void:
	var d := (b - a); var L := d.length(); d /= L; var ex := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var ey := d.cross(ex)
	for i in lados:
		var t0 := TAU * i / lados; var t1 := TAU * (i + 1) / lados; var A := ex * cos(t0) + ey * sin(t0); var B := ex * cos(t1) + ey * sin(t1)
		quad(a + A * r0, a + B * r0, b + B * r1, b + A * r1, A, B, col, tipo, Vector2(float(i) / lados * 3.0, 0), Vector2(float(i + 1) / lados * 3.0, L), 1.0, 1.0, .3)
		if tapas:
			for q in [[a, r0, -d], [b, r1, d]]: quad(q[0], q[0], q[0] + B * q[1], q[0] + A * q[1], q[2], q[2], col.lightened(.32), T_PINT, Vector2.ZERO, Vector2.ONE)
func amarre(a: Vector3, d: Vector3, r: float, w := .34) -> void: palo(a - d * w * .5, a + d * w * .5, r, r, Color("#a08a64"), T_CUERDA, 8)

func hacer() -> void:
	rng.seed = 11; nz.seed = 5; nz.frequency = .11; ruta(); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/costa.gdshader"); mat.set_shader_parameter("ruido", load("res://arenas/ruido.png")); var P := ar.prof
	mat.set_shader_parameter("hs", ar._c(P.hs)); mat.set_shader_parameter("hg", ar._c(P.hg)); mat.set_shader_parameter("hi", P.hem_i); mat.set_shader_parameter("sc", ar._c(P.sc)); mat.set_shader_parameter("si", P.sun_i)
	for k in ["luz", "rebote_k", "acento_k"]: if D.has(k): mat.set_shader_parameter(k, D[k])
	mat.set_shader_parameter("capas", load("res://arenas/capas.png")); mat.set_shader_parameter("matas", load("res://arenas/pasto_matas.png"))
	for k in ["rebote", "acento", "musgo", "verde"]: if D.has(k): mat.set_shader_parameter(k, Color(D[k]))
	abre(); suelo()
	var q := largo * .25; var H := largo * .5
	# público: repisas de roca y muelles de tabla, cada tramo con su forma; los costados se repiten girados para que sea parejo
	for v in [0.0, H]:
		repisa(v - 26.0, v - 12.5, 4.0, .75, 6, .9); repisa(v + 13.0, v + 29.0, 4.4, .5, 5, 1.0); muelle(v - 3.6, v + 9.8, 4.0, 1.0, 5, false)
	repisa(U_MIA - 17.0, U_MIA - 9.5, 4.4, .3, 4, .8); repisa(U_MIA + 9.5, U_MIA + 17.0, 4.4, .3, 4, .8); muelle(U_MIA - 7.2, U_MIA + 7.2, 4.6, .3, 4, false)
	repisa(U_RIVAL + 8.6, U_RIVAL + 18.0, 4.2, .5, 5, .9)
	antorchas()
	cierra()
	piezas(); rocas(); matas(); agua()
	mat.set_shader_parameter("fuegos_n", mini(36, fuegos.size())); var f2 := fuegos.duplicate(); f2.resize(36); mat.set_shader_parameter("fuegos", f2)

# ---- caminito de tierra que baja al río, y tierra oscura de la selva atrás
func suelo() -> void:
	var n := 220; var t1 := c("tierra"); var t2 := c("tierra2"); var m := c("selva")
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n
		var sa := 1.45 + ruido(a, 1.0, 1.6) * .75; var sb := 1.45 + ruido(b, 1.0, 1.6) * .75
		cara(P3(a, -.02, .012), P3(b, -.02, .012), P3(b, sb, .03), P3(a, sa, .03), t1, T_TIERRA, 1.0, .85)
		cara(P3(a, sa, .03), P3(b, sb, .03), P3(b, sb + 1.0, AGUA - .2), P3(a, sa + 1.0, AGUA - .2), t2, T_TIERRA, .85, .45)
		var ga := 9.0 + ruido(a, 3.0, .7) * 3.0; var gb := 9.0 + ruido(b, 3.0, .7) * 3.0
		cara(P3(a, ga, AGUA - .3), P3(b, gb, AGUA - .3), P3(b, gb + 2.2, .5), P3(a, ga + 2.2, .5), t2, T_TIERRA, .4, .7)
		cara(P3(a, ga + 2.2, .5), P3(b, gb + 2.2, .5), P3(b, 60.0, 2.5), P3(a, 60.0, 2.5), m, T_TIERRA, .8, .35)

# ---- repisas de roca: escalones chuecos con orilla de musgo; cada fila entra y sale
func repisa(u0: float, u1: float, s0: float, y0: float, filas: int, hondo: float) -> void:
	var n := maxi(4, int((u1 - u0) / 1.1)); var col := c("roca"); var k0 := rng.randf() * 50.0
	var frente := func(i: int, u: float) -> Vector2:
		var t := (u - u0) / (u1 - u0); var pinza := pow(absf(t * 2.0 - 1.0), 5.0)   # las puntas se redondean
		return Vector2(s0 + i * hondo + nz.get_noise_2d(u * 6.0 + k0, i * 31.0) * .55 + pinza * (1.6 + .2 * i), y0 + i * .62 + nz.get_noise_2d(floorf(u / 3.4) * 40.0 + k0, i * 9.0) * .34)
	for i in filas:
		for j in n:
			var a := lerpf(u0, u1, float(j) / n); var b := lerpf(u0, u1, float(j + 1) / n); var fa: Vector2 = frente.call(i, a); var fb: Vector2 = frente.call(i, b)
			var ya: float = AGUA - .3 if i == 0 else (frente.call(i - 1, a) as Vector2).y - .1; var yb: float = AGUA - .3 if i == 0 else (frente.call(i - 1, b) as Vector2).y - .1
			var al := fa.y - ya; var w := Color.WHITE   # el frente sigue las capas del acantilado; UV2.y = alto/10
			var F := [P3(a, fa.x + .07, ya), P3(b, fb.x + .07, yb), P3(b, fb.x - .05, fb.y - .07), P3(a, fa.x - .05, fa.y - .07)]; var nf: Vector3 = -(en((a + b) * .5, 0.0)[1] as Vector3)
			quad(F[0], F[1], F[2], F[3], nf, nf, w, T_FRENTE, Vector2(a, 0), Vector2(b, 1.0 - .07 / al), .55, 1.0, al * .1)
			quad(F[3], F[2], P3(b, fb.x + .06, fb.y), P3(a, fa.x + .06, fa.y), (nf + Vector3.UP).normalized(), (nf + Vector3.UP).normalized(), w, T_FRENTE, Vector2(a, 1.0 - .07 / al), Vector2(b, 1.0), 1.0, 1.0, al * .1)
			quad(P3(a, fa.x + .06, fa.y), P3(b, fb.x + .06, fb.y), P3(b, fb.x + hondo + 1.0, fb.y), P3(a, fa.x + hondo + 1.0, fa.y), Vector3.UP, Vector3.UP, w, T_PISO2, Vector2(a, 0), Vector2(b, hondo + .94), 1.0, .72)
			if i == filas - 1: cara(P3(a, fa.x + hondo + 1.0, fa.y), P3(b, fb.x + hondo + 1.0, fb.y), P3(b, fb.x + hondo + 3.4, .4), P3(a, fa.x + hondo + 3.4, .4), Color.WHITE, T_PISO2, .6, .4)
		for m in 2:   # v373: dos hileras salteadas por escalón
			var u := u0 + .9 + rng.randf() * .2 + m * .3
			while u < u1 - .8:
				var f: Vector2 = frente.call(i, u); var X := en(u, f.x + .26 + m * .48); var nn: Vector3 = X[1]; var p: Vector3 = X[0]
				if rng.randf() < .96: ar.lugares_extra.append([p.x, f.y + .02, p.z, atan2(-nn.x, -nn.z), 1])
				u += .60 * R / (R + f.x) if nn.x * nn.z != 0.0 else .60

# ---- muelle: tarimas de tabla sobre pilotes, barandal de cuerda y, si toca, techo de palma
func muelle(u0: float, u1: float, s0: float, y0: float, filas: int, techo: bool) -> void:
	var tab := c("tabla"); var tro := c("tronco"); var h := 1.0; var nn: Vector3 = en((u0 + u1) * .5, 0.0)[1]
	for i in filas:
		var s := s0 + i * h; var y := y0 + i * .62; var A := P3(u0, s, y); var B := P3(u1, s, y); var o := nn * h; var L := A.distance_to(B)
		cara(A, B, B + o, A + o, tab, T_TABLA, 1.0, .7, Vector2(0, i * 3.0), Vector2(L, i * 3.0 + h))
		cara(A - Vector3.UP * (.62 if i else .34), B - Vector3.UP * (.62 if i else .34), B, A, tab.darkened(.25), T_TABLA, .5, .9, Vector2(0, 0), Vector2(L, .62 if i else .34), false)
		palo(A - nn * .04 - Vector3.UP * .02, B - nn * .04 - Vector3.UP * .02, .13, .13, tro)
		for m in 2:
			var u := u0 + .5 + m * .3
			while u < u1 - .4:
				var p := P3(u, s + .30 + m * .46, y); if rng.randf() < .95: ar.lugares_extra.append([p.x, y + .03, p.z, atan2(-nn.x, -nn.z), 1])
				u += .60
	var np := 4
	for k in np + 1:
		var u := lerpf(u0, u1, float(k) / np); var p := P3(u, s0, 0); palo(p + Vector3.UP * (AGUA - .5), p + Vector3.UP * (y0 + .95), .2, .16, tro)
		amarre(p + Vector3.UP * (y0 + .1), Vector3.UP, .23)
		if k < np:
			var p2 := P3(lerpf(u0, u1, float(k + 1) / np), s0, 0); var a := p + Vector3.UP * (y0 + .8); var b := p2 + Vector3.UP * (y0 + .8); var m := (a + b) * .5 - Vector3.UP * .22; palo(a, m, .045, .045, Color("#a08a64"), T_CUERDA, 5, false); palo(m, b, .045, .045, Color("#a08a64"), T_CUERDA, 5, false)
	for u in [u0, u1]:   # costados cerrados con tablas
		for i in filas: var s := s0 + i * h; var y := y0 + i * .62; cara(P3(u, s, AGUA), P3(u, s + h, AGUA), P3(u, s + h, y), P3(u, s, y), tab.darkened(.35), T_TABLA, .4, .85, Vector2(0, 0), Vector2(h, y - AGUA), false)
	if techo:
		var yb := y0 + filas * .62 + 2.5; var sb := s0 + filas * h
		for k in 3:
			var u := lerpf(u0 + .6, u1 - .6, k / 2.0); var a := P3(u, sb + .3, 0); var f := P3(u, sb - 2.2, yb + .2); palo(a, a + Vector3.UP * (yb + 1.0), .18, .15, tro); palo(a + Vector3.UP * (yb + .9), f, .11, .09, tro)
		techo_palma(u0 - .5, u1 + .5, sb - 2.6, yb, sb + 1.1, yb + 1.25)
func techo_palma(u0: float, u1: float, s0: float, ya: float, s1: float, yb: float) -> void:   # tres capas de hojas con flecos
	var pj := c("paja")
	for cp in 3:
		var t0 := cp / 3.0; var t1 := (cp + 1.25) / 3.0; var n := int((u1 - u0) / .55)
		for j in n:
			var a := lerpf(u0, u1, float(j) / n); var b := lerpf(u0, u1, float(j + 1) / n); var fl := rng.randf() * .35; var co := pj.lerp(c("hoja"), rng.randf() * .55)
			cara(P3(a, lerpf(s0, s1, t0) - fl, lerpf(ya, yb, t0) - fl * .5 + cp * .05), P3(b - .06, lerpf(s0, s1, t0) - fl * .6, lerpf(ya, yb, t0) - fl * .4 + cp * .05), P3(b, lerpf(s0, s1, t1), lerpf(ya, yb, t1) + cp * .05), P3(a, lerpf(s0, s1, t1), lerpf(ya, yb, t1) + cp * .05), co, T_PAJA, 1.0, .6, Vector2(j * .55, 0), Vector2(j * .55 + .55, 1.6))

# ---- piezas del modelo de la Playa (barco, chozas, cascadas, farolas), oscurecidas para la noche
func malla(id: String) -> Mesh:
	if id == "8bc1db7d" and ResourceLoader.exists("res://arenas/extra/barco_flota.res"): return load("res://arenas/extra/barco_flota.res")   # el barco sin su isla (tools/_barco.gd)
	for mi in modelo.find_children("*" + id + "*", "MeshInstance3D", true, false): return mi.mesh
	return null
func material_noche(m0: BaseMaterial3D, t: Color) -> Material:
	var k := str(m0.get_instance_id()) + t.to_html()
	if not tintes.has(k): var m: BaseMaterial3D = m0.duplicate(); m.albedo_color = Color(m0.albedo_color.r * t.r, m0.albedo_color.g * t.g, m0.albedo_color.b * t.b, m0.albedo_color.a); tintes[k] = ar.to_lambert(m)
	return tintes[k]
func pon(id: String, p: Vector3, yaw: float, esc: float, t := Color(.55, .5, .66), inc := 0.0) -> MeshInstance3D:
	var me := malla(id); if me == null: return null
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, inc) * Basis.from_scale(Vector3.ONE * esc), p); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in me.get_surface_count(): mi.set_surface_override_material(s, material_noche(me.surface_get_material(s), t))
	ar.add_child(mi); return mi
func farol(u: float, s: float, esc := 5.0) -> void:
	var Q := en(u, s); var n: Vector3 = Q[1]; var p: Vector3 = Q[0]; pon("87552885", p + Vector3.UP * -.3, atan2(-n.x, -n.z), esc, Color(.8, .72, .8))
	var y := esc * .80; halo(p + Vector3.UP * y, 5.5, .5); halo(p + Vector3.UP * y, 1.6, .9); fuegos.append(Vector4(p.x, y - .3, p.z, .85))
# ---- antorchas: el poste amarrado de las farolas del usuario, sin faroles, con canasta y fuego
func poste_malla(corte: float) -> ArrayMesh:
	var F := malla("87552885"); var A := F.surface_get_arrays(0); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var J := PackedInt32Array(); var h := F.get_aabb().size.y; var y0 := F.get_aabb().position.y
	for i in range(0, I.size(), 3):
		if maxf(V[I[i]].y, maxf(V[I[i + 1]].y, V[I[i + 2]].y)) < y0 + h * corte: J.append(I[i]); J.append(I[i + 1]); J.append(I[i + 2])
	A[Mesh.ARRAY_INDEX] = J; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func antorchas() -> void:
	var L: Array[Transform3D] = []; var ll: Array[Transform3D] = []; var e := 4.6; var corte := .60; var pm := poste_malla(corte); var o := malla("87552885").get_aabb()
	var S: Array = []; for v in [0.0, largo * .5]: for q in [[-25.0, 3.2], [-17.6, 3.2], [-5.0, 3.3], [3.2, 3.3], [15.6, 3.3], [22.4, 3.4], [29.6, 3.4]]: S.append([v + q[0], q[1], 1.0])
	for s in [-1, 1]: S.append([U_RIVAL + s * 12.6, 3.3, 1.15]); S.append([U_MIA + s * 13.4, 3.4, 1.0]); S.append([U_MIA + s * 18.4, 3.4, 1.0])
	for q in S:
		var p := P3(q[0], q[1], -.35); var k: float = e * float(q[2]); var top := p + Vector3.UP * (o.size.y * corte * k - .1); L.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(k * 1.25, k, k * 1.25)), p - Vector3.UP * o.position.y * k))
		palo(top - Vector3.UP * .12, top + Vector3.UP * .38, .19, .48, c("tronco").darkened(.35)); amarre(top + Vector3.UP * .02, Vector3.UP, .27, .14)
		ll.append(Transform3D(Basis.from_scale(Vector3(1.55, 2.35, 1.55)), top + Vector3.UP * .22)); fuegos.append(Vector4(top.x, top.y + .5, top.z, 1.15))
	multi(pm, L, material_noche(malla("87552885").surface_get_material(0), Color(.95, .82, .80)))
	for h in 2:
		var q := QuadMesh.new(); q.size = Vector2(1, 1); q.center_offset = Vector3(0, .5 - .15 * h, 0); var m := ShaderMaterial.new(); m.shader = load("res://shaders/llama.gdshader"); m.set_shader_parameter("ruido", load("res://arenas/ruido.png")); m.set_shader_parameter("halo", float(h)); m.set_shader_parameter("fuerza", 1.9); m.render_priority = 2 - h
		var X: Array[Transform3D] = []; for t in ll: X.append(t if h == 0 else Transform3D(t.basis.scaled(Vector3(4.2, 2.8, 4.2)), t.origin))
		multi(q, X, m); (ar.get_child(ar.get_child_count() - 1) as GeometryInstance3D).extra_cull_margin = 4.0
func piezas() -> void:
	var X := Sim.L
	# el barco, encallado junto a la portería rival y de costado a la cancha (al centro lo taparía el marcador): [afuera, a un lado, tamaño, giro]
	var bq: Array = D.barco; if OS.get_environment("BARCO") != "": bq = Array(OS.get_environment("BARCO").split_floats(","))
	var b := pon("8bc1db7d", Vector3(X + bq[0], AGUA - bq[2] * bq[4], bq[1]), -PI * .5 + bq[3], bq[2], Color(1.05, .96, 1.08), .05)
	if b: gente_encima(b, D.barco_y, 46)
	for sz in [-1]:
		pon("ae0c3f58", Vector3(X + 9.5, -1.0, sz * 27.0), -PI * .25 * sz - PI * .5 * (1 if sz < 0 else 1) + (PI * .5 if sz > 0 else 0.0), 22.0, Color(.74, .68, .72))
	for v in [[0.0, 1], [largo * .5, -1]]:
		for q in [[-19.0, 13.0], [21.0, 13.5]]:
			var Q := en(v[0] + q[0], q[1]); var n: Vector3 = Q[1]; pon("fb5738d9", (Q[0] as Vector3) + Vector3.UP * -1.5, atan2(-n.x, -n.z), 17.0, Color(.74, .68, .72))
		var C := en(v[0] - 8.2, 8.2); var nc: Vector3 = C[1]; pon("4c0d90dc", (C[0] as Vector3) + Vector3.UP * .2, atan2(-nc.x, -nc.z), 8.4, Color(.72, .64, .74)); fuegos.append(Vector4(C[0].x - nc.x * 3.0, 4.2, C[0].z - nc.z * 3.0, .9)); halo((C[0] as Vector3) - nc * 3.4 + Vector3.UP * 4.0, 5.0, .4)
		farol(v[0] - 10.6, 3.1); farol(v[0] + 11.6, 3.2)
	for s in [-1, 1]: farol(U_RIVAL + s * 7.4, 2.9); farol(U_MIA + s * 8.6, 3.0)
	for s in [-1, 1]: var K := en(U_MIA + s * 19.0, 9.5); var n: Vector3 = K[1]; pon("c5c8fb91", (K[0] as Vector3) + Vector3.UP * -.8, atan2(-n.x, -n.z), 9.5, Color(.7, .64, .76))
	# palmeras
	var pm := malla("874f2ee8"); var L: Array[Transform3D] = []
	for i in 46:
		var u := largo * (i + rng.randf() * .8) / 46.0; var s := rng.randf_range(11.5, 21.0); var du := absf(fposmod(u - U_RIVAL + largo * .5, largo) - largo * .5)
		if du < 13.0: s += 12.0
		if absf(fposmod(u - U_MIA + largo * .5, largo) - largo * .5) < 22.0: s = rng.randf_range(11.0, 14.0)
		var e := rng.randf_range(7.5, 11.0); L.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * e), P3(u, s, .2)))
	multi(pm, L, material_noche(pm.surface_get_material(0), Color(.5, .5, .62)))
func multi(me: Mesh, L: Array[Transform3D], m: Material) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = L.size()
	for i in L.size(): mm.set_instance_transform(i, L[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)
func gente_encima(mi: MeshInstance3D, ry: Array, n: int) -> void:   # tripulación: puntos planos de la cubierta
	var F := mi.mesh.get_faces(); var B: Array = []
	for i in range(0, F.size(), 3):
		var a := mi.transform * F[i]; var b := mi.transform * F[i + 1]; var c2 := mi.transform * F[i + 2]; var nn := (b - a).cross(c2 - a); var ar2 := nn.length() * .5
		if ar2 > .02 and absf(nn.normalized().y) > .93: var m := (a + b + c2) / 3.0; if m.y > ry[0] and m.y < ry[1]: B.append([m, ar2])
	var puestos: Array = []; var k := 0
	while k < 4000 and puestos.size() < n and B.size() > 0:
		k += 1; var q: Array = B[rng.randi() % B.size()]; if rng.randf() > float(q[1]) * 3.0: continue
		var p: Vector3 = q[0]; if puestos.any(func(o): return Vector2(o.x - p.x, o.z - p.z).length() < .8): continue
		puestos.append(p); ar.lugares_extra.append([p.x, p.y + .02, p.z, -PI / 2.0, 1])

# ---- rocas con musgo y matas: tres formas repetidas muchas veces
func roca_malla(sd: int) -> ArrayMesh:
	var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 14; sm.rings = 8; var A := sm.get_mesh_arrays(); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var f := FastNoiseLite.new(); f.seed = sd; f.frequency = .55; var N := PackedVector3Array(); N.resize(V.size()); var C := PackedColorArray(); var U2 := PackedVector2Array(); var rc := c("roca")
	for i in V.size(): var v := V[i]; v *= 1.0 + f.get_noise_3dv(v) * .62; v.y *= .74; V[i] = v; C.append(Color(rc.r, rc.g, rc.b, clampf(.62 + v.y * .5, .35, 1.0))); U2.append(Vector2(T_ROCA, sd * .13))
	var juntos := {}
	for i in range(0, I.size(), 3):
		var n := (V[I[i + 2]] - V[I[i]]).cross(V[I[i + 1]] - V[I[i]])
		for j in 3: var ky := (V[I[i + j]] * 50.0).round(); juntos[ky] = juntos.get(ky, Vector3.ZERO) + n
	for i in V.size(): N[i] = (juntos.get((V[i] * 50.0).round(), V[i]) as Vector3).normalized(); if N[i].dot(V[i]) < 0: N[i] = -N[i]
	A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return am
func libre(u: float, s: float) -> bool:   # hueco para la portería
	var q := en(u, s)[0] as Vector3; return not (absf(q.z) < Sim.GW + 1.1 and absf(q.x) < Sim.L + 3.0)
func rocas() -> void:
	var L := [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]; var u := 0.0
	var mete := func(uu: float, s: float, e: float, y: float) -> void:
		if libre(uu, s - e): (L[rng.randi() % 3] as Array[Transform3D]).append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.25, .25), rng.randf() * TAU, rng.randf_range(-.25, .25))) * Basis.from_scale(Vector3(e * rng.randf_range(.95, 1.35), e * rng.randf_range(.8, 1.05), e)), P3(uu, s, y)))
	while u < largo:   # cordón pegado al caminito
		var e := rng.randf_range(.5, 1.25); mete.call(u, 1.75 + e * .55 + ruido(u, 1.0, 1.6) * .75, e, .02); u += e * 1.35
	for i in 150: mete.call(rng.randf() * largo, rng.randf_range(1.15, 1.7), rng.randf_range(.14, .3), .05)       # piedritas en la tierra
	for i in 130: mete.call(rng.randf() * largo, rng.randf_range(2.7, 4.3), rng.randf_range(.35, 1.0), AGUA + .1)   # dentro del río
	for i in 120: mete.call(rng.randf() * largo, rng.randf_range(9.0, 15.0), rng.randf_range(.9, 2.3), .6)          # atrás
	for i in 3: multi(roca_malla(3 + i * 4), L[i], mat)
func hoja(largo_h: float, ancho: float, giro: float, alza: float, cae: float, col: Color, lob: float, az: float) -> void:
	var n := 7; var dir := Vector3(cos(giro), 0, sin(giro)); var lat := Vector3(-dir.z, 0, dir.x); var prev := []
	for i in n + 1:
		var t := float(i) / n; var p := dir * largo_h * t * (1.0 - .18 * t) + Vector3.UP * (alza * t - cae * t * t); var w := ancho * sin(PI * minf(1.0, .10 + t * .93)) * (1.0 - lob * (.5 if i % 2 else 0.0)) * (0.0 if i == n else 1.0)
		var up := Vector3.UP * w * .28; var fila := [p - lat * w + up, p, p + lat * w + up, t]
		if i > 0:
			for q in [[0, 1, -1.0, 0.0], [1, 2, 0.0, 1.0]]:
				var nn := (Vector3.UP + lat * (.35 if q[0] == 0 else -.35) - dir * .2).normalized(); st.set_normal(nn)
				var v := [[prev[q[0]], q[2], prev[3]], [prev[q[1]], q[3], prev[3]], [fila[q[1]], q[3], t], [prev[q[0]], q[2], prev[3]], [fila[q[1]], q[3], t], [fila[q[0]], q[2], t]]
				for z in v: st.set_color(Color(col.r, col.g, col.b, .55 + .45 * z[2])); st.set_uv(Vector2(z[1], z[2])); st.set_uv2(Vector2(T_HOJA, az)); st.set_normal(nn); st.add_vertex(z[0])
		prev = fila
func mata_malla(k: int) -> ArrayMesh:
	abre(); var h := c("hoja"); var h2 := c("hoja2")
	if k == 0:
		for i in 9: hoja(rng.randf_range(.8, 1.15), .24, TAU * i / 9.0 + rng.randf() * .3, rng.randf_range(.75, 1.15), .75, h.lerp(h2, rng.randf()), .45, rng.randf())
	elif k == 1:
		for i in 6: hoja(rng.randf_range(.7, 1.0), .36, TAU * i / 6.0 + rng.randf() * .4, rng.randf_range(.8, 1.2), .6, h2.lerp(h, rng.randf() * .5), 0.0, rng.randf())
	else:   # mata chica con flores
		for i in 7: hoja(.62, .19, TAU * i / 7.0, .5, .45, h, 0.0, rng.randf())
		for i in 3:
			var p := Vector3(cos(i * 2.1) * .28, .52 + .1 * i, sin(i * 2.1) * .28); var fl := c("flor")
			for z in 5: var a := TAU * z / 5.0; var d := Vector3(cos(a), .35, sin(a)) * .24; var l2 := Vector3(-sin(a), 0, cos(a)) * .12; quad(p, p, p + d + l2, p + d - l2, Vector3.UP, Vector3.UP, fl, T_PINT, Vector2.ZERO, Vector2.ONE)
			caja(Transform3D(Basis(), p + Vector3.UP * .06), Vector3(.1, .12, .1), Color("#ffd95a"))
	return st.commit()
func matas() -> void:
	var L := [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var mete := func(k: int, uu: float, s: float, e: float, y: float) -> void:
		if libre(uu, s - .6): (L[k] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * e), P3(uu, s, y)))
	for i in 120: mete.call(rng.randi() % 2, largo * rng.randf(), rng.randf_range(2.0, 3.0), rng.randf_range(.8, 1.35), .1)
	for i in 22: mete.call(2, largo * (floorf(i / 3.0) / 7.4 + .03) + rng.randf() * 3.0, rng.randf_range(1.7, 2.6), rng.randf_range(.8, 1.15), .15)
	for i in 230: mete.call(rng.randi() % 2, rng.randf() * largo, rng.randf_range(9.5, 19.0), rng.randf_range(1.8, 3.6), .4)
	for i in 3: multi(mata_malla(i), L[i], mat)
func agua() -> void:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(170, 130); pm.subdivide_width = 84; pm.subdivide_depth = 64; mi.mesh = pm; mi.position.y = AGUA; var m := ShaderMaterial.new(); m.shader = load("res://shaders/rio.gdshader"); m.set_shader_parameter("ruido", load("res://arenas/ruido.png"))
	var f2 := fuegos.duplicate(); var nf := mini(16, f2.size()); f2.resize(36); m.set_shader_parameter("fuegos", f2); m.set_shader_parameter("fuegos_n", nf); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)

# ---- portería de palos de barco amarrados con cuerda, con dos farolitos colgados
static func porteria(net: Node3D, E: Dictionary, ar2: Arena) -> void:
	var k := Costa.new(); k.ar = ar2; k.D = E.costa; k.rng.seed = 3; k.mat = ShaderMaterial.new(); k.mat.shader = load("res://shaders/costa.gdshader"); k.mat.set_shader_parameter("ruido", load("res://arenas/ruido.png")); var P := ar2.prof
	k.mat.set_shader_parameter("hs", ar2._c(P.hs)); k.mat.set_shader_parameter("hg", ar2._c(P.hg)); k.mat.set_shader_parameter("hi", P.hem_i); k.mat.set_shader_parameter("sc", ar2._c(P.sc)); k.mat.set_shader_parameter("si", P.sun_i); k.mat.set_shader_parameter("rebote_k", .62); k.mat.set_shader_parameter("acento_k", .2)
	var t := Color("#7d5a4e"); var t2 := Color("#5d6b3a"); var H := Sim.GH; var W := Sim.GW; var D2 := 2.2; var hb := H * .72
	for s in [-1, 1]:
		k.abre(); var x: float = s * (Sim.L + .32); var xb: float = s * (Sim.L + D2)
		for z in [-1, 1]:
			var zz: float = z * (W + .32); k.palo(Vector3(x, -.2, zz), Vector3(x, H + .1, zz), .36, .30, t2, T_TRONCO, 12)
			for y in [.55, 1.45, 2.3]: k.palo(Vector3(x, y, zz), Vector3(x, y + .09, zz), .385, .385, t2.lightened(.12), T_PINT, 12)
			k.amarre(Vector3(x, H - .22, zz), Vector3.UP, .40, .42); k.palo(Vector3(xb, -.1, z * W), Vector3(xb, hb + .1, z * W), .19, .16, t); k.palo(Vector3(x, H - .1, z * W), Vector3(xb, hb, z * W), .17, .15, t); k.palo(Vector3(x, .1, z * W), Vector3(xb, .1, z * W), .12, .12, t)
			k.amarre(Vector3(x, H + .02, z * (W - .15)), Vector3(0, 0, 1), .39, .5)
			var fz: float = z * (W + .95); var pf := Vector3(x, H - .62, fz); k.palo(Vector3(x, H + .02, fz), pf + Vector3.UP * .2, .03, .03, Color("#a08a64"), T_CUERDA, 5); k.caja(Transform3D(Basis(), pf), Vector3(.26, .36, .26), Color(1, .72, .34), T_FOCO2); k.caja(Transform3D(Basis(), pf + Vector3.UP * .22), Vector3(.36, .08, .36), Color("#3a2c2c")); k.caja(Transform3D(Basis(), pf - Vector3.UP * .2), Vector3(.34, .06, .34), Color("#3a2c2c")); k.halo(pf, 2.2, .6)
		k.palo(Vector3(x, H + .04, -W - 1.35), Vector3(x, H + .04, W + 1.35), .33, .33, t, T_TRONCO, 14); k.palo(Vector3(xb, hb, -W - .3), Vector3(xb, hb, W + .3), .17, .17, t); k.palo(Vector3(xb, .1, -W), Vector3(xb, .1, W), .12, .12, t)
		var mi := MeshInstance3D.new(); mi.mesh = k.st.commit(); mi.material_override = k.mat; net.add_child(mi)
