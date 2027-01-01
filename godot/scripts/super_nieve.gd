class_name SuperNieve
extends SuperArena
# v402: súper tiro del Yeti. El balón junta nieve y rueda creciendo; atropella y entierra a quien se cruza; al llegar se desbarata en sus propios trozos, que caen y se derriten.
const FRIO := Vector3(.40, .74, 1.0); const RMAX := 1.18; const AZUL := Color(1.02, 1.10, 1.20)
const PFN := [[-1.55, 0, 0, 0, 0.0], [-1.28, .10, 0, 0, .75], [-1.05, .30, 0, 0, 1.0], [-.80, .20, .30, 0, 1.0], [-.45, .05, .8, 0, 1.0], [0, .035, 1, 0, 1.0], [.45, .05, .8, 0, 1.0], [.80, .20, .30, 0, 1.0], [1.05, .30, 0, 0, 1.0], [1.28, .10, 0, 0, .75], [1.55, 0, 0, 0, 0.0]]
static var MZ := {}   # mallas por nombre: bola, parteNN, hieloN, trozoN, monton
static var LUG := {}   # dónde va cada parte dentro de la bola
var mni: ShaderMaterial; var bola: MeshInstance3D; var rb := 0.0; var giro := Basis(); var _ocu := false; var nq_ := -1; var tier := []
const NS := 26; var sm := []; var su := []; var sl := 0     # trozos sueltos: 6 mallas, un banco
const NT := 2; var juegos := []; var jn := 0      # bolas partidas (dos, por si tira seguido)
func prepara() -> void:
	arena_c = AZUL; rango_g = Vector2(.92, .20); super.prepara(); ms = null
	if MZ.is_empty():
		var g: Node = load("res://vfx/nieve.glb").instantiate()
		for q in g.find_children("*", "MeshInstance3D", true, false): MZ[String(q.name)] = q.mesh; LUG[String(q.name)] = q.position
		g.free()
	mni = pv._shm("nieve"); mni.set_shader_parameter("sol", sol); bola = _mi(MZ.bola, mni, self); bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; bola.visible = false
	if arena and String(arena.E.get("id", "")) == "tundra" or OS.get_environment("ARENA") == "tundra": mni.set_shader_parameter("nieve", Vector3(.80, .91, 1.0)); mni.set_shader_parameter("sombra", Vector3(.30, .52, .84)); mni.set_shader_parameter("hielo", Vector3(.24, .62, .96))   # en lo blanco, más azul
	mrr.shader = load("res://shaders/escarcha.gdshader"); mrr.set_shader_parameter("map", load("res://vfx/raices_rayo.png")); mrr.set_shader_parameter("tapa", Vector2(Sim.L, Sim.HW)); mrr.set_shader_parameter("halo", FRIO)
	for nm in ["trozo0", "trozo1", "trozo2", "hielo0", "hielo1", "hielo2"]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = MZ[nm]; mm.instance_count = NS; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mni; mi.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52)); add_child(mi); sm.append(mm); su.append([])
		for i in NS: mm.set_instance_color(i, Color.WHITE); mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); su[-1].append(null)
	for j in NT:
		var L := []
		for nm in MZ:
			if String(nm).begins_with("parte"): var q := _mi(MZ[nm], mni, self); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; q.visible = false; var bx: AABB = MZ[nm].get_aabb(); L.append({"n": q, "c": LUG[nm], "h": minf(bx.size.x, minf(bx.size.y, bx.size.z)) * .42, "on": false})
		juegos.append(L)
func _equipo(_t: int) -> void:
	hal = FRIO; ray = FRIO; mr_.set_shader_parameter("col", ray); mv_.set_shader_parameter("tinte", Vector3(.62, .84, 1.0)); mh.set_shader_parameter("col", hal)
func _arco(_a: Vector3, _v: float, _g := 1.0, _q = null, _d = null) -> void: pass
func _jiron(_p: Vector3, _v: Vector3, _a: float, _b: float, _c: float, _f := 1.0, _bl := 1.0) -> void: pass
func _vendas(_P: Vector3, _dt: float) -> void: vmesh.clear_surfaces()
func _ver_balon(si: bool) -> void: super._ver_balon(si)
# ---------- trozos sueltos ----------
# [lugar, velocidad, eje de giro, base, tamaño, nace, vida, quieto, destino (o null)]
func _trozo(p: Vector3, v: Vector3, tam: float, hielo_ := false, vida := 3.2, a = null) -> void:
	var k := randi() % 3 + (3 if hielo_ else 0); su[k][sl % NS] = [p, v, Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized() * rnd(4, 13), Basis.from_euler(Vector3(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU))), tam, pv.T, vida * rnd(.8, 1.2), false, a]; sl += 1
func _mueve_trozos(dt: float) -> void:
	for k in 6:
		var mm: MultiMesh = sm[k]
		for i in NS:
			var q = su[k][i]
			if q == null: continue
			var t: float = pv.T - q[5]; var fin := clampf((q[6] - t) / .9, 0.0, 1.0)
			if q[8] != null:   # vuela hacia el balón y se le pega
				q[0] = (q[0] as Vector3).lerp(q[8], minf(1.0, dt * 11.0)); fin = clampf((q[6] - t) / .08, 0.0, 1.0)
				if (q[0] as Vector3).distance_to(q[8]) < .25: fin = 0.0
			elif not q[7]:
				var v: Vector3 = q[1]; var p: Vector3 = q[0]; v.y -= 25.0 * dt; p += v * dt; var w: Vector3 = q[2]; q[3] = (q[3] as Basis).rotated(w.normalized(), w.length() * dt); var pi_: float = q[4] * .30
				if p.y < pi_ and v.y < 0: p.y = pi_; v = Vector3(v.x * .45, -v.y * .22, v.z * .45); q[2] = w * .4; if absf(v.y) < .9: q[7] = true
				q[0] = p; q[1] = v
			elif fin >= 1.0 and q.size() > 9: continue
			elif fin >= 1.0: q.append(true)
			if fin <= 0.0: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); su[k][i] = null; continue
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, .25 + .75 * fin, 1)) * (q[3] as Basis).scaled(Vector3.ONE * float(q[4]) * (.35 + .65 * fin)), q[0] - Vector3(0, (1.0 - fin) * q[4] * .25, 0)))
func carga(p, b, k: float) -> void:
	super.carga(p, b, k)
	for i in 2: var a := rnd(0, TAU); var d := Vector3(cos(a), 0, sin(a)); _trozo(cp + d * rnd(1.9, 3.3) + Vector3(0, rnd(-.35, .9), 0), Vector3(), rnd(.20, .50), randf() < .3, .34, cp)
	if nq_ < int(k * 7.0) or k < .1: nq_ = int(k * 7.0) if k >= .1 else -1; if k >= .1: _raiz(Vector3(cp.x, 0, cp.z), rnd(4.6, 6.4), rnd(0, TAU), 1.0, 1.1); _granos(Vector3(cp.x, .1, cp.z), 16, Vector3(0, 1, 0), 2.0, 6.0, .7, .8, .07, 1.5)
func nace(x: float, z: float, dx: float, dz: float) -> void:
	if not cola: prepara()
	_equipo(0); var l := maxf(.01, sqrt(dx * dx + dz * dz)); dir = Vector3(dx / l, 0, dz / l); o = Vector3(x, 0, z); ult = o; rec = 0.0; on = true; op = 0.0; car = 0.0; bajo = false; prox_s = .6; prox_q = .5; rb = .52
	var P := o + Vector3(0, .5, 0); bano = .44; osc = maxf(osc, .5); foco = P; S = _camino(); S.punto(Vector2(x, z), .4, .3)
	pv.destello(P, 6.5, .14, _col(FRIO.lerp(Vector3.ONE, .5)), 1.3); _corona(o, 2.6, .5, 1.9, .55, Vector2(-dir.x, -dir.z) * .4); _granos(P, 90, Vector3(0, 1, 0) - dir * .5, 5.0, 14.0, .8, 1.2, .08)
	for i in 3: _raiz(o + Vector3(rnd(-.4, .4), 0, rnd(-.4, .4)), rnd(4.0, 5.4), rnd(0, TAU), 1.0, 2.4)
	for i in 12: var d := (-dir).rotated(Vector3.UP, rnd(-1.5, 1.5)); _trozo(o + d * .5 + Vector3(0, .3, 0), d * rnd(2.5, 7.5) + Vector3(0, rnd(4.0, 10.0), 0), rnd(.20, .52), i % 3 == 0)
func _camino() -> Surco:
	var mt := pv._shm("camino_nieve") as ShaderMaterial; mt.set_shader_parameter("sol", sol)
	if mni.get_shader_parameter("nieve") is Vector3: for q in ["nieve", "sombra"]: mt.set_shader_parameter(q, mni.get_shader_parameter(q))
	var s := Surco.new(); s.pf = PFN; s.asp = .22; s.sd = randf() * 90.0; s.m = mt; s.mo = pv._shm("hollin"); s.mo.set_shader_parameter("vida", .01); var caja := Node3D.new(); add_child(caja)
	var tramo := func(): s.nodo = _mi(ArrayMesh.new(), mt, caja); s.hol = _mi(ArrayMesh.new(), s.mo, caja); s.hol.visible = false; s.nodo.custom_aabb = AABB(Vector3(-40, -1, -25), Vector3(80, 4, 50)); s.hol.custom_aabb = s.nodo.custom_aabb
	tramo.call()
	pv.fxfn(func(e, _dt):
		s.t = e.t; mt.set_shader_parameter("ahora", e.t)
		if s.sucio:
			if s.pts.size() > 12: s.cerrado = true; s.malla(); s.cerrado = false; s.pts = s.pts.slice(s.pts.size() - 2); s.sigue = true; tramo.call()
			s.malla()
		return e.t - s.ult < 8.0
	, caja)
	return s
func para() -> void:
	if on and bola and bola.visible: _rompe(bola.position, dir * 5.0, .8)
	on = false; S = null
func tick(b, dt: float) -> void:
	super.tick(b, dt)
	if not cola: return
	mv_.set_shader_parameter("oscuro", osc * .55); var cg := car if not on else 0.0; nuc.visible = false; halo.visible = false
	if on: rb = lerpf(.52, RMAX, smoothstep(0.0, 20.0, rec)); bola.position = Vector3(b.x, maxf(b.y, rb * .90), b.z); bola.basis = giro.scaled(Vector3.ONE * rb); bola.visible = true
	elif cg > .02: bola.visible = true; giro = giro.rotated(Vector3.UP, dt * 7.0); bola.position = cp; bola.basis = giro.scaled(Vector3.ONE * lerpf(.16, .52, cg))
	else: bola.visible = false
	if on or cg > .25: _ver_balon(false); _ocu = true
	elif _ocu: _ver_balon(true); _ocu = false
	_mueve_trozos(dt); _mueve_partes(dt); _mueve_tier(dt)
func _vuela(b, P: Vector3, _v: Vector3, dt: float) -> void:
	var q := Vector3(b.x, 0, b.z); var paso := q.distance_to(ult)
	if paso > 6.0: para(); return
	var lat := Vector3(-dir.z, 0, dir.x); giro = giro.rotated(Vector3.UP.cross(dir).normalized(), minf(paso / rb, .85)).orthonormalized()
	while paso >= .42:
		ult = ult.move_toward(q, .42); rec += .42; paso -= .42; prox_s -= .42; prox_q -= .42; var bajo_ := clampf(1.0 - maxf(0.0, float(b.y) - 1.7) / 1.5, .15, 1.0)
		if S: S.punto(Vector2(ult.x, ult.z), lerpf(.42, .98, smoothstep(0.0, 20.0, rec)), bajo_)
		if prox_s <= 0.0:   # va soltando nieve y pedazos por los lados
			prox_s = .85; var sg := 1.0 if randf() < .5 else -1.0; _trozo(ult + lat * sg * rb * .8 + Vector3(0, rb * rnd(.3, 1.2), 0), lat * sg * rnd(2.0, 6.0) + dir * rnd(2, 12) + Vector3(0, rnd(2.5, 7.0), 0), rnd(.20, .50), randf() < .35)
			_granos(ult + Vector3(0, rb * .6, 0), 26, Vector3(0, .8, 0) + lat * sg * .5 - dir * .3, 3.0, 9.0, .7, .9, .08, rb * .7)
		if prox_q <= 0.0: prox_q = 2.3; _raiz(ult + lat * rnd(-.3, .3), rnd(3.0, 4.4), rnd(0, TAU), .8, 2.0)
# ---------- la bola se desbarata: los mismos trozos que venían rodando se separan, caen y se quedan ----------
func _rompe(P: Vector3, v0: Vector3, fz: float) -> void:
	var L: Array = juegos[jn]; jn = (jn + 1) % NT
	for m in L:
		var c: Vector3 = giro * (m.c as Vector3) * rb; var fu := c.normalized(); m.on = true; m.p = P + c; m.b = giro; m.s = rb; m.t = 0.0; m.q = false; m.vi = rnd(3.6, 5.2); m.asi = 0.0
		m.v = v0 * rnd(.5, 1.15) + fu * rnd(1.5, 4.6) * fz + Vector3(0, rnd(.3, 2.6) + maxf(fu.y, 0) * 1.8, 0); m.w = Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized() * rnd(1.5, 6.5); m.n.visible = true
	bola.visible = false
func _mueve_partes(dt: float) -> void:
	for L in juegos: for m in L:
		if not m.on: continue
		m.t += dt
		if not m.q:
			m.v.y -= 21.0 * dt; m.p += m.v * dt; m.b = (m.b as Basis).rotated((m.w as Vector3).normalized(), (m.w as Vector3).length() * dt).orthonormalized()
			var gx := Sim.L - .35 if absf(m.p.z) > Sim.GW - .3 else Sim.L + 1.5
			if absf(m.p.x) > gx: m.p.x = signf(m.p.x) * gx; m.v.x *= -.25
			var pi_: float = m.h * m.s
			if m.p.y < pi_ and m.v.y < 0:
				m.p.y = pi_
				if m.v.y < -5.0: _granos(m.p - Vector3(0, pi_ * .5, 0), 9, Vector3(0, .7, 0), 1.5, 4.5, .9, .6, .07, .3)   # al caer suelta tantita nieve
				m.v = Vector3(m.v.x * .42, -m.v.y * .16, m.v.z * .42); m.w *= .35
				if absf(m.v.y) < .7: m.q = true
		var fin := clampf((m.vi - m.t) / 1.5, 0.0, 1.0)
		if fin <= 0.0: m.on = false; m.n.visible = false; continue
		if m.q and fin >= 1.0 and m.asi > 0.0: continue
		if m.q: m.asi = 1.0
		m.n.position = m.p - Vector3(0, (1.0 - fin) * m.h * m.s * .8, 0); m.n.basis = Basis.from_scale(Vector3(1, .2 + .8 * fin, 1)) * (m.b as Basis).scaled(Vector3.ONE * m.s * (.45 + .55 * fin))
# ---------- el rival queda medio enterrado; al pararse se sacude la nieve ----------
func entierra(u) -> void:
	var n := _mi(MZ.monton, mni, self); n.rotation.y = rnd(0, TAU); n.scale = Vector3.ONE * .01; tier.append({"n": n, "u": u, "t": 0.0, "f": 0.0, "k": u.tumN}); var p := Vector3(u.x, 0, u.z)
	_corona(p, 2.4, .6, 1.8, .5, Vector2(dir.x, dir.z) * .8); _granos(p + Vector3(0, .6, 0), 60, Vector3(0, 1, 0) + dir * .6, 4.0, 13.0, .8, 1.1, .08)
	for i in 7: var d := dir.rotated(Vector3.UP, rnd(-1.4, 1.4)); _trozo(p + Vector3(0, .8, 0), d * rnd(3, 9) + Vector3(0, rnd(3, 8), 0), rnd(.22, .5), i % 3 == 0)
func _cadera(u) -> Vector3:
	var t = pv.mv.titans.get(u) if pv.mv else null
	return t.skel.global_transform * t.skel.get_bone_global_pose(t.hips).origin if t and t.skel and t.hips >= 0 else Vector3(u.x, 0, u.z)
func _mueve_tier(dt: float) -> void:
	for m in tier.duplicate():
		m.t += dt; var u = m.u; var C = u.tumC; var sale: bool = m.f > 0.0 or m.t > 3.5 or not (u.tumb and u.tumb > 0) or u.tumN != m.k or (C is Dictionary and u.tumT > float(C.fin) + .62)
		if m.f <= 0.0:
			var c := _cadera(u); m.n.position = Vector3(c.x, 0.0, c.z); var s := smoothstep(.28, .72, m.t); m.n.scale = Vector3(1.40, 2.25, 1.40) * maxf(s, .01) * (1.0 + (.18 if Sim.HEAVY.has(u.card.id) else 0.0))
			if sale: m.f = .001; _granos(m.n.position + Vector3(0, .6, 0), 60, Vector3(0, 1, 0), 3.0, 10.0, .9, 1.0, .08); for i in 6: var a := rnd(0, TAU); _trozo(m.n.position + Vector3(0, .6, 0), Vector3(cos(a), 0, sin(a)) * rnd(2, 5) + Vector3(0, rnd(3, 6), 0), rnd(.2, .42), false, 2.0)
		else:
			m.f += dt; var k := clampf(m.f / 2.4, 0.0, 1.0); m.n.scale = Vector3(1.35 + .25 * minf(1.0, m.f * 5.0), lerpf(1.1, .03, k), 1.35 + .25 * minf(1.0, m.f * 5.0))
			if k >= 1.0: m.n.queue_free(); tier.erase(m)
func golpe(P: Vector3, fz := 1.0) -> void:
	if not cola: return
	var g := Vector3(P.x, 0, P.z); var Q := bola.position if bola.visible else P; on = false; S = null; op = 0.0; bano = maxf(bano, .38 * fz); foco = P; halo.position = P; nuc.position = P
	_rompe(Q, dir * 4.5, fz); pv.destello(P, 8.0 * fz, .14, _col(FRIO.lerp(Vector3.ONE, .6)), 1.5); _corona(g, 3.2 * fz, .7, 2.6 * fz, .62, Vector2(dir.x, dir.z) * 1.0); _granos(P, int(150 * fz), dir * .6 + Vector3(0, .6, 0), 4.0, 16.0, 1.0, 1.4, .09, .7)
	for i in 3: _raiz(g + Vector3(rnd(-.8, .8), 0, rnd(-.8, .8)), rnd(4.5, 6.5) * fz, rnd(0, TAU), 1.0, 2.2)
	for i in int(16 * fz): var d := dir.rotated(Vector3.UP, rnd(-1.5, 1.5)); _trozo(Q + Vector3(rnd(-.5, .5), rnd(-.3, .6), rnd(-.5, .5)), d * rnd(2, 9) + Vector3(0, rnd(2, 8), 0), rnd(.20, .56), i % 3 == 0, 3.8)
	if pv.mv and pv.mv.nets and absf(P.x) > Sim.L - 9.0: pv.mv.nets.sacudir(1 if P.x > 0 else -1, 1.5 * fz)
