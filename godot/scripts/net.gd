class_name GoalNets extends Node3D
# Red de portería con física (de la web: makeNet, netCollide, netStep, ballInNet).
# Cada panel es una rejilla de puntos con resortes; los bordes quedan sujetos al marco.
const NET_D := 2.2
const NET_STRETCH := 1.1
var NET_HB := Sim.GH * .72
var nets: Array = []
var sim: Sim
var mat: Material

func build(arena_root: Node) -> void:
	# quita la red fija que vino con la arena y toma su material (textura de hexágonos)
	var cand := []
	for mi in arena_root.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var x0 := absf(ab.position.x); var x1 := absf(ab.end.x)
		if minf(x0, x1) >= Sim.L - .05 and maxf(x0, x1) <= Sim.L + NET_D + .05 and ab.end.y <= Sim.GH + .05 and absf(ab.position.z) <= Sim.GW + .05 and absf(ab.end.z) <= Sim.GW + .05:
			cand.append(mi)
			if mat == null and minf(ab.size.x, minf(ab.size.y, ab.size.z)) < .01: mat = mi.get_active_material(0)
	# la red usa la textura de hexágonos: se ocultan las mallas de la portería con esa misma textura
	var tx = mat.get_shader_parameter("tex") if mat is ShaderMaterial else null
	for mi in cand:
		var m2 = mi.get_active_material(0)
		if m2 == mat or (tx and m2 is ShaderMaterial and m2.get_shader_parameter("tex") == tx): mi.visible = false
	if mat == null:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .25; mat = m
	var E: Dictionary = arena_root.E if "E" in arena_root else {}
	if E.has("porteria"): _porteria(arena_root, E.porteria)
	for s in [-1, 1]: nets.append(_make(s))

# portería nueva (22 nov, como la de Strikers) hecha con los materiales de nuestra portería original de la arena:
# postes y travesaño gruesos con picos, marco de atrás completo, antorchas con fuego animado y red de cuerda blanca
var antorchas: Array[Vector3] = []
func _porteria(arena_root: Node, P: Dictionary) -> void:
	var orig: Material = null; var vol_max := 0.0
	for mi in arena_root.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible: continue
		var ab: AABB = mi.global_transform * mi.get_aabb(); var c := ab.get_center()
		if absf(c.x) > Sim.L - 0.8 and absf(c.x) < Sim.L + NET_D + 0.8 and absf(c.z) < Sim.GW + 1.3 and ab.position.y < Sim.GH + 2.0 and ab.size.x < 6 and ab.size.z < 13:
			var v := ab.size.x * ab.size.y * ab.size.z
			var m0 = mi.get_active_material(0)
			if v > vol_max and m0 != null and m0 != mat and ab.size.y > 1.0: vol_max = v; orig = m0
			mi.visible = false
	var marco: Material = orig
	if marco == null:
		var sm := StandardMaterial3D.new(); sm.albedo_color = Color(P.get("color", "#4a3f52")); marco = sm
	if P.has("marco"):   # v363: color propio, con la misma luz de la arena
		var sp := StandardMaterial3D.new(); sp.albedo_color = Color(P.marco); marco = arena_root.to_lambert(sp); marco.set_shader_parameter("emi", Vector3(sp.albedo_color.r, sp.albedo_color.g, sp.albedo_color.b) * .26)   # luz de los reflectores
	var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/red.gdshader"); rm.set_shader_parameter("patron", int(P.get("red", 0))); mat = rm
	var piedra: StandardMaterial3D = null
	if P.has("bloques"): piedra = StandardMaterial3D.new(); piedra.albedo_color = Color(P.bloques); piedra.roughness = 0.9
	var T := 0.6; var t2 := 0.36
	if P.get("madera", false): _madera(arena_root, P)
	if P.get("troncos", false): Costa.porteria(self, arena_root.E, arena_root)   # v364
	for s in ([] if P.get("troncos", false) or P.get("madera", false) else [-1, 1]):
		var X: float = s * (Sim.L + T * 0.5); var XB: float = s * (Sim.L + NET_D)
		for sz in [-1, 1]:
			var z: float = sz * (Sim.GW + T * 0.5)
			_caja(Vector3(X, Sim.GH * 0.5, z), Vector3(T, Sim.GH, T), marco)
			_caja(Vector3(X, Sim.GH + 0.1, z), Vector3(T + 0.18, 0.2, T + 0.18), marco)
			# marco de atrás: poste, barra de arriba (del travesaño al poste de atrás) y barra del piso
			_caja(Vector3(XB, NET_HB * 0.5, sz * Sim.GW), Vector3(t2, NET_HB, t2), marco)
			_viga(Vector3(X, Sim.GH - t2 * 0.5, sz * Sim.GW), Vector3(XB, NET_HB, sz * Sim.GW), t2, marco)
			_viga(Vector3(X, 0.1, sz * Sim.GW), Vector3(XB, 0.1, sz * Sim.GW), t2 * 0.7, marco)
			if P.get("antorchas", true):
				var ya: float = Sim.GH + (0.45 if piedra != null else 0.0)
				antorchas.append(Vector3(X, ya + 0.25, z)); _antorcha(Vector3(X, ya + 0.2, z), marco)
			elif not P.has("marco"):   # remate en punta (mansión)
				var cn := CylinderMesh.new(); cn.top_radius = 0.0; cn.bottom_radius = 0.2; cn.height = 0.9; cn.radial_segments = 4
				var pk := MeshInstance3D.new(); pk.mesh = cn; pk.material_override = marco; pk.position = Vector3(X, Sim.GH + 0.65, z); add_child(pk)
		if piedra != null:   # travesaño de bloques de piedra (desierto)
			var nb := 4; var lw := (2 * Sim.GW + T + 0.4) / nb
			for i in nb: _caja(Vector3(X, Sim.GH - 0.05, -Sim.GW - T * 0.5 - 0.2 + lw * (i + 0.5)), Vector3(T + 0.35, 0.95, lw - 0.07), piedra)
		else: _caja(Vector3(X, Sim.GH - T * 0.5 + 0.02, 0), Vector3(T, T, 2 * Sim.GW + T), marco)   # travesaño
		_caja(Vector3(XB, NET_HB, 0), Vector3(t2, t2, 2 * Sim.GW), marco)
		_caja(Vector3(XB, 0.1, 0), Vector3(t2 * 0.7, t2 * 0.7, 2 * Sim.GW), marco)
		for i in (0 if piedra != null or P.has("marco") else 7):   # picos sobre el travesaño
			var cn := CylinderMesh.new(); cn.top_radius = 0.0; cn.bottom_radius = 0.11; cn.height = 0.3; cn.radial_segments = 6
			var pk := MeshInstance3D.new(); pk.mesh = cn; pk.material_override = marco
			pk.position = Vector3(X, Sim.GH + 0.15, -Sim.GW + (i + 1) * 2 * Sim.GW / 8.0); add_child(pk)
	var ar: Node = arena_root
	if "E" in ar: ar.set_meta("antorchas", antorchas)

func _viga(a: Vector3, b: Vector3, t: float, m: Material) -> void:
	var bm := BoxMesh.new(); bm.size = Vector3(t, t, a.distance_to(b))
	var mi := MeshInstance3D.new(); mi.mesh = bm; mi.material_override = m; add_child(mi)
	mi.look_at_from_position((a + b) * 0.5, b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)

# antorcha: copa de metal + fuego animado (llamas, chispas y resplandor que parpadea)
func _antorcha(pos: Vector3, m: Material) -> void:
	var cy := CylinderMesh.new(); cy.top_radius = 0.3; cy.bottom_radius = 0.16; cy.height = 0.3; cy.radial_segments = 10
	var cup := MeshInstance3D.new(); cup.mesh = cy; cup.material_override = m; cup.position = pos + Vector3(0, 0.12, 0); add_child(cup)
	var tx := _llama_tex()
	var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; fm.albedo_texture = tx
	fm.vertex_color_use_as_albedo = true; fm.disable_fog = true; fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new(); q.size = Vector2(0.55, 0.75); q.material = fm
	var f := CPUParticles3D.new(); f.mesh = q; f.amount = 26; f.lifetime = 0.55; f.preprocess = 1.0
	f.position = pos + Vector3(0, 0.3, 0); f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; f.emission_sphere_radius = 0.14
	f.direction = Vector3.UP; f.spread = 12.0; f.initial_velocity_min = 1.3; f.initial_velocity_max = 2.1; f.gravity = Vector3(0, 1.2, 0)
	f.damping_min = 1.0; f.damping_max = 2.0; f.angle_min = -30; f.angle_max = 30
	var sc := Curve.new(); sc.add_point(Vector2(0, 0.7)); sc.add_point(Vector2(0.3, 1.0)); sc.add_point(Vector2(1, 0.15)); f.scale_amount_curve = sc
	var gr := Gradient.new(); gr.set_color(0, Color(1.0, 0.95, 0.6, 1.0)); gr.set_color(1, Color(0.9, 0.12, 0.02, 0.0))
	gr.add_point(0.35, Color(1.0, 0.62, 0.12, 0.95)); f.color_ramp = gr
	add_child(f)
	var sp := CPUParticles3D.new(); var q2 := QuadMesh.new(); q2.size = Vector2(0.06, 0.06); q2.material = fm; sp.mesh = q2
	sp.amount = 10; sp.lifetime = 1.1; sp.preprocess = 1.0; sp.position = pos + Vector3(0, 0.45, 0); sp.direction = Vector3.UP; sp.spread = 30.0
	sp.initial_velocity_min = 1.5; sp.initial_velocity_max = 3.0; sp.gravity = Vector3(0, 0.6, 0)
	var g2 := Gradient.new(); g2.set_color(0, Color(1, 0.85, 0.4, 1)); g2.set_color(1, Color(1, 0.3, 0.05, 0)); sp.color_ramp = g2
	add_child(sp)
	# resplandor
	var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; gm.albedo_texture = tx
	gm.albedo_color = Color(1.0, 0.5, 0.15, 0.45); gm.disable_fog = true; gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var g := MeshInstance3D.new(); var gq := QuadMesh.new(); gq.size = Vector2(2.2, 2.2); g.mesh = gq; g.material_override = gm
	g.position = pos + Vector3(0, 0.55, 0); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); resplandores.append(g)

var resplandores: Array = []
var _t := 0.0
static var _ltx: Texture2D
func _llama_tex() -> Texture2D:
	if _ltx: return _ltx
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for j in 64:
		for i in 64:
			var x := (i + 0.5 - 32) / 32.0; var y := (j + 0.5 - 32) / 32.0
			var d := sqrt(x * x * 1.6 + pow(maxf(y, 0.0) * 1.0, 2) + pow(minf(y, 0.0) * 0.7, 2))
			var a := clampf(1.0 - d, 0, 1); img.set_pixel(i, j, Color(1, 1, 1, a * a))
	_ltx = ImageTexture.create_from_image(img); return _ltx

# sacudida de la red cuando el balón pega en el poste o el travesaño
func sacudir(s: int, fuerza: float) -> void:
	for N in nets:
		if N.s != s: continue
		for P in N.panels:
			var vel: PackedVector3Array = P.vel; var n: Vector3 = P.normal
			for k in vel.size():
				if not P.pin[k]: vel[k] += n * randf_range(0.4, 1.0) * fuerza + Vector3(randf_range(-.3, .3), randf_range(-.3, .3), randf_range(-.3, .3)) * fuerza
			P.vel = vel; P.act = 2.5

func _caja(pos: Vector3, size: Vector3, m: Material) -> void:
	var bm := BoxMesh.new(); bm.size = size
	var mi := MeshInstance3D.new(); mi.mesh = bm; mi.material_override = m; mi.position = pos; add_child(mi)

func _panel(fn: Callable, nu: int, nv: int, normal: Vector3, wu: float, wv: float) -> Dictionary:
	var n := (nu + 1) * (nv + 1); var base := PackedVector3Array(); var uv := PackedVector2Array(); var pin := PackedByteArray()
	base.resize(n); uv.resize(n); pin.resize(n)
	for j in nv + 1:
		for i in nu + 1:
			var k := j * (nu + 1) + i; base[k] = fn.call(float(i) / nu, float(j) / nv)
			uv[k] = Vector2(float(i) / nu * wu / 1.6, float(j) / nv * wv / 1.6); pin[k] = 1 if (i == 0 or j == 0 or i == nu or j == nv) else 0
	var idx := PackedInt32Array()
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i; var b := a + 1; var c := a + nu + 1; var d := c + 1; idx.append_array([a, c, b, b, c, d])
	var mesh := ArrayMesh.new(); var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	mi.extra_cull_margin = 4.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var disp := PackedVector3Array(); disp.resize(n); var vel := PackedVector3Array(); vel.resize(n)
	var P := {"mi": mi, "mesh": mesh, "base": base, "uv": uv, "idx": idx, "disp": disp, "vel": vel, "pin": pin, "nu": nu, "nv": nv, "normal": normal, "act": 0.0}
	var ci := (nu + 1) * (nv / 2) + nu / 2; P.ref = base[ci]
	_commit(P); return P

func _commit(P: Dictionary) -> void:
	var pos := PackedVector3Array(); pos.resize(P.base.size())
	for k in pos.size():
		var p: Vector3 = P.base[k] + P.disp[k]; p.y = maxf(.02, p.y); pos[k] = p
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = pos; arr[Mesh.ARRAY_TEX_UV] = P.uv; arr[Mesh.ARRAY_INDEX] = P.idx
	var nr := PackedVector3Array(); nr.resize(pos.size()); nr.fill(P.normal); arr[Mesh.ARRAY_NORMAL] = nr
	P.mesh.clear_surfaces(); P.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

func _make(s: int) -> Dictionary:
	var X := s * Sim.L; var D := NET_D; var HB := NET_HB; var GW := Sim.GW; var GH := Sim.GH; var Ps := []
	Ps.append(_panel(func(u, v): return Vector3(X + s * D, v * HB, -GW + u * 2 * GW), 18, 8, Vector3(s, 0, 0), 2 * GW, HB))
	var tn := Vector3(s * (GH - HB), D, 0).normalized()
	Ps.append(_panel(func(u, v): return Vector3(X + s * D * v, GH + (HB - GH) * v, -GW + u * 2 * GW), 18, 6, tn, 2 * GW, D))
	for sz in [-1, 1]:
		Ps.append(_panel(func(u, v): var top: float = GH + (HB - GH) * u; return Vector3(X + s * D * u, v * top, sz * GW), 7, 8, Vector3(0, 0, sz), D, GH))
	return {"s": s, "panels": Ps}

# la red frena al balón como una bolsa y se deforma donde la toca
func collide(dt: float) -> void:
	var ball = sim.ball; var b := Vector3(ball.x, ball.y, ball.z)
	for N in nets:
		var s: int = N.s; var xs: float = ball.x * s
		if xs > Sim.L and absf(ball.z) < Sim.GW and ball.y < Sim.GH: ball.netSide = s
		if ball.netSide == s and xs < Sim.L - 1: ball.netSide = 0
		if ball.netSide != s: continue
		for P in N.panels:
			var n: Vector3 = P.normal; var ref: Vector3 = P.ref; var d: float = (b - ref).dot(n); var pen: float = d + Sim.BR
			if pen <= 0: continue
			var hit := false; var R := 1.15; var vn: float = Vector3(ball.vx, ball.vy, ball.vz).dot(n)
			var base: PackedVector3Array = P.base; var disp: PackedVector3Array = P.disp; var vel: PackedVector3Array = P.vel
			for k in base.size():
				if P.pin[k]: continue
				var dv := base[k] - b; var along := dv.dot(n); var q := dv - n * along; var r := q.length()
				if r > R: continue
				var f := pow(1 - (r / R) * (r / R), 1.5); var tgt: float = minf(NET_STRETCH, pen) * f; var cur := disp[k].dot(n)
				if cur < tgt:
					disp[k] += n * (tgt - cur); vel[k] = n * (maxf(0, vn) * f * .6); hit = true
			P.disp = disp; P.vel = vel
			if hit: P.act = 2.5
			if vn > 0:
				var kk := minf(1, (3 + pen * 14) * dt); ball.vx -= n.x * vn * kk; ball.vy -= n.y * vn * kk; ball.vz -= n.z * vn * kk
			if pen > NET_STRETCH:
				var back: float = pen - NET_STRETCH; ball.x -= n.x * back; ball.y -= n.y * back; ball.z -= n.z * back
				var v2: float = Vector3(ball.vx, ball.vy, ball.vz).dot(n)
				if v2 > 0: ball.vx -= n.x * v2 * 1.25; ball.vy -= n.y * v2 * 1.25; ball.vz -= n.z * v2 * 1.25
			b = Vector3(ball.x, ball.y, ball.z)

func step(dt: float) -> void:
	dt = minf(dt, .033)
	_t += dt
	for i in resplandores.size():
		var g: MeshInstance3D = resplandores[i]; var k := 0.85 + 0.15 * sin(_t * 17.0 + i * 2.1) + 0.08 * sin(_t * 31.0 + i)
		g.scale = Vector3.ONE * k
	for N in nets:
		for P in N.panels:
			if P.act <= 0: continue
			P.act -= dt; var nu: int = P.nu; var W := nu + 1; var K := 55.0; var C := 7.0; var KN := 140.0
			var disp: PackedVector3Array = P.disp; var vel: PackedVector3Array = P.vel
			for j in range(1, P.nv):
				for i in range(1, nu):
					var k := j * W + i
					if P.pin[k]: continue
					var lap := (disp[k - 1] + disp[k + 1] + disp[k - W] + disp[k + W]) / 4.0 - disp[k]
					vel[k] += (-K * disp[k] - C * vel[k] + KN * lap) * dt; disp[k] += vel[k] * dt
			P.disp = disp; P.vel = vel; _commit(P)

# durante la pausa del gol el balón sigue su camino dentro de la red
func ball_in_net(dt: float) -> void:
	var ball = sim.ball
	if ball.owner or ball.gk or absf(ball.x) < Sim.L: return
	ball.vy -= Sim.GRAV * dt; ball.x += ball.vx * dt; ball.y += ball.vy * dt; ball.z += ball.vz * dt
	if ball.y < Sim.BR:
		ball.y = Sim.BR; ball.vy = -ball.vy * .35 if absf(ball.vy) > 2 else 0.0
		ball.vx *= maxf(0, 1 - 2.2 * dt); ball.vz *= maxf(0, 1 - 2.2 * dt)
	collide(dt)

# v369: portería con la madera de las gradas de Tripo (arenas/madera.png): vigas de orilla gastada, un poco chuecas, sin brillo
func _madera(ar: Node, O: Dictionary) -> void:   # O.viga = otra textura (piedra), O.sat, O.luz, O.tinta, O.fuego = flamas en los postes
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/pieza.gdshader"); var P: Dictionary = ar.prof
	m.set_shader_parameter("tex", load(O.get("viga", "res://arenas/madera.png"))); m.set_shader_parameter("verde_k", 0.0); m.set_shader_parameter("sat_t", O.get("sat", 0.66)); m.set_shader_parameter("luz_t", O.get("luz", 0.92)); m.set_shader_parameter("tinta", Color(O.get("tinta", "#ffffff")))
	if O.has("viga"): m.set_shader_parameter("rebote_k", 0.7)
	m.set_shader_parameter("hs", ar._c(P.hs)); m.set_shader_parameter("hg", ar._c(P.hg)); m.set_shader_parameter("hi", P.hem_i); m.set_shader_parameter("sc", ar._c(P.sc)); m.set_shader_parameter("si", P.sun_i)
	var H := Sim.GH; var W := Sim.GW; var T: float = O.get("grueso", .56)
	for s in [-1, 1]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var x: float = s * (Sim.L + .30); var xb: float = s * (Sim.L + NET_D); var k := 0
		for z in [-1, 1]:
			var zz: float = z * (W + .30)
			_tabla(st, Vector3(x, -.15, zz), Vector3(x, H + .34, zz), T, T, k); _tabla(st, Vector3(xb, -.1, z * W), Vector3(xb, NET_HB + .12, z * W), .36, .36, k + 1); _tabla(st, Vector3(x, H - .22, z * (W + .02)), Vector3(xb, NET_HB, z * W), .30, .34, k + 2); _tabla(st, Vector3(x, .12, z * W), Vector3(xb, .12, z * W), .24, .24, k + 3); k += 4
		_tabla(st, Vector3(x, H - .22, -W - .95), Vector3(x, H - .22, W + .95), T * .92, T, k); _tabla(st, Vector3(xb, NET_HB, -W - .35), Vector3(xb, NET_HB, W + .35), .32, .34, k + 1); _tabla(st, Vector3(xb, .12, -W), Vector3(xb, .12, W), .24, .24, k + 2)
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; add_child(mi)
		if O.get("fuego", false):
			for z in [-1, 1]: var q := Vector3(x, H + .30, z * (W + .30)); antorchas.append(q); _antorcha(q, m)
func _tabla(st: SurfaceTool, a: Vector3, b: Vector3, g: float, h: float, k: int) -> void:   # viga de a a b: grueso g, alto h, cantos redondeados
	var d := (b - a); var L := d.length(); d /= L; var ex := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.BACK).normalized(); var ey := ex.cross(d).normalized(); var n := maxi(4, int(L / .45)); var bi := .20
	var S := [[-1.0, -1 + bi], [-1.0, 1 - bi], [-1 + bi, 1.0], [1 - bi, 1.0], [1.0, 1 - bi], [1.0, -1 + bi], [1 - bi, -1.0], [-1 + bi, -1.0]]; var ns := FastNoiseLite.new(); ns.seed = 40 + k; ns.frequency = .55
	var pt := func(i: int, j: int) -> Vector3:
		var t := float(i) / n; var q: Array = S[j % 8]; var e := 1.0 + .10 * ns.get_noise_2d(t * L * 1.6, (j % 8) * 7.0) - (.10 if i == 0 or i == n else 0.0); var c := a + d * L * t + ex * ns.get_noise_2d(t * L * .7, 90.0) * .05 + ey * ns.get_noise_2d(t * L * .7, 130.0) * .05
		return c + ex * float(q[0]) * g * .5 * e + ey * float(q[1]) * h * .5 * e
	for j in 8:
		var cara := j / 2; var chaf := j % 2 == 1; var q0: Array = S[j]; var q1: Array = S[(j + 1) % 8]; var nn := (ex * (float(q0[0]) + float(q1[0])) + ey * (float(q0[1]) + float(q1[1]))).normalized(); var ba := ((cara + k) % 4) * .25; var v0 := ba + (.215 if chaf else .03); var v1 := ba + (.24 if chaf else .215)
		for i in n:
			var u0 := (float(i) / n * L) / 5.2 + k * .23; var u1 := (float(i + 1) / n * L) / 5.2 + k * .23
			for v in [[i, j, u0, v0], [i + 1, j, u1, v0], [i + 1, j + 1, u1, v1], [i, j, u0, v0], [i + 1, j + 1, u1, v1], [i, j + 1, u0, v1]]: st.set_normal(nn); st.set_uv(Vector2(v[2], v[3])); st.add_vertex(pt.call(v[0], v[1]))
	for e in [0, n]:
		var c := Vector3.ZERO
		for j in 8: c += pt.call(e, j) / 8.0
		for j in 8:
			for v in [[c, Vector2(.02 + k * .23, .10)], [pt.call(e, j), Vector2(.0 + k * .23 + .008 * j, .05)], [pt.call(e, j + 1), Vector2(.008 * (j + 1) + k * .23, .05)]]: st.set_normal(d if e == n else -d); st.set_uv(v[1]); st.add_vertex(v[0])
