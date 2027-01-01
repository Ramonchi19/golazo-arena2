class_name SuperRayo
extends SuperTiro
# v396: súper tiro de la mayoría: el balón se vuelve una bola de energía. Carga en el pie, la cancha se oscurece y se baña de color, rayos al piso y a los que pasan cerca, y el pasto queda quemado en raíces.
const HALOS := [Vector3(.10, .42, 1.0), Vector3(1.0, .20, .07)]; const RAYOS := [Vector3(.35, .80, 1.0), Vector3(1.0, .62, .22)]
var hal := Vector3.ONE; var ray := Vector3.ONE
var velo: MeshInstance3D; var mv_: ShaderMaterial; var osc := 0.0; var bano := 0.0; var foco := Vector3()
const NJ := 46; var jir := []; var jl := 0; var mmj: MultiMesh; var mj: ShaderMaterial; var prox_j := 0.0
var arcos := []; var mar: ArrayMesh; var mia: MeshInstance3D; var mr_: ShaderMaterial; var prox_r := 0.0
const NR := 90; var mmr: MultiMesh; var mrr: ShaderMaterial; var rl := 0; var prox_q := 0.0; var car := 0.0; var cp := Vector3(); var reloj := 0.0; var nq := 0

func prepara() -> void:
	super.prepara(); reloj = 0.0
	mv_ = pv._shm("velo"); mv_.render_priority = 2; velo = _mi(pv._quad(), mv_, self); velo.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 60, 120)); velo.visible = false
	mmj = _mm(pv._quad(), NJ); mj = pv._shm("energia"); mj.render_priority = 5; _mmi(mmj, mj); jir.resize(NJ)
	mmr = _mm(pv._quad(1.0, true), NR); mrr = pv._shm("raices"); mrr.set_shader_parameter("map", load("res://vfx/raices_rayo.png")); mrr.set_shader_parameter("tapa", Vector2(Sim.L, Sim.HW)); mrr.render_priority = -1; _mmi(mmr, mrr)
	mar = ArrayMesh.new(); mr_ = pv._shm("arco"); mr_.render_priority = 6; mia = _mi(mar, mr_, self); mia.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52))
func _mm(mesh: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	return mm
func _mmi(mm: MultiMesh, m: Material) -> void:
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52)); add_child(mi)
func _equipo(t: int) -> void:
	hal = HALOS[t]; ray = RAYOS[t]; mj.set_shader_parameter("halo", hal); mrr.set_shader_parameter("halo", hal); mr_.set_shader_parameter("col", ray); mv_.set_shader_parameter("tinte", hal.lerp(Vector3.ONE, .12)); mh.set_shader_parameter("col", hal)
func _col(v: Vector3) -> Color: return Color(v.x, v.y, v.z)
# mientras echa la pierna atrás: el balón junta luz y la cancha se apaga
func carga(p, b, k: float) -> void:
	if not cola: prepara()
	if car <= 0.0: _equipo(p.team)
	car = k; cp = Vector3(b.x, .45, b.z)

func _raiz(g: Vector3, tam: float, giro: float, fz := 1.0, br := 1.0) -> void:
	nq = (nq + 1) % 90; mmr.set_instance_transform(rl, Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(tam, 1, tam)), Vector3(g.x, .022 + nq * .0003, g.z))); mmr.set_instance_custom_data(rl, Color(reloj, float(randi() % 4), fz, br)); rl = (rl + 1) % NR
func _jiron(p: Vector3, v: Vector3, s0: float, s1: float, vida: float, fz := 1.0, bl := 1.0) -> void: jir[jl] = [p, v, s0, s1, 0.0, vida, randf(), fz, bl]; jl = (jl + 1) % NJ
# a = punto donde pega; quien = titán al que le cae (o null)
func _arco(a: Vector3, vida: float, gr := 1.0, quien = null, desde = null) -> void: arcos.append([a, 0.0, vida, randf() * 99.0, gr, quien, desde, 0.0])

func nace(x: float, z: float, dx: float, dz: float) -> void:
	if not cola: prepara()
	_equipo(1 if int(sim.ball.lastTeam if sim.ball.lastTeam != null else 0) == 1 else 0)
	var l := maxf(.01, sqrt(dx * dx + dz * dz)); dir = Vector3(dx / l, 0, dz / l); o = Vector3(x, 0, z); ult = o; rec = 0.0; on = true; op = 0.0; car = 0.0; prox_aro = 2.6; prox_r = 0.0; prox_q = .6; prox_j = 0.0
	var P := o + Vector3(0, .5, 0); bano = .82; osc = maxf(osc, .55); foco = P
	pv.destello(P, 10.0, .20, _col(hal.lerp(Vector3.ONE, .55)), 1.9); aro(P + dir * .5, dir, .5, 3.8, .28, 0.0, ray.lerp(Vector3.ONE, .5))
	pv.chispazos(P, 30, 9.0, 24.0, _col(ray), .5, -dir * .4); _raiz(o, 6.2, atan2(-dir.x, -dir.z), 1.0, 1.3)
	for i in 6: var a := TAU * i / 6 + rnd(-.3, .3); _arco(o + Vector3(cos(a), 0, sin(a)) * rnd(1.8, 3.4), rnd(.16, .30), 1.1, null, P)
	var L := []
	for i in 14: var d := (-dir).rotated(Vector3.UP, rnd(-1.3, 1.3)); L.append(_ped(o + d * rnd(.3, .9) + Vector3(0, .15, 0), d * rnd(3.5, 9.0) + Vector3(0, rnd(4.5, 10.5), 0), rnd(.24, .62), .3))
	pedazos(L, 5.0)
func para() -> void: on = false
func tick(b, dt: float) -> void:
	if not cola: return
	reloj += dt; mrr.set_shader_parameter("ahora", reloj); _mueve_pedazos(dt)
	var P := Vector3(b.x, maxf(b.y, .4), b.z); var v := _rumbo_real(b, Vector3(b.vx, b.vy, b.vz)); var tt: float = pv.T
	var cg := car; car = maxf(0.0, car - dt * 6.0) if not on else 0.0   # si le quitan el balón, la carga se apaga sola
	op = move_toward(op, 1.0 if on else 0.0, dt / (.05 if on else .12))
	var qb: Vector3 = P if on else (cp if cg > 0.0 else nuc.position); var br: float = maxf(op, cg * .95)
	halo.visible = br > .01; nuc.visible = br > .01
	if br > .01:
		halo.position = qb; nuc.position = qb; var tem := .88 + .12 * sin(tt * 61.0); halo.scale = Vector3.ONE * lerpf(2.6 + 2.6 * cg, 7.6, op) * (.9 + .1 * sin(tt * 37.0)); nuc.scale = Vector3.ONE * lerpf(1.1 + 1.5 * cg, 3.5, op)
		mh.set_shader_parameter("k", br * 1.05 * tem); mn.set_shader_parameter("k", br * 1.55)
	osc = move_toward(osc, .60 if on else (.62 * cg), dt * (5.0 if on or cg > osc else 1.5)); bano = maxf(0.0, bano - dt * (bano * 3.2 + .35))
	if on: foco = P
	elif cg > 0.0: foco = cp
	var hay := osc > .005 or bano > .005; velo.visible = hay
	if hay:
		var cam := get_viewport().get_camera_3d()
		if cam: var sp := cam.unproject_position(foco) / Vector2(get_viewport().get_visible_rect().size); mv_.set_shader_parameter("foco", sp)
		mv_.set_shader_parameter("oscuro", osc); mv_.set_shader_parameter("bano", bano)
	if cg > 0.0 and not on:
		prox_r -= dt
		if prox_r <= 0.0: prox_r = .035; var a := rnd(0, TAU); _arco(Vector3(cp.x, 0, cp.z) + Vector3(cos(a), 0, sin(a)) * rnd(1.0, 2.3) * (.45 + cg), rnd(.09, .16), .85, null, cp)
		prox_j -= dt
		if prox_j <= 0.0: prox_j = .022; var w := Vector3(rnd(-1, 1), rnd(.1, 1), rnd(-1, 1)).normalized(); _jiron(cp + w * 1.5, -w * 9.0, .95, .3, .16, .5 + .5 * cg, .8)   # la luz se junta hacia el balón
	if on: _vuela(b, P, v, dt)
	_mueve_jirones(dt); _dibuja_arcos(P, dt)
func _vuela(b, P: Vector3, v: Vector3, dt: float) -> void:
	var q := Vector3(b.x, 0, b.z); var paso := q.distance_to(ult)
	if paso > 6.0: para(); return
	var vd := v.normalized() if v.length() > 1 else dir; var lat := Vector3(-dir.z, 0, dir.x); var bajo := clampf(1.0 - maxf(0.0, float(b.y) - 1.8) / 2.2, .25, 1.0)
	prox_j -= paso
	while prox_j <= 0.0: prox_j += .55; _jiron(P - vd * rnd(0, paso) + Vector3(rnd(-.4, .4), rnd(-.3, .4), rnd(-.4, .4)), vd * rnd(3, 9) + lat * rnd(-2.2, 2.2) + Vector3(0, rnd(0, 1.6), 0), rnd(2.6, 3.4), rnd(1.5, 2.6), rnd(.20, .36), 1.0, 1.0)
	rec += paso; prox_q -= paso; ult = q
	if prox_q <= 0.0:   # quemón principal, siempre apuntando hacia adelante
		prox_q = 1.0; _raiz(q - dir * rnd(.3, .7) + lat * rnd(-.15, .15), rnd(4.2, 5.0) * (.6 + .4 * bajo), atan2(-dir.x, -dir.z) + rnd(-.22, .22), (.55 + .45 * bajo) * .72, .9)
		if randf() < .7: var sg := 1.0 if randf() < .5 else -1.0; pedazos([_ped(q + lat * sg * .6 + Vector3(0, .2, 0), lat * sg * rnd(2, 6) + dir * rnd(0, 6) + Vector3(0, rnd(3.5, 8.5), 0), rnd(.20, .46), .3)], 4.5)
	prox_r -= dt
	if prox_r <= 0.0:
		prox_r = .035; var sg2 := 1.0 if randf() < .5 else -1.0; var g := q + lat * sg2 * rnd(1.5, 3.8) + dir * rnd(-1.0, 3.6); g.x = clampf(g.x, -Sim.L, Sim.L); g.z = clampf(g.z, -Sim.HW, Sim.HW)
		_arco(g, rnd(.12, .22), 1.0)
		if randf() < .5: _raiz(g, rnd(1.3, 2.3), rnd(0, TAU), .8, 1.3); pv.chispazos(g + Vector3(0, .1, 0), 4, 2.5, 8.0, _col(ray), .35, Vector3.UP * .5)
		for p in sim.players:   # el rayo alcanza a los que tiene cerca (solo se ve, no les hace nada)
			if p.team != int(b.lastTeam if b.lastTeam != null else 0) and Vector2(p.x - q.x, p.z - q.z).length() < 5.5 and randf() < .45: _arco(Vector3(p.x, 1.2, p.z), .13, .9, p)
	if rec > prox_aro: prox_aro += 6.0; aro(P, vd, .7, 3.0, .28, 0.0, ray.lerp(Vector3.ONE, .5))
func _mueve_jirones(dt: float) -> void:
	for i in NJ:
		var j = jir[i]
		if j == null: continue
		j[4] += dt; var k: float = j[4] / j[5]
		if k >= 1.0: mmj.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); jir[i] = null; continue
		j[0] += j[1] * dt; j[1] *= maxf(0.0, 1.0 - dt * 4.0); mmj.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * lerpf(j[2], j[3], k)), j[0])); mmj.set_instance_custom_data(i, Color(k, j[6], j[7], j[8]))
func _dibuja_arcos(P: Vector3, dt: float) -> void:
	mar.clear_surfaces()
	if arcos.is_empty(): return
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var V := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var viv := []; var cz := cam.global_position
	for A in arcos:
		A[1] += dt; A[7] -= dt
		if A[1] >= A[2]: continue
		if A[7] <= 0.0: A[7] = .045; A[3] = randf() * 999.0   # se vuelve a quebrar unas 20 veces por segundo
		viv.append(A); var a0: Vector3 = A[6] if A[6] is Vector3 else P; var a1: Vector3 = A[0]
		if A[5]: a1 = Vector3(A[5].x, 1.2, A[5].z)
		_liston(V, U, C, I, a0, a1, A[3], .30 * A[4], minf(1.0, (1.0 - A[1] / A[2]) * 1.8), cz)
	arcos = viv
	if V.is_empty(): return
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_TEX_UV] = U; ar[Mesh.ARRAY_COLOR] = C; ar[Mesh.ARRAY_INDEX] = I; mar.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
func _rr(s: float) -> float: return fposmod(sin(s * 12.9898) * 43758.5453, 1.0) - .5
func _liston(V: PackedVector3Array, U: PackedVector2Array, C: PackedColorArray, I: PackedInt32Array, a: Vector3, b: Vector3, s: float, w: float, k: float, cz: Vector3, hijo := false) -> void:
	var l := a.distance_to(b); var n := clampi(int(l / .42), 3, 14); var d := (b - a) / maxf(l, .01); var x := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var y := x.cross(d); var pts := []
	for i in n + 1: var u := float(i) / n; var am := sin(u * PI) * l * .16 + .05; pts.append(a.lerp(b, u) + x * _rr(s + i * 1.7) * am * 1.7 + y * (_rr(s + i * 3.1 + 40.0) * am + sin(u * PI) * l * .10))
	pts[0] = a; pts[n] = b; var v0 := V.size()
	for i in n + 1:
		var t: Vector3 = (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized(); var sd := t.cross(cz - pts[i]).normalized() * w * (1.0 - .45 * float(i) / n)
		V.append(pts[i] - sd); V.append(pts[i] + sd); U.append(Vector2(0, float(i) / n)); U.append(Vector2(1, float(i) / n)); C.append(Color(1, 1, 1, k)); C.append(Color(1, 1, 1, k))
		if i > 0: var q := v0 + i * 2; I.append_array([q - 2, q, q - 1, q - 1, q, q + 1])
	if not hijo and l > 1.6: var m := n / 2; _liston(V, U, C, I, pts[m], pts[m] + (d * .6 + x * _rr(s + 9.0) * 1.8 - Vector3.UP * .4) * l * .35, s + 17.0, w * .6, k * .8, cz, true)
func golpe(P: Vector3, fz := 1.0) -> void:
	if not cola: return
	var g := Vector3(P.x, 0, P.z); var lat := Vector3(-dir.z, 0, dir.x); para(); bano = maxf(bano, .46 * fz); foco = P; nuc.position = P
	pv.destello(P, 13.0 * fz, .20, _col(hal.lerp(Vector3.ONE, .6)), 2.0); pv.destello(P, 6.0 * fz, .12, Color.WHITE, 1.8); pv.luz_piso(g, 20.0 * fz, .5, _col(hal), .8)
	aro(P, dir, .8, 5.6 * fz, .26, 0.0, ray.lerp(Vector3.ONE, .5)); _raiz(g - dir * .4, 8.2 * fz, atan2(-dir.x, -dir.z), 1.0, 1.5); _raiz(g, 5.4 * fz, atan2(-dir.x, -dir.z) + 1.2, .9, 1.4)
	for i in 9: var a := TAU * i / 9 + rnd(-.3, .3); var h := g + Vector3(cos(a), 0, sin(a)) * rnd(2.0, 4.6) * fz; h.x = clampf(h.x, -Sim.L - 1, Sim.L + 1); _arco(h, rnd(.18, .48), 1.2, null, P)
	for i in 12: var d := dir.rotated(Vector3.UP, rnd(-1.5, 1.5)); _jiron(P, d * rnd(5, 15) + Vector3(0, rnd(0, 6), 0), 2.4, rnd(3.8, 5.6), rnd(.28, .5), .95, 1.0)
	pv.chispazos(P, int(44 * fz), 9.0, 27.0, _col(ray), .55, dir); var L := []
	for i in int(22 * fz): var d := dir.rotated(Vector3.UP, rnd(-1.1, 1.1)); L.append(_ped(g - dir * rnd(.2, 1.2) + lat * rnd(-.9, .9) + Vector3(0, .2, 0), d * rnd(3.0, 11.0) + Vector3(0, rnd(3.0, 10.0), 0), rnd(.22, .66), .4))
	pedazos(L, 5.5)
	if pv.mv and pv.mv.nets and absf(P.x) > Sim.L - 9.0: pv.mv.nets.sacudir(1 if P.x > 0 else -1, 1.5 * fz)
