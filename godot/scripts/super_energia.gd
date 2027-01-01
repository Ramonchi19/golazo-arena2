class_name SuperEnergia
extends SuperRayo
# v405: el súper tiro de todos (menos Momia, Vampira, Yeti y Azazel). Lo que manda son las ONDAS EXPANSIVAS: revientan en la patada, el balón las va rompiendo en el aire y estallan en el portero. Balón chico y casi blanco.
const H2 := [Vector3(1.0, .47, .12), Vector3(1.0, .16, .34)]; const R2 := [Vector3(.62, .94, 1.0), Vector3(.30, 1.0, .84)]
const NO := 26
var masa: MeshInstance3D; var mma: ShaderMaterial; var mmo: MultiMesh; var mon: ShaderMaterial; var ond := []; var ol := 0; var prox_o := 0.0; var lado_q := 1.0; var no_ := 0
func prepara() -> void:
	super.prepara(); mma = pv._shm("estallo_vivo"); mma.render_priority = 7; masa = _mi(pv._quad(2.0), mma, self); masa.extra_cull_margin = 8; masa.visible = false
	mmo = _mm(pv._quad(2.0), NO); mon = pv._shm("onda"); mon.render_priority = 6; mon.set_shader_parameter("tapa", Vector2(Sim.L + 1.0, Sim.HW)); _mmi(mmo, mon); ond.resize(NO)
func _equipo(t: int) -> void:
	super._equipo(t); mh.set_shader_parameter("adelanto", 3.0); hal = H2[t]; ray = R2[t]; mj.set_shader_parameter("halo", hal); mrr.set_shader_parameter("halo", hal); mr_.set_shader_parameter("col", ray); mv_.set_shader_parameter("tinte", hal.lerp(Vector3.ONE, .22)); mh.set_shader_parameter("col", hal); mma.set_shader_parameter("halo", hal); mma.set_shader_parameter("otro", hal.lerp(Vector3.ONE, .5)); mon.set_shader_parameter("tono", hal); mon.set_shader_parameter("otro", ray)
# eje = hacia dónde mira el aro; eje vertical = onda sobre el pasto
func _onda(p: Vector3, eje: Vector3, r0: float, r1: float, dur: float, fz := 1.0, esp := 0.0, av := 0.0) -> void:
	var z := eje.normalized(); var piso := absf(z.y) > .9; var x := (Vector3.RIGHT if piso else Vector3.UP).cross(z).normalized(); ond[ol] = [p, Basis(x, z.cross(x), z), r0, r1, -esp, dur, randf(), fz, 1.0 if piso else 0.0, z * av]; ol = (ol + 1) % NO
func _mueve_ondas(dt: float) -> void:
	for i in NO:
		var q = ond[i]
		if q == null: continue
		q[4] += dt; var k: float = q[4] / q[5]
		if k < 0.0: continue
		if k >= 1.0: mmo.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); ond[i] = null; continue
		q[0] += q[9] * dt * (1.0 - k); var r := lerpf(q[2], q[3], 1.0 - pow(1.0 - k, 2.6)); mmo.set_instance_transform(i, Transform3D((q[1] as Basis).scaled(Vector3.ONE * r), q[0])); mmo.set_instance_custom_data(i, Color(k, q[6], q[7], q[8]))
func carga(p, b, k: float) -> void:
	if car <= 0.0: no_ = 0
	super.carga(p, b, k)
	if int(k * 3.0) > no_: no_ = int(k * 3.0); _onda(Vector3(cp.x, .07, cp.z), Vector3.UP, 1.1, 2.6, .30, .55)   # late antes de soltar
func nace(x: float, z: float, dx: float, dz: float) -> void:
	super.nace(x, z, dx, dz); bano = .50; prox_q = 1.0; prox_o = 2.4; arcos.clear(); var P := o + Vector3(0, .9, 0)
	_onda(P + dir * .4, dir, .8, 7.0, .52, 1.0, 0.0, 3.0); _onda(P + dir * .2, dir, .5, 4.6, .46, .9, .06); _onda(Vector3(o.x, .08, o.z), Vector3.UP, 1.0, 10.5, .64, 1.0); _onda(Vector3(o.x, .09, o.z), Vector3.UP, .6, 5.4, .46, .7, .08)
	for i in 4: var a := TAU * i / 4 + rnd(-.5, .5); _arco(o + Vector3(cos(a), 0, sin(a)) * rnd(2.2, 3.8), rnd(.16, .28), .8, null, o + Vector3(0, .5, 0))
func tick(b, dt: float) -> void:
	super.tick(b, dt)
	if not cola: return
	_mueve_ondas(dt); var cg := car if not on else 0.0; var v: float = maxf(op, cg * .8); masa.visible = v > .01; halo.scale *= .60; nuc.scale *= .62
	if masa.visible:
		var P := halo.position; masa.position = P; masa.scale = Vector3.ONE * (lerpf(.6, 1.2, cg) if not on else 1.75 + .18 * sin(pv.T * 31.0)); mma.set_shader_parameter("k", v); mma.set_shader_parameter("t", pv.T); mma.set_shader_parameter("estira", op); var cam := get_viewport().get_camera_3d()
		if cam: var s0 := cam.unproject_position(P); var s1 := cam.unproject_position(P + dir); var d := Vector2(s1.x - s0.x, -(s1.y - s0.y)); mma.set_shader_parameter("rumbo", d.normalized() if d.length() > .01 else Vector2(0, 1))
func _vuela(b, P: Vector3, v: Vector3, dt: float) -> void:
	var q := Vector3(b.x, 0, b.z); var paso := q.distance_to(ult)
	if paso > 6.0: para(); return
	var vd := v.normalized() if v.length() > 1 else dir; var lat := Vector3(-dir.z, 0, dir.x); var bajo := clampf(1.0 - maxf(0.0, float(b.y) - 1.8) / 2.2, .25, 1.0)
	prox_j -= paso
	while prox_j <= 0.0: prox_j += .8; _jiron(P - vd * rnd(0, paso + .4) + Vector3(rnd(-.2, .2), rnd(-.2, .2), rnd(-.2, .2)), vd * rnd(5, 12), rnd(1.1, 1.6), rnd(.7, 1.3), rnd(.14, .24), .8, 1.0)   # estela corta y delgada
	rec += paso; prox_q -= paso; prox_o -= paso; ult = q
	if prox_o <= 0.0:   # el balón rompe el aire: un aro cada tantos metros que se queda atrás abriéndose
		prox_o += 4.2; no_ += 1; _onda(P + vd * .3, vd, .6, rnd(3.9, 4.8), .50, 1.0, 0.0, 6.0)
		if no_ % 2 == 0: _onda(Vector3(q.x, .07, q.z), Vector3.UP, .6, 5.2, .46, .60 * bajo)
	if prox_q <= 0.0:
		prox_q = rnd(2.4, 3.2); lado_q = -lado_q; _raiz(q + lat * lado_q * rnd(.3, .8), rnd(4.0, 5.2) * (.6 + .4 * bajo), atan2(-dir.x, -dir.z) + lado_q * rnd(.35, .8), (.6 + .4 * bajo), .30)
		for sg in [1.0, -1.0]: pedazos([_ped(q + lat * sg * .6 + Vector3(0, .2, 0), lat * sg * rnd(2, 7) + dir * rnd(0, 6) + Vector3(0, rnd(3.5, 9.0), 0), rnd(.20, .48), .3)], 4.5)
	prox_r -= dt
	if prox_r <= 0.0: prox_r = .075; var a := rnd(0, TAU); var g := q + Vector3(cos(a), 0, sin(a)) * rnd(1.6, 3.6); g.x = clampf(g.x, -Sim.L, Sim.L); g.z = clampf(g.z, -Sim.HW, Sim.HW); _arco(g, rnd(.10, .18), .75)
	for p in sim.players:
		if p.team != int(b.lastTeam if b.lastTeam != null else 0) and Vector2(p.x - q.x, p.z - q.z).length() < 6.0 and randf() < dt * 9.0: _arco(Vector3(p.x, 1.2, p.z), .15, .9, p)
func golpe(P: Vector3, fz := 1.0) -> void:
	if not cola: return
	super.golpe(P, fz); bano = maxf(bano, .42 * fz); var g := Vector3(P.x, 0, P.z); var C := Vector3(P.x, maxf(P.y, 1.0), P.z)
	if arcos.size() > 6: arcos.resize(6)
	_onda(C, dir, .8, 8.0 * fz, .52, 1.0); _onda(C - dir * .3, dir, .6, 4.6 * fz, .48, .9, .07); _onda(C - dir * .6, dir, .5, 3.2 * fz, .44, .8, .14)
	_onda(Vector3(g.x, .08, g.z), Vector3.UP, 1.0, 12.0 * fz, .72, 1.0); _onda(Vector3(g.x, .09, g.z), Vector3.UP, .8, 6.6 * fz, .54, .75, .10)
