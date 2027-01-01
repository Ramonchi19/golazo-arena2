class_name SuperRoca
extends SuperRayo
# v403: súper tiro de los pesados. La cancha se parte: losas que tiemblan al cargar, se levantan a los lados de la zanja de lava, y al llegar revientan y caen.
const BRASA := Vector3(1.0, .42, .09); const NSL := 26
static var ML := []
var mlo: ShaderMaterial; var bm := []; var bl := []; var bi := 0; var aros_c := []; var prox_l := 0.0; var k_ant := 0.0
func prepara() -> void:
	super.prepara()
	if ML.is_empty():
		var g: Node = load("res://vfx/losas.glb").instantiate(); var D := {}
		for q in g.find_children("*", "MeshInstance3D", true, false): D[String(q.name)] = q.mesh
		for k in ["losa0", "losa1", "losa2", "losa3", "losa4", "losa5", "roca0", "roca1", "roca2"]: ML.append(D[k])
		g.free()
	mlo = pv._shm("losa"); mlo.set_shader_parameter("tierra", tierra); mlo.set_shader_parameter("pasto", pasto); mlo.set_shader_parameter("sol", sol)
	for me in ML:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = NSL; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mlo; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; mi.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52)); add_child(mi); bm.append(mm); bl.append([])
		for i in NSL: mm.set_instance_color(i, Color.WHITE); mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); bl[-1].append(null)
func _equipo(_t: int) -> void:
	hal = BRASA; ray = BRASA; mrr.set_shader_parameter("halo", hal); mv_.set_shader_parameter("tinte", Vector3(1.0, .52, .20)); mh.set_shader_parameter("col", Vector3(1.0, .46, .10)); mn.set_shader_parameter("col", Vector3(1.0, .93, .74))
func _arco(_a: Vector3, _v: float, _g := 1.0, _q = null, _d = null) -> void: pass
func _jiron(_p: Vector3, _v: Vector3, _a: float, _b: float, _c: float, _f := 1.0, _bl := 1.0) -> void: pass
func _pone(k: int, q: Dictionary) -> void: bl[k][bi % NSL] = q; bi += 1
func _libre(p: Vector3) -> bool: return absf(p.z) < Sim.HW - .2 and (absf(p.x) < Sim.L - .25 or (absf(p.x) < Sim.L + 1.3 and absf(p.z) < Sim.GW - .6))
# losa parada: sale de golpe del suelo, se pasa tantito, se queda inclinada y al final vuelve a su lugar. fuera = hacia dónde se recuesta
func _parada(p: Vector3, fuera: Vector3, ang: float, tam: float, vida: float, calor := 1.0, esp := 0.0) -> void:
	if not _libre(p): return
	var f := Vector3(fuera.x, 0, fuera.z).normalized(); _pone(randi() % 6, {"m": 1, "p": Vector3(p.x, 0, p.z), "e": f.cross(Vector3.UP).normalized(), "a": ang, "g": atan2(f.x, f.z) + PI / 2 + rnd(-.5, .5), "s": tam, "t": -esp, "vi": vida * rnd(.85, 1.1), "c": calor, "z": randf(), "f": f, "q": false})
func _suelta(p: Vector3, v: Vector3, tam: float, piedra := false, vida := 4.5, calor := .7) -> void:
	_pone(randi() % 3 + 6 if piedra else randi() % 6, {"m": 2, "p": p, "v": v, "w": Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized() * rnd(3.0, 10.0), "b": Basis.from_euler(Vector3(rnd(-.5, .5), rnd(0, TAU), rnd(-.5, .5))), "s": tam, "t": 0.0, "vi": vida * rnd(.8, 1.2), "c": calor, "z": randf(), "q": false})
func _mueve_losas(dt: float) -> void:
	for k in bm.size():
		var mm: MultiMesh = bm[k]
		for i in NSL:
			var q = bl[k][i]
			if q == null: continue
			q.t += dt; var t: float = q.t
			if t < 0.0: continue
			if t >= q.vi: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); bl[k][i] = null; continue
			var ca: float = q.c * clampf(1.0 - t / 1.9, 0.0, 1.0); var T: Transform3D
			if q.m == 1:
				if q.q and ca <= 0.0 and t < q.vi - 1.3: continue
				q.q = ca <= 0.0
				var s := 1.0 - pow(1.0 - clampf(t / .13, 0.0, 1.0), 3.0); var reb := exp(-t * 9.0) * sin(t * 26.0) * .22; var ba := smoothstep(q.vi - 1.2, q.vi, t); var a: float = q.a * (s + reb) * (1.0 - ba)
				T = Transform3D(Basis(q.e, -a) * Basis(Vector3.UP, q.g).scaled(Vector3.ONE * float(q.s)), (q.p as Vector3) + (q.f as Vector3) * .10 * s + Vector3(0, lerpf(-.45, sin(a) * .50 * q.s + .06, s) - ba * .55 * q.s, 0))
			elif q.m == 3:   # tiembla alrededor del pie mientras carga
				var s3: float = smoothstep(0.0, .16, t) * car; var tr := Vector3(sin(t * 71.0 + q.z * 9), sin(t * 63.0 + q.z * 20), cos(t * 67.0)) * .035 * car
				if on or car <= .01: bl[k][i] = null; mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
				T = Transform3D(Basis(q.e, -q.a * s3 + tr.x) * Basis(Vector3.UP, q.g).scaled(Vector3.ONE * float(q.s)), (q.p as Vector3) + tr + Vector3(0, lerpf(-.38, q.h, s3), 0)); ca = car * .9
			else:
				if not q.q:
					var v: Vector3 = q.v; var p: Vector3 = q.p; v.y -= 24.0 * dt; p += v * dt; q.b = (q.b as Basis).rotated((q.w as Vector3).normalized(), (q.w as Vector3).length() * dt).orthonormalized(); var pi_: float = q.s * .17
					if absf(p.x) > Sim.L - .3 and absf(p.z) > Sim.GW - .4: p.x = signf(p.x) * (Sim.L - .3); v.x *= -.25
					if absf(p.x) > Sim.L + 1.5: p.x = signf(p.x) * (Sim.L + 1.5); v.x *= -.2
					if p.y < pi_ and v.y < 0:
						p.y = pi_
						if v.y < -7.0 and randf() < .5: pedazos([_ped(p, Vector3(rnd(-2, 2), rnd(2, 4), rnd(-2, 2)), rnd(.12, .24), 0.0)], 2.5)
						v = Vector3(v.x * .45, -v.y * .20, v.z * .45); q.w *= .32; if absf(v.y) < .9: q.q = true; q.qt = t
					q.p = p; q.v = v
				elif ca <= 0.0 and t < q.vi - 1.0: continue
				var fin := smoothstep(q.vi - 1.0, q.vi, t); T = Transform3D((q.b as Basis).scaled(Vector3.ONE * float(q.s)), (q.p as Vector3) - Vector3(0, fin * .55 * q.s, 0))
			mm.set_instance_transform(i, T); mm.set_instance_custom_data(i, Color(ca, q.z, 0, 0))
func carga(p, b, k: float) -> void:
	super.carga(p, b, k); var g := Vector3(p.x, 0, p.z)
	if k < k_ant or k_ant <= 0.0: k_ant = 0.0
	if k_ant == 0.0:
		for i in 8: var a := TAU * i / 8 + rnd(-.25, .25); var f := Vector3(cos(a), 0, sin(a)); _pone(randi() % 6, {"m": 3, "p": g + f * rnd(1.45, 2.05), "e": f.cross(Vector3.UP).normalized(), "a": rnd(.35, .75), "g": a + rnd(-.5, .5), "s": rnd(1.15, 1.65), "t": -rnd(0, .10), "vi": 1.2, "c": 1.0, "z": randf(), "q": false, "h": rnd(.05, .20)})
		for i in 9: var a := rnd(0, TAU); _pone(randi() % 3 + 6, {"m": 3, "p": g + Vector3(cos(a), 0, sin(a)) * rnd(.9, 2.4), "e": Vector3(1, 0, 0), "a": rnd(-1, 1), "g": rnd(0, TAU), "s": rnd(.24, .55), "t": -rnd(0, .12), "vi": 1.2, "c": .6, "z": randf(), "q": false, "h": rnd(.5, 1.9)})   # piedras que flotan
		_raiz(g, 5.6, rnd(0, TAU), .9, 1.5); _raiz(g, 4.2, rnd(0, TAU), .8, 1.5)
	k_ant = k
func nace(x: float, z: float, dx: float, dz: float) -> void:
	if not cola: prepara()
	_equipo(0); var l := maxf(.01, sqrt(dx * dx + dz * dz)); dir = Vector3(dx / l, 0, dz / l); o = Vector3(x, 0, z); ult = o; rec = 0.0; on = true; op = 0.0; car = 0.0; k_ant = 0.0; prox_aro = 2.6; prox_luz = 0.0; prox_l = .8
	S = _surco(); S.punto(Vector2(x, z) - Vector2(dir.x, dir.z) * .9, .5, .5); var P := o + Vector3(0, .5, 0); bano = .40; osc = maxf(osc, .55); foco = P
	pv.destello(P, 9.0, .17, Color(1.0, .84, .55), 1.7); pv.luz_piso(P, 13.0, .45, Color(1.0, .55, .20), .75); pv.chispazos(P, 24, 8.0, 20.0, Color(1.0, .55, .16), .5, -dir * .5)
	for i in 7: var d := (-dir).rotated(Vector3.UP, lerpf(-2.1, 2.1, i / 6.0) + rnd(-.15, .15)); _parada(o + d * rnd(1.5, 2.0), d, rnd(.70, 1.10), rnd(1.35, 1.95), 7.0, 1.0, rnd(0, .04))
	for i in 11: var d := (-dir).rotated(Vector3.UP, rnd(-1.5, 1.5)); _suelta(o + d * rnd(.5, 1.2) + Vector3(0, .4, 0), d * rnd(2.5, 7.5) + Vector3(0, rnd(6.0, 12.5), 0), rnd(.65, 1.35), i % 3 == 0)
	_raiz(o, 6.6, atan2(-dir.x, -dir.z), 1.0, 1.4)
func para() -> void: on = false; S = null
func tick(b, dt: float) -> void:
	super.tick(b, dt)
	if not cola: return
	var ve := op > .01; cola.visible = ve
	if ve:   # el cometa de siempre
		if on: cola.position = Vector3(b.x, maxf(b.y, .4), b.z); cola.basis = Basis.looking_at(dir, Vector3.UP)
		cola.scale = Vector3(op, op, clampf(rec / 5.5, .22, 1.0) * (1.0 if on else op)); var tt: float = pv.T
		for m in [mf, ma]: m.set_shader_parameter("t", tt); m.set_shader_parameter("fuerza", op)
		mcas.set_shader_parameter("k", op * (.8 + .2 * sin(tt * 60.0))); halo.scale *= .72; nuc.scale *= .66
	else: halo.scale *= .7; nuc.scale *= .55
	_mueve_losas(dt)
func _vuela(b, P: Vector3, v: Vector3, dt: float) -> void:
	var q := Vector3(b.x, 0, b.z); var paso := q.distance_to(ult)
	if paso > 6.0: para(); return
	var alto := clampf(1.0 - maxf(0.0, float(b.y) - 1.9) / 1.6, .12, 1.0); var lat := Vector3(-dir.z, 0, dir.x)
	while paso >= .42:
		ult = ult.move_toward(q, .42); rec += .42; paso -= .42; prox_l -= .42; var gr := clampf(rec / 2.2, .35, 1.0); S.punto(Vector2(ult.x, ult.z), 1.02 * gr, alto * gr)
		if prox_l <= 0.0:   # la cancha se parte: una losa de cada lado, ninguna igual
			prox_l = rnd(1.15, 1.65)
			for sg in [1.0, -1.0]:
				if randf() < .88: _parada(ult + lat * sg * rnd(1.25, 1.65) + dir * rnd(-.3, .3), lat * sg - dir * rnd(.0, .55), rnd(.60, 1.15) * (.5 + .5 * alto), (rnd(1.30, 1.95) if randf() < .55 else rnd(.85, 1.2)) * (.6 + .4 * alto), 7.5, 1.0, rnd(0, .03))
			if randf() < .75: var s2 := 1.0 if randf() < .5 else -1.0; _suelta(ult + lat * s2 * .9 + Vector3(0, .4, 0), lat * s2 * rnd(2.0, 6.5) + dir * rnd(0, 8) + Vector3(0, rnd(5.0, 10.5), 0), rnd(.45, 1.05), randf() < .45)
		if randf() < .45: var s3 := 1.0 if randf() < .5 else -1.0; pedazos([_ped(ult + lat * s3 * .8 + Vector3(0, .2, 0), lat * s3 * rnd(2, 6) + dir * rnd(0, 6) + Vector3(0, rnd(3, 8), 0), rnd(.16, .34), .8)], 4.0)
	prox_luz -= dt
	if prox_luz <= 0: prox_luz = .08; pv.luz_piso(P, 7.5, .26, Color(1.0, .50, .16), .42); pv.chispazos(P - dir * .6, 4, 3.0, 10.0, Color(1.0, .5, .14), .4, -dir * .4)
# a un rival: el suelo le revienta debajo
func revienta(u) -> void:
	var p := Vector3(u.x, 0, u.z); var lat := Vector3(-dir.z, 0, dir.x)
	for i in 5: var d := dir.rotated(Vector3.UP, rnd(-2.0, 2.0)); _suelta(p + d * .5 + Vector3(0, .3, 0), d * rnd(2, 6) + Vector3(0, rnd(5, 10), 0), rnd(.55, 1.15), i % 3 == 0)
	for sg in [1.0, -1.0]: _parada(p + lat * sg * 1.5, lat * sg, rnd(.9, 1.2), rnd(1.5, 1.9), 6.5)
func golpe(P: Vector3, fz := 1.0) -> void:
	if not cola: return
	var g := Vector3(P.x, 0, P.z); var F = S; para(); op = 0.0; bano = maxf(bano, .34 * fz); foco = P; halo.position = P; nuc.position = P
	pv.destello(P, 11.5 * fz, .18, Color(1.0, .86, .58), 1.9); pv.luz_piso(g, 19.0 * fz, .5, Color(1.0, .60, .24), .85); pv.chispazos(P, int(40 * fz), 9.0, 26.0, Color(1.0, .60, .18), .55, dir); pv.brasas(P, dir * .9, int(14 * fz))
	var fin := Vector2(g.x, g.z) + Vector2(dir.x, dir.z) * .25
	if F != null and F.pts.size() > 2 and fin.distance_to(F.pts[-1][0]) < 4.0:
		var p0: Vector2 = F.pts[-1][0]; var np := maxi(2, int(p0.distance_to(fin) / .42)); F.fin_ancho = true
		for i in np: F.punto(p0.lerp(fin, float(i + 1) / np), lerpf(1.02, 1.6, float(i + 1) / np), lerpf(F.pts[-1][2], 1.15, .5))
	for i in 9: var a := lerpf(-2.35, 2.35, i / 8.0) + rnd(-.12, .12); var d := dir.rotated(Vector3.UP, a); var fr := absf(a) / 2.35; _parada(g + d * rnd(2.0, 2.7) * fz, d, rnd(.80, 1.20), lerpf(2.5, 1.15, fr) * rnd(.85, 1.15) * fz, 6.5, 1.0, fr * .05)   # corona de losas: altas del lado de la portería, bajitas enfrente para no tapar
	for i in int(17 * fz): var d := dir.rotated(Vector3.UP, rnd(-1.5, 1.5)); _suelta(g + d * rnd(.3, 1.4) + Vector3(0, rnd(.3, .9), 0), d * rnd(2.0, 8.5) + Vector3(0, rnd(6.0, 14.0), 0), rnd(.50, 1.50) * fz, i % 3 == 0, 5.0, 1.0)
	_raiz(g, 7.5 * fz, atan2(-dir.x, -dir.z), 1.0, 1.4)
	if pv.mv and pv.mv.nets and absf(P.x) > Sim.L - 9.0: pv.mv.nets.sacudir(1 if P.x > 0 else -1, 1.5 * fz)
