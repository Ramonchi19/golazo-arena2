class_name SuperSombra
extends SuperRayo
# v400: súper tiro de la Vampira. El balón se deshace en una parvada; cada murciélago vuela por su cuenta alrededor del tiro, envuelven al rival que se cruza, se juntan frente al área y al golpe se van volando.
const SANGRE := Vector3(.92, .05, .13); const NB := 18; const NE := 9; const PASO_E := TAU / 11.0; const AREA := 8.2   # NE = los que van en espiral (una vuelta cada 11 m)
enum {NADA, CARGA, PARVADA, JUNTA, LIBRE, VICTIMA}
var mmb_: MultiMesh; var mms: MultiMesh; var mbat: ShaderMaterial; var B := []; var msj: ShaderMaterial; var junta_n: MeshInstance3D; var me_: ArrayMesh; var entero := false; var _oculto := false; var k_junta := 0.0; var prox_s := 0.0; var t_on := 0.0; var Pb := Vector3()
static var _mallas := []
func prepara() -> void:
	super.prepara()
	if _mallas.is_empty():
		for f in ["murcielago", "murcielago_sombra"]: var g: Node = load("res://vfx/%s.glb" % f).instantiate(); _mallas.append(g.find_children("*", "MeshInstance3D", true, false)[0].mesh); g.free()
	mbat = pv._shm("murcielago"); mbat.set_shader_parameter("sol", sol); mbat.render_priority = 3; mmb_ = _bm(_mallas[0], mbat)
	var ms := pv._shm("murcielago_sombra") as ShaderMaterial; ms.set_shader_parameter("sol", sol); ms.set_shader_parameter("tapa", Vector2(Sim.L, Sim.HW)); ms.render_priority = 1; mms = _bm(_mallas[1], ms)
	msj = pv._shm("sombra_junta"); msj.set_shader_parameter("tapa", Vector2(Sim.L, Sim.HW)); msj.render_priority = 0; junta_n = _mi(pv._quad(1.0, true), msj, self); junta_n.scale = Vector3(8.4, 1, 8.4); junta_n.visible = false
	me_ = ArrayMesh.new(); var mes := pv._shm("estela_bat") as ShaderMaterial; mes.render_priority = 2; e_mat = mes; _mi(me_, mes, self).custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52))
	for i in NB: B.append({"m": NADA, "p": Vector3(), "v": Vector3(), "r": Vector3(), "ph": randf() * TAU, "fr": rnd(16.0, 30.0), "s": rnd(.36, .52) if i % 3 == 0 else (rnd(.52, .64) if i % 3 == 1 else rnd(.66, .80)), "h": [], "co": 0.0, "ue": -9.0, "V": PackedVector3Array(), "U": PackedVector2Array(), "C": PackedColorArray(), "z": 0.0, "t": 0.0, "an_": 0.0, "de_": Vector3(), "al": 0.0, "ra": 0.0, "an": 0.0, "w": 0.0, "f": dir, "ro": 0.0, "az": randf(), "q": null, "vi": 1.0, "fu": Vector3.UP})
func _bm(mesh: Mesh, m: Material) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = NB; _mmi(mm, m)
	for i in NB: mm.set_instance_color(i, Color.WHITE); mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	return mm
func _equipo(_t: int) -> void:
	hal = SANGRE; ray = SANGRE; mrr.set_shader_parameter("halo", hal * .55); mv_.set_shader_parameter("tinte", Vector3(.30, .0, .13)); mh.set_shader_parameter("col", Vector3(1.0, .07, .14)); mn.set_shader_parameter("col", Vector3(1.0, .42, .34))
func _arco(_a: Vector3, _v: float, _g := 1.0, _q = null, _d = null) -> void: pass      # ella no usa rayos ni hebras de luz
func _jiron(_p: Vector3, _v: Vector3, _a: float, _b: float, _c: float, _f := 1.0, _bl := 1.0) -> void: pass

func carga(p, b, k: float) -> void:
	super.carga(p, b, k); k_junta = k; junta_n.position = Vector3(p.x, .03, p.z)
	var n := int(k * 7.0)   # salen del suelo y la rodean
	for i in n:
		var m: Dictionary = B[i]
		if m.m == CARGA: continue
		var a := rnd(0, TAU); m.m = CARGA; m.p = cp + Vector3(cos(a), 0, sin(a)) * rnd(2.0, 3.0) + Vector3(0, -.2, 0); m.v = Vector3.UP * 4.0; m.an = a; m.ra = rnd(1.9, 2.9); m.al = .5 + i * .36; m.w = rnd(7.0, 10.0); m.z = 0.0; m.t = 0.0; m.f = Vector3(-sin(a), .1, cos(a))
func nace(x: float, z: float, dx: float, dz: float) -> void:
	if not cola: prepara()
	_equipo(0); var l := maxf(.01, sqrt(dx * dx + dz * dz)); dir = Vector3(dx / l, 0, dz / l); o = Vector3(x, 0, z); ult = o; rec = 0.0; on = true; op = 0.0; car = 0.0; prox_q = .5; entero = false; t_on = 0.0; prox_s = 2.5
	var P := o + Vector3(0, .5, 0); Pb = P; bano = .46; osc = maxf(osc, .6); foco = P; pv.destello(P, 7.0, .16, _col(SANGRE), 1.5); _raiz(o, 5.2, atan2(-dir.x, -dir.z), 1.0, 1.1)
	for i in NB:
		var m: Dictionary = B[i]; var u := float(i) / NB; m.z = maxf(m.z, .25) if m.m == CARGA else .1
		if m.m != CARGA: m.f = (dir + Vector3(rnd(-.8, .8), rnd(0, .5), rnd(-.8, .8))).normalized()
		m.r = (m.p - P) if m.m == CARGA else Vector3(rnd(-.2, .2), rnd(-.1, .3), rnd(-.2, .2)); var d := (dir * rnd(-.2, 1.0) + Vector3(rnd(-1, 1), rnd(-.1, 1.0), rnd(-1, 1))).normalized()
		m.v = d * rnd(7.0, 17.0); m.m = PARVADA; m.t = 0.0; m.h = []; m.co = 0.0
		if i < NE: m.al = float(i / 3) * 1.7 - .6 + rnd(-.3, .3); m.ra = rnd(1.35, 1.75); m.an = (i % 3) * TAU / 3.0 + rnd(-.2, .2); m.w = 0.0   # tres brazos de espiral
		else: var j := i - NE; m.al = j * .95 - 1.3 + rnd(-.5, .5); m.ra = rnd(.5, 2.7); m.an = j * 2.4 + rnd(-.5, .5); m.w = rnd(-.7, .7)   # estos van derechos; m.q = null
	var L := []
	for i in 12: var d := (-dir).rotated(Vector3.UP, rnd(-1.4, 1.4)); L.append(_ped(o + d * rnd(.3, .9) + Vector3(0, .15, 0), d * rnd(3.0, 8.0) + Vector3(0, rnd(4.5, 10.0), 0), rnd(.24, .6), 0.0))
	pedazos(L, 5.0)
func para() -> void:
	if on: for m in B: if m.m in [PARVADA, JUNTA]: _suelta(m, 1.0)
	on = false
func _ver_balon(si: bool) -> void:
	if not pv.mv: return
	for n in [pv.mv.ball_mesh, pv.mv.ball_ver, pv.mv.ball_aura, pv.mv.ball_somb]:
		if n: n.visible = si
# se va volando: hacia arriba y hacia afuera, cada quien por su lado
func _suelta(m: Dictionary, fz: float) -> void:
	if m.m in [PARVADA, JUNTA]: m.p = Pb + m.r
	m.m = LIBRE; m.t = 0.0; m.vi = rnd(1.1, 1.9); m.fu = (dir * rnd(-.9, .5) + Vector3(rnd(-1, 1), 0, rnd(-1, 1))).normalized() * rnd(.55, 1.0) + Vector3.UP * rnd(.6, 1.3); m.v = m.v * .25 + m.fu * rnd(8.0, 15.0) * fz; m.w = rnd(6, 11) * (1.0 if randf() < .5 else -1.0)
func tick(b, dt: float) -> void:
	super.tick(b, dt)
	if not cola: return
	var P := Vector3(b.x, maxf(b.y, .45), b.z)
	if on: Pb = P; t_on += dt
	var cg := car if not on else 0.0; k_junta = cg; junta_n.visible = cg > .01
	if cg > .01: msj.set_shader_parameter("t", pv.T); msj.set_shader_parameter("k", cg)
	if cg <= 0.0 and not on: for m in B: if m.m == CARGA: _suelta(m, .6)   # le quitaron el balón
	if on and not entero: halo.scale *= .46; nuc.visible = false; _ver_balon(false); _oculto = true
	else:
		if on: halo.scale *= .80; nuc.scale *= .62
		elif cg > 0.0: halo.scale *= .8; nuc.scale *= .55
		if _oculto: _ver_balon(true); _oculto = false
	_mueve(P, dt); _estelas()
func _vuela(b, P: Vector3, _v: Vector3, _dt: float) -> void:
	var q := Vector3(b.x, 0, b.z); var paso := q.distance_to(ult)
	if paso > 6.0: para(); return
	rec += paso; ult = q; prox_q -= paso; prox_s -= paso; var lat := Vector3(-dir.z, 0, dir.x)
	if prox_q <= 0.0:
		prox_q = 1.15; _raiz(q + lat * rnd(-.2, .2), rnd(3.4, 4.2), atan2(-dir.x, -dir.z) + rnd(-.25, .25), .48, .14)
		if randf() < .6: var sg := 1.0 if randf() < .5 else -1.0; pedazos([_ped(q + lat * sg * .6 + Vector3(0, .2, 0), lat * sg * rnd(2, 5) + dir * rnd(0, 5) + Vector3(0, rnd(3.0, 7.5), 0), rnd(.18, .42), 0.0)], 4.0)
	if prox_s <= 0.0 and not entero:   # de vez en cuando uno se separa y se va
		prox_s = rnd(4.0, 6.5); var m: Dictionary = B[NB - 1 - randi() % 6]; if m.m == PARVADA: _suelta(m, .8)
	if not entero and rec > 4.0 and (Sim.L - AREA - absf(q.x)) <= 0.0 and q.x * dir.x > 0.0:
		entero = true; bano = maxf(bano, .22); pv.destello(P, 5.0, .14, _col(SANGRE), 1.5); var i := 0
		for m in B:
			if m.m == PARVADA: m.m = JUNTA; m.t = 0.0; m.q = i % 3 != 0; i += 1   # 1 de cada 4 se queda escoltando
# la parvada envuelve a un rival y lo deja dando vueltas
func envuelve(u) -> void:
	var n := 0
	for i in range(NB - 1, -1, -1):
		var m: Dictionary = B[i]
		if m.m != PARVADA and m.m != LIBRE and m.m != NADA: continue
		if m.m == LIBRE and Vector2(m.p.x - u.x, m.p.z - u.z).length() > 4.0: continue
		if m.m == PARVADA and m.r.length() > 5.5: continue
		if m.m == PARVADA and i < 5: continue
		if m.m == PARVADA: m.p = Pb + m.r
		elif m.m == NADA: m.p = Vector3(u.x, 1.0, u.z) + Vector3(rnd(-1, 1), rnd(0, 1), rnd(-1, 1)); m.z = .2
		m.h = []; m.m = VICTIMA; m.q = u; m.t = 0.0; m.vi = rnd(.65, 1.15); m.an = n * 2.4; m.ra = rnd(1.25, 1.75); m.al = .3 + n * .45; m.w = rnd(10.0, 14.0); n += 1
		if n >= 5: break
func _mueve(P: Vector3, dt: float) -> void:
	var x := Vector3(-dir.z, 0, dir.x); var vb := dir * 34.0
	for i in NB:
		var m: Dictionary = B[i]
		if m.m == NADA: continue
		m.t += dt; m.ph += m.fr * dt; var pos: Vector3 = m.p; var f: Vector3 = m.f; var lado := 0.0; var amp := 1.0
		match m.m:
			CARGA:
				m.an += m.w * dt; var r: float = m.ra * (1.0 - .45 * car); var de := cp + Vector3(cos(m.an) * r, m.al, sin(m.an) * r); m.v = (de - m.p) * 11.0; m.p += m.v * dt; pos = m.p; f = Vector3(-sin(m.an), .1, cos(m.an)); lado = -.35; m.z = minf(1.0, m.z + dt * 7.0)
			PARVADA, JUNTA:
				m.an += m.w * dt * (1.0 if m.m == PARVADA else 3.0); var ra: float = m.ra * (1.0 + .25 * sin(pv.T * 7.0 + i)); var al: float = m.al
				if m.m == JUNTA: var kj := clampf(m.t / .13, 0.0, 1.0); ra = lerpf(ra, .22 if m.q else .85, kj); al = lerpf(al, 0.0 if m.q else 1.2 + .5 * (i % 5), kj)
				if i < NE: m.an_ = m.an + (rec - al) * PASO_E; ra = m.ra if m.m == PARVADA else ra
				else: m.an_ = m.an
				var de := -dir * al + x * cos(m.an_) * ra + Vector3(0, maxf(sin(m.an_) * ra * (.5 if i < NE else .8) + 1.1, .35 - P.y), 0); var kr := clampf(m.t / .16, .12, 1.0) if m.m == PARVADA else 1.0
				m.v += ((de - m.r) * 260.0 * kr - m.v * 21.0 * kr) * dt; m.r += m.v * dt
				if i < NE: m.co = minf(1.0, m.co + dt * 6.0); var ve: Vector3 = (de - m.de_) / maxf(dt, .001) if m.co > .2 else m.v; m.r = m.r.lerp(de, m.co * m.co); m.v = (m.v as Vector3).lerp(ve, m.co * m.co).limit_length(34.0)
				m.de_ = de; pos = P + m.r; pos.y = maxf(pos.y, .3); m.p = pos; f = (dir * 46.0 + m.v).normalized() if i < NE else (vb * .55 + m.v).normalized(); lado = clampf(-m.v.dot(x) * (.03 if i < NE else .05), -.8, .8); amp = .85
				m.z = minf(1.0, m.z + dt * 9.0) if m.m == PARVADA or not m.q else maxf(0.0, m.z - dt * 7.0)
				if m.z <= 0.0: m.m = NADA
			VICTIMA:
				m.an += m.w * dt; var c := Vector3(m.q.x, float(m.q.flyY if m.q.flyY else 0.0), m.q.z); var de := c + Vector3(cos(m.an) * m.ra, m.al + .25 * sin(m.an * 1.7), sin(m.an) * m.ra); m.v = ((de - m.p) * 16.0).limit_length(32.0); m.p += m.v * dt; pos = m.p; f = Vector3(-sin(m.an), .0, cos(m.an)); lado = -.45; m.z = minf(1.0, m.z + dt * 7.0)
				if m.t > m.vi: _suelta(m, .7)
			LIBRE:
				var g: Vector3 = m.fu * 12.0 + Vector3(sin(m.t * m.w + i), 1.1 * cos(m.t * m.w * 1.3 + i), cos(m.t * m.w * .8 + i * 2)) * 4.5; var ac: Vector3 = (g - m.v) * 3.0; m.v += ac * dt; m.p += m.v * dt; m.p.y = maxf(m.p.y, .35); pos = m.p; f = m.v.normalized(); lado = clampf(ac.dot(f.cross(Vector3.UP)) * -.02, -.9, .9); m.z = minf(1.0, m.z + dt * 8.0) if m.t < m.vi - .35 else clampf((m.vi - m.t) / .35, 0.0, 1.0)
				if m.t >= m.vi: m.m = NADA
		m.f = _gira(m.f, f, dt * 11.0); m.ro = lerpf(m.ro, lado, minf(1.0, dt * 12.0))
		if m.m == NADA: for q in [mmb_, mms]: q.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
		if m.m == NADA: continue
		var ff: Vector3 = m.f.normalized() if m.f.length() > .01 else dir
		if absf(ff.y) > .96: ff = (ff + dir * .4).normalized()
		var T := Transform3D(Basis.looking_at(ff, Vector3.UP).rotated(ff, m.ro).scaled_local(Vector3.ONE * m.s), pos); var cu := Color(fposmod(m.ph, TAU), amp, m.z, m.az)
		mmb_.set_instance_transform(i, T); mmb_.set_instance_custom_data(i, cu); mms.set_instance_transform(i, T); mms.set_instance_custom_data(i, cu)
# el rumbo cambia con tope de giro: ninguno se voltea de golpe
func _gira(a: Vector3, b: Vector3, tope: float) -> Vector3:
	if a.length() < .01: return b
	a = a.normalized(); b = b.normalized(); var g := a.angle_to(b)
	if g <= .001: return b
	var eje := a.cross(b)
	if eje.length() < .01: eje = Vector3.UP
	return a.rotated(eje.normalized(), minf(g * .35, tope))
# rastro: una cinta delgadita por donde pasó cada uno. Cada punto se calcula una sola vez; de afinarse y borrarse con la edad se encarga la gráfica
const NP := 40; var e_i: PackedInt32Array; var e_mat: ShaderMaterial
func _e_corta(m: Dictionary, p: Vector3) -> void:   # empieza de nuevo sin unirse a lo de antes
	var V := PackedVector3Array(); V.resize(NP * 2); V.fill(p); var U := PackedVector2Array(); U.resize(NP * 2); U.fill(Vector2(.5, -99)); var C := PackedColorArray(); C.resize(NP * 2); C.fill(Color(1, 1, 1, 0)); m.V = V; m.U = U; m.C = C; m.h = []
func _e_punto(m: Dictionary, p: Vector3, t: Vector3, cz: Vector3, hora: float) -> void:
	var sd := t.cross(cz - p).normalized() * .25 * float(m.s); var a := (1.0 if m.co > .5 else .6) * float(m.z); var V: PackedVector3Array = m.V; var U: PackedVector2Array = m.U; var C: PackedColorArray = m.C
	V.append(p - sd); V.append(p + sd); U.append(Vector2(0, hora)); U.append(Vector2(1, hora)); C.append(Color(1, 1, 1, a)); C.append(Color(1, 1, 1, a)); m.V = V; m.U = U; m.C = C
func _estelas() -> void:
	var hay := false
	for m in B: if m.m != NADA or pv.T - m.ue < .4: hay = true; break
	me_.clear_surfaces(); var cam := get_viewport().get_camera_3d()
	if not hay or not cam: return
	var cz := cam.global_position; var V := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var T: float = pv.T; e_mat.set_shader_parameter("ahora", T)
	if e_i.is_empty(): for b in NB: for i in NP - 1: var q := (b * NP + i) * 2; e_i.append_array([q, q + 2, q + 1, q + 1, q + 2, q + 3])
	for m in B:
		if m.V.is_empty(): _e_corta(m, m.p)
		if m.m == CARGA or (m.m == PARVADA and m.t < .15):   # mientras carga o revienta no deja rastro
			if m.h.size() or m.ue > T - .4: _e_corta(m, m.p); m.ue = -9.0
		elif m.m != NADA:
			var h: Array = m.h; h.append(m.p); m.ue = T
			if h.size() == 1: _e_corta(m, m.p); h = [m.p]; m.h = h
			if h.size() >= 4:   # dos puntos por cuadro para que la curva salga redonda
				if h.size() > 4: h.pop_front()
				var me2: Vector3 = (h[1] as Vector3).cubic_interpolate(h[2], h[0], h[3], .5); _e_punto(m, me2, h[2] - h[1], cz, T - .025); _e_punto(m, h[2], h[3] - h[1], cz, T - .0167); m.V = m.V.slice(4); m.U = m.U.slice(4); m.C = m.C.slice(4)
		V.append_array(m.V); U.append_array(m.U); C.append_array(m.C)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_TEX_UV] = U; ar[Mesh.ARRAY_COLOR] = C; ar[Mesh.ARRAY_INDEX] = e_i; me_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
func golpe(P: Vector3, fz := 1.0) -> void:
	if not cola: return
	var g := Vector3(P.x, 0, P.z); var lat := Vector3(-dir.z, 0, dir.x); Pb = P
	for m in B:   # del golpe sale toda la parvada
		if m.m in [PARVADA, JUNTA] or m.m == NADA:
			if m.m == NADA: m.p = P + Vector3(rnd(-.5, .5), rnd(-.2, .7), rnd(-.5, .5)); m.v = Vector3(); m.m = CARGA; m.f = Vector3(rnd(-1, 1), .4, rnd(-1, 1)).normalized()
			m.z = maxf(m.z, .3); _suelta(m, 1.25 * fz)
	on = false; op = 0.0; entero = false; bano = maxf(bano, .40 * fz); foco = P; halo.position = P; nuc.position = P
	pv.destello(P, 10.0 * fz, .20, _col(SANGRE), 1.9); pv.destello(P, 4.5 * fz, .11, Color(1.0, .62, .5), 1.5); pv.luz_piso(g, 15.0 * fz, .5, _col(SANGRE), .7); _raiz(g - dir * .4, 7.4 * fz, atan2(-dir.x, -dir.z), 1.0, .6); _raiz(g, 5.0 * fz, atan2(-dir.x, -dir.z) + 1.2, .9, .4)
	pv.chispazos(P, int(26 * fz), 8.0, 22.0, _col(SANGRE), .5, dir); var L := []
	for i in int(20 * fz): var d := dir.rotated(Vector3.UP, rnd(-1.1, 1.1)); L.append(_ped(g - dir * rnd(.2, 1.2) + lat * rnd(-.9, .9) + Vector3(0, .2, 0), d * rnd(3.0, 11.0) + Vector3(0, rnd(3.0, 10.0), 0), rnd(.22, .66), 0.0))
	pedazos(L, 5.5)
	if pv.mv and pv.mv.nets and absf(P.x) > Sim.L - 9.0: pv.mv.nets.sacudir(1 if P.x > 0 else -1, 1.5 * fz)
