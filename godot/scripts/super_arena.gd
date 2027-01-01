class_name SuperArena
extends SuperRayo
# v398: súper tiro de la Momia. Entierra el balón de una patada, avanza por debajo del pasto levantando la cancha y revienta en arena y vendas frente al portero.
const ORO := Vector3(1.0, .60, .14); const TUR := Vector3(.16, .88, .76)
var arena_c := Color("#dcae62"); var bajo := false; var rango_g := Vector2(.62, .62); var ms: ShaderMaterial; var vmesh: ArrayMesh; var vmi: MeshInstance3D; var hist := []; var vcar := 0.0; var sueltas := []; var prox_s := 0.0; var porta = null; var vel := Vector3()
const PFM := [[-2.35, 0, 0, 0.000, 1.0], [-1.9, 0.06, 0, 0.034, 1.0], [-1.5, 0.28, 0, 0.160, 1.0], [-1.05, 0.86, 0.05, 0.491, 1.0], [-0.62, 1.42, 0.25, 0.811, 1.0], [-0.28, 1.68, 0.65, 0.960, 1.0], [0, 1.75, 1, 1.000, 1.0], [0.28, 1.68, 0.65, 0.960, 1.0], [0.62, 1.42, 0.25, 0.811, 1.0], [1.05, 0.86, 0.05, 0.491, 1.0], [1.5, 0.28, 0, 0.160, 1.0], [1.9, 0.06, 0, 0.034, 1.0], [2.35, 0, 0, 0.000, 1.0]]
func prepara() -> void:
	super.prepara(); _pasto_vivo()
	vmesh = ArrayMesh.new(); var mv := pv._shm("venda") as ShaderMaterial; mv.render_priority = 4; vmi = _mi(vmesh, mv, self); vmi.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52))
func _equipo(_t: int) -> void:
	hal = ORO; ray = TUR; mj.set_shader_parameter("halo", hal); mrr.set_shader_parameter("halo", hal); mr_.set_shader_parameter("col", ray); mv_.set_shader_parameter("tinte", Vector3(1.0, .74, .38)); mh.set_shader_parameter("col", hal)
# el mismo césped de la cancha (con sus líneas y dibujo) en una malla que se levanta: el bulto no es una pieza aparte
func _pasto_vivo() -> void:
	var base: ShaderMaterial = arena.pasto_mat if arena and arena.pasto_mat is ShaderMaterial else null
	if base == null: return
	var c: String = base.shader.code; var sh := Shader.new(); var A := Vector4(1.0 / 68.4, .5, 1.0 / 35.2, .5)
	for q in arena.find_children("*", "MeshInstance3D", true, false):   # de dónde a dónde va la pintura en la malla de verdad
		if q.get_surface_override_material(0) != base and q.material_override != base and not (q.mesh and q.mesh.get_surface_count() > 0 and q.mesh.surface_get_material(0) == base): continue
		var ar: Array = q.mesh.surface_get_arrays(0); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var u: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV]; var i0 := 0; var i1 := 0; var j0 := 0; var j1 := 0; var w := []
		for p in v: w.append(q.global_transform * p)
		for i in w.size():
			if w[i].x < w[i0].x: i0 = i
			if w[i].x > w[i1].x: i1 = i
			if w[i].z < w[j0].z: j0 = i
			if w[i].z > w[j1].z: j1 = i
		A.x = (u[i1].x - u[i0].x) / (w[i1].x - w[i0].x); A.y = u[i0].x - A.x * w[i0].x; A.z = (u[j1].y - u[j0].y) / (w[j1].z - w[j0].z); A.w = u[j0].y - A.z * w[j0].z
		print("UVPASTO ", A) if OS.get_environment("DEPURA") != "" else null; break
	c = c.replace("render_mode diffuse_lambert, specular_disabled;", "render_mode diffuse_lambert, specular_disabled, cull_disabled;\nuniform vec4 uvp = vec4(0.01462, 0.5, 0.02841, 0.5); uniform vec3 sol_d = vec3(-0.3, 0.9, -0.3); varying vec3 nw; uniform float ahora = 0.0; uniform float vida = 7.0; uniform vec3 arena_c : source_color = vec3(0.87, 0.68, 0.38); varying float hora; varying vec4 vcc; varying float lev;\nfloat hz(vec2 p){ p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }\nfloat nz(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hz(i), hz(i + vec2(1,0)), f.x), mix(hz(i + vec2(0,1)), hz(i + vec2(1,1)), f.x), f.y); }")
	c = c.replace("void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }", """void vertex(){
	vcc = COLOR; hora = UV.x; float e = ahora - hora; float ola = smoothstep(-0.005, 0.045, e) * (1.0 - smoothstep(0.075, 0.20, e)); float queda = smoothstep(0.03, 0.12, e) * 0.20 * (1.0 - smoothstep(vida * 0.60, vida, e));
	float s = max(ola, queda) ; lev = s; vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float hum = smoothstep(0.02, 0.5, VERTEX.y);
	VERTEX.y = VERTEX.y * s * (0.62 + 0.30 * nz(w0.xz * 1.1)) + hum * s * 0.10 * (nz(w0.xz * 4.5) - 0.5) + 0.022; NORMAL = normalize(vec3(NORMAL.x * s * 1.5, NORMAL.y, NORMAL.z * s * 1.5)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; UV = vec2(w0.x * uvp.x + uvp.y, w0.z * uvp.z + uvp.w); nw = normalize(vec3(NORMAL.x * 1.35, NORMAL.y, NORMAL.z * 1.35)); }""")
	c = c.replace("	ALBEDO = c;\n", """	float eg = ahora - hora; float nn = nz(p * 3.2) * 0.6 + nz(p * 9.0) * 0.4; float abre = smoothstep(0.085, 0.20, eg) * (1.0 - smoothstep(vida * 0.55, vida * 0.95, eg)); float gri = smoothstep(0.60, 0.74, vcc.g * 0.72 + nn * 0.62) * abre; float rama = smoothstep(0.075, 0.03, abs(nz(p * 2.1 + 5.0) - 0.5)) * smoothstep(0.02, 0.35, vcc.g + 0.12) * abre;
	float ab = clamp(gri + rama, 0.0, 1.0); float gz = hz(floor(p * 40.0)); vec3 ar = arena_c * (0.74 + 0.34 * gz) * mix(0.62, 1.05, smoothstep(0.2, 0.9, gri)); c = mix(c, ar, ab); c *= 1.0 - 0.34 * smoothstep(0.35, 0.0, abs(ab - 0.35)) * step(0.02, ab); float lz = clamp(dot(normalize(nw), normalize(sol_d)) / max(normalize(sol_d).y, 0.3), 0.0, 1.6); c *= mix(0.42, 1.0, smoothstep(0.15, 0.95, lz)) * (1.0 + 0.45 * max(lz - 1.0, 0.0)) * (1.0 + 0.16 * lev); c *= 1.0 - 0.20 * smoothstep(0.01, 0.08, vcc.b) * (1.0 - smoothstep(0.08, 0.50, vcc.b)) * clamp(lev * 1.4, 0.0, 1.0);
	if (vcc.a < 0.02) discard;
	ALBEDO = c;\n""")
	sh.code = c; ms = base.duplicate() as ShaderMaterial; ms.shader = sh; ms.set_shader_parameter("arena_c", arena_c); ms.set_shader_parameter("uvp", A); ms.set_shader_parameter("sol_d", sol); ms.render_priority = 0
func _monticulo() -> Surco:
	var mt: ShaderMaterial = ms.duplicate(); var s := Surco.new(); s.pf = PFM; s.asp = .22; s.sd = randf() * 90.0; s.m = mt;   # cada tiro con su propio reloj: dos seguidos no se estorban s.mo = pv._shm("hollin"); s.mo.set_shader_parameter("vida", .01)
	var caja := Node3D.new(); add_child(caja)
	var tramo := func(): s.nodo = _mi(ArrayMesh.new(), mt, caja); s.nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; s.hol = _mi(ArrayMesh.new(), s.mo, caja); s.hol.visible = false; s.nodo.custom_aabb = AABB(Vector3(-40, -1, -25), Vector3(80, 4, 50)); s.hol.custom_aabb = s.nodo.custom_aabb
	tramo.call()
	pv.fxfn(func(e, _dt):
		s.t = e.t; mt.set_shader_parameter("ahora", e.t)
		if s.sucio:
			if s.pts.size() > 12: s.cerrado = true; s.malla(); s.cerrado = false; s.pts = s.pts.slice(s.pts.size() - 2); s.sigue = true; tramo.call()
			s.malla()
		return e.t - s.ult < 7.0
	, caja)
	return s
func _granos(p: Vector3, n: int, dirv: Vector3, v0: float, v1: float, abre: float, vida := 1.3, tam := .085, reg := .5) -> void:
	var m: ShaderMaterial = pv._shm("granos"); m.set_shader_parameter("rango", rango_g); m.set_shader_parameter("arena", arena_c); m.set_shader_parameter("vida", vida); m.set_shader_parameter("tam", tam); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = pv._quad(); n = int(n * 2.6); tam *= .46; m.set_shader_parameter("tam", tam); mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52)); add_child(mi)
	for i in n:
		var d := (dirv + Vector3(rnd(-1, 1), rnd(-.5, 1), rnd(-1, 1)) * abre).normalized(); var v := d * rnd(v0, v1); mm.set_instance_transform(i, Transform3D(Basis(), p + Vector3(rnd(-reg, reg), rnd(0, .3), rnd(-reg, reg)))); mm.set_instance_custom_data(i, Color(v.x, v.y, v.z, randf()))
	pv.fxfn(func(e, _dt): m.set_shader_parameter("t", e.t); return e.t < vida, mi)
static var _cor: ArrayMesh = null
func _corona(p: Vector3, alto: float, r0: float, r1: float, dur: float, emp := Vector2.ZERO) -> void:
	if not _cor:
		var q := SurfaceTool.new(); q.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 11:
			for j in 49: q.set_uv(Vector2(j / 48.0, i / 10.0)); q.add_vertex(Vector3(cos(j / 48.0 * TAU), i / 10.0, sin(j / 48.0 * TAU)))
		for i in 10:
			for j in 48: var a := i * 49 + j; for w in [a, a + 49, a + 1, a + 1, a + 49, a + 50]: q.add_index(w)
		_cor = q.commit()
	var m: ShaderMaterial = pv._shm("corona"); for z in [["semilla", randf() * 40.0], ["alto", alto], ["r0", r0], ["r1", r1], ["arena", arena_c], ["sol", sol], ["empuje", emp]]: m.set_shader_parameter(z[0], z[1])
	m.render_priority = 4; var n := _mi(_cor, m, self); n.position = p; n.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 14, 24)); pv.fxfn(func(e, _dt): m.set_shader_parameter("k", minf(e.t / dur, 1.0)); return e.t < dur, n)
static var _dun: ArrayMesh = null
func _duna(p: Vector3, r: float, alto: float, vida: float) -> void:
	if not _dun:
		var q := SurfaceTool.new(); q.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 13:
			for j in 33: var rr := i / 12.0; q.add_vertex(Vector3(cos(j / 32.0 * TAU) * rr, 0, sin(j / 32.0 * TAU) * rr))
		for i in 12:
			for j in 32: var a := i * 33 + j; for w in [a, a + 33, a + 1, a + 1, a + 33, a + 34]: q.add_index(w)
		_dun = q.commit()
	var m: ShaderMaterial = pv._shm("duna"); for z in [["semilla", randf() * 40.0], ["alto", alto], ["arena", arena_c], ["sol", sol], ["vida", vida]]: m.set_shader_parameter(z[0], z[1])
	var n := _mi(_dun, m, self); n.position = Vector3(p.x, 0, p.z); n.scale = Vector3(r, 1, r); n.extra_cull_margin = 3; pv.fxfn(func(e, _dt): m.set_shader_parameter("t", e.t); return e.t < vida, n)

func carga(p, b, k: float) -> void:
	super.carga(p, b, k); porta = p
func nace(x: float, z: float, dx: float, dz: float) -> void:
	if not cola: prepara()
	_equipo(0); var l := maxf(.01, sqrt(dx * dx + dz * dz)); dir = Vector3(dx / l, 0, dz / l); o = Vector3(x, 0, z); ult = o; rec = 0.0; on = true; op = 0.0; car = 0.0; bajo = true; hist = []; prox_s = 1.2
	var P := o + Vector3(0, .4, 0); bano = .52; osc = maxf(osc, .55); foco = P; S = _monticulo() if ms else null
	if S: S.punto(Vector2(x, z) - Vector2(dir.x, dir.z) * .5, .45, .2)
	pv.destello(P, 7.0, .16, _col(ORO.lerp(Vector3.ONE, .5)), 1.4); _corona(o, 3.4, .5, 1.9, .62, Vector2(-dir.x, -dir.z) * .4); _granos(P, 130, Vector3(0, 1, 0) - dir * .5, 5.0, 16.0, .8); _duna(o, 1.9, .34, 6.5); var L := []
	for i in 16: var d := (-dir).rotated(Vector3.UP, rnd(-1.6, 1.6)); L.append(_ped(o + d * rnd(.3, .9) + Vector3(0, .15, 0), d * rnd(2.5, 8.0) + Vector3(0, rnd(5.0, 11.5), 0), rnd(.26, .72), 0.0))
	pedazos(L, 5.0)
func para() -> void: on = false; bajo = false; S = null
func _ver_balon(si: bool) -> void:
	if not pv.mv: return
	for n in [pv.mv.ball_mesh, pv.mv.ball_ver, pv.mv.ball_aura, pv.mv.ball_somb]:
		if n: n.visible = si
var _oculto := false
func tick(b, dt: float) -> void:
	super.tick(b, dt)
	if not cola: return
	arcos.clear()
	if bajo and on: halo.visible = false; nuc.visible = false
	else: halo.scale *= .62; nuc.scale *= .42
	if bajo and on: _ver_balon(false); _oculto = true
	elif _oculto: _ver_balon(true); _oculto = false
	vel = dir * Vector2(b.vx, b.vz).length() + Vector3(0, b.vy, 0); _vendas(Vector3(b.x, maxf(b.y, .4), b.z), dt)
func _vuela(b, P: Vector3, v: Vector3, dt: float) -> void:
	var q := Vector3(b.x, 0, b.z); var paso := q.distance_to(ult)
	if paso > 6.0: para(); return
	var lat := Vector3(-dir.z, 0, dir.x)
	if bajo:
		while paso >= .42:
			ult = ult.move_toward(q, .42); rec += .42; paso -= .42; prox_s -= .42; var gr := clampf(rec / 2.6, .35, 1.0)
			if S: S.punto(Vector2(ult.x, ult.z), 1.0 * gr, gr)
			if prox_s <= 0.0:   # por las grietas sale arena a chorros y vuela pasto
				prox_s = .95; var sg := 1.0 if randf() < .5 else -1.0; _granos(ult + lat * sg * .3, 20, Vector3(0, 1.0, 0) + lat * sg * .5 - dir * .25, 3.0, 9.5, .35, .95, .075, .3)
				pedazos([_ped(ult + lat * sg * rnd(.2, .8) + Vector3(0, .7, 0), lat * sg * rnd(1.5, 5.5) + dir * rnd(0, 6) + Vector3(0, rnd(3.5, 8.0), 0), rnd(.24, .58), 0.0)], 4.5)
		if not b.und: _brota(q, P)
		return
	rec += paso; ult = q; prox_j -= paso; prox_s -= paso
	while prox_j <= 0.0: prox_j += .6; _jiron(P + Vector3(rnd(-.3, .3), rnd(-.3, .3), rnd(-.3, .3)), v * .12 + lat * rnd(-2, 2), rnd(2.0, 2.8), rnd(1.0, 1.8), rnd(.16, .28), 1.0, 1.0)
	if prox_s <= 0.0: prox_s = .9; _granos(P - dir * .5, 34, -dir * .7 + Vector3(0, .25, 0), 2.0, 9.0, .55, .8, .08, .35)
func _brota(q: Vector3, P: Vector3) -> void:
	bajo = false; op = 1.0; foco = P; bano = maxf(bano, .30); prox_j = 0.0; prox_s = 0.0; hist = []
	pv.destello(P, 5.0, .12, _col(ORO.lerp(Vector3.ONE, .5)), 1.5); _corona(q, 4.3, .5, 2.1, .70, Vector2(dir.x, dir.z) * .9); _corona(q, 2.5, .8, 3.1, .55, Vector2(dir.x, dir.z) * .5); _granos(q + Vector3(0, .3, 0), 190, Vector3(0, 1, 0) + dir * .9, 6.0, 20.0, .75, 1.5, .09); _duna(q, 2.3, .42, 7.0); var L := []
	for i in 18: var d := dir.rotated(Vector3.UP, rnd(-1.5, 1.5)); L.append(_ped(q + d * rnd(.2, .8) + Vector3(0, .3, 0), d * rnd(3, 10) + Vector3(0, rnd(5, 12), 0), rnd(.26, .76), 0.0))
	pedazos(L, 5.0)
# le pasó por debajo a un titán: el bulto revienta ahí y lo avienta
func lanza(p: Vector3) -> void:
	_corona(p, 3.6, .45, 1.7, .60, Vector2(dir.x, dir.z) * .6); _granos(p + Vector3(0, .3, 0), 110, Vector3(0, 1, 0) + dir * .35, 6.0, 17.0, .55, 1.3, .085); _duna(p, 1.8, .34, 6.0); var L := []
	for i in 10: var d := dir.rotated(Vector3.UP, rnd(-2.2, 2.2)); L.append(_ped(p + d * rnd(.3, .9) + Vector3(0, .3, 0), d * rnd(2, 6) + Vector3(0, rnd(6, 12), 0), rnd(.26, .66), 0.0))
	pedazos(L, 5.0)
func golpe(P: Vector3, fz := 1.0) -> void:
	if not cola: return
	var g := Vector3(P.x, 0, P.z); if bajo: _brota(g, P)
	para(); op = 0.0; bano = maxf(bano, .40 * fz); foco = P; halo.position = P; nuc.position = P
	pv.destello(P, 10.0 * fz, .18, _col(ORO.lerp(Vector3.ONE, .55)), 1.8); _corona(Vector3(P.x, 0, P.z), 4.6 * fz, .6, 2.9 * fz, .80, Vector2(dir.x, dir.z) * 1.3); _corona(Vector3(P.x, maxf(.0, P.y - .7), P.z), 2.6 * fz, .4, 3.4 * fz, .5, Vector2(dir.x, dir.z) * 1.0)
	_granos(P, int(260 * fz), dir * .9 + Vector3(0, .55, 0), 5.0, 22.0, .95, 1.7, .095, .5); _duna(g + dir * .5, 3.5 * fz, .62, 8.0); _duna(g - dir * 1.5, 2.2 * fz, .30, 7.0)
	for i in 7: var d := dir.rotated(Vector3.UP, rnd(-1.3, 1.3)); sueltas.append([P, d * rnd(5, 12) + Vector3(0, rnd(3, 8), 0), 0.0, rnd(.7, 1.15), rnd(1.3, 2.4), randf() * 9.0])   # las vendas se sueltan y vuelan
	if pv.mv and pv.mv.nets and absf(P.x) > Sim.L - 9.0: pv.mv.nets.sacudir(1 if P.x > 0 else -1, 1.5 * fz)
# ---------- vendas ----------
func _vendas(P: Vector3, dt: float) -> void:
	vmesh.clear_surfaces(); var V := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var t: float = pv.T
	if car > 0.0 and not on:   # se le desenredan y giran alrededor de la pierna, cerrándose sobre el balón
		for j in 3:
			var pts := []; var r := lerpf(1.35, .55, car)
			for i in 15: var u := i / 14.0; var a := t * 13.0 + j * TAU / 3 - u * 4.6; pts.append(cp + Vector3(cos(a) * r * (1.0 - u * .25), -.35 + u * 1.5 * (.4 + car), sin(a) * r * (1.0 - u * .25)))
			_tira(V, U, C, I, pts, .17, minf(1.0, car * 3.0))
	if on and not bajo:
		hist.push_front(P); if hist.size() > 12: hist.resize(12)
		if hist.size() > 2:
			var f := vel.normalized() if vel.length() > 1 else dir; var x := f.cross(Vector3.UP).normalized(); var y := x.cross(f)
			for j in 4:
				var pts := []; var n := 14; var lar := minf(4.6, 1.0 + hist.size() * .5)
				for i in n: var u := i / (n - 1.0); var a := t * 20.0 + j * TAU / 4 - u * 5.0; var r := .42 + .50 * u * sin(u * 7.0 - t * 24.0 + j) * .6 + .28 * u; pts.append(P - f * u * lar + x * cos(a) * r + y * sin(a) * r)
				_tira(V, U, C, I, pts, .21, 1.0)
	var viv := []
	for s in sueltas:
		s[2] += dt
		if s[2] >= s[3]: continue
		viv.append(s); s[1] = s[1] * exp(-2.2 * dt) + Vector3(0, -7.0 * dt, 0); s[0] += s[1] * dt; s[0].y = maxf(s[0].y, .1); var d: Vector3 = s[1].normalized(); var x2 := d.cross(Vector3.UP).normalized(); var pts := []
		for i in 11: var u := i / 10.0; pts.append(s[0] - d * u * s[4] + x2 * sin(u * 8.0 + t * 14.0 + s[5]) * .32 * u + Vector3(0, cos(u * 6.0 + t * 11.0 + s[5]) * .22 * u, 0))
		_tira(V, U, C, I, pts, .21, clampf((s[3] - s[2]) * 5.0, 0.0, 1.0))
	sueltas = viv
	if V.is_empty(): return
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_TEX_UV] = U; ar[Mesh.ARRAY_COLOR] = C; ar[Mesh.ARRAY_INDEX] = I; vmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
func _tira(V: PackedVector3Array, U: PackedVector2Array, C: PackedColorArray, I: PackedInt32Array, pts: Array, w: float, k: float) -> void:
	var cam := get_viewport().get_camera_3d(); if not cam: return
	var v0 := V.size(); var n := pts.size(); var lar := 0.0
	for i in n:
		var d: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized(); var tw := sin(i * .5 + v0) * .45; var sd := d.cross((cam.global_position - pts[i]).normalized()).normalized().rotated(d, tw) * w * (1.0 - .35 * float(i) / n); var nn := sd.cross(d).normalized(); var lu := .80 + .26 * absf(nn.dot(sol))
		if i > 0: lar += (pts[i] as Vector3).distance_to(pts[i - 1])
		V.append(pts[i] - sd); V.append(pts[i] + sd); U.append(Vector2(0, lar)); U.append(Vector2(1, lar)); C.append(Color(lu, lu, lu, k)); C.append(Color(lu, lu, lu, k))
		if i > 0: var q := v0 + i * 2; I.append_array([q - 2, q, q - 1, q - 1, q, q + 1])
