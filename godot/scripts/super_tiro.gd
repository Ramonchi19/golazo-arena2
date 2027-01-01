class_name SuperTiro
extends Node3D
# v395: el súper tiro. Cuatro momentos: la patada revienta el pasto, el balón rompe el aire, la tierra se abre a su paso y el golpe al portero empuja todo hacia la portería.
# Lo maneja PowerView: nace() al patear, tick() cada cuadro, golpe() cuando lo para el portero o entra.
var pv; var sim; var arena
var on := false; var o := Vector3(); var dir := Vector3(1, 0, 0); var ult := Vector3(); var rec := 0.0; var prox_aro := 0.0; var prox_luz := 0.0
var cola: Node3D; var mf: ShaderMaterial; var ma: ShaderMaterial; var casco: MeshInstance3D; var mcas: ShaderMaterial; var halo: MeshInstance3D; var mh: ShaderMaterial; var nuc: MeshInstance3D; var mn: ShaderMaterial; var op := 0.0
var S = null        # surco vivo
var tierra := Color("#7a5230"); var pasto := Color("#8aa048"); var sol := Vector3(-.3, .9, -.3)
func rnd(a: float, b: float) -> float: return randf_range(a, b)

func prepara() -> void:
	sim = pv.sim; arena = pv.arena
	if arena and arena.E.has("tierra_col"): tierra = Color(arena.E.tierra_col)
	if arena and arena.E.has("pasto"): var P: Dictionary = arena.E.pasto; pasto = Color(P.get("pasto_a", P.get("c_base", "#8aa048"))).lerp(Color(P.get("pasto_b", P.get("c_onda", "#6e8a3c"))), .5)
	if arena and arena.sun: sol = arena.sun.global_basis.z.normalized()
	cola = Node3D.new(); add_child(cola); cola.visible = false
	mf = pv._shm("cometa"); ma = pv._shm("cometa"); ma.set_shader_parameter("capa", 1.0); ma.set_shader_parameter("semilla", 17.0); mf.render_priority = 5; ma.render_priority = 6
	var a := _mi(_tubo(1.0, 7.4, .2), mf, cola); var b := _mi(_tubo(.60, 4.9, .1), ma, cola); a.extra_cull_margin = 8; b.extra_cull_margin = 8
	mcas = pv._shm("presion"); mcas.set_shader_parameter("modo", 1.0); mcas.set_shader_parameter("k", 1.0); mcas.render_priority = 7; casco = _mi(_casco(1.15, 1.5), mcas, cola)
	mh = pv._shm("brillo"); mh.set_shader_parameter("col", Vector3(1.0, .46, .10)); mh.set_shader_parameter("dureza", 2.2); mh.set_shader_parameter("adelanto", 1.5); mh.render_priority = 7; halo = _mi(pv._quad(), mh, self); halo.scale = Vector3.ONE * 5.4; halo.extra_cull_margin = 6
	mn = pv._shm("brillo"); mn.set_shader_parameter("col", Vector3(1.0, .93, .74)); mn.set_shader_parameter("dureza", 1.5); mn.set_shader_parameter("adelanto", 1.7); mn.render_priority = 8; nuc = _mi(pv._quad(), mn, self); nuc.scale = Vector3.ONE * 2.3; nuc.extra_cull_margin = 4
	halo.visible = false; nuc.visible = false; _banco()
func _mi(mesh: Mesh, m: Material, padre: Node) -> MeshInstance3D:
	var q := MeshInstance3D.new(); q.mesh = mesh; q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; padre.add_child(q); return q
# tubo del balón (z=0) hacia atrás (z+): gordo tantito detrás del balón y se afila
func _tubo(r: float, l: float, ade: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nz := 18; var na := 14
	for i in nz + 1:
		var y := float(i) / nz; var rr := r * (.50 + .55 * smoothstep(0.0, .14, y)) * pow(1.0 - y, .62) + .03; var z := -ade + y * l
		for j in na + 1:
			var a := float(j) / na * TAU; st.set_uv(Vector2(float(j) / na, y)); st.set_normal(Vector3(cos(a), sin(a), 0)); st.add_vertex(Vector3(cos(a) * rr, sin(a) * rr, z))
	for i in nz:
		for j in na: var q := i * (na + 1) + j; var w := q + na + 1; for v in [q, w, q + 1, q + 1, w, w + 1]: st.add_index(v)
	return st.commit()
# casco de aire delante del balón: abierto hacia atrás, como proa de barco
func _casco(r: float, l: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nz := 10; var na := 18
	for i in nz + 1:
		var y := float(i) / nz; var rr := r * pow(y, .55); var z := -.95 + y * l
		for j in na + 1:
			var a := float(j) / na * TAU; var n := Vector3(cos(a) * .8, sin(a) * .8, -(1.0 - y) - .15).normalized(); st.set_uv(Vector2(float(j) / na, y)); st.set_normal(n); st.add_vertex(Vector3(cos(a) * rr, sin(a) * rr, z))
	for i in nz:
		for j in na: var q := i * (na + 1) + j; var w := q + na + 1; for v in [q, w, q + 1, q + 1, w, w + 1]: st.add_index(v)
	return st.commit()

# ---------------- la tierra abierta ----------------
class Surco:
	var pts := []; var nodo: MeshInstance3D; var hol: MeshInstance3D; var m: ShaderMaterial; var mo: ShaderMaterial; var t := 0.0; var ult := 0.0; var sd := 0.0; var largo := 0.0; var idx := 0; var sucio := false; var sigue := false; var cerrado := false; var fin_ancho := false; var todo := []   # todo = [[malla, hollín]] de los tramos ya terminados
	# perfil: [lado, alto, centro, pasto, fuerza]
	const PF := [[-1.34, 0.0, 0.0, .95, 0.0], [-1.08, .07, 0.0, .85, .8], [-.84, .36, .0, .42, 1.0], [-.60, .24, .30, .0, 1.0], [-.34, .03, .78, .0, 1.0], [0.0, .0, 1.0, .0, 1.0], [.34, .03, .78, .0, 1.0], [.60, .24, .30, .0, 1.0], [.84, .36, .0, .42, 1.0], [1.08, .07, 0.0, .85, .8], [1.34, 0.0, 0.0, .95, 0.0]]
	var pf: Array = PF; var asp := 1.0   # asp: qué tan dispareja sale la tierra
	func r(n: float) -> float: return fposmod(sin(n * 12.9898 + sd) * 43758.5453, 1.0)
	func punto(p: Vector2, ancho: float, fz: float) -> void:
		if pts.size() > 0: largo += p.distance_to(pts[-1][0])
		var i := float(idx); idx += 1; pts.append([p, ancho * (1.0 + asp * (-.22 + .44 * r(i))), fz, t, 1.0 + asp * (r(i + 31.0) - .55), 1.0 + asp * (r(i + 77.0) - .55), (r(i + 5.0) - .5) * .34 * asp]); ult = t; sucio = true
	func malla() -> void:
		sucio = false; var n := pts.size()
		if n < 2: return
		var k := pf.size(); var V := PackedVector3Array(); var H := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var N := PackedVector3Array(); N.resize(n * k); N.fill(Vector3.ZERO)
		var hV := PackedVector3Array(); var hC := PackedColorArray(); var hI := PackedInt32Array()
		for i in n:
			var a: Vector2 = pts[maxi(i - 1, 0)][0]; var b: Vector2 = pts[mini(i + 1, n - 1)][0]; var d := (b - a).normalized(); var lat := Vector2(-d.y, d.x); var P: Array = pts[i]
			var ent := 1.0   # solo la primera y la última punta se afilan
			if not sigue: ent = minf(ent, i / 2.0)
			if not cerrado: ent = minf(ent, (n - 1 - i) / 1.0 + (.55 if fin_ancho else 0.0))
			ent = clampf(ent, 0.0, 1.0); var w: float = P[1] * (.35 + .65 * ent)
			for q in k:
				var f: Array = pf[q]; var s: float = f[0]; var al: float = f[1] * (P[4] if s < 0 else P[5]) * P[2] * (.2 + .8 * ent); var e: Vector2 = P[0] + lat * (s * w + P[6]) + d * (s * s * -.35)   # el borde se barre hacia atrás
				e.x = clampf(e.x, -Sim.L - .6, Sim.L + .6); e.y = clampf(e.y, -Sim.HW, Sim.HW); V.append(Vector3(e.x, al, e.y)); H.append(Vector2(P[3], 0)); C.append(Color(P[3] / 100.0, f[2], f[3], f[4] * minf(1.0, P[2] * 1.6)))
			for s2 in [-2.5, -1.0, 0.0, 1.0, 2.5]:
				var e2: Vector2 = P[0] + lat * s2 * w; hV.append(Vector3(clampf(e2.x, -Sim.L, Sim.L), .018, clampf(e2.y, -Sim.HW, Sim.HW))); hC.append(Color(P[3] / 100.0, 1.0 - absf(s2) / 2.5, 0, P[2] * (.0 if (i == 0 and not sigue) or (i == n - 1 and not cerrado) else 1.0)))
			if i > 0:
				for q in k - 1:
					var v0 := (i - 1) * k + q; var v1 := i * k + q
					for tr in [[v0, v1, v0 + 1], [v0 + 1, v1, v1 + 1]]:
						var nn := (V[tr[1]] - V[tr[0]]).cross(V[tr[2]] - V[tr[0]])
						if nn.y < 0: nn = -nn
						for v in tr: I.append(v); N[v] += nn
				for q in 4: var h0 := (i - 1) * 5 + q; var h1 := i * 5 + q; hI.append_array([h0, h1, h0 + 1, h0 + 1, h1, h1 + 1])
		for v in N.size(): N[v] = N[v].normalized() if N[v].length_squared() > 1e-9 else Vector3.UP
		var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_NORMAL] = N; ar[Mesh.ARRAY_COLOR] = C; ar[Mesh.ARRAY_TEX_UV] = H; ar[Mesh.ARRAY_INDEX] = I   # la hora va en UV: el color solo guarda 256 pasos y se brincaba
		var am := nodo.mesh as ArrayMesh; am.clear_surfaces(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		var hr := []; hr.resize(Mesh.ARRAY_MAX); hr[Mesh.ARRAY_VERTEX] = hV; hr[Mesh.ARRAY_COLOR] = hC; hr[Mesh.ARRAY_INDEX] = hI
		var hm := hol.mesh as ArrayMesh; hm.clear_surfaces(); hm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, hr)
const VIDA := 9.0
func _surco() -> Surco:
	var s := Surco.new(); s.sd = randf() * 90.0; s.m = pv._shm("surco"); s.mo = pv._shm("hollin"); s.mo.render_priority = -1; s.m.render_priority = 0
	for p in [["tierra", tierra], ["pasto", pasto]]: s.m.set_shader_parameter(p[0], p[1])
	s.m.set_shader_parameter("sol", sol); s.m.set_shader_parameter("vida", VIDA); s.mo.set_shader_parameter("vida", VIDA)
	var caja := Node3D.new(); add_child(caja)
	var tramo := func(): s.nodo = _mi(ArrayMesh.new(), s.m, caja); s.hol = _mi(ArrayMesh.new(), s.mo, caja); s.nodo.custom_aabb = AABB(Vector3(-40, -1, -25), Vector3(80, 4, 50)); s.hol.custom_aabb = s.nodo.custom_aabb
	tramo.call()
	pv.fxfn(func(e, _dt):
		s.t = e.t; s.m.set_shader_parameter("ahora", e.t); s.mo.set_shader_parameter("ahora", e.t)
		if s.sucio:
			if s.pts.size() > 12: s.cerrado = true; s.malla(); s.cerrado = false; s.pts = s.pts.slice(s.pts.size() - 2); s.sigue = true; tramo.call()
			s.malla()
		return e.t - s.ult < VIDA
	, caja)
	return s

# ---------------- pedazos de cancha: pasto arriba, tierra abajo ----------------
static var _ces: ArrayMesh = null; static var _ces_sh: Shader = null
func _cesped() -> ArrayMesh:
	if _ces: return _ces
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 7; var A := []; var B := []
	for i in n: var a := TAU * i / n; var r := .5 * (.74 + .42 * fposmod(sin(i * 7.7) * 31.7, 1.0)); A.append(Vector3(cos(a) * r, .13, sin(a) * r)); B.append(Vector3(cos(a) * r * .68, -.17 - .08 * fposmod(sin(i * 3.1) * 17.0, 1.0), sin(a) * r * .68))
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color): var nn := (b - a).cross(c - a).normalized(); nn = nn if nn.dot((a + b + c) / 3.0) > 0 else -nn; for v in [a, b, c]: st.set_normal(nn); st.set_color(col); st.add_vertex(v)
	for i in n:
		var j := (i + 1) % n; tri.call(Vector3(0, .17, 0), A[i], A[j], Color(1, 0, 0)); tri.call(A[i], B[i], A[j], Color(0, 0, 0)); tri.call(A[j], B[i], B[j], Color(0, 0, 0)); tri.call(Vector3(0, -.24, 0), B[j], B[i], Color(0, .4, 0))
	_ces = st.commit(); return _ces
const CES_SH := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled; uniform vec3 tierra : source_color; uniform vec3 pasto : source_color; uniform vec3 sol; varying vec3 wn; varying vec4 vc; varying vec3 lp; varying float ca; float h(vec3 p){ return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.7))) * 43758.5); } void vertex(){ vc = COLOR; ca = INSTANCE_CUSTOM.x; lp = VERTEX; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); } void fragment(){ float g = h(lp * 13.0 + 50.0); vec3 c = mix(tierra * (0.62 + 0.5 * g) * (1.0 - 0.35 * vc.g), pasto * (0.78 + 0.42 * g), step(0.5, vc.r)); c *= 0.44 + 0.84 * clamp(dot(normalize(wn), normalize(sol)), 0.0, 1.0); ALBEDO = mix(c, vec3(1.0, 0.32, 0.04) * 1.3, ca * (1.0 - vc.r) * (0.35 + 0.65 * g)); }"
# L = [lugar, velocidad, giro(vec), base, tamaño, calor]; brincan, rebotan y se quedan regados. Un solo banco (un dibujo) por tiro
const TOPE := 150
var banco: Array = []; var libre := 0; var mmb: MultiMesh = null
func _banco() -> void:
	if not _ces_sh: _ces_sh = Shader.new(); _ces_sh.code = CES_SH
	var m := ShaderMaterial.new(); m.shader = _ces_sh; m.set_shader_parameter("tierra", tierra); m.set_shader_parameter("pasto", pasto); m.set_shader_parameter("sol", sol)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = _cesped(); mm.instance_count = TOPE
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 30, 52)); add_child(mi); mmb = mm; banco.resize(TOPE)
	for i in TOPE: mm.set_instance_color(i, Color.WHITE); mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
func pedazos(L: Array, vida: float) -> void:
	for q in L: q.append_array([pv.T, vida, 0]); banco[libre] = q; libre = (libre + 1) % TOPE
func _mueve_pedazos(dt: float) -> void:
	if mmb == null: return
	for i in TOPE:
		var q = banco[i]
		if q == null: continue
		var t: float = pv.T - q[6]; var fin := clampf((float(q[7]) - t) / .7, 0.0, 1.0)
		if fin <= 0.0: mmb.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); banco[i] = null; continue
		if q[8] == 2 and fin >= 1.0: continue
		var v: Vector3 = q[1]; var p: Vector3 = q[0]
		if q[8] == 0:
			v.y -= 27.0 * dt; p += v * dt; var w: Vector3 = q[2]
			if w.length() > .01: q[3] = (q[3] as Basis).rotated(w.normalized(), w.length() * dt)
			var piso: float = q[4] * .16
			if p.y < piso and v.y < 0:
				p.y = piso
				if v.y < -4.5: v = Vector3(v.x * .48, -v.y * .30, v.z * .48); q[2] = w * .5
				else: v = Vector3.ZERO; q[8] = 1
			q[0] = p; q[1] = v
		elif t > .9: q[8] = 2   # ya quieto y frío: no se vuelve a tocar hasta que se va
		mmb.set_instance_transform(i, Transform3D((q[3] as Basis).scaled(Vector3.ONE * float(q[4]) * fin), p)); mmb.set_instance_custom_data(i, Color(float(q[5]) * pow(clampf(1.0 - t / .55, 0.0, 1.0), 1.5), 0, 0, 0))
func _ped(p: Vector3, v: Vector3, tam: float, calor := .0) -> Array: return [p, v, Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized() * rnd(5, 15), Basis.from_euler(Vector3(rnd(-.6, .6), rnd(0, TAU), rnd(-.6, .6))), tam, calor]

# ---------------- aros de aire ----------------
func aro(p: Vector3, eje: Vector3, r0: float, r1: float, dur: float, modo := 0.0, col := Vector3(1.0, .95, .84)) -> void:
	var m: ShaderMaterial = pv._shm("presion"); m.set_shader_parameter("modo", modo); m.set_shader_parameter("semilla", randf() * 40.0); m.set_shader_parameter("tinte", col); m.render_priority = 4 if modo > 1.5 else 6
	var n := _mi(pv._quad(2.0), m, self); var z := eje.normalized(); var x := (Vector3.UP if absf(z.y) < .9 else Vector3.RIGHT).cross(z).normalized(); var B := Basis(x, z.cross(x), z); n.position = p
	pv.fxfn(func(e, _dt): var k := minf(e.t / dur, 1.0); var r := lerpf(r0, r1, 1.0 - pow(1.0 - k, 2.4)); n.basis = B.scaled(Vector3.ONE * r); m.set_shader_parameter("k", k); return k < 1.0, n)

# ---------------- momentos ----------------
func nace(x: float, z: float, dx: float, dz: float) -> void:
	if not cola: prepara()
	var l := maxf(.01, sqrt(dx * dx + dz * dz)); dir = Vector3(dx / l, 0, dz / l); o = Vector3(x, 0, z); ult = o; rec = 0.0; on = true; prox_aro = 2.6; prox_luz = 0.0; op = 0.0; S = _surco(); S.punto(Vector2(x, z) - Vector2(dir.x, dir.z) * .9, .5, .5)
	var P := o + Vector3(0, .5, 0); var lat := Vector3(-dir.z, 0, dir.x)
	pv.destello(P, 8.5, .16, Color(1.0, .90, .66), 1.7); pv.luz_piso(P, 13.0, .45, Color(1.0, .58, .22), .75)
	aro(P + dir * .5, dir, .5, 3.4, .30); aro(o + Vector3(0, .07, 0), Vector3.UP, .6, 5.4, .42, 2.0)
	pv.chispazos(P, 26, 8.0, 20.0, Color(1.0, .55, .16), .5, -dir * .5); var L := []
	for i in 20:   # el pasto revienta hacia atrás y a los lados
		var a := rnd(-1.25, 1.25); var d := (-dir).rotated(Vector3.UP, a); L.append(_ped(o + d * rnd(.3, .9) + Vector3(0, .15, 0), d * rnd(3.5, 10.0) + Vector3(0, rnd(4.5, 11.0), 0), rnd(.28, .85), .5))
	pedazos(L, VIDA - 1.0); pv._vaho(o + Vector3(0, .3, 0), -dir, 5, 1.5, .42)
func para() -> void: on = false; S = null
# v399: por dónde va de verdad (la curva del tiro no está en b.vx/b.vz): el rumbo del efecto sigue al balón
var _pa := Vector3.INF
func _rumbo_real(b, v: Vector3) -> Vector3:
	var q := Vector3(b.x, 0, b.z); var m := q - _pa; _pa = q
	if not on or not m.is_finite() or m.length() < .05 or m.length() > 4.0: return v
	m = m.normalized(); dir = dir.lerp(m, .6).normalized(); return dir * Vector2(v.x, v.z).length() + Vector3(0, v.y, 0)
func tick(b, dt: float) -> void:
	if not cola: return
	_mueve_pedazos(dt)
	var P := Vector3(b.x, maxf(b.y, .4), b.z); var v := _rumbo_real(b, Vector3(b.vx, b.vy, b.vz))
	op = move_toward(op, 1.0 if on else 0.0, dt / (.05 if on else .10)); var ve := op > .01; cola.visible = ve; halo.visible = ve; nuc.visible = ve
	if ve:
		if on: cola.position = P; halo.position = P; nuc.position = P
		if on and v.length() > 1.0: cola.basis = Basis.looking_at(v.normalized(), Vector3.UP)
		var kl := clampf(rec / 5.5, .22, 1.0) * (1.0 if on else op); cola.scale = Vector3(op, op, kl); var tt: float = pv.T
		for m in [mf, ma]: m.set_shader_parameter("t", tt); m.set_shader_parameter("fuerza", op)
		mcas.set_shader_parameter("k", op * (.8 + .2 * sin(tt * 60.0))); mh.set_shader_parameter("k", op * (.72 + .10 * sin(tt * 47.0))); mn.set_shader_parameter("k", op * 1.25)
	if not on: return
	var q := Vector3(b.x, 0, b.z); var paso := q.distance_to(ult)
	if paso > 6.0: para(); return
	var alto := clampf(1.0 - maxf(0.0, float(b.y) - 1.9) / 1.6, .12, 1.0); var lat := Vector3(-dir.z, 0, dir.x)
	while paso >= .42:   # un punto de surco cada 42 cm aunque el balón avance casi un metro por cuadro
		ult = ult.move_toward(q, .42); rec += .42; paso -= .42
		var gr := clampf(rec / 2.2, .35, 1.0); S.punto(Vector2(ult.x, ult.z), 1.02 * gr, alto * gr)
		if randf() < .85 * alto:
			var sg := 1.0 if randf() < .5 else -1.0; var L := [_ped(ult + lat * sg * rnd(.5, .95) + Vector3(0, .2, 0), lat * sg * rnd(2.0, 7.0) + dir * rnd(-1.0, 7.0) + Vector3(0, rnd(3.5, 9.5), 0), rnd(.22, .66) * alto, .9)]
			if randf() < .6: L.append(_ped(ult - lat * sg * rnd(.9, 1.15) + Vector3(0, .18, 0), -lat * sg * rnd(.4, 1.6) + Vector3(0, rnd(1.0, 3.0), 0), rnd(.34, .80) * alto, .5))   # pedazo grande volcado en la orilla
			pedazos(L, VIDA - 1.5)
		if rec > prox_aro: prox_aro += 4.4; aro(Vector3(ult.x, P.y, ult.z), v if v.length() > 1 else dir, .7, 2.7, .30)
	prox_luz -= dt
	if prox_luz <= 0: prox_luz = .08; pv.luz_piso(P, 7.5, .26, Color(1.0, .50, .16), .42); pv.chispazos(P - dir * .6, 4, 3.0, 10.0, Color(1.0, .5, .14), .4, -dir * .4)
# el balón se estrella (portero o red): todo lo que traía sigue de largo
func golpe(P: Vector3, fz := 1.0) -> void:
	if not cola: return
	var g := Vector3(P.x, 0, P.z); var lat := Vector3(-dir.z, 0, dir.x); var S0 = S; para()
	pv.destello(P, 11.0 * fz, .15, Color(1.0, .93, .74), 1.9); pv.luz_piso(g, 19.0 * fz, .5, Color(1.0, .62, .26), .85)
	aro(P, dir, .8, 5.0 * fz, .24); aro(g + Vector3(0, .07, 0), Vector3.UP, 1.0, 8.5 * fz, .42, 2.0)
	var F = S0; var fin := Vector2(g.x, g.z) + Vector2(dir.x, dir.z) * .25
	if F != null and F.pts.size() > 2 and fin.distance_to(F.pts[-1][0]) < 4.0:   # la zanja llega hasta los pies y ahí se ensancha y se amontona
		var p0: Vector2 = F.pts[-1][0]; var np := maxi(2, int(p0.distance_to(fin) / .42))
		F.fin_ancho = true
		for i in np: F.punto(p0.lerp(fin, float(i + 1) / np), lerpf(1.02, 1.55, float(i + 1) / np), lerpf(F.pts[-1][2], 1.15, .5))
	pv.chispazos(P, int(40 * fz), 9.0, 26.0, Color(1.0, .60, .18), .55, dir); pv.brasas(P, dir * .9, int(16 * fz)); var L := []
	for i in int(26 * fz):   # la tierra que venía empujando sale en abanico hacia la portería
		var d := dir.rotated(Vector3.UP, rnd(-1.0, 1.0)); L.append(_ped(g - dir * rnd(.2, 1.4) + lat * rnd(-.9, .9) + Vector3(0, .2, 0), d * rnd(3.0, 12.0) + Vector3(0, rnd(3.0, 10.5), 0), rnd(.24, .80), .8))
	for i in int(17 * fz):   # montón que se queda al final de la zanja, volcado hacia adelante
		var a := rnd(-1.35, 1.35); var d2 := dir.rotated(Vector3.UP, a); L.append([g - dir * .55 + d2 * rnd(.75, 1.45) + Vector3(0, rnd(.08, .30), 0), Vector3(0, .01, 0), Vector3.ZERO, Basis(dir.cross(Vector3.UP).rotated(Vector3.UP, a).normalized(), -rnd(.3, 1.0)) * Basis.from_euler(Vector3(0, rnd(0, TAU), 0)), rnd(.40, 1.15), .9])
	pedazos(L, VIDA - 1.0); pv._vaho(g + Vector3(0, .4, 0), dir, 6, 1.7, .40)
	if pv.mv and pv.mv.nets and absf(P.x) > Sim.L - 9.0: pv.mv.nets.sacudir(1 if P.x > 0 else -1, 1.5 * fz)   # el aire le pega a la red
