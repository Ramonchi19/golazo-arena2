class_name PowerView extends Node3D
# Dibujo de los poderes copiado de la web (index.html: bombMesh, peelMesh, stormCloud, iceSpikes, tornadoMesh, meteorMesh,
# gloveMesh, shieldDome, turboTrails, superAura, mudBubbles, VFX95: freeze/vines/wrap/gust/magnet/spike, blastFx, craterFx).
# La lógica vive en sim.gd; aquí solo se dibuja.

var arena: Arena
var mv: Node        # match_view (textos, sonido)
var mfx: MatchFX
var sim: Sim
var T := 0.0
var fns: Array = []          # efectos con función de cada cuadro (fxFn de la web)
var sky_flash := 0.0; var sky_base := Color.BLACK
const LOCAL := {}

# ---------------- partículas (part() de la web: cubitos de .14) ----------------
const NP := 260
var pmm: MultiMesh; var pmi: MultiMeshInstance3D
var P_pos := PackedVector3Array(); var P_vel := PackedVector3Array(); var P_life := PackedFloat32Array(); var P_max := PackedFloat32Array()
var P_g := PackedFloat32Array(); var P_size := PackedFloat32Array(); var P_rot := PackedVector3Array(); var P_col: Array = []; var p_idx := 0

func _ready() -> void:
	pmm = MultiMesh.new(); pmm.transform_format = MultiMesh.TRANSFORM_3D; pmm.use_colors = true
	var bm := BoxMesh.new(); bm.size = Vector3.ONE * .14; pmm.mesh = bm; pmm.instance_count = NP
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.render_priority = 2
	pmi = MultiMeshInstance3D.new(); pmi.multimesh = pmm; pmi.material_override = m; pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pmi.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 200, 400)); add_child(pmi)
	P_pos.resize(NP); P_vel.resize(NP); P_life.resize(NP); P_max.resize(NP); P_g.resize(NP); P_size.resize(NP); P_rot.resize(NP); P_col.resize(NP)
	for i in NP: P_col[i] = Color.WHITE; pmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	if arena and arena.env: sky_base = arena.env.background_color

static func hx(c) -> Color: return Color.hex((int(c) << 8) | 0xff)
func rnd(a: float, b: float) -> float: return randf_range(a, b)

func part(x: float, y: float, z: float, vx: float, vy: float, vz: float, col, life: float, g := 0.0, size := 1.0) -> void:
	var i := p_idx % NP; p_idx += 1
	P_pos[i] = Vector3(x, y, z); P_vel[i] = Vector3(vx, vy, vz); P_life[i] = life; P_max[i] = life; P_g[i] = g; P_size[i] = size
	P_col[i] = col if col is Color else hx(col); P_rot[i] = Vector3(randf() * 6, randf() * 6, 0)

func burst(x: float, y: float, z: float, col, n := 6, sp := 6.0) -> void:
	for i in int(n):
		var a := rnd(0, TAU); var e := rnd(-.3, 1)
		part(x, y, z, cos(a) * rnd(1, sp), e * sp, sin(a) * rnd(1, sp), col, rnd(.25, .55), 12, rnd(.6, 1.4))

func _parts(dt: float) -> void:
	for i in NP:
		if P_life[i] <= 0: continue
		P_life[i] -= dt
		if P_life[i] <= 0: pmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
		var v := P_vel[i]; v.y -= P_g[i] * dt; var p := P_pos[i] + v * dt
		if p.y < .05: p.y = .05; v.y *= -.3; v.x *= .7; v.z *= .7
		P_vel[i] = v; P_pos[i] = p; P_rot[i] += Vector3(dt * 6, dt * 5, 0)
		var c: Color = P_col[i]; c.a = minf(1, P_life[i] / P_max[i] * 1.6)
		pmm.set_instance_color(i, c)
		pmm.set_instance_transform(i, Transform3D(Basis.from_euler(P_rot[i]).scaled(Vector3.ONE * P_size[i]), p))

# ---------------- materiales y geometría ----------------
func basic(col, op := 1.0, add := false, dbl := false, tex: Texture2D = null) -> StandardMaterial3D:
	var c: Color = col if col is Color else hx(col)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c, op)
	if op < 1 or add or tex:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; m.render_priority = 1
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if dbl: m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex: m.albedo_texture = tex
	return m
func lam(col, emi = 0, op := 1.0, dbl := false) -> ShaderMaterial:
	var c: Color = col if col is Color else hx(col)
	var sm := ShaderMaterial.new(); sm.shader = arena.lambert_shader(0 if op < 1 else 3, false, false, dbl, op < 1)
	sm.set_shader_parameter("col", Color(c, op)); var e: Color = emi if emi is Color else hx(emi)
	sm.set_shader_parameter("emi", Vector3(e.r, e.g, e.b)); arena._light_params(sm)
	if op < 1: sm.render_priority = 1
	return sm
func M(mesh: Mesh, mat: Material, parent: Node3D = null, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.position = pos
	(parent if parent else self).add_child(mi); return mi
func sphere(r: float, seg := 16, rings := 12) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = seg; s.rings = rings; return s
func cyl(rt: float, rb: float, h: float, seg := 16, caps := true) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = rt; c.bottom_radius = rb; c.height = h; c.radial_segments = seg; c.rings = 1; c.cap_top = caps; c.cap_bottom = caps; return c
func torus(r: float, tube: float, rs := 6, seg := 28) -> TorusMesh:   # en el plano XZ (la web lo gira para dejarlo acostado)
	var t := TorusMesh.new(); t.inner_radius = r - tube; t.outer_radius = r + tube; t.rings = seg; t.ring_segments = rs; return t
func flat(mesh: Mesh) -> ArrayMesh:      # flatShading de three
	var st := SurfaceTool.new(); st.create_from(mesh, 0); st.deindex(); st.generate_normals(); return st.commit()
func poly(r: float, detail := 1) -> ArrayMesh:   # icosaedro/dodecaedro facetado
	return flat(sphere(r, 6 + detail * 3, 3 + detail * 2))
func disc(r: float, seg := 40, r0 := 0.0) -> ArrayMesh:   # CircleGeometry / RingGeometry acostado en el piso
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var n := PackedVector3Array(); var idx := PackedInt32Array()
	for j in seg + 1:
		var a := float(j) / seg * TAU; var c := cos(a); var s := sin(a)
		v.append(Vector3(c * r0, 0, s * r0)); uv.append(Vector2(.5 + c * r0 / r * .5, .5 + s * r0 / r * .5)); n.append(Vector3.UP)
		v.append(Vector3(c * r, 0, s * r)); uv.append(Vector2(.5 + c * .5, .5 + s * .5)); n.append(Vector3.UP)
	for j in seg:
		var a := j * 2; idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return am
func tube(pts: Array, r: float, seg := 24, rs := 6) -> ArrayMesh:   # TubeGeometry sobre CatmullRom
	var P := []; var n := pts.size()
	for i in seg + 1:
		var u := float(i) / seg * (n - 1); var k := mini(int(u), n - 2); var t := u - k
		var p0: Vector3 = pts[maxi(k - 1, 0)]; var p1: Vector3 = pts[k]; var p2: Vector3 = pts[k + 1]; var p3: Vector3 = pts[mini(k + 2, n - 1)]
		P.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nrm := Vector3.RIGHT
	var rings := []
	for i in P.size():
		var tg: Vector3 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized()
		if i == 0: nrm = tg.cross(Vector3.UP if absf(tg.y) < .9 else Vector3.RIGHT).normalized()
		nrm = (nrm - tg * nrm.dot(tg)).normalized(); var bn := tg.cross(nrm)
		var ring := []
		for j in rs + 1:
			var a := float(j) / rs * TAU; ring.append(nrm * cos(a) + bn * sin(a))
		rings.append(ring)
	for i in P.size() - 1:
		for j in rs:
			var q := [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]
			for e in q:
				var d: Vector3 = rings[e[0]][e[1]]; st.set_normal(d); st.add_vertex(P[e[0]] + d * r)
	return st.commit()

func fxfn(f: Callable, n: Node3D = null, st := {}) -> Dictionary:
	var e := {"f": f, "n": n, "hn": n != null, "t": 0.0}; e.merge(st); fns.append(e); return e

# ---------------- cada cuadro ----------------
func tick(dt: float) -> void:
	T += dt; _parts(dt)
	for i in range(fns.size() - 1, -1, -1):
		var e: Dictionary = fns[i]; e.t += dt
		var alive := true
		if e.hn and not is_instance_valid(e.n): alive = false   # el nodo ya se liberó (aunque compare igual a null)
		else: alive = e.f.call(e, dt)
		if not alive:
			if e.hn and is_instance_valid(e.n) and not e.get("keep", false): e.n.queue_free()
			fns.remove_at(i)
	if sky_flash > 0 and arena and arena.env:
		sky_flash -= dt; var k := maxf(0, sky_flash) / .5; var f := 1.0 if sin(T * 50) > 0 else .4
		arena.env.background_color = sky_base.lerp(Color("#eaffff"), k * f)
		if sky_flash <= 0: arena.env.background_color = sky_base

# ---------------- piezas comunes ----------------
# v328: zona de impacto con shader propio (degradado, aro segmentado, cuenta regresiva, ondas, ícono)
const ZONA_COL := {"bomba": [Color(1.0, .16, .12), Color(1.0, .72, .55)], "meteorito": [Color(1.0, .42, .08), Color(1.0, .9, .5)],
	"rayo": [Color(.25, .75, 1.0), Color(.85, .97, 1.0)], "": [Color(1, 1, 1), Color(1, 1, 1)]}
var _zona_sh: Shader
var _iconos := {}
func zona(x: float, z: float, r: float, tipo: String, dur: float, keep := false) -> MeshInstance3D:
	if not _zona_sh: _zona_sh = load("res://shaders/zona.gdshader")
	var qm := QuadMesh.new(); qm.size = Vector2(2, 2); qm.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new(); m.shader = _zona_sh; m.render_priority = 3
	var cc: Array = ZONA_COL.get(tipo, ZONA_COL[""])
	m.set_shader_parameter("col", cc[0]); m.set_shader_parameter("col2", cc[1])
	m.set_shader_parameter("chispas", 1.0 if tipo == "rayo" else 0.0); m.set_shader_parameter("calor", 1.0 if tipo == "meteorito" else 0.0)
	m.set_shader_parameter("segs", clampf(round(r * 3.2), 12, 28))
	m.set_shader_parameter("icono", _icono(tipo))
	var q := M(qm, m, null, Vector3(x, .08, z)); q.scale = Vector3(r, 1, r); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fxfn(func(e, dt):
		if not is_instance_valid(q): return false   # el meteorito la quita al caer
		var k: float = minf(1, e.t / dur)
		var ent: float = minf(1, e.t / .14); var esc: float = 1.0 + .25 * pow(1.0 - ent, 2.0)   # entra cerrándose
		q.scale = Vector3(r * esc, 1, r * esc)
		var sale: float = 0.0 if keep else clampf((e.t - dur) / .25, 0, 1)
		m.set_shader_parameter("prog", k); m.set_shader_parameter("tiempo", e.t); m.set_shader_parameter("aparece", ent * (1.0 - sale))
		m.set_shader_parameter("icono_a", clampf(e.t / .1, 0, 1) * (1.0 - smoothstep(.25, .6, e.t / maxf(dur, .3))) * .9)
		return keep or e.t < dur + .25
	, q)
	return q
func target_fx(x: float, z: float, r: float, col, dur: float, tipo := "") -> void:
	if tipo == "": tipo = "rayo" if int(col) == 0x7fe8ff else "bomba"
	zona(x, z, r, tipo, dur)

var _suave_t: Texture2D
func _suave() -> Texture2D:   # mancha redonda de orillas suaves
	if _suave_t: return _suave_t
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for yy in 64:
		for xx in 64:
			var d := Vector2(xx - 31.5, yy - 31.5).length() / 31.5; im.set_pixel(xx, yy, Color(1, 1, 1, clampf(1.0 - d, 0, 1) ** 1.4))
	_suave_t = ImageTexture.create_from_image(im); return _suave_t

# v330: tierra arrancada (surco del tornado): manchas oscuras de orillas irregulares que se enciman y forman una franja
var _tierra_t: Texture2D
func _tierra_tex() -> Texture2D:
	if _tierra_t: return _tierra_t
	var nz := FastNoiseLite.new(); nz.frequency = .09; nz.fractal_octaves = 3
	var nf := FastNoiseLite.new(); nf.frequency = .35; nf.seed = 7
	var N := 128; var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for yy in N:
		for xx in N:
			var d := Vector2(xx - 63.5, yy - 63.5).length() / 63.5
			var orilla := .72 + nz.get_noise_2d(xx, yy) * .35
			var a := clampf((orilla - d) / .12, 0, 1)
			var gr := .5 + nf.get_noise_2d(xx, yy) * .5   # grumos
			var c := Color(.20, .13, .07).lerp(Color(.33, .22, .12), gr)
			im.set_pixel(xx, yy, Color(c.r, c.g, c.b, a * (.75 + .25 * gr)))
	im.generate_mipmaps(); _tierra_t = ImageTexture.create_from_image(im); return _tierra_t
func _tierra(x: float, z: float, _ang: float, tam := 1.0) -> void:   # v346
	var n := quemado(Vector3(x, 0, z), 1.9 * tam, 7.0, .01); (n.material_override as ShaderMaterial).set_shader_parameter("carbon", Color(.36, .24, .13))
# íconos blancos del centro, dibujados por código (sin texto)
func _icono(tipo: String) -> Texture2D:
	if _iconos.has(tipo): return _iconos[tipo]
	var N := 96; var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var rayo := PackedVector2Array([Vector2(.58, .04), Vector2(.22, .56), Vector2(.46, .56), Vector2(.36, .96), Vector2(.80, .40), Vector2(.54, .40), Vector2(.66, .04)])
	for yy in N:
		for xx in N:
			var al := 0.0
			for sy in 3:   # 3x3 submuestras para orillas suaves
				for sx in 3:
					var u := Vector2((xx + (sx + .5) / 3.0) / N, (yy + (sy + .5) / 3.0) / N)
					var on := false
					match tipo:
						"bomba":
							on = u.distance_to(Vector2(.46, .58)) < .32 or (Rect2(.56, .2, .14, .16).has_point(u)) \
								or (u.distance_to(Vector2(.78, .14)) < .09 and u.distance_to(Vector2(.78, .14)) > .0)
							if u.distance_to(Vector2(.36, .5)) < .07: on = false   # brillo
						"meteorito":
							on = u.distance_to(Vector2(.64, .64)) < .24
							for t in 3:
								var o := Vector2(.12 * t - .1, -.12 * t + .1) * .9
								var a0 := Vector2(.5, .5) + o; var dd := u - a0; var dirv := Vector2(-.7071, -.7071)
								var along := dd.dot(dirv); var perp := absf(dd.dot(Vector2(dirv.y, -dirv.x)))
								if along > 0 and along < .36 - .06 * t and perp < .055 * (1.0 - along / .4): on = true
						"rayo":
							on = Geometry2D.is_point_in_polygon(u, rayo)
					if on: al += 1.0 / 9.0
			im.set_pixel(xx, yy, Color(1, 1, 1, al))
	im.generate_mipmaps()
	var tx := ImageTexture.create_from_image(im); _iconos[tipo] = tx; return tx

func puff(x: float, y: float, z: float, col, r: float, life: float, op := .9) -> void:
	var m := basic(col, op); var s := M(sphere(1), m, null, Vector3(x, y, z)); s.scale = Vector3.ONE * .01
	fxfn(func(e, dt):
		var k: float = e.t / life; s.scale = Vector3.ONE * maxf(.01, r * (.2 + .8 * sqrt(minf(1, k)))); m.albedo_color.a = maxf(0, op * (1 - k))
		return e.t < life
	, s)

func decal(x: float, z: float, r: float, col, life: float, op := .55, r0 := 0.0, r1 := 1.0) -> void:
	var m := basic(col, op); var d := M(disc(r1, 32, r0) if r0 > 0 else disc(r, 32), m, null, Vector3(x, .045 if r0 == 0 else .013, z))
	if r0 > 0: d.scale = Vector3.ONE
	fxfn(func(e, dt):
		m.albedo_color.a = minf(op, (life - e.t) / 2 * op); return e.t < life
	, d)

func sky(k: float) -> void: sky_flash = maxf(sky_flash, k)

# ================= v322: detalle de bomba, meteorito, rayo y tornado =================
func vc_mat(add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 1
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m
# mancha quemada en estrella: centro negro, puntas irregulares y grietas con brasas que se enfrían
# terrones de pasto y tierra que vuelan en arco, caen, ruedan un poco y se quedan antes de desaparecer
func terrones(x: float, z: float, R: float, n: int, vmax := 9.0, vida := 5.0) -> void:
	var grp := Node3D.new(); add_child(grp); var L := []
	var mats := [lam(0x5a3d22), lam(0x6b4a2a), lam(0x4a7a2a), lam(0x5f8a30)]
	for i in n:
		var a := rnd(0, TAU); var s := rnd(2.5, vmax); var sz := rnd(.08, .22) * clampf(R / 1.6, .8, 1.6)
		var mi := M(poly(sz, 0), mats[i % 4], grp, Vector3(x + cos(a) * R * .3, .3, z + sin(a) * R * .3))
		L.append({"m": mi, "v": Vector3(cos(a) * s, rnd(3, 9), sin(a) * s), "r": Vector3(rnd(-12, 12), rnd(-12, 12), 0), "sz": sz, "piso": false})
	fxfn(func(e, dt):
		for q in L:
			var mi: MeshInstance3D = q.m
			if not q.piso:
				q.v.y -= 24.0 * dt; mi.position += q.v * dt; mi.rotation += q.r * dt
				if mi.position.y <= q.sz * .5:
					mi.position.y = q.sz * .5
					if q.v.y < -3.0: q.v = Vector3(q.v.x * .35, -q.v.y * .25, q.v.z * .35); q.r *= .4
					else: q.piso = true
		if e.t > vida - 1.0: grp.scale = Vector3.ONE * clampf(vida - e.t, 0, 1)
		return e.t < vida
	, grp)
# línea quebrada recta (sin suavizar): un cilindro por tramo
func quebrada(pts: Array, r: float, mat: Material, parent: Node3D) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]; var L := a.distance_to(b)
		if L < 1e-3: continue
		var c := M(cyl(r, r, L + r, 5, false), mat, parent, (a + b) / 2.0)
		var up := (b - a).normalized(); var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < .9 else Vector3.FORWARD
		var xx := up.cross(ref).normalized(); var zz := xx.cross(up)
		c.basis = Basis(xx, up, zz)
# v329: rayo que baja del cielo (fuera de cámara), en zigzag irregular que se subdivide, con ramas que se apagan;
# parpadea 3 veces y cada golpe se dibuja distinto
func _zigzag(a: Vector3, b: Vector3, desp: float, niv: int, out: Array) -> void:
	if niv <= 0: out.append(b); return
	var d := b - a; var up := d.normalized()
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < .9 else Vector3.FORWARD
	var p1 := up.cross(ref).normalized(); var p2 := up.cross(p1)
	var m := (a + b) * .5 + (p1 * rnd(-1, 1) + p2 * rnd(-1, 1)) * desp + up * rnd(-.15, .15) * d.length() * .3
	_zigzag(a, m, desp * .52, niv - 1, out); _zigzag(m, b, desp * .52, niv - 1, out)
func rayo3d(x: float, z: float, alto := 34.0) -> void:
	var grp := Node3D.new(); grp.position = Vector3(x, 0, z); add_child(grp)
	var core := basic(0xffffff, 1.0, true); var glow := basic(0x7fe8ff, .6, true); var halo := basic(0x5fc8ff, .2, true)
	var hacer := func() -> void:
		for c in grp.get_children(): c.queue_free()
		# arranca muy arriba y un poco hacia el fondo de la cancha para que entre por arriba de la pantalla
		var top := Vector3(rnd(-3, 3), alto, rnd(-9, -5))
		var pts := [top]; _zigzag(top, Vector3.ZERO, 3.2, 6, pts)
		quebrada(pts, .09, core, grp); quebrada(pts, .26, glow, grp); quebrada(pts, .7, halo, grp)
		# ramas: salen del tronco hacia abajo y a los lados, más delgadas, y no llegan al suelo
		var nr := randi_range(2, 4)
		for bi in nr:
			var k := randi_range(int(pts.size() * .25), int(pts.size() * .8)); var q: Vector3 = pts[k]
			var fin: Vector3 = q + Vector3(rnd(-1, 1), 0, rnd(-1, 1)).normalized() * rnd(2.5, 5.0) + Vector3(0, -rnd(2.5, 6.0), 0)
			fin.y = maxf(fin.y, 1.2)
			var br := [q]; _zigzag(q, fin, 1.1, 4, br)
			quebrada(br, .04, core, grp); quebrada(br, .13, glow, grp)
			if randf() < .5:   # sub-rama
				var k2 := randi_range(1, br.size() - 2); var q2: Vector3 = br[k2]
				var f2: Vector3 = q2 + Vector3(rnd(-1, 1), -rnd(1, 2.5), rnd(-1, 1)) * 1.4; f2.y = maxf(f2.y, 1.0)
				var br2 := [q2]; _zigzag(q2, f2, .6, 3, br2); quebrada(br2, .025, core, grp); quebrada(br2, .09, glow, grp)
	hacer.call()
	fxfn(func(e, dt):
		var t: float = e.t
		var golpe := int(t / .11)
		if golpe != int(e.get("g", -1)) and golpe < 3: e.g = golpe; hacer.call(); sky(.3 if golpe == 0 else .18)
		var fase: float = fmod(t, .11)
		grp.visible = fase < .08 and t < .33
		glow.albedo_color.a = .6 * (1.0 - fase / .08); halo.albedo_color.a = .2 * (1.0 - fase / .08)
		return t < .4
	, grp)
	# chispas que corren por el pasto como raíces
	var gs := SurfaceTool.new(); gs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a := TAU * k / 9 + rnd(-.3, .3); var p0 := Vector3.ZERO; var Lr := rnd(2.2, 4.2)
		for j in 6:
			a += rnd(-.6, .6); var p1 := p0 + Vector3(cos(a), 0, sin(a)) * Lr / 6.0
			var dir := (p1 - p0).normalized(); var sd := Vector3(-dir.z, 0, dir.x) * .06 * (1.0 - j / 6.0)
			for v in [p0 + sd, p0 - sd, p1 + sd, p0 - sd, p1 - sd, p1 + sd]: gs.set_color(Color(.75, .97, 1.0, 1.0 - j / 7.0)); gs.add_vertex(v)
			p0 = p1
	var gm := vc_mat(true); var gl := M(gs.commit(), gm, null, Vector3(x, .07, z))
	fxfn(func(e, dt):
		gm.albedo_color = Color(1, 1, 1, clampf(1.0 - e.t / .9, 0, 1) * (.6 + .4 * sin(e.t * 60.0))); return e.t < .9
	, gl)
	for i in 26:
		var a := rnd(0, TAU); var s := rnd(3, 9); part(x, .4, z, cos(a) * s, rnd(2, 7), sin(a) * s, [0xffffff, 0xbff6ff, 0x7fe8ff][i % 3], rnd(.25, .5), 18, rnd(.3, .6))

# ---------------- bomba ----------------
# v330: bomba del tamaño de un jugador: hierro fundido con textura, cinturón con remaches, tapón de bronce,
# mecha trenzada que se quema, chispa con humo, grietas al rojo antes de explotar y caída pesada
const BOMBA_R := 1.0
var _bomba_tx := {}
func _bomba_tex() -> Dictionary:
	if not _bomba_tx.is_empty(): return _bomba_tx
	var nz := FastNoiseLite.new(); nz.seed = 11; nz.frequency = .05; nz.fractal_octaves = 4
	var na := FastNoiseLite.new(); na.seed = 23; na.frequency = .12; na.fractal_octaves = 2
	var ng := FastNoiseLite.new(); ng.seed = 5; ng.frequency = .035; ng.fractal_octaves = 3
	var N := 256; var img := Image.create(N, N, false, Image.FORMAT_RGB8); var gri := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for yy in N:
		for xx in N:
			# v331: hierro liso pintado: solo una variación de tono muy suave + un par de rayoncitos finos
			var v := ng.get_noise_2d(xx * .5, yy * .5) * .5 + .5
			var fino := na.get_noise_2d(xx * 3.0, yy * .4) * .5 + .5   # veta finita, casi imperceptible
			var ray := 0.0
			for rk in 3:
				var dl := absf((yy - 60.0 - rk * 70.0) - (xx - 40.0 - rk * 50.0) * (.35 + rk * .2))
				if dl < .9 and xx > 30 + rk * 40 and xx < 90 + rk * 50: ray = 1.0 - dl / .9
			var c := Color(.33, .35, .41).lerp(Color(.42, .44, .51), v) * (.97 + .06 * fino) + Color(.25, .25, .27) * ray
			img.set_pixel(xx, yy, c)
			var g := absf(ng.get_noise_2d(xx, yy)); var cr := clampf(1.0 - g / .075, 0, 1)   # grietas: líneas finas del ruido
			gri.set_pixel(xx, yy, Color(1, .45 + .3 * cr, .1, cr))
	img.generate_mipmaps(); gri.generate_mipmaps()
	_bomba_tx = {"hierro": ImageTexture.create_from_image(img), "grietas": ImageTexture.create_from_image(gri)}
	return _bomba_tx
func bomb(x: float, z: float, r: float, d: float, sx: float) -> Node3D:
	var R := BOMBA_R; var tx := _bomba_tex()
	var g := Node3D.new(); add_child(g)
	var bola := Node3D.new(); g.add_child(bola)
	var bm := StandardMaterial3D.new(); bm.albedo_texture = tx.hierro; bm.metallic = .05; bm.roughness = .35; bm.specular = .7
	bm.rim_enabled = true; bm.rim = .8; bm.rim_tint = .5; bm.emission_enabled = true; bm.emission = Color(0, 0, 0)
	M(sphere(R, 32, 24), bm, bola)
	# grietas al rojo (capa encima que se prende al final)
	var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.albedo_texture = tx.grietas
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; gm.albedo_color = Color(1, 1, 1, 0); gm.uv1_scale = Vector3(1.1, .8, 1)
	var gri := M(sphere(R * 1.01, 32, 24), gm, bola); gri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# cinturón con remaches
	var met := StandardMaterial3D.new(); met.albedo_color = Color(.62, .63, .68); met.metallic = .55; met.roughness = .28; met.rim_enabled = true; met.rim = .3
	M(torus(R * 1.0, .07, 8, 48), met, bola)
	for i in 14:
		var a := TAU * i / 14.0; M(sphere(.065, 8, 6), met, bola, Vector3(cos(a) * R * 1.06, 0, sin(a) * R * 1.06))
	# tapón de bronce con tornillos
	var bro := StandardMaterial3D.new(); bro.albedo_color = Color(.72, .52, .26); bro.metallic = .85; bro.roughness = .3; bro.rim_enabled = true; bro.rim = .3
	M(cyl(.3, .34, .22, 16), bro, bola, Vector3(0, R * .98 + .08, 0))
	M(cyl(.36, .36, .06, 16), bro, bola, Vector3(0, R * .93, 0))
	for i in 4:
		var a := TAU * i / 4.0 + .4; M(sphere(.04, 6, 4), met, bola, Vector3(cos(a) * .3, R * .93 + .04, sin(a) * .3))
	# brillo satinado: mancha amplia y suave (el sol del juego no da reflejo especular)
	var bri := Sprite3D.new(); bri.texture = _suave(); bri.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bri.shaded = false; bri.transparent = true
	bri.pixel_size = 1.1 / 64.0; bri.modulate = Color(1, 1, 1, .28); bri.position = Vector3(-.3, .75, .5).normalized() * R * 1.04; bri.no_depth_test = false
	bri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(bri)
	var gast := basic(Color(.55, .56, .6), .22, false, true); M(torus(.42, .025, 6, 32), gast, bola, Vector3(0, R * .9, 0))   # desgaste alrededor del tapón
	# mecha trenzada: tramos que se van apagando
	var mecha := []; var mp := Vector3(0, R + .19, 0); var md := Vector3(.25, 1, 0).normalized()
	var cuer := [lam(0xc9a36b), lam(0x9a7845)]
	for i in 7:
		var nxt := mp + md * .13; md = (md + Vector3(.18, -.07, 0)).normalized()
		var c := M(cyl(.045, .05, .15, 6), cuer[i % 2], bola, (mp + nxt) * .5); c.basis = Basis(Quaternion(Vector3.UP, (nxt - mp).normalized()))
		mecha.append({"n": c, "fin": nxt}); mp = nxt
	var spark := M(sphere(.13, 10, 8), basic(0xffd23a, 1, true), bola, mp)
	var halo := M(sphere(.3, 10, 8), basic(0xff8a2a, .35, true), bola, mp)
	target_fx(x, z, r, 0xff3b3b, .92, "bomba")
	fxfn(func(e, dt):
		var t: float = e.t
		# la mecha se quema: va desapareciendo de la punta hacia el tapón
		var quedan := clampi(int(ceil((1.0 - t / .92) * mecha.size())), 1, mecha.size())
		for i in mecha.size(): mecha[i].n.visible = i < quedan
		var pf: Vector3 = mecha[quedan - 1].fin; spark.position = pf; halo.position = pf
		spark.scale = Vector3.ONE * (.7 + randf() * .8); halo.scale = Vector3.ONE * (.8 + randf() * .6)
		var wp: Vector3 = bola.global_transform * pf
		if randf() < .8: part(wp.x, wp.y, wp.z, rnd(-2, 2), rnd(1, 4), rnd(-2, 2), 0xffd23a if randf() < .5 else 0xff7a1a, rnd(.15, .3), 6, rnd(.3, .6))
		if randf() < .3: part(wp.x, wp.y + .1, wp.z, rnd(-.3, .3), rnd(.8, 1.5), rnd(-.3, .3), 0x8a8a90, rnd(.3, .5), -1, rnd(.6, 1.0))
		if t < .45:   # cae girando
			var k := t / .45; g.position = Vector3(sx + (x - sx) * k, R + 13 * (1 - k * k) + 2.5 * sin(k * PI), z); bola.rotation.z -= dt * 6 * d
		elif t < .65:   # golpe pesado, un rebote y se endereza
			var k := (t - .45) / .2; g.position = Vector3(x, R + 1.0 * sin(k * PI), z)
			bola.rotation.z = lerp_angle(bola.rotation.z, 0.0, minf(1, dt * 14))
			var aplasta := 1.0 - .18 * maxf(0, 1.0 - k * 4.0)
			bola.scale = Vector3(2.0 - aplasta, aplasta, 2.0 - aplasta)
			if not e.has("l"):
				e.l = 1; mfx.dust(x, z); mfx.fb("polvo", Vector3(x, .4, z), 4.0, .6, {"ground": true}); mv.sfx("bounce"); sim.shakeAmt = maxf(sim.shakeAmt, .4)
				_tierra(x, z, rnd(0, TAU), .7); terrones(x, z, 1.2, 6, 5.0, 3.0)
		else:   # se pone al rojo: grietas que laten cada vez más rápido, se infla y tiembla
			var k := (t - .65) / .27; bola.rotation.z = lerp_angle(bola.rotation.z, 0.0, minf(1, dt * 14)); bola.scale = Vector3.ONE
			g.position = Vector3(x + rnd(-.08, .08) * k, R, z + rnd(-.08, .08) * k)
			g.scale = Vector3.ONE * (1 + .22 * k + .06 * sin(t * 60))
			var late := .5 + .5 * sin(t * (25 + 70 * k))
			gm.albedo_color = Color(1.6, 1.3, 1.0, clampf(k * 1.6, 0, 1) * (.6 + .4 * late))
			bm.emission = Color(.22, .03, 0) * k * late
		return t < .92
	, g)
	return g

# ---------------- cáscara ----------------
# v332: cáscara grande (como 2.5 veces), pétalos curvos con color de plátano, puntas cafés y motitas;
# al pisarla sale volando dando vueltas y desaparece
func _petalo(L: float, w: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var NU := 12; var NV := 6
	var P := []
	for i in NU + 1:
		var u := float(i) / NU; var row := []
		for j in NV + 1:
			var v := float(j) / NV * 2.0 - 1.0; var ancho := w * sin(PI * (u * .85 + .15)) * (1.0 - u * .35)
			var pos := Vector3(u * L, u * u * L * .42 + (1.0 - v * v) * .06, v * ancho)
			var c := Color(1.0, .86, .22).lerp(Color(.95, .74, .12), absf(v) * .6)
			if u > .82: c = c.lerp(Color(.42, .26, .1), (u - .82) / .18)
			if randf() < .07 and u > .2 and u < .8: c = c.lerp(Color(.45, .3, .12), .7)   # motitas
			row.append([pos, c])
		P.append(row)
	for i in NU:
		for j in NV:
			for q in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				var o = P[q[0]][q[1]]; st.set_color(o[1]); st.add_vertex(o[0])
	st.generate_normals(); return st.commit()
func peel(x: float, z: float) -> Node3D:
	var g := Node3D.new(); g.position = Vector3(x, 2.6, z); add_child(g)
	var cuerpo := Node3D.new(); g.add_child(cuerpo)
	var pm := StandardMaterial3D.new(); pm.vertex_color_use_as_albedo = true; pm.cull_mode = BaseMaterial3D.CULL_DISABLED; pm.roughness = .55
	pm.rim_enabled = true; pm.rim = .35
	var n := 4; var a0 := rnd(0, TAU)
	for i in n:
		var a := a0 + float(i) / n * TAU + rnd(-.25, .25)
		var pe := M(_petalo(rnd(.95, 1.15), rnd(.36, .44)), pm, cuerpo, Vector3(cos(a) * .18, .1, sin(a) * .18))
		pe.rotation = Vector3(0, -a, 0)
	var yel := lam(0xf2cf3a); var cafe := lam(0x5a3a18)
	M(cyl(.26, .32, .42, 12), yel, cuerpo, Vector3(0, .24, 0))     # la base que queda entera
	M(cyl(.08, .11, .3, 8), cafe, cuerpo, Vector3(.04, .58, 0)).rotation.z = -.35   # el rabito
	fxfn(func(e, dt):
		var k := minf(1, e.t / .35); g.position.y = .03 + 2.6 * (1 - k) * (1 - k); g.rotation.y += dt * 12 * (1 - k)
		if k >= 1: burst(x, .3, z, 0xffe14d, 10, 3); mv.pop_text("¡Cuidado!", x, 1.6, z, "#ffe14d", 14); return false
		return true
	, g, {"keep": true})
	return g
func peel_fly(g, vx: float, vz: float) -> void:
	if not (g is Node3D) or not is_instance_valid(g): return
	var v := Vector3(vx * .5 + rnd(-1, 1), rnd(7, 9), vz * .5 + rnd(-1, 1)); var giro := Vector3(rnd(-14, 14), rnd(-10, 10), rnd(-14, 14))
	fxfn(func(e, dt):
		v.y -= 22.0 * dt; g.position += v * dt; g.rotation += giro * dt
		g.scale = Vector3.ONE * maxf(.01, 1.0 - maxf(0, e.t - .35) / .4)
		return e.t < .75
	, g)

# ---------------- rayo: nube de tormenta ----------------
func storm(x: float, z: float, r: float) -> void:   # v329: sin nube; solo la zona de aviso, el rayo baja del cielo
	target_fx(x, z, r, 0x7fe8ff, .4, "rayo"); sky(.15)

# ---------------- hielo ----------------
# v332: escarcha que se extiende por el pasto (textura de cristales, orilla irregular) + picos de cristal
var _escarcha_t: Texture2D
func _escarcha_tex() -> Texture2D:
	if _escarcha_t: return _escarcha_t
	var nz := FastNoiseLite.new(); nz.frequency = .06; nz.fractal_octaves = 3; nz.seed = 3
	var nc := FastNoiseLite.new(); nc.noise_type = FastNoiseLite.TYPE_CELLULAR; nc.frequency = .05; nc.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var N := 192; var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for yy in N:
		for xx in N:
			var d := Vector2(xx - 95.5, yy - 95.5).length() / 95.5
			var orilla := .78 + nz.get_noise_2d(xx, yy) * .3
			var a := clampf((orilla - d) / .18, 0, 1)
			var cr := clampf(1.0 - absf(nc.get_noise_2d(xx, yy)) * 6.0, 0, 1)   # líneas de cristal
			var c := Color(.86, .95, 1.0).lerp(Color(1, 1, 1), cr)
			im.set_pixel(xx, yy, Color(c.r, c.g, c.b, a * (.7 + .3 * cr)))
	im.generate_mipmaps(); _escarcha_t = ImageTexture.create_from_image(im); return _escarcha_t
func ice_zone(x: float, z: float, r: float) -> Node3D:
	var S := r / float(Sim.CARDS.hielo.r); ice_spikes(x, z, r, 2.8 * S + .6)
	mfx.fb("hielo", Vector3(x, 1.4, z), r * 1.7, .75); mfx.fb("onda", Vector3(x, .12, z), r * 2.3, .5, {"ground": true, "tint": Color("#bff0ff")})
	var qm := QuadMesh.new(); qm.size = Vector2(1, 1); qm.orientation = PlaneMesh.FACE_Y
	var mt := basic(Color(1, 1, 1), .9, false, false, _escarcha_tex())
	var m := M(qm, mt, null, Vector3(x, .05, z)); m.rotation.y = rnd(0, TAU); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3.ONE * .01
	fxfn(func(e, dt):   # se extiende rápido desde el centro
		var k: float = minf(1, e.t / .3); var w: float = r * 2.4 * (1.0 - pow(1.0 - k, 3.0)); m.scale = Vector3(maxf(w, .01), 1, maxf(w, .01))
		if randf() < .7: part(x + rnd(-r, r) * .8, rnd(.05, .3), z + rnd(-r, r) * .8, 0, rnd(.1, .3), 0, 0xffffff, rnd(.25, .5), 0, rnd(.15, .3))   # destellitos
		return true
	, m, {"keep": true})
	return m
# v333: témpanos largos (1.5-2.5 m) que brotan inclinados hacia afuera en grupitos, transparentes con brillo;
# al acabarse se rompen en pedazos
func _hielo_mat() -> StandardMaterial3D:
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(.72, .92, 1.0, .62); hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.roughness = .05; hm.metallic = .1; hm.rim_enabled = true; hm.rim = 1.0; hm.rim_tint = .1; hm.emission_enabled = true; hm.emission = Color(.16, .36, .52)
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED; return hm
func _hielo_estalla(pos: Vector3, n: int, tam: float, hm: Material) -> void:
	var shards := []
	for i in n:
		var sz := rnd(.1, .26) * tam; var sh := M(flat(poly(sz, 0)), hm, null, pos + Vector3(rnd(-.4, .4), rnd(.2, 1.4) * tam, rnd(-.4, .4)))
		var a2 := rnd(0, TAU); var v := rnd(2.5, 6.0)
		shards.append({"n": sh, "v": Vector3(cos(a2) * v, rnd(3, 7), sin(a2) * v), "r": Vector3(rnd(-10, 10), rnd(-10, 10), rnd(-10, 10)), "sz": sz})
	for i in n: part(pos.x, rnd(.3, 1.4) * tam, pos.z, rnd(-3, 3), rnd(1, 4), rnd(-3, 3), Color.WHITE if i % 2 else hx(0xaee9ff), .5, 14, rnd(.4, .9))
	var hold := Node3D.new(); add_child(hold)
	fxfn(func(e2, dt2):
		for o in shards:
			var nn: MeshInstance3D = o.n
			if not is_instance_valid(nn): continue
			o.v.y -= 22.0 * dt2; nn.position += o.v * dt2; nn.rotation += o.r * dt2
			if nn.position.y < o.sz * .5:
				nn.position.y = o.sz * .5; o.v = Vector3(o.v.x * .4, absf(o.v.y) * .3, o.v.z * .4); o.r *= .5
			nn.scale = Vector3.ONE * maxf(.01, 1.0 - maxf(0, e2.t - .6) / .6)
		if e2.t >= 1.2:
			for o in shards:
				if is_instance_valid(o.n): o.n.queue_free()
			return false
		return true
	, hold)
func ice_spikes(x: float, z: float, r: float, life: float) -> void:
	var g := Node3D.new(); g.position = Vector3(x, 0, z); add_child(g); var hm := _hielo_mat(); var sp := []
	var nucleo := lam(0xeefbff, Color(hx(0x6fc8f0)) * .4, .55)   # alma más blanca adentro de cada témpano
	var grupos := 10
	for gi in grupos:
		var a := float(gi) / grupos * TAU + rnd(-.25, .25); var dd := r * rnd(.72, 1.0)
		for k in randi_range(1, 3):
			var h := rnd(1.5, 2.5) * (1.0 if k == 0 else rnd(.55, .8)); var base := rnd(.26, .42) * (h / 2.0)
			var aa := a + rnd(-.22, .22); var px := cos(aa) * (dd + rnd(-.3, .3)); var pz := sin(aa) * (dd + rnd(-.3, .3))
			var piv := Node3D.new(); g.add_child(piv); piv.position = Vector3(px, -.05, pz)
			var hacia := Vector3(cos(aa), 0, sin(aa)); var inc := rnd(.3, .65)
			piv.basis = Basis(hacia.cross(Vector3.UP).normalized(), -inc) * Basis(Vector3.UP, rnd(0, TAU))
			var c := M(flat(cyl(0, base, h, 6)), hm, piv, Vector3(0, h / 2, 0))
			M(flat(cyl(0, base * .45, h * .8, 5)), nucleo, piv, Vector3(0, h * .4, 0))
			piv.scale = Vector3.ONE * .01; sp.append({"n": piv, "dl": rnd(0, .16), "h": h, "tip": piv})
	# brillo que recorre las puntas
	var gl := Sprite3D.new(); gl.texture = _glint_tex(); gl.pixel_size = .03; gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; gl.shaded = false; gl.transparent = true; g.add_child(gl)
	var roto := false
	fxfn(func(e, dt):
		var t: float = e.t
		for o in sp:
			var k := 0.0 if t < o.dl else minf(1, (t - o.dl) / .16); var ov := 1.0 + .25 * sin(k * PI)   # brota con rebote
			o.n.scale = Vector3(maxf(.01, k), maxf(.01, k * ov), maxf(.01, k))
		var cual: Dictionary = sp[int(t * 2.5) % sp.size()]
		gl.global_position = (cual.n as Node3D).global_transform * Vector3(0, float(cual.h), 0); gl.modulate.a = .5 + .5 * sin(t * 7.5)
		if randf() < .5: var a2 := rnd(0, TAU); part(x + cos(a2) * r * rnd(.6, 1), rnd(.1, .4), z + sin(a2) * r * rnd(.6, 1), 0, rnd(.3, .8), 0, Color.WHITE, rnd(.6, 1.0), -1, rnd(.4, .8))   # vapor frío
		if t >= life and not roto:
			roto = true
			for o in sp:
				if randf() < .6: _hielo_estalla((o.n as Node3D).global_position, 3, float(o.h) * .5, hm)
			mv.sfx("slip"); return false
		return true
	, g)
# v333: congelado: ya no hay bloque; el cuerpo del jugador se vuelve de hielo (shader del titán) y se queda en su pose.
# Aquí solo van la escarcha a sus pies, los pedacitos antes de soltarse y el estallido al descongelarse
func freeze(p, dur: float) -> void:
	var g := Node3D.new(); add_child(g); g.position = Vector3(p.x, 0, p.z)
	burst(p.x, 1, p.z, 0xdff7ff, 14, 5); mfx.fb("hielo", Vector3(p.x, 1.2, p.z), 2.6, .5)
	var qm := QuadMesh.new(); qm.size = Vector2(1, 1); qm.orientation = PlaneMesh.FACE_Y
	var fm := basic(Color(1, 1, 1), .95, false, false, _escarcha_tex()); var fr := M(qm, fm, g, Vector3(0, .055, 0)); fr.scale = Vector3(2.2, 1, 2.2); fr.rotation.y = rnd(0, TAU)
	var hm := _hielo_mat()
	fxfn(func(e, dt):
		g.position = Vector3(p.x, 0, p.z)
		var left: float = float(p.frozen)
		if left > 0 and left < .45 and randf() < .5:   # se empieza a romper: pedacitos y vapor
			part(p.x + rnd(-.5, .5), rnd(.4, 2.0), p.z + rnd(-.5, .5), rnd(-1.5, 1.5), rnd(1, 3), rnd(-1.5, 1.5), Color.WHITE, .4, 14, rnd(.2, .4))
		if not (left > 0):
			_hielo_estalla(Vector3(p.x, 0, p.z), 9, 1.4, hm)
			mv.sfx("slip"); return false
		return true
	, g)

# ---------------- turbo y súper balón ----------------
func turbo(p, life: float) -> void:
	fxfn(func(e, dt):
		if p.star > 0:
			var sp := Vector2(p.vx, p.vz).length()
			if sp > 2.5 and randf() < .9:
				var bx: float = p.x - p.vx / sp * .6; var bz: float = p.z - p.vz / sp * .6
				part(bx + rnd(-.25, .25), rnd(.3, 1.7), bz + rnd(-.25, .25), -p.vx * .15, rnd(-.2, .4), -p.vz * .15, 0xffe14d if randf() < .5 else 0xffffff, .35, 0, rnd(.5, .9))
			if randf() < .12: part(p.x + rnd(-.5, .5), rnd(.5, 2.4), p.z + rnd(-.5, .5), 0, rnd(.5, 1.5), 0, 0xfff6a0, .45, 0, rnd(.4, .7))
		return e.t < life
	)
func super_aura(team: int) -> void:
	fxfn(func(e, dt):
		if not sim.superNext[team]: return false
		var b = sim.ball
		if b.owner and b.owner.team == team and randf() < .9:
			var a := rnd(0, TAU); var cs := [0xffe066, 0xffa020, 0xff5a1a]
			part(b.x + cos(a) * .45, b.y + rnd(-.1, .3), b.z + sin(a) * .45, cos(a) * .4, rnd(1.2, 2.4), sin(a) * .4, cs[randi() % 3], .35, -1, rnd(.5, .85))
		return true
	)

# ---------------- escudo (v334): pared curva de hexágonos delante de la portería ----------------
var _esc_g := {}   # equipo -> {mat, g, i}
func shield(team: int) -> void:
	var d := float(sim.dirOf(team)); var gx := -d * Sim.L; var g := Node3D.new(); g.position = Vector3(gx, 0, 0); add_child(g)
	var W := Sim.GW + 1.0; var H := Sim.GH + 1.2; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/escudo.gdshader"); mt.render_priority = 2
	var gs := PackedVector4Array(); gs.resize(4); gs.fill(Vector4(0, 0, 0, -1)); mt.set_shader_parameter("golpes", gs); mt.set_shader_parameter("alto", H); mt.set_shader_parameter("ancho", W * 2)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 28
	for j in N:
		var q := []
		for e in [[j, 0], [j + 1, 0], [j + 1, 1], [j, 1]]:
			var u: float = float(e[0]) / N * 2 - 1; q.append([Vector3(d * (.1 + 1.9 * (1 - u * u)), H * e[1], u * W), Vector2((u + 1) * W, e[1])])
		for idx in [0, 1, 2, 0, 2, 3]: st.set_uv(q[idx][1]); st.add_vertex(q[idx][0])
	M(st.commit(), mt, g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var E := {"mat": mt, "g": gs, "i": 0}; _esc_g[team] = E
	mfx.fb("onda", Vector3(gx + d * 1.2, .1, 0), 9, .6, {"ground": true, "tint": Color("#7fe8ff")})
	fxfn(func(e, dt):
		var left: float = sim.shield[team]
		mt.set_shader_parameter("vida", minf(1, e.t / .3) * minf(1, maxf(0, left) / .4))
		for k in 4:
			if E.g[k].w >= 0: E.g[k].w = E.g[k].w + dt if E.g[k].w < .9 else -1.0
		mt.set_shader_parameter("golpes", E.g)
		return left > 0
	, g)
func shield_hit(team: int, z: float, y: float) -> void:   # el balón pegó en el escudo: anillo de luz
	if not _esc_g.has(team): return
	var E: Dictionary = _esc_g[team]; var d := float(sim.dirOf(team)); var u := clampf(z / (Sim.GW + 1.0), -1, 1)
	var P := Vector3(-d * Sim.L + d * (.1 + 1.9 * (1 - u * u)), y, z)
	E.g[E.i] = Vector4(P.x, P.y, P.z, 0.0); E.i = (E.i + 1) % 4
	mfx.fb("impacto", P, 3.0, .25, {"tint": Color("#bff6ff")})

# ---------------- puñetazo ----------------
func glove(x: float, y: float, z: float) -> Node3D:
	var g := Node3D.new(); g.position = Vector3(x, y, z); add_child(g); var red := lam(0xe8344a, 0x330000)
	var fist := M(sphere(1.05, 18, 14), red, g); fist.scale = Vector3(1, .85, 1.25)
	M(sphere(.42, 12, 10), red, g, Vector3(.7, .25, .2))
	var cuff := M(cyl(.7, .75, 1.1, 16), lam(0xffffff), g, Vector3(0, 0, -1.3)); cuff.rotation.x = PI / 2
	return g
func glove_move(e, k: float, tx: float, tz: float) -> void:
	var m: Node3D = e.mesh
	if not (m is Node3D) or not is_instance_valid(m): return
	m.position = Vector3(e.sx + (tx - e.sx) * k, e.sy + (1.2 - e.sy) * k * k, e.sz + (tz - e.sz) * k)
	var tg := Vector3(tx, 1.2, tz)
	if m.position.distance_to(tg) > .01: m.look_at(tg, Vector3.UP, true)
	if not e.hit:
		for q in 3: part(m.position.x + rnd(-.5, .5), m.position.y + rnd(-.5, .5), m.position.z + rnd(-.5, .5), 0, 0, 0, Color.WHITE, .18, 0, rnd(.6, 1))
func glove_after(e, dt: float) -> void:
	var m: Node3D = e.mesh
	if not (m is Node3D) or not is_instance_valid(m): return
	m.position.y += dt * 10; m.position.x -= sim.dirOf(e.team) * dt * 8; m.scale = Vector3.ONE * maxf(.01, 1 - e.t2 * 2.5)

# ---------------- tornado ----------------
const TOR_H := 13.0   # v330: alto del embudo
const TOR_N := 7      # tramos por capa (para que se doble como cuerda)
static var _tor_mesh: ArrayMesh
const TOR_COL := Color(.12, .92, 1.0)
func _tor_malla() -> ArrayMesh:
	if _tor_mesh: return _tor_mesh
	var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array(); var A := 44; var H := 46
	for j in H + 1:
		for i in A + 1:
			var a := TAU * i / A; V.append(Vector3(cos(a), float(j) / H * TOR_H, sin(a))); N.append(Vector3(cos(a), 0, sin(a))); U.append(Vector2(float(i) / A, float(j) / H))
	for j in H:
		for i in A: var k := j * (A + 1) + i; I.append_array([k, k + A + 1, k + 1, k + 1, k + A + 1, k + A + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_INDEX] = I
	_tor_mesh = ArrayMesh.new(); _tor_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return _tor_mesh
func _tor_eje(U: Dictionary, h: float) -> Vector3:   # misma curva que el shader
	return Vector3((sin(U.t * 2.3 + h * 3.2) * h + sin(U.t * 1.3 + h * 6.0) * .30) * U.dobla + U.cola.x * h + 3.6 * h * h, h * TOR_H + U.levanta, cos(U.t * 1.9 + h * 2.7) * 1.1 * h * U.dobla + U.cola.y * h)
func _tor_radio(U: Dictionary, h: float) -> float: return (.5 + 3.0 * pow(h, 1.45)) * U.ancho
func nube_tierra(p: Vector3, tam: float, dur := 1.0, vel := Vector3.ZERO, opac := 1.0) -> void:   # nube simulada, también para caídas
	var m := _shm("fuego"); m.set_shader_parameter("map", load("res://vfx/tierra_nube.png")); m.set_shader_parameter("lado", 1536.0); m.set_shader_parameter("espejo", 1.0 if randf() < .5 else -1.0)
	m.set_shader_parameter("adelanto", tam * .3); m.set_shader_parameter("humo", 1.0); m.set_shader_parameter("fuerza", 1.0); m.render_priority = 4
	var n := M(_quad(), m, null, p); n.scale = Vector3.ONE * tam; n.extra_cull_margin = tam; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fxfn(func(e, dt):
		var k: float = e.t / dur; m.set_shader_parameter("cuadro", 35.0 * pow(clampf(k, 0, 1), .75)); m.set_shader_parameter("opac", opac * (1.0 - smoothstep(.45, 1.0, k))); n.position += vel * dt * (1.0 - k * .6); return k < 1.0
	, n)
func tornado(x: float, z: float) -> Node3D:   # v347: embudo sólido, orilla encendida, rayos y luces que giran, nube de tierra y destello al nacer
	var g := Node3D.new(); g.position = Vector3(x, 0, z); add_child(g); var tx: Texture2D = load("res://vfx/viento.png"); var capas := []
	for c in 2:
		var m := _shm("tornado"); m.set_shader_parameter("viento", tx); m.set_shader_parameter("capa", float(c)); m.set_shader_parameter("alto", TOR_H); m.render_priority = 2 + c
		var n := M(_tor_malla(), m, g); n.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 22, 24)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; capas.append(m)
	var pm := _shm("remolino"); pm.set_shader_parameter("viento", tx); pm.render_priority = 1; var piso := M(_quad(1, true), pm, g, Vector3(0, .07, 0)); piso.scale = Vector3(9, 1, 9)
	var lm := _shm("brillo"); lm.set_shader_parameter("parado", 0.0); lm.set_shader_parameter("dureza", 1.7); lm.set_shader_parameter("col", Vector3(.05, .55, .65)); lm.render_priority = 0; var luz := M(_quad(1, true), lm, g, Vector3(0, .055, 0)); luz.scale = Vector3(19, 1, 19)
	var bolas := []
	for i in 3:
		var bm := _shm("brillo"); bm.set_shader_parameter("col", Vector3(.35, 1.0, 1.0)); bm.set_shader_parameter("dureza", 2.4); bm.set_shader_parameter("adelanto", 1.5); bm.render_priority = 5
		var bn := M(_quad(), bm, g); bn.extra_cull_margin = 8; bolas.append({"n": bn, "m": bm, "a": TAU * i / 3, "h": rnd(.08, .6), "v": rnd(5, 8), "f": rnd(0, TAU)})
	var im := ImmediateMesh.new(); var rm := vc_mat(true); rm.render_priority = 6; var ry := M(im, rm, g); ry.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 22, 24)); ry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var deb := []; var dm := [lam(0x5f8a30), lam(0x5a3d22), lam(0x4a7a2a), lam(0x4a321c)]
	for i in 26:
		var bmsh: Mesh
		if i % 3: var bx := BoxMesh.new(); bx.size = Vector3(rnd(.25, .45), .06, rnd(.15, .3)); bmsh = bx
		else: calienta(); bmsh = _rocas_m["roca%d" % (i % 3)]
		var dn := M(bmsh, dm[i % 4], g); if i % 3 == 0: dn.scale = Vector3.ONE * rnd(.14, .28)
		deb.append({"b": dn, "h": rnd(0, 1), "a": rnd(0, 6.28), "sp": rnd(5, 9), "up": rnd(.16, .36), "o": rnd(.5, 1.6)})
	g.set_meta("tw", {"capas": capas, "piso": pm, "pn": piso, "luz": lm, "bolas": bolas, "im": im, "deb": deb, "surco": 0.0, "polvo": 0.0, "rt": 0.0, "t": 0.0, "dobla": 1.0, "cola": Vector2.ZERO, "levanta": 0.0, "ancho": .3, "fin": false})
	var P := Vector3(x, 0, z)   # entrada: destello del que sale ya girando
	destello(P + Vector3(0, 4.0, 0), 20.0, .34, Color(.30, 1.0, 1.0), 1.7, 1.6); luz_piso(P, 26.0, .6, Color(.10, .75, .85), .9); chispazos(P + Vector3(0, 1, 0), 26, 8.0, 20.0, Color(.35, 1.0, 1.1), .6)
	mfx.fb("onda", Vector3(x, .12, z), 12.0, .4, {"ground": true, "tint": Color(.5, 1.0, 1.0)})
	for i in 4: var a := TAU * i / 4 + rnd(-.4, .4); nube_tierra(P + Vector3(cos(a) * 1.6, .7, sin(a) * 1.6), 6.5, 1.1, Vector3(cos(a), .2, sin(a)) * 3.5)
	return g
func tornado_upd(e, dt: float) -> void:
	var g: Node3D = e.mesh
	if not (g is Node3D) or not is_instance_valid(g): return
	g.position = Vector3(e.x, 0, e.z); var U: Dictionary = g.get_meta("tw"); U.t += dt
	var esc: float = clampf(float(e.esc), 0, 1); var muere: bool = int(e.fase) == 2; var P := g.position
	U.ancho = lerpf(.10, 1.0, pow(esc, .8)) if muere else (.45 + .55 * esc); U.levanta = pow(1.0 - esc, 1.5) * 5.0 if muere else 0.0
	U.dobla = 1.0 + (1.0 - esc) * 3.0 if muere else 1.0; U.cola = U.cola.lerp(Vector2(-e.vx, -e.vz) * .75, minf(1, dt * 3))
	var pulso := pow(maxf(0, sin(U.t * 5.2)), 6.0) * .9 + (.5 * (1.0 - esc) if muere else 0.0)
	for m in U.capas:
		for q in [["t", U.t], ["ancho", U.ancho], ["levanta", U.levanta], ["dobla", U.dobla], ["cola", U.cola], ["pulso", pulso], ["vida", minf(1.0, esc * 1.6)]]: m.set_shader_parameter(q[0], q[1])
	var pk := esc; U.piso.set_shader_parameter("t", U.t); U.piso.set_shader_parameter("k", pk); U.luz.set_shader_parameter("k", (.55 + .8 * pulso) * esc)
	for q in U.bolas:   # luces que giran alrededor y se encienden por turnos
		q.a += dt * q.v; q.h = clampf(q.h + sin(U.t * .9 + q.f) * dt * .25, .05, .72); var rr := _tor_radio(U, q.h) + .7
		q.n.position = _tor_eje(U, q.h) + Vector3(cos(q.a) * rr, 0, sin(q.a) * rr); var br := pow(maxf(0, sin(U.t * 3.1 + q.f)), 2.5); q.n.scale = Vector3.ONE * (3.0 + 5.0 * br); q.m.set_shader_parameter("k", (.25 + 1.25 * br) * esc)
	U.rt -= dt   # rayos que corren alrededor: se redibujan unas 16 veces por segundo
	if U.rt <= 0:
		U.rt = .06; var im: ImmediateMesh = U.im; im.clear_surfaces(); var cam := get_viewport().get_camera_3d(); var vis: Vector3 = (cam.global_position - P).normalized() if cam else Vector3.UP
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES); var hay := false
		for r in 3:
			if randf() < .3 or esc < .3: continue
			hay = true; var a0 := rnd(0, TAU); var h0 := rnd(.03, .55); var arco := rnd(1.2, 3.2) * (1 if randf() < .5 else -1); var sube := rnd(-.10, .22); var pr := Vector3.ZERO; var n := 11
			for j in n:
				var k := float(j) / (n - 1); var h := clampf(h0 + sube * k + rnd(-.018, .018), 0, .8); var rr := _tor_radio(U, h) * 1.12 + rnd(-.05, .35); var a := a0 + arco * k
				var q := _tor_eje(U, h) + Vector3(cos(a) * rr, 0, sin(a) * rr)
				if j > 0:
					var sd := (q - pr).cross(vis).normalized(); var w := sin(k * PI) + .15
					for L in [[.34, Color(.10, .75, .85, .40)], [.075, Color(1, 1, 1, 1)]]:
						var s2: Vector3 = sd * L[0] * w
						im.surface_set_color(L[1]); im.surface_add_vertex(pr + s2); im.surface_add_vertex(pr - s2); im.surface_add_vertex(q + s2); im.surface_add_vertex(pr - s2); im.surface_add_vertex(q - s2); im.surface_add_vertex(q + s2)
				pr = q
		if not hay:
			for q in 3: im.surface_set_color(Color(0, 0, 0, 0)); im.surface_add_vertex(Vector3.ZERO)
		im.surface_end()
	for d in U.deb:
		d.a += dt * d.sp; d.h += dt * d.up; var rr: float = _tor_radio(U, minf(d.h, 1.0)) + d.o
		if d.h > .85:   # sale disparado y vuelve a empezar abajo
			var pp := P + _tor_eje(U, .85); part(pp.x + cos(d.a) * rr, pp.y, pp.z + sin(d.a) * rr, -sin(d.a) * 9, rnd(1, 4), cos(d.a) * 9, [0x5f8a30, 0x5a3d22][randi() % 2], rnd(.4, .6), 14, rnd(.8, 1.4)); d.h = 0.0
		d.b.visible = esc > .3; d.b.position = _tor_eje(U, d.h) + Vector3(cos(d.a) * rr, .2, sin(d.a) * rr); d.b.rotation.x += dt * 9; d.b.rotation.y += dt * 7
	if not muere and esc > .4:
		U.surco += dt; U.polvo += dt
		if U.surco > .09:
			U.surco = 0.0
			if not U.has("ras") or not U.ras.vivo:
				U.ras = rastro(0, 11.0, .6); U.ras.m.set_shader_parameter("map", load("res://vfx/rastro_ancho.png")); U.ras.m.set_shader_parameter("metros", .5); U.ras.m.set_shader_parameter("tierra", Color(.33, .235, .18))
			U.ras.punto(e.x, e.z, 5.6 + .7 * sin(U.t * 3.0))   # tierra revuelta, ancha
			if randf() < .4: terrones(e.x, e.z, 1.8, 3, 8.0, 3.5)
		if U.polvo > .17:   # nube de tierra alrededor de la base
			U.polvo = 0.0; var a := rnd(0, TAU); nube_tierra(P + Vector3(cos(a) * 1.5, .6, sin(a) * 1.5), rnd(4.5, 6.5), 1.0, Vector3(-sin(a) * 4.0 + cos(a) * 1.5, .5, cos(a) * 4.0 + sin(a) * 1.5), .85)
	if muere and esc < .22 and not U.fin:   # final: latigazo de luz y aros de viento
		U.fin = true; var top := P + _tor_eje(U, .5); destello(top, 13.0, .3, Color(.35, 1.0, 1.0), 1.7, 1.7); luz_piso(P, 18.0, .5, Color(.10, .75, .85), .8); chispazos(top, 30, 8.0, 20.0, Color(.35, 1.0, 1.1), .6); nube_tierra(P + Vector3(0, .7, 0), 8.0, 1.2)
# ---------------- meteorito ----------------
func meteor(x: float, y: float, z: float) -> Node3D:
	# v325: roca facetada en llamas: bola de fuego que se agita alrededor, cola de fuego y humo (cuadros animados),
	# brasas; solo la roca da sombra. En el piso: sombra que crece y reflejo naranja del fuego antes del impacto
	var g := Node3D.new(); g.position = Vector3(x, y, z); add_child(g)
	var piedra := lam(0x2a201c, Color(1, .35, .08) * .5)
	var rock := M(flat(poly(1.15, 0)), piedra, g); rock.scale = Vector3(1.15, .9, 1.05)
	for k in 3:
		var t := M(flat(poly(rnd(.4, .6), 0)), piedra, rock, Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized() * .95); t.rotation = Vector3(rnd(0, 3), rnd(0, 3), 0)
	var llamas := []
	var gi := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for yy in 64:
		for xx in 64:
			var r := Vector2(xx - 31.5, yy - 31.5).length() / 31.5; gi.set_pixel(xx, yy, Color(1, 1, 1, clampf(1.0 - r, 0, 1) ** 1.8))
	var gt := ImageTexture.create_from_image(gi)
	for k in 7:   # bola de fuego hecha de varias llamas que se agitan
		var sp := Sprite3D.new(); sp.texture = gt; sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED; sp.shaded = false; sp.transparent = true
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sp.pixel_size = rnd(.045, .075)
		sp.modulate = [Color(1, .95, .55), Color(1, .7, .2), Color(1, .45, .1), Color(1, .3, .05)][k % 4]
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = gt; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.vertex_color_use_as_albedo = true
		sp.material_override = m; g.add_child(sp); llamas.append({"s": sp, "o": Vector3(rnd(-.6, .6), rnd(-.6, .6), rnd(-.6, .6)), "f": rnd(8, 16), "p": rnd(0, 6), "b": sp.pixel_size})
	# v327: sombra de la cola de fuego y humo, proyectada por el sol: cae del mismo lado que la sombra de la roca
	# y va pegada a ella como cola (más oscura junto a la roca, más clara y ancha hacia la punta)
	var qm := QuadMesh.new(); qm.size = Vector2(1, 1); qm.orientation = PlaneMesh.FACE_Y
	var cola := []
	for i in 14:
		var mt := ShaderMaterial.new(); mt.shader = _cola_shader(); mt.set_shader_parameter("tex", gt); mt.render_priority = 1
		var q := M(qm, mt, null, Vector3(0, .07, 0)); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cola.append(q)

	g.set_meta("mt", {"rock": rock, "piedra": piedra, "llamas": llamas, "cola": cola, "t": 0.0})
	g.tree_exiting.connect(func():
		for q in cola:
			if is_instance_valid(q): q.queue_free())
	return g
func meteor_warn(x: float, z: float, r := 6.5) -> Node3D:
	return zona(x, z, r, "meteorito", 1.25, true)
func meteor_upd(e, k: float, dt: float) -> void:
	var g: Node3D = e.mesh
	if not (g is Node3D) or not is_instance_valid(g): return
	var prev := g.position
	g.position = Vector3(e.sx + (e.x - e.sx) * k, e.sy * (1 - k * k) + .8 * k * k, e.sz + (e.z - e.sz) * k)
	var U: Dictionary = g.get_meta("mt"); U.t += dt
	U.rock.rotation.x += dt * 5; U.rock.rotation.z += dt * 3
	var dv := g.position - prev
	var crece := 1.0 + k * .6   # el fuego crece al acercarse
	for L in U.llamas:
		var s: Sprite3D = L.s; var f: float = sin(U.t * L.f + L.p)
		s.position = L.o * (1.0 + .25 * f) - dv.normalized() * .4 * (1.0 + f * .3) if dv.length() > 1e-4 else L.o
		s.pixel_size = L.b * crece * (1.0 + .25 * f)
	# cola de fuego y humo: llamas animadas que se quedan atrás
	var tail_dir := -dv.normalized() if dv.length() > 1e-4 else Vector3.UP
	var acc: float = U.get("acc", 0.0) + dt
	while acc > .035:
		acc -= .035
		var p := g.position + tail_dir * rnd(.6, 1.6) + Vector3(rnd(-.4, .4), rnd(-.4, .4), rnd(-.4, .4))
		mfx.fb("explosion", p, rnd(1.6, 2.4) * crece, rnd(.3, .45))
		if randf() < .45: mfx.fb("humo", p + tail_dir * 1.5, rnd(1.8, 2.6), rnd(.8, 1.2), {"tint": Color(.25, .2, .18, .8)})
		if randf() < .6: part(p.x, p.y, p.z, rnd(-2, 2), rnd(-1, 2), rnd(-2, 2), [0xffcc33, 0xff7a1a, 0xff4a10][randi() % 3], rnd(.3, .6), 4, rnd(.2, .4))
	U.acc = acc
	U.piedra.set_shader_parameter("emi", Vector3(1, .35, .08) * (.45 + .2 * sin(U.t * 20.0)))
	# sombra de la cola: cada punto de la cola se proyecta al suelo siguiendo la luz del sol
	var ld := Vector3(-.4, -1, -.3).normalized()
	if arena and arena.sun: ld = -arena.sun.global_transform.basis.z
	if ld.y > -.05: ld.y = -.05
	var nitida: float = clampf(k, 0, 1)
	# la cola arranca justo en la roca (encima de la sombra de la roca) y se estira hacia atrás, continua
	var r0: Vector3 = g.position + ld * (g.position.y / -ld.y)   # sombra del centro de la roca
	var pf: Vector3 = g.position + tail_dir * 7.0
	var r1: Vector3 = pf + ld * (pf.y / -ld.y)                    # sombra de la punta de la cola
	var eje := Vector3(r1.x - r0.x, 0, r1.z - r0.z); var largo: float = maxf(eje.length(), .01); eje /= largo
	var ang: float = atan2(eje.x, eje.z)
	var n: int = U.cola.size()
	for i in n:
		var q: MeshInstance3D = U.cola[i]; var f: float = float(i) / (n - 1)
		var c: Vector3 = r0.lerp(r1, f * .92)
		var lado := Vector3(eje.z, 0, -eje.x) * sin(U.t * 7.0 + i * 1.3) * .25 * f
		q.position = Vector3(c.x + lado.x, .07 + i * .002, c.z + lado.z)
		q.rotation.y = ang
		var ancho: float = lerpf(2.4, 3.6, f) * (1.0 + .12 * sin(U.t * 9.0 + i * 1.7))
		var paso: float = largo / float(n - 1) * 2.6
		q.scale = Vector3(ancho, 1, maxf(paso, ancho * .8))
		var sm: ShaderMaterial = q.material_override
		sm.set_shader_parameter("alfa", lerpf(.55, .1, pow(f, .7)) * lerpf(.35, 1.0, nitida))
		sm.set_shader_parameter("centro", Vector2(r0.x, r0.z)); sm.set_shader_parameter("eje", Vector2(eje.x, eje.z))
		sm.set_shader_parameter("radio", 1.0)

# sombra del humo: no oscurece dentro de la sombra de la roca (esa ya es la más fuerte), arranca en su orilla
var _cola_sh: Shader
func _cola_shader() -> Shader:
	if _cola_sh: return _cola_sh
	_cola_sh = Shader.new()
	_cola_sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tex : filter_linear, repeat_disable;
uniform float alfa = 0.5;
uniform vec2 centro = vec2(0.0);
uniform vec2 eje = vec2(0.0, 1.0);
uniform float radio = 1.3;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 d = mundo.xz - centro;
	float a = dot(d, eje); vec2 perp = d - eje * a;
	float dist = length(vec2(a * 0.85, length(perp)));
	float fuera = smoothstep(radio * 0.92, radio * 1.08, dist);
	ALBEDO = vec3(0.0);
	ALPHA = texture(tex, UV).a * alfa * fuera;
}"""
	return _cola_sh

# ---------------- explosiones (bomba = 1, meteorito = 2) ----------------
func blast(x: float, z: float, r: float, big: int) -> void:   # v345: fuego simulado, destello, rocas, chispas, cráter de roca y pasto quemado
	var P := Vector3(x, 0, z); var G := 1.25 if big > 1 else 1.0
	destello(P + Vector3(0, 1.0, 0), r * 3.4 * G, .20, Color(1.0, .86, .55), 1.9, 1.7)
	luz_piso(P, r * 5.0 * G, .75, Color(1.0, .42, .10), .85)
	fuego(P + Vector3(0, r * .30, 0), r * 3.3 * G, 1.25 if big > 1 else 1.05)
	if big > 1: fuego(P + Vector3(rnd(-2, 2), r * .5, rnd(-2, 2)), r * 2.6, 1.3, .10)
	mfx.fb("onda", Vector3(x, .12, z), r * 2.9, .32, {"ground": true, "tint": Color(1.0, .78, .5)})
	rocas(P, 13 * big, r * .5, 9.0 + 2.0 * big)
	chispazos(P + Vector3(0, .8, 0), 26 * big, 9.0, 24.0, Color(1.0, .45, .10), .75)
	terrones(x, z, r, 7 * big, 7.0 + 2.0 * big, 5.0 + 2.0 * big)
	quemado(P, r * (1.45 if big > 1 else 1.6), 16.0 if big > 1 else 13.0, 2.6)
	crater_roca(P, r * (.44 if big > 1 else .36), 15.0 if big > 1 else 12.0, 5.0 if big > 1 else 4.2)
	if big > 1: _roca_meteoro(x, z, r); sky(.3)

# ---------------- piezas de explosión (v345), se usan también en los demás poderes ----------------
static var _sh_c := {}
func _shm(n: String) -> ShaderMaterial:
	if not _sh_c.has(n): _sh_c[n] = load("res://shaders/%s.gdshader" % n)
	var m := ShaderMaterial.new(); m.shader = _sh_c[n]; return m
static var _fuego_t: Array = []
static var _rocas_m := {}
func calienta() -> void:   # se carga todo al empezar el partido para que la primera explosión no trabe
	if _fuego_t.is_empty(): _fuego_t = [load("res://vfx/fuego_a.png"), load("res://vfx/fuego_b.png")]
	if _rocas_m.is_empty():
		var g: Node = load("res://vfx/rocas.glb").instantiate()
		for n in g.find_children("*", "MeshInstance3D", true, false): _rocas_m[String(n.name)] = n.mesh
		g.free()
	if not _tibio: _tibio = true; _precalienta.call_deferred()
var _tibio := false
func _precalienta() -> void:   # v355: dibuja cada efecto una vez, diminuto, para que el primer golpe no trabe
	for q in ["filos", "medialuna", "brillo", "fuego", "quemado", "brasa", "velo", "arco", "presion", "cometa", "surco", "hollin"]:
		var n := M(_quad(.004), _shm(q), null, Vector3(0, .4, 0)); fxfn(func(e, _dt): return e.t < .15, n)
	for q in ["rayo"] + (["tierra"] if sim.players.any(func(p): return p.card and p.card.id == "sangre") else []) + (["arena"] if sim.players.any(func(p): return p.card and p.card.id == "momia") else []) + (["sombra"] if sim.players.any(func(p): return p.card and p.card.id == "vampira") else []) + (["nieve"] if sim.players.any(func(p): return p.card and p.card.id == "yeti") else []): _sup(q)   # v396: los dos súper tiros listos desde el principio
	for q in ["chispa", "ascua", "vaho"]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _quad(.004); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); mm.set_instance_color(0, Color(1, 1, 1, .01))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _shm(q); mi.position = Vector3(0, .4, 0); add_child(mi); fxfn(func(e, _dt): return e.t < .15, mi)
func _quad(sz := 1.0, piso := false) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(sz, sz)
	if piso: q.orientation = PlaneMesh.FACE_Y
	return q
func fuego(p: Vector3, tam: float, dur: float, espera := 0.0, brillo := 1.0) -> void:
	calienta(); var m := _shm("fuego"); m.set_shader_parameter("map", _fuego_t[randi() % 2]); m.set_shader_parameter("espejo", 1.0 if randf() < .5 else -1.0)
	m.set_shader_parameter("adelanto", tam * .42); m.set_shader_parameter("fuerza", brillo); m.render_priority = 6
	var n := M(_quad(), m, null, p); n.scale = Vector3.ONE * tam; n.extra_cull_margin = tam; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = espera <= 0
	fxfn(func(e, dt):
		var t: float = e.t - espera; if t < 0: return true
		var k := t / dur; n.visible = true; m.set_shader_parameter("cuadro", 35.0 * pow(clampf(k, 0, 1), .92)); m.set_shader_parameter("opac", 1.0 - smoothstep(.55, 1.0, k))
		n.position.y += dt * tam * .05 * k; return k < 1.0
	, n)
func destello(p: Vector3, tam: float, dur: float, col: Color, k0 := 1.5, dureza := 2.0) -> void:
	var m := _shm("brillo"); m.set_shader_parameter("col", Vector3(col.r, col.g, col.b)); m.set_shader_parameter("dureza", dureza); m.set_shader_parameter("adelanto", tam * .5); m.render_priority = 7
	var n := M(_quad(), m, null, p); n.scale = Vector3.ONE * tam; n.extra_cull_margin = tam
	fxfn(func(e, _dt): var k: float = e.t / dur; m.set_shader_parameter("k", k0 * pow(maxf(0, 1.0 - k), 1.4)); n.scale = Vector3.ONE * tam * (.75 + .35 * minf(1, k * 3)); return k < 1.0, n)
func luz_piso(p: Vector3, tam: float, dur: float, col: Color, k0 := .8) -> void:
	var m := _shm("brillo"); m.set_shader_parameter("col", Vector3(col.r, col.g, col.b)); m.set_shader_parameter("parado", 0.0); m.set_shader_parameter("dureza", 1.7); m.render_priority = 1
	var n := M(_quad(1, true), m, null, Vector3(p.x, .05, p.z)); n.scale = Vector3(tam, 1, tam)
	fxfn(func(e, _dt): var k: float = e.t / dur; m.set_shader_parameter("k", k0 * pow(maxf(0, 1.0 - k), 1.6) * rnd(.88, 1.0)); return k < 1.0, n)
func quemado(p: Vector3, R: float, vida: float, brasas := 2.0, col := Color(1.0, .32, .05)) -> MeshInstance3D:
	var m := _shm("quemado"); m.set_shader_parameter("map", load("res://vfx/quemado.png")); m.set_shader_parameter("cual", float(randi() % 2)); m.set_shader_parameter("brasa", col)
	m.set_shader_parameter("tapa", Vector2(Sim.L + .02, Sim.HW + .02)); m.render_priority = -1
	var n := M(_quad(1, true), m, null, Vector3(p.x, .022 + randf() * .006, p.z)); n.rotation.y = randf() * TAU; n.scale = Vector3(R * 2, 1, R * 2)
	fxfn(func(e, _dt): var t: float = e.t; m.set_shader_parameter("calor", clampf(1.0 - t / brasas, 0, 1)); m.set_shader_parameter("vida", minf(minf(1.0, .45 + t * 5.0), clampf((vida - t) / (vida * .45), 0, 1))); return t < vida, n)
	return n
func chispazos(p: Vector3, n: int, v0: float, v1: float, col: Color, vida := .7, dir := Vector3.ZERO, tapa := 0.0, gordo := 1.0) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _quad(); mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var m := _shm("chispa"); m.set_shader_parameter("tapa", tapa); m.render_priority = 7; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 40, 60)); mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); var L := []
	for i in n:
		var a := rnd(0, TAU); var el := rnd(.05, 1.15); var d := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
		if dir != Vector3.ZERO: d = (d + dir * 1.3).normalized()
		L.append([d * .3, d * rnd(v0, v1), vida * rnd(.45, 1.0), rnd(.10, .20) * gordo])
	fxfn(func(e, dt):
		var cam := get_viewport().get_camera_3d(); var vista: Vector3 = (cam.global_position - p).normalized() if cam else Vector3.UP; var vivo := false
		for i in n:
			var q: Array = L[i]; var k: float = e.t / q[2]
			if k >= 1.0: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
			vivo = true; var v: Vector3 = q[1]; v.y -= 26.0 * dt; v *= 1.0 - 2.2 * dt; var pos: Vector3 = q[0] + v * dt
			if pos.y + p.y < .06: pos.y = .06 - p.y; v.y = absf(v.y) * .35; v.x *= .6; v.z *= .6
			q[0] = pos; q[1] = v; var ej := v.normalized() if v.length() > .1 else Vector3.UP; var la := ej.cross(vista).normalized(); var w: float = q[3] * (1.0 - k * .6)
			mm.set_instance_transform(i, Transform3D(Basis(la * w, ej * clampf(v.length() * .075, .2, 1.7), la.cross(ej) * w), pos))
			mm.set_instance_color(i, Color(col.r, col.g * (1.0 - k * .6), col.b * (1.0 - k), 1.7 * (1.0 - k * k)))
		return vivo
	, mi)
func rocas(p: Vector3, n: int, R: float, vmax: float, vida := 3.2) -> void:   # piedras oscuras que salen al rojo, rebotan, ruedan y se quedan
	calienta(); var mat := lam(Color.WHITE); mat.set_shader_parameter("use_vc", 1.0); var grupos := []; var L := []
	for g in 3:
		var c := n / 3 + (1 if g < n % 3 else 0); if c == 0: continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _rocas_m["roca%d" % g]; mm.instance_count = c
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 50, 80)); mi.position = p; add_child(mi); grupos.append(mi)
		for i in c:
			var a := rnd(0, TAU); var s := rnd(3.0, vmax); var sz := rnd(.09, .30) * clampf(R / 1.6, .8, 1.5)
			L.append({"mm": mm, "i": i, "p": Vector3(cos(a) * R * rnd(.2, .7), .4, sin(a) * R * rnd(.2, .7)), "v": Vector3(cos(a) * s, rnd(5, 15), sin(a) * s), "b": Basis.from_euler(Vector3(rnd(0, 6), rnd(0, 6), 0)), "g": Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized(), "w": rnd(6, 16), "s": sz, "q": false})
	fxfn(func(e, dt):
		mat.set_shader_parameter("emi", Vector3(1.0, .20, .03) * maxf(0, 1.0 - e.t / .9) * .8); var fin := clampf((vida - e.t) / .6, 0, 1)
		for q in L:
			if q.q and fin >= 1.0: continue
			if not q.q:
				q.v.y -= 27.0 * dt; q.p += q.v * dt; q.b = q.b.rotated(q.g, q.w * dt)
				if q.p.y < q.s * .55:
					q.p.y = q.s * .55
					if q.v.y < -3.0: q.v = Vector3(q.v.x * .5, -q.v.y * .32, q.v.z * .5); q.w *= .55
					elif Vector2(q.v.x, q.v.z).length() > .6: q.v = Vector3(q.v.x * (1 - 5 * dt), 0, q.v.z * (1 - 5 * dt)); q.w *= 1 - 4 * dt
					else: q.q = true
			q.mm.set_instance_transform(q.i, Transform3D(q.b.scaled(Vector3.ONE * q.s * fin), q.p))
		return e.t < vida
	, grupos[0])
	for k in range(1, grupos.size()): fxfn(func(e, _dt): return e.t < vida, grupos[k])
func crater_roca(p: Vector3, R: float, vida: float, enfria: float) -> void:
	calienta(); var grp := Node3D.new(); grp.position = Vector3(p.x, .03, p.z); grp.rotation.y = randf() * TAU; add_child(grp)
	var m := lam(Color.WHITE, 0, .999)
	if not _sh_c.has("_crater"): var sh := Shader.new(); sh.code = m.shader.code.replace("depth_draw_never", "depth_prepass_alpha").replace("ALPHA = a.a;", "ALPHA = a.a * vc.a;"); _sh_c["_crater"] = sh
	m.shader = _sh_c["_crater"]; m.set_shader_parameter("use_vc", 1.0); var c := M(_rocas_m["crater"], m, grp); c.scale = Vector3(R, R * .95, R)
	var b := _shm("brasa"); b.set_shader_parameter("map", load("res://vfx/quemado.png")); b.render_priority = 0; var d := M(_quad(1, true), b, grp, Vector3(0, .01, 0)); d.scale = Vector3(R * 1.5, 1, R * 1.5)
	luz_piso(p, R * 4.6, enfria * .8, Color(1.0, .22, .04), .5)
	fxfn(func(e, _dt):
		var t: float = e.t; var k := pow(clampf(1.0 - t / enfria, 0, 1), .8); b.set_shader_parameter("calor", k); m.set_shader_parameter("emi", Vector3(.10, .018, .003) * k * k)
		c.scale.y = R * .95 * minf(1.0, .2 + t * 6.0)
		if randf() < k * .5: part(p.x + rnd(-.5, .5) * R, .2, p.z + rnd(-.5, .5) * R, rnd(-.3, .3), rnd(1.0, 2.6), rnd(-.3, .3), [0xffb020, 0xff6a1a][randi() % 2], rnd(.4, .9), -.6, rnd(.2, .4))
		var f := clampf((vida - t) / 2.5, 0, 1); m.set_shader_parameter("col", Color(1, 1, 1, f)); b.set_shader_parameter("sale", f); return t < vida
	, grp)

# v322: el meteorito queda enterrado en el centro del cráter, con grietas rojas que se enfrían y humo varios segundos
func _roca_meteoro(x: float, z: float, r: float) -> void:
	# v324: roca facetada oscura (piedra volcánica) con solo las grietas encendidas, que se enfrían y echan humo
	var grp := Node3D.new(); grp.position = Vector3(x, r * .04, z); grp.rotation = Vector3(rnd(-.3, .3), rnd(0, TAU), rnd(-.3, .3)); add_child(grp)
	var piedra := lam(0x2a221e); var roca := M(flat(poly(r * .2, 0)), piedra, grp); roca.scale = Vector3(rnd(1.0, 1.3), rnd(.75, .95), rnd(.9, 1.2))
	for k in 3:   # trozos pegados para que no sea una bola pareja
		var t := M(flat(poly(r * rnd(.07, .11), 0)), piedra, grp, Vector3(rnd(-1, 1), rnd(-.2, .5), rnd(-1, 1)).normalized() * r * .17)
		t.rotation = Vector3(rnd(0, 3), rnd(0, 3), 0)
	# grietas encendidas: líneas quebradas sobre la superficie
	var gt := SurfaceTool.new(); gt.begin(Mesh.PRIMITIVE_TRIANGLES); var R0 := r * .2
	for k in 7:
		var d := Vector3(rnd(-1, 1), rnd(-.1, 1), rnd(-1, 1)).normalized(); var ax := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized()
		var p0 := d * R0 * 1.02
		for j2 in 4:
			var d2 := p0.normalized().rotated(ax.rotated(p0.normalized(), rnd(-.6, .6)), rnd(.25, .4)); var p1 := d2 * R0 * rnd(1.0, 1.06)
			var dir := (p1 - p0).normalized(); var sd := dir.cross(p0.normalized()) * R0 * .05 * (1.0 - j2 / 4.0)
			for v in [p0 + sd, p0 - sd, p1 + sd, p0 - sd, p1 - sd, p1 + sd]: gt.set_color(Color(1, .5, .1, 1)); gt.add_vertex(v)
			p0 = p1
	var gm := vc_mat(true); gm.render_priority = 4; gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var gr := M(gt.commit(), gm, grp); gr.scale = roca.scale
	var vida := 12.0
	fxfn(func(e, dt):
		var k: float = clampf(e.t / 5.0, 0, 1)   # se enfría en 5 s
		var c := Color(1, .85, .3).lerp(Color(.9, .25, .05), k)
		gm.albedo_color = Color(c.r * 1.5, c.g * 1.5, c.b * 1.5, (1.0 - k * .9) * (.8 + .2 * sin(e.t * 9.0)))
		piedra.set_shader_parameter("emi", Vector3(.35, .08, .02) * (1.0 - k))
		if randf() < (1.0 - e.t / vida) * .55: part(x + rnd(-.4, .4), r * .25, z + rnd(-.4, .4), rnd(-.2, .2), rnd(1, 1.8), rnd(-.2, .2), 0x3c3c3c if k > .3 else 0x5a4a40, rnd(1.2, 2.0), -.4, rnd(.9, 1.6))
		if e.t > vida - 1.0: grp.scale = Vector3.ONE * clampf(vida - e.t, 0, 1)
		return e.t < vida
	, grp)
func crater(x: float, z: float, R: float, life: float, depth: float, rim: float, clods: int, burn: float, rate: float) -> void:
	# v323: cráter con orilla dispareja (no un círculo), tierra levantada y amontonada, centro rojo que se enfría,
	# pasto chamuscado irregular alrededor, humo mientras está caliente
	var grp := Node3D.new(); grp.position = Vector3(x, 0, z); grp.rotation.y = rnd(0, TAU); add_child(grp)
	var sd := randf() * 100.0
	var ruido := func(a: float, k: float) -> float:   # ruido angular suave entre -1 y 1
		return (sin(a * 3 + sd) * .3 + sin(a * 5 + sd * 1.7) * .32 + sin(a * 8 + sd * 2.3) * .22 + sin(a * 13 + sd * .7) * .08) * k   # bultos suaves, sin puntas
	var seg := 64; var rings := 14; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var V := []
	for i in rings + 1:
		var t := float(i) / rings
		for j in seg + 1:
			var a := float(j) / seg * TAU; var n: float = ruido.call(a, 1.0)
			var jr := 1.0 + .2 * n * smoothstep(.35, .8, t)   # orilla dispareja
			var r := t * R * jr * (1.0 + .3 * smoothstep(.85, 1.0, t) * (n * .5 + .5))
			var rimh: float = rim * (.55 + .9 * (n * .5 + .5))
			var h: float
			if t < .6: h = .02 + depth * pow(t / .6, 2.0) - depth * 1.0
			elif t < .8: h = .02 + lerpf(0.0, rimh, (t - .6) / .2)
			else: h = .015 + rimh * pow(1.0 - (t - .8) / .2, 1.6)
			h += .03 * rim * sin(a * 23 + t * 9 + sd)   # bultitos
			var c: Color
			if t < .6: c = Color(.07, .045, .03).lerp(Color(.2, .12, .07), t / .6)
			elif t < .9: c = Color(.42, .28, .15).lerp(Color(.33, .22, .12), (n * .5 + .5))
			else: c = Color(.3, .24, .12).lerp(Color(.28, .33, .14), (t - .9) / .1)
			V.append([Vector3(cos(a) * r, maxf(.012, h + depth), sin(a) * r), c])
	for i in rings:
		for j in seg:
			var a := i * (seg + 1) + j; var b := a + seg + 1
			for q in [a, b, a + 1, b, b + 1, a + 1]: st.set_color(V[q][1]); st.add_vertex(V[q][0])
	st.generate_normals()
	var cm := lam(Color.WHITE, 0, .999); cm.shader = arena.lambert_shader(0, false, false, false, false); cm.set_shader_parameter("use_vc", 1.0)
	M(st.commit(), cm, grp)
	# tierra amontonada en la orilla: terrones de varios tamaños, algunos con pasto arriba
	var mats := [lam(0x5a3d22), lam(0x6e4a28), lam(0x4a321c), lam(0x7a5530)]
	for m in mats: m.shader = cm.shader
	var verde := lam(0x5f8a30); verde.shader = cm.shader
	var nt := clods * 3
	for i in nt:
		var a := rnd(0, TAU); var n: float = ruido.call(a, 1.0)
		var d := R * (1.0 + .26 * n) * rnd(.78, 1.1); var sz := rnd(.12, .32) * maxf(1.0, R / 1.4) * (1.0 + .5 * (n * .5 + .5))
		var hh: float = rim * (.55 + .9 * (n * .5 + .5)) * rnd(.4, 1.0) + depth
		var mi := M(poly(sz, 0), mats[i % 4], grp, Vector3(cos(a) * d, hh + sz * .3, sin(a) * d)); mi.rotation = Vector3(rnd(0, 3), rnd(0, 3), 0); mi.scale = Vector3(rnd(.8, 1.4), rnd(.6, 1.0), rnd(.8, 1.4))
		if i % 4 == 0:   # pasto arrancado encima del terrón
			var bx := BoxMesh.new(); bx.size = Vector3(sz * 1.5, sz * .25, sz * 1.1)
			var tp := M(bx, verde, grp, mi.position + Vector3(0, sz * .45, 0)); tp.rotation = Vector3(rnd(-.4, .4), rnd(0, 3), rnd(-.4, .4))
	# pasto chamuscado irregular alrededor (sin círculo perfecto)
	var bs := SurfaceTool.new(); bs.begin(Mesh.PRIMITIVE_TRIANGLES); var nb := 48
	for j in nb:
		var a0 := TAU * j / nb; var a1 := TAU * (j + 1) / nb
		var r0: float = R * (1.15 + .9 * (float(ruido.call(a0, 1.0)) * .5 + .5)) * rnd(.9, 1.1); var r1: float = R * (1.15 + .9 * (float(ruido.call(a1, 1.0)) * .5 + .5))
		var ri := R * .9
		for v in [[Vector3(cos(a0) * ri, 0, sin(a0) * ri), .55], [Vector3(cos(a0) * r0, 0, sin(a0) * r0), 0.0], [Vector3(cos(a1) * r1, 0, sin(a1) * r1), 0.0],
				[Vector3(cos(a0) * ri, 0, sin(a0) * ri), .55], [Vector3(cos(a1) * r1, 0, sin(a1) * r1), 0.0], [Vector3(cos(a1) * ri, 0, sin(a1) * ri), .55]]:
			bs.set_color(Color(.12, .09, .04, v[1])); bs.add_vertex(v[0])
	var bm := vc_mat(); var bn := M(bs.commit(), bm, null, Vector3(x, .016, z)); bn.rotation.y = grp.rotation.y
	# centro al rojo vivo que se enfría: brillo + grietas encendidas
	var gi := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for yy in 64:
		for xx in 64:
			var q := Vector2(xx - 31.5, yy - 31.5) / 31.5; var rr := q.length()
			var crack := absf(sin(atan2(q.y, q.x) * 7.0 + sin(rr * 9.0) * 1.3)) < .09 and rr < .95
			var al := clampf(1.0 - rr, 0, 1) ** 1.3
			gi.set_pixel(xx, yy, Color(1, .55 + .35 * al, .2 * al, clampf(al * .9 + (.6 if crack else 0.0) * (1.0 - rr), 0, 1)))
	var gm := basic(Color.WHITE, 1.0, true, false, ImageTexture.create_from_image(gi)); gm.render_priority = 4
	var gq := QuadMesh.new(); gq.size = Vector2(R * 1.5, R * 1.5); gq.orientation = PlaneMesh.FACE_Y
	var glow := M(gq, gm, grp, Vector3(0, .05, 0))
	fxfn(func(e, dt):
		var k: float = clampf((e.t - .5) / 3.5, 0, 1)
		var c := Color(1, .25, .05).lerp(Color(.9, .45, .1), clampf(k * 1.5, 0, 1))
		gm.albedo_color = Color(c.r * 1.6, c.g * 1.6, c.b * 1.6, (1.0 - k) * (.85 + .15 * sin(e.t * 11.0)))
		if randf() < (1.0 - k) * .6: part(x + rnd(-.5, .5) * R * .5, depth + .2, z + rnd(-.5, .5) * R * .5, rnd(-.2, .2), rnd(.8, 1.8), rnd(-.2, .2), [0xffb020, 0xff6a1a][randi() % 2], rnd(.3, .6), -.6, rnd(.25, .5))
		if randf() < .35 * (1.0 - e.t / (burn + 3.0)): part(x + rnd(-.4, .4), .4, z + rnd(-.4, .4), rnd(-.2, .2), rnd(.8, 1.5), rnd(-.2, .2), 0x404040, rnd(1.2, 2.0), -.6, rnd(.9, 1.6))
		return e.t < burn + 3.0
	, glow)
	fxfn(func(e, dt):   # llamitas al inicio
		var k := maxf(0, 1 - e.t / burn); var n = rate * k * dt; var cnt := int(n) + (1 if randf() < fmod(n, 1.0) else 0); var cs := [0xffe066, 0xffa020, 0xff5a1a]
		for q in cnt:
			var a := rnd(0, TAU); var d := sqrt(randf()) * R * .6
			part(x + cos(a) * d, .12, z + sin(a) * d, rnd(-.3, .3), rnd(1.4, 3), rnd(-.3, .3), cs[q % 3], rnd(.3, .55), -1.5, rnd(.45, .9) * (.6 + .4 * k))
		return e.t < burn)
	fxfn(func(e, dt):
		var k: float = 1 - e.t / life
		if k < .25:
			var f := maxf(0, k / .25); cm.set_shader_parameter("col", Color(1, 1, 1, f)); bm.albedo_color.a = f
			grp.position.y = -(1 - f) * .25
		return k > 0
	, grp)
	fxfn(func(e, dt): return e.t < life, bn)

# ---------------- lodo ----------------
# v332: charco de lodo que burbujea como lava: shader propio (orilla irregular, flujo, reflejos, se seca y agrieta),
# burbujas que se inflan y revientan con salpicadura, y salpicaduras al pisarlo
func mud(x: float, z: float, r: float) -> Node3D:
	var S := r / float(Sim.CARDS.lodo.r); var life := 7 * S
	var qm := QuadMesh.new(); qm.size = Vector2(2, 2); qm.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/lodo.gdshader"); m.render_priority = 0
	m.set_shader_parameter("semilla", rnd(0, 40))
	var d := M(qm, m, null, Vector3(x, .045, z)); d.scale = Vector3(r * 1.25, 1, r * 1.25); d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(.42, .26, .13); bm.roughness = .2; bm.rim_enabled = true; bm.rim = .9; bm.rim_tint = .3
	var hm := basic(Color(1, .9, .75), .55)
	var burb := []
	for i in 12:
		var b := M(sphere(1, 12, 8), bm, d); b.visible = false
		var hl := M(sphere(.35, 6, 4), hm, b, Vector3(-.35, .55, .3))
		burb.append({"n": b, "t": rnd(-1.5, 0), "dur": 1.0, "r": .3, "p": Vector3.ZERO})
	fxfn(func(e, dt):
		var t: float = e.t
		var ap: float = minf(1.0, t / .35); var seco: float = clampf((t - (life - 1.6)) / 1.2, 0, 1)
		m.set_shader_parameter("tiempo", t); m.set_shader_parameter("aparece", .6 + .4 * ap); m.set_shader_parameter("seco", seco)
		m.set_shader_parameter("alfa", clampf((life - t) / .4, 0, 1))
		for o in burb:   # burbujas: nacen, se inflan, revientan
			var bn: MeshInstance3D = o.n
			o.t += dt
			if o.t < 0: continue
			if not bn.visible:
				if seco > .3: continue
				var aa := rnd(0, TAU); var dd := sqrt(randf()) * .62
				o.p = Vector3(cos(aa) * dd, 0, sin(aa) * dd); var grande := randf() < .18
				o.r = (rnd(.45, .65) if grande else rnd(.18, .3)) / (r * 1.25); o.dur = rnd(1.0, 1.5) if grande else rnd(.5, .9); o.g = grande
				bn.visible = true; o.t = 0.0
			var k: float = o.t / o.dur
			var rr: float = o.r * (.2 + .8 * sqrt(k))
			var rw: float = rr * r * 1.25   # radio en metros
			bn.position = o.p + Vector3(0, -rw * .25, 0); bn.scale = Vector3(rr, rw * .8, rr)
			if k >= 1.0:   # revienta
				bn.visible = false; o.t = rnd(-.6, 0)
				var wp: Vector3 = d.global_transform * o.p
				var big: bool = o.get("g", false)
				mfx.fb("onda", Vector3(wp.x, .07, wp.z), (2.2 if big else 1.1), .5, {"ground": true, "tint": Color(.3, .18, .08, .95)})
				for i in (9 if big else 4):
					var a2 := rnd(0, TAU); var sp := rnd(1.5, 4.0) * (1.4 if big else 1.0)
					part(wp.x, .15, wp.z, cos(a2) * sp, rnd(2.5, 5.0) * (1.3 if big else 1.0), sin(a2) * sp, [0x3a2412, 0x5a3a1e][i % 2], rnd(.4, .7), 16, rnd(.35, .6) * (1.3 if big else 1.0))
		# salpica cuando lo pisan
		if seco < .5:
			for p in sim.players:
				if Vector2(p.x - x, p.z - z).length() < r * .9 and Vector2(p.vx, p.vz).length() > 1.5 and randf() < .35:
					var a3 := rnd(0, TAU); part(p.x, .15, p.z, cos(a3) * 2.0 + p.vx * .2, rnd(1.5, 3.5), sin(a3) * 2.0 + p.vz * .2, [0x3a2412, 0x5a3a1e][randi() % 2], rnd(.35, .55), 16, rnd(.3, .5))
		return t < life
	, d)
	for i in 18:
		var a := rnd(0, TAU); var s2 := rnd(2, 6); part(x, .3, z, cos(a) * s2, rnd(2, 5), sin(a) * s2, 0x5a3b1e if i % 2 else 0x7a5230, .6, 14, rnd(.7, 1.2))
	mfx.fb("polvo", Vector3(x, .5, z), r * 1.4, .6, {"tint": Color("#8a6040")})
	return d

# ---------------- enredadera ----------------
# v332: zona de la enredadera: tierra removida con brotes chiquitos (la trampa). Al atrapar sale UNA enredadera grande.
func vines(x: float, z: float, r: float) -> Node3D:
	var g := Node3D.new(); g.position = Vector3(x, 0, z); add_child(g)
	var S := r / float(Sim.CARDS.enredadera.r); g.set_meta("max", 8 * S)
	var qm := QuadMesh.new(); qm.size = Vector2(1, 1); qm.orientation = PlaneMesh.FACE_Y
	var tm := basic(Color(.75, .85, .6), .8, false, false, _tierra_tex()); var t := M(qm, tm, g, Vector3(0, .03, 0)); t.scale = Vector3(r * 2.1, 1, r * 2.1)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vm := ShaderMaterial.new(); vm.shader = load("res://shaders/enredadera.gdshader")
	var lm := _hoja_mat()
	for i in 7:   # brotes que se enroscan
		var a := rnd(0, TAU); var dd := sqrt(randf()) * r * .75; var bx := cos(a) * dd; var bz := sin(a) * dd; var hg := rnd(.35, .7)
		var pts := []; var rads := []
		for k in 8:
			var u := k / 7.0; var aa := u * 4.0 + a
			pts.append(Vector3(bx + cos(aa) * .12 * u, u * hg, bz + sin(aa) * .12 * u)); rads.append(lerpf(.06, .015, u))
		M(_tallo(pts, rads), vm, g)
		var hj := M(_hoja_mesh(), lm, g, pts[5]); hj.rotation = Vector3(rnd(-.6, .6), rnd(0, TAU), rnd(-.6, .6)); hj.scale = Vector3.ONE * .6
	mfx.fb("polvo", Vector3(x, .5, z), r * 1.3, .6, {"tint": Color("#6a8a3a")})
	for i in 16:
		var a := rnd(0, TAU); var s2 := rnd(2, 5); part(x + cos(a) * r * .5, .2, z + sin(a) * r * .5, cos(a) * s2, rnd(2, 5), sin(a) * s2, 0x3a8a2a if i % 2 else 0x6a4a2a, .6, 12, rnd(.6, 1.1))
	g.scale.y = .01
	return g
# tubo con grosor variable y UV a lo largo (para crecer con el shader)
func _tallo(pts: Array, rads: Array, lados := 8) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := pts.size(); var anillos := []
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var ref := Vector3.UP if absf(t.dot(Vector3.UP)) < .9 else Vector3.RIGHT
		var nn := t.cross(ref).normalized(); var bb := t.cross(nn)
		var ring := []
		for j in lados + 1:
			var a := TAU * j / lados; var dir := nn * cos(a) + bb * sin(a)
			ring.append([(pts[i] as Vector3) + dir * float(rads[i]), dir, Vector2(float(j) / lados, float(i) / (n - 1))])
		anillos.append(ring)
	for i in n - 1:
		for j in lados:
			for q in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				var o = anillos[q[0]][q[1]]; st.set_uv(o[2]); st.set_normal(o[1]); st.add_vertex(o[0])
	return st.commit()
var _hoja_m: Mesh
func _hoja_mesh() -> Mesh:   # hoja con forma (punta, nervadura doblada)
	if _hoja_m: return _hoja_m
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var NU := 8
	var P := []
	for i in NU + 1:
		var u := float(i) / NU; var w := sin(PI * pow(u, .8)) * .16
		P.append([Vector3(0, u * u * .06, u * .42), Vector3(-w, -w * .4 + u * u * .06, u * .42), Vector3(w, -w * .4 + u * u * .06, u * .42)])
	for i in NU:
		for side in [1, 2]:
			var a0: Vector3 = P[i][0]; var a1: Vector3 = P[i][side]; var b0: Vector3 = P[i + 1][0]; var b1: Vector3 = P[i + 1][side]
			for v in [[a0, 1.0], [a1, 0.0], [b0, 1.0], [a1, 0.0], [b1, 0.0], [b0, 1.0]]:
				st.set_color(Color(.25, .55, .16).lerp(Color(.42, .74, .26), v[1])); st.add_vertex(v[0])
	st.generate_normals(); _hoja_m = st.commit(); return _hoja_m
func _hoja_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = .6
	m.rim_enabled = true; m.rim = .3; return m
# la enredadera grande que sale del suelo y se enrosca en el jugador
func wrap(p, dur: float) -> void:
	var t: Titan = mv.titans.get(p); var h: float = (Titan.CHAR_H.get(t.id, 2.4) if t else 2.4) * Titan.CHAR_SCALE
	var g := Node3D.new(); add_child(g); g.position = Vector3(p.x, 0, p.z)
	var vm := ShaderMaterial.new(); vm.shader = load("res://shaders/enredadera.gdshader"); vm.set_shader_parameter("crece", 0.0)
	var lm := _hoja_mat(); var a0 := rnd(0, TAU)
	# camino: sale del suelo a un lado, se acerca y sube en espiral hasta los hombros
	var pts := []; var rads := []; var N := 46
	for i in N:
		var u := float(i) / (N - 1)
		var rr: float = lerpf(h * .55, h * .3, smoothstep(0.0, .18, u)) - h * .04 * u   # por fuera del cuerpo
		var aa: float = a0 + u * TAU * 2.3
		var y: float = maxf(-.3, lerpf(-.3, h * .82, pow(u, .9)))
		pts.append(Vector3(cos(aa) * rr, y, sin(aa) * rr)); rads.append(lerpf(.27, .06, pow(u, .8)))
	M(_tallo(pts, rads, 10), vm, g)
	# ramita que se enrosca en un brazo
	var k0 := int(N * .62); var base: Vector3 = pts[k0]; var bp := []; var br := []
	var sale := Vector3(base.x, 0, base.z).normalized()
	for i in 14:
		var u := float(i) / 13.0; var aa := u * 9.0
		bp.append(base + sale * u * .45 + Vector3(0, u * .25, 0) + Vector3(cos(aa), 0, sin(aa)).rotated(Vector3.UP, 0) * .09 * u); br.append(lerpf(.05, .015, u))
	var rama := M(_tallo(bp, br, 6), vm, g)
	# hojas y espinas a lo largo
	var hojas := []; var hm := _hoja_mesh()
	for i in range(4, N - 1, 3):
		var pp: Vector3 = pts[i]; var dir := Vector3(pp.x, 0, pp.z).normalized()
		var hj := M(hm, lm, g, pp + dir * float(rads[i]) * .8)
		hj.basis = Basis.looking_at(dir + Vector3(0, rnd(-.2, .5), 0), Vector3.UP).rotated(dir, rnd(-.6, .6)) ; hj.scale = Vector3.ONE * .01
		hojas.append({"n": hj, "u": float(i) / (N - 1), "s": rnd(1.4, 1.9)})
	var esp := StandardMaterial3D.new(); esp.albedo_color = Color(.55, .45, .25); esp.roughness = .5
	var espinas := []
	for i in range(3, N - 4, 2):
		var pp2: Vector3 = pts[i]; var d2 := Vector3(pp2.x, 0, pp2.z).normalized().rotated(Vector3.UP, rnd(-1.2, 1.2))
		var c := M(cyl(0, .035, .12, 5), esp, g, pp2 + d2 * float(rads[i])); c.basis = Basis(Quaternion(Vector3.UP, d2)); c.visible = false
		espinas.append({"n": c, "u": float(i) / (N - 1)})
	# el suelo se abre
	terrones(p.x, p.z, 1.0, 8, 5.0, 3.0); _tierra(p.x, p.z, rnd(0, TAU), .5)
	mfx.fb("polvo", Vector3(p.x, .5, p.z), 2.6, .6, {"tint": Color("#6a5a3a")})
	var crecer := .55
	fxfn(func(e, dt):
		var tt: float = e.t
		g.position = Vector3(p.x, 0, p.z)
		var suelto: bool = not (p.rooted > 0)
		if suelto and not e.has("fin"): e.fin = tt
		var c: float
		var seca: float = 0.0
		if e.has("fin"):   # se seca, se pone café y se mete de vuelta al suelo
			var kf: float = (tt - float(e.fin)) / .7
			seca = minf(1, kf * 2.0); c = maxf(0.0, 1.0 - maxf(0, kf - .3) / .7)
			if kf >= 1.0:
				for i in 6: part(p.x + rnd(-.5, .5), rnd(.3, h * .7), p.z + rnd(-.5, .5), rnd(-1, 1), rnd(0, 1), rnd(-1, 1), [0x7a6a2a, 0x5a7a2a][i % 2], rnd(.8, 1.4), 4, rnd(.4, .7))
				return false
		else:
			c = minf(1.0, tt / crecer); c = 1.0 - pow(1.0 - c, 2.0)
		vm.set_shader_parameter("crece", c); vm.set_shader_parameter("seca", seca)
		rama.visible = c > .66
		for o in hojas:
			var kk: float = clampf((c - float(o.u)) / .12, 0, 1)
			o.n.scale = Vector3.ONE * maxf(.01, kk * float(o.s) * (1.0 - seca * .3)) * (1.0 + .05 * sin(tt * 3.0 + float(o.u) * 20.0))
			var lmm: StandardMaterial3D = lm; lmm.albedo_color = Color(1, 1, 1).lerp(Color(1.3, .9, .4), seca)
		for o in espinas: o.n.visible = c > float(o.u) + .03
		return true
	, g)

func zone(z) -> void:
	var m = z.mesh
	if m == null or not is_instance_valid(m) or not (m is Node3D): return
	if z.kind == "enred":
		var age: float = m.get_meta("max") - z.life; var grow := minf(1, age / .35); var fade := minf(1, maxf(0, z.life) / .6)
		m.scale = Vector3(1, maxf(.01, grow * fade), 1); var i := 0
		for c in m.get_children(): c.rotation.y = sin(T * 1.5 + i) * .08; i += 1
	else:
		var mt = m.material_override
		if mt is StandardMaterial3D:
			mt.albedo_color.a = (.95 if z.kind == "hielo" else .45) * minf(1, maxf(0, z.life))
			if mt.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED: mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if z.life <= 0: m.queue_free()

# ---------------- ráfaga ----------------
func gust(ox: float, oz: float, dx: float, dz: float, ln: float, w: float) -> Node3D:
	var g := Node3D.new(); add_child(g); var tx: Texture2D = load("res://vfx/pw/rafaga.png"); var L := []
	for i in 22:
		var pm := PlaneMesh.new(); pm.size = Vector2(rnd(2.5, 4.5), rnd(.18, .4))
		var m := M(pm, basic(0xffffff if i % 3 else 0xbfeaff, 1.0, false, true, tx), g)
		L.append({"m": m, "off": rnd(-w, w), "y": rnd(.3, 2.4), "d": rnd(-3, 0), "sp": rnd(.9, 1.3)})
	g.set_meta("L", L); mfx.fb("polvo", Vector3(ox + dx * 2, .6, oz + dz * 2), 2.4, .5); return g
func gust_upd(e, dt: float) -> void:
	var g: Node3D = e.mesh
	if not (g is Node3D) or not is_instance_valid(g): return
	var front: float = e.t * 34; var ang := -atan2(e.dz, e.dx)
	for u in g.get_meta("L"):
		var a: float = minf(front, e.len + 4) + u.d * u.sp
		u.m.position = Vector3(e.ox + e.dx * a - e.dz * u.off, u.y, e.oz + e.dz * a + e.dx * u.off); u.m.rotation = Vector3(0, ang, 0)
		u.m.material_override.albedo_color.a = maxf(0, 1 - maxf(0, a - e.len) / 4)
	if randf() < .6:
		var f := minf(front, e.len); part(e.ox + e.dx * f, rnd(.2, 1.5), e.oz + e.dz * f, e.dx * rnd(4, 9), rnd(0, 2), e.dz * rnd(4, 9), 0xc8e8a0, .5, 0, rnd(.4, .8))

# ---------------- imán ----------------
func magnet(team: int) -> Node3D:
	var g := Node3D.new(); add_child(g)
	var r1 := M(torus(.55, .07, 8, 28), basic(0xff4d6a, .85), g); r1.rotation.x = PI / 2
	var r2 := M(torus(.75, .05, 8, 28), basic(0x7fd0ff, .6), g); r2.rotation.x = PI / 2
	var im := ImmediateMesh.new(); var ln := M(im, basic(0x9fe8ff, .8)); g.set_meta("ln", ln); g.set_meta("r", [r1, r2])
	g.tree_exiting.connect(func(): if is_instance_valid(ln): ln.queue_free())
	return g
func magnet_upd(e, tgt, dt: float) -> void:
	var g: Node3D = e.mesh
	if not (g is Node3D) or not is_instance_valid(g): return
	var b = sim.ball; g.position = Vector3(b.x, b.y, b.z); var R: Array = g.get_meta("r"); R[0].rotation.y += dt * 5; R[1].rotate_object_local(Vector3.RIGHT, dt * 4)
	var ln: MeshInstance3D = g.get_meta("ln"); var im: ImmediateMesh = ln.mesh; im.clear_surfaces()
	if tgt:
		im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for i in 11:
			var u := i / 10.0; im.surface_add_vertex(Vector3(b.x + (tgt.x - b.x) * u, b.y + (1.2 - b.y) * u + sin(u * PI) * .6 + sin(T * 30 + i) * .08, b.z + (tgt.z - b.z) * u))
		im.surface_end()
	if randf() < .4: part(b.x + rnd(-.5, .5), b.y + rnd(-.3, .5), b.z + rnd(-.5, .5), 0, rnd(.5, 1.5), 0, 0xff4d6a if randf() < .5 else 0x7fd0ff, .35, 0, rnd(.3, .6))

# ---------------- bola de picos ----------------
func spike(x: float, z: float) -> Node3D:
	# v323: más grande, hierro oscuro con textura (golpes, rayones, remaches), picos de acero brillantes y desparejos;
	# rueda a tumbos por los picos, deja surco de pasto arrancado y salpica pasto y tierra en cada golpe
	var inner := Node3D.new(); inner.position = Vector3(x, 1.8, z); add_child(inner); var g := Node3D.new(); inner.add_child(g)
	var nz := FastNoiseLite.new(); nz.seed = randi(); nz.frequency = .06; nz.fractal_octaves = 4
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for yy in 128:
		for xx in 128:
			var v := nz.get_noise_2d(xx, yy) * .5 + .5; var ray := 1.0 if absf(sin(xx * .31 + yy * .07)) > .985 else 0.0
			var c := Color(.22, .22, .26).lerp(Color(.46, .46, .52), v) + Color(.25, .25, .28) * ray
			img.set_pixel(xx, yy, c)
	var bmat := StandardMaterial3D.new(); bmat.albedo_texture = ImageTexture.create_from_image(img); bmat.metallic = .55; bmat.roughness = .5
	bmat.rim_enabled = true; bmat.rim = .35; bmat.rim_tint = .3
	var body := M(poly(1.26, 2), bmat, g)
	var smat := StandardMaterial3D.new(); smat.albedo_color = Color(.92, .94, 1.0); smat.metallic = .7; smat.roughness = .15
	smat.emission_enabled = true; smat.emission = Color(.32, .34, .4); smat.rim_enabled = true; smat.rim = .6
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(.5, .45, .38); rmat.metallic = .8; rmat.roughness = .35
	var ph := (1 + sqrt(5)) / 2; var dirs := []
	for v in [Vector3(-1, ph, 0), Vector3(1, ph, 0), Vector3(-1, -ph, 0), Vector3(1, -ph, 0), Vector3(0, -1, ph), Vector3(0, 1, ph), Vector3(0, -1, -ph), Vector3(0, 1, -ph), Vector3(ph, 0, -1), Vector3(ph, 0, 1), Vector3(-ph, 0, -1), Vector3(-ph, 0, 1)]: dirs.append(v.normalized())
	for k in 8: dirs.append(Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized())   # picos chicos extra
	var glints := []
	for i in dirs.size():
		var n: Vector3 = dirs[i]; var big := i < 12; var L := rnd(1.15, 1.5) if big else rnd(.6, .85); var w := .34 if big else .2
		var c := M(flat(cyl(0, w, L, 7)), smat, g, n * (1.15 + L * .5 - .1)); c.basis = Basis(Quaternion(Vector3.UP, n)).rotated(n, rnd(0, 1.0))
		var base := M(cyl(w * 1.25, w * 1.35, .12, 10), rmat, g, n * 1.2); base.basis = Basis(Quaternion(Vector3.UP, n))
		if big:   # destello en la punta
			var gl := Sprite3D.new(); gl.texture = _glint_tex(); gl.pixel_size = .02; gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; gl.shaded = false
			gl.transparent = true; gl.modulate = Color(1, 1, 1, 0); gl.position = n * (1.15 + L); g.add_child(gl); glints.append(gl)
	for k in 18:   # remaches
		var n2 := Vector3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)).normalized(); M(sphere(.07, 6, 4), rmat, g, n2 * 1.24)
	inner.set_meta("ball", g); inner.set_meta("glints", glints); inner.set_meta("st", {"ph": 0.0, "last": Vector2(x, z), "tilt": Vector2()})
	return inner
var _glint: ImageTexture
func _glint_tex() -> ImageTexture:
	if _glint: return _glint
	var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for yy in 32:
		for xx in 32:
			var q := Vector2(xx - 15.5, yy - 15.5); var a := maxf(0.0, 1.0 - absf(q.x) / 1.6) * maxf(0.0, 1.0 - absf(q.y) / 15.5) + maxf(0.0, 1.0 - absf(q.y) / 1.6) * maxf(0.0, 1.0 - absf(q.x) / 15.5)
			a = clampf(a + maxf(0.0, 1.0 - q.length() / 5.0), 0, 1); im.set_pixel(xx, yy, Color(1, 1, 1, a))
	_glint = ImageTexture.create_from_image(im); return _glint
func spike_upd(e, dt: float) -> void:
	var m: Node3D = e.mesh
	if not (m is Node3D) or not is_instance_valid(m): return
	var S: Dictionary = m.get_meta("st"); var b: Node3D = m.get_meta("ball")
	var sp := Vector2(e.vx, e.vz).length()
	S.ph += sp * dt / 1.6
	# a tumbos: cada vez que un pico pega, brinca, se ladea y cambia un poco
	var golpe: float = fmod(S.ph * 1.9, 1.0)
	var hop: float = absf(sin(golpe * PI)) * .28
	if golpe < fmod((S.ph - sp * dt / 1.6) * 1.9, 1.0):   # acaba de pegar un pico
		S.tilt = Vector2(rnd(-.25, .25), rnd(-.25, .25))
		var dir := Vector2(e.vx, e.vz).normalized() if sp > .1 else Vector2(1, 0)
		for k in 8:   # salpica pasto y tierra a los lados
			var sd := (1.0 if k % 2 == 0 else -1.0); var lat := Vector2(-dir.y, dir.x) * sd * rnd(1.5, 4.0) - dir * rnd(0, 2)
			part(e.x, .2, e.z, lat.x, rnd(2, 5), lat.y, [0x5f8a30, 0x4a7a2a, 0x6b4a2a, 0x7cab42][k % 4], rnd(.4, .8), 14, rnd(.5, 1.0))
	m.position = Vector3(e.x + S.tilt.x * .3, 1.8 + hop, e.z + S.tilt.y * .3)
	b.rotation.x += e.vz * dt / 1.8 * (1.0 + .4 * sin(S.ph * 5.0)); b.rotation.z -= e.vx * dt / 1.8 * (1.0 + .4 * cos(S.ph * 4.0))
	m.rotation = Vector3(S.tilt.y * .5, 0, -S.tilt.x * .5)
	for gl in m.get_meta("glints"):   # destellos que aparecen al girar
		var up: float = (gl.global_position - m.global_position).normalized().dot(Vector3(-.3, .9, .3))
		gl.modulate.a = clampf((up - .8) * 6.0, 0, 1)
	# surco continuo entre golpes
	var pos := Vector2(e.x, e.z)
	if not S.has("ras"): S.ras = rastro(0, 7.0, .4)
	(S.ras as Rastro).punto(e.x, e.z, 1.9 + .5 * sin(S.ph * 5.0)); S.last = pos   # v346: surco continuo que se ensancha en cada pico
func spike_break(x: float, z: float) -> void:
	mv.psfx("bolapicosx")
	for i in 18:
		var a := rnd(0, TAU); var s := rnd(3, 9); part(x, 1.2, z, cos(a) * s, rnd(2, 7), sin(a) * s, 0xd8dde8 if i % 3 else 0x4a4f5e, rnd(.6, 1), 16, rnd(.8, 1.6))
	var P := Vector3(x, 0, z); destello(P + Vector3(0, 1.2, 0), 5.0, .16, Color(1, .95, .8), 1.4); chispazos(P + Vector3(0, 1.0, 0), 24, 7.0, 18.0, Color(1.0, .75, .35), .55); terrones(x, z, .9, 9, 6.5, 4.0); quemado(P, 1.9, 7.0, .8)
# ---------------- marcas continuas (v346) ----------------
class Rastro:
	var nodo: MeshInstance3D; var m: ShaderMaterial; var pts := []; var largo := 0.0; var paso := .35; var t := 0.0; var vivo := true; var vida := 7.0; var ult := 0.0; var y := .03; var sucio := false
	func punto(x: float, z: float, ancho: float, fuerza := 1.0) -> void:
		var q := Vector2(x, z)
		if pts.size() > 0:
			var d: float = q.distance_to(pts[-1][0])
			if d < paso: return
			if d > 5.0: vivo = false; return   # brincó de lugar (saque): no se estira por toda la cancha
			largo += d
		pts.append([q, ancho, t, fuerza, largo]); ult = t; sucio = true
	func malla() -> void:
		sucio = false; var n := pts.size()
		if n < 2: return
		var V := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array()
		for i in n:
			var a: Vector2 = pts[maxi(i - 1, 0)][0]; var b: Vector2 = pts[mini(i + 1, n - 1)][0]; var d := (b - a).normalized(); var lat := Vector2(-d.y, d.x); var P: Array = pts[i]
			var punta: float = 0.0 if i == 0 or (i == n - 1) else (.8 if i == 1 or i == n - 2 else 1.0)   # arranca y termina en punta
			var w: float = P[1] * .5 * (.35 + .65 * punta)
			for sg in [-1.0, 1.0]:
				var e: Vector2 = P[0] + lat * w * sg; e.x = clampf(e.x, -Sim.L, Sim.L); e.y = clampf(e.y, -Sim.HW, Sim.HW)
				V.append(Vector3(e.x, y, e.y)); U.append(Vector2(P[4] / 5.0, .5 + .5 * sg)); C.append(Color(P[2] / 100.0, 0, 0, P[3] * (1.0 if punta > 0 else 0.0)))
			if i > 0: var k := i * 2; I.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_INDEX] = I
		var am := nodo.mesh as ArrayMesh; am.clear_surfaces(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
func rastro(tipo: int, vida: float, paso := .35, enfria := 1.6) -> Rastro:   # 0 zanja de tierra, 1 quemado
	var R := Rastro.new(); R.m = _shm("rastro"); R.vida = vida; R.paso = paso; R.y = (.028 if tipo == 1 else .036) + randf() * .005
	R.m.set_shader_parameter("map", load("res://vfx/rastro.png")); R.m.set_shader_parameter("tipo", float(tipo)); if arena and arena.E.has("tierra_col"): R.m.set_shader_parameter("tierra", Color(arena.E.tierra_col))   # v364: tierra del color de la arena
	R.m.set_shader_parameter("vida", vida); R.m.set_shader_parameter("vida", vida); R.m.set_shader_parameter("enfria", enfria); R.m.render_priority = -1 if tipo == 1 else 0
	R.nodo = M(ArrayMesh.new(), R.m); R.nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; R.nodo.custom_aabb = AABB(Vector3(-40, -1, -25), Vector3(80, 3, 50)); var off := randf()
	R.largo = off * 5.0
	fxfn(func(e, _dt):
		R.t = e.t; R.m.set_shader_parameter("ahora", e.t)
		if R.sucio: R.malla()
		if e.t - R.ult > 30.0: R.vivo = false
		return e.t - R.ult < vida
	, R.nodo)
	return R
# súper tiro y tiro fuerte: el balón va abriendo una zanja, con pasto quemado a los lados y tierra que salta a la orilla
var _tiro := {}; var st: SuperTiro
func tiro_marca(x: float, z: float, dx: float, dz: float, sup: bool) -> void:
	if sup:   # v395
		_elige(); _tiro = {}; st.nace(x, z, dx, dz); return
	var l := maxf(.01, sqrt(dx * dx + dz * dz)); var d := Vector3(dx / l, 0, dz / l); var P := Vector3(x, 0, z)
	_tiro = {"q": rastro(1, 9.0 if sup else 5.0, .5, 1.9 if sup else .9), "z": rastro(0, 8.0, .4) if sup else null, "sup": sup, "x0": x, "z0": z, "max": 60.0 if sup else 6.5}
	destello(P + Vector3(0, .5, 0), 5.0 if sup else 3.0, .16, Color(1, .92, .7), 1.3); chispazos(P + Vector3(0, .3, 0), 22 if sup else 9, 6.0, 17.0, Color(1.0, .5, .14), .5, -d)
	terrones(x, z, .6, 9 if sup else 4, 6.5, 3.0); luz_piso(P, 7.0 if sup else 4.0, .35, Color(1.0, .55, .2), .6)
# v396: los pesados abren la tierra; los demás tiran la bola de energía
var _sts := {}
func _elige(p = null) -> void:
	if p == null: p = _ult_sup
	var cual: String = {"sangre": "tierra", "momia": "arena", "vampira": "sombra", "yeti": "nieve"}.get(p.card.id, "rayo") if p and p.card else "rayo"
	var nu := _sup(cual)
	if st and st != nu: st.para()
	st = nu
func _sup(cual: String) -> SuperTiro:
	if not _sts.has(cual): var q: SuperTiro = SuperRoca.new() if cual == "tierra" else (SuperArena.new() if cual == "arena" else (SuperSombra.new() if cual == "sombra" else (SuperNieve.new() if cual == "nieve" else SuperEnergia.new()))); q.pv = self; add_child(q); q.prepara(); _sts[cual] = q
	return _sts[cual]
var _ult_sup = null
func tiro_tick(b, dt: float) -> void:
	for p in sim.players:
		if p.windK and p.windK.kind == "super" and b.owner == p: _ult_sup = p; _elige(p); if st is SuperRayo: st.carga(p, b, clampf(p.windK.t / p.windK.dur, .08, 1.0))
	for k in _sts:
		if _sts[k] != st: _sts[k].tick(b, dt)
	if st:
		if st.on:
			if b.owner: st.para()
			elif b.gk or not b.super: st.golpe(Vector3(b.x, maxf(b.y, .5), b.z), 1.0)
			elif Vector2(b.vx, b.vz).length() > 2.0 and Vector2(b.vx, b.vz).normalized().dot(Vector2(st.dir.x, st.dir.z)) < .7: st.golpe(Vector3(b.x, maxf(b.y, .5), b.z), .7)   # poste o valla: ahí truena y se acaba
			elif absf(b.x) > Sim.L + .3: st.golpe(Vector3(signf(b.x) * (Sim.L + .6), maxf(b.y, .5), b.z), .8)
		st.tick(b, dt)
	if _tiro.is_empty(): return
	var x: float = b.x; var z: float = b.z; var r := sqrt((x - _tiro.x0) ** 2 + (z - _tiro.z0) ** 2); var S: bool = _tiro.sup
	if b.owner or b.gk or r > _tiro.max or absf(x) > Sim.L or not _tiro.q.vivo or (S and not b.super and r > 1.0): _tiro = {}; return
	var k := clampf(r / 3.0, 0, 1); var alto := clampf(1.0 - maxf(0, float(b.y) - (2.6 if S else 1.2)) / 2.0, .0, 1)   # si se eleva, deja de rascar
	if S:
		_tiro.q.punto(x, z, lerpf(.9, 2.7, k), alto); _tiro.z.punto(x, z, lerpf(.55, 1.15, k), alto)
		if alto > .4:
			if randf() < dt * 26.0: terrones(x, z, .5, 2, 4.5, 4.0)
			if randf() < dt * 30.0: chispazos(Vector3(x, .2, z), 3, 3.0, 9.0, Color(1.0, .45, .1), .45)
	else: _tiro.q.punto(x, z, lerpf(1.5, .6, clampf(r / 6.5, 0, 1)), alto * (1.0 - smoothstep(4.5, 6.5, r) * .5))
func rayo_marca(x: float, z: float) -> void:   # el rayo deja ramas quemadas en el pasto, azules al principio
	var P := Vector3(x, 0, z); var n := quemado(P, 3.4, 9.0, 1.5, Color(.35, .80, 1.0)); (n.material_override as ShaderMaterial).set_shader_parameter("map", load("res://vfx/marca_rayo.png"))
	destello(P + Vector3(0, 1.0, 0), 8.0, .18, Color(.65, .92, 1.0), 1.7); luz_piso(P, 11.0, .5, Color(.25, .65, 1.0), .9)
	chispazos(P + Vector3(0, .3, 0), 26, 7.0, 19.0, Color(.45, .85, 1.2), .55); terrones(x, z, .6, 6, 6.0, 2.5)
	mfx.fb("humo", Vector3(x, 1.0, z), 2.2, 1.1, {"delay": .12, "tint": Color(.35, .36, .40, .55), "fade": true})

# ---------------- golpes y barridas (v343) ----------------
# v355: el golpe en 3 niveles. 1 roce: estrellita y chispas. 2 golpe: estrella, resplandor, chispas hacia donde salió. 3 fuerte: dos estrellas, luz en el pasto y brasas que se apagan en el piso
func golpe(x: float, z: float, dx: float, dz: float, fz: float, nivel: int, y := 1.15) -> void:
	estalla(Vector3(x, y, z), Vector3(dx, 0, dz), nivel, fz); caida_pasto(x, z, Vector3(dx, 0, dz).normalized(), clampf(.22 * nivel * fz, 0.0, .8))
func estalla(P: Vector3, d: Vector3, nivel: int, _fz := 1.0) -> void: impacto(P, -d, d, nivel, Color(1.0, .80, .36))
# ---------------- v388: golpe de luz ----------------
# ent = por dónde venía, sal = a dónde salió. nivel 0 toque, 1 agarre, 2 golpe, 3 golpe fuerte
func impacto(P: Vector3, ent: Vector3, sal: Vector3, nivel: int, col := Color(1.0, .88, .44)) -> void:
	var N := clampi(nivel, 0, 3); var tam: float = [1.6, 2.6, 4.0, 5.4][N]; var cam := get_viewport().get_camera_3d(); var B := cam.global_basis if cam else Basis()
	var e := ent.normalized() if ent.length() > .5 else Vector3.ZERO; var o := sal.normalized() if sal.length() > .5 else -e
	if e.dot(o) > .7: o = -e   # se quedó en las manos: la luz brinca hacia afuera
	var m := _shm("filos"); m.set_shader_parameter("semilla", rnd(0, 50)); m.set_shader_parameter("cuantos", [8.0, 10.0, 13.0, 16.0][N]); m.set_shader_parameter("tinte", Vector3(col.r, col.g, col.b)); m.set_shader_parameter("hacia", Vector2(o.dot(B.x), o.dot(B.y)) * .8); m.render_priority = 8
	var n := M(_quad(), m, null, P); n.scale = Vector3.ONE * tam; n.extra_cull_margin = tam; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var dur: float = [.12, .15, .19, .24][N]
	fxfn(func(q, _dt): m.set_shader_parameter("k", minf(q.t / dur, 1.0)); return q.t < dur, n)
	_agujas(P, o, [2, 4, 7, 11][N], [7.0, 9.0, 13.0, 18.0][N], [.18, .30, .42, .55][N], col, .75 + .15 * N)
	if N >= 1: luz_piso(P, tam * 1.25, .12 + .05 * N, col, .16 + .13 * N)
	if N >= 2:
		var g := rnd(0, TAU)
		for i in 2: _medialuna(P, tam * (.52 if i == 0 else .40), .17 + .05 * N, g + PI * i + rnd(-.4, .4), rnd(7.0, 10.0), col, B, .02 * i)
		_vaho(P + e * .25, e if e != Vector3.ZERO else o, 3 + N, .66 + .14 * N)
func _medialuna(P: Vector3, tam: float, dur: float, a0: float, w: float, col: Color, B: Basis, espera: float) -> void:
	var m := _shm("medialuna"); m.set_shader_parameter("semilla", rnd(0, 50)); m.set_shader_parameter("tinte", Vector3(col.r, col.g, col.b)); m.set_shader_parameter("abre", rnd(.80, 1.20)); m.render_priority = 9
	var n := M(_quad(), m, null, P + B.z * .5); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = tam; n.visible = false
	var ej := (B.z + B.x * rnd(-.55, .55) + B.y * rnd(.1, .7)).normalized(); var x := B.y.cross(ej).normalized(); var base := Basis(x, ej.cross(x), ej)   # cada una en su plano: se ven en tercera dimensión
	fxfn(func(q, _dt):
		var t: float = q.t - espera
		if t < 0: return true
		var k := minf(t / dur, 1.0); n.visible = true; m.set_shader_parameter("k", k); var ab := 1.0 - pow(1.0 - k, 3.0)
		n.basis = base * Basis(Vector3(0, 0, 1), a0 + w * ab * dur * 1.6) * Basis().scaled(Vector3.ONE * tam * (.72 + .38 * ab)); return t < dur
	, n)
func _agujas(P: Vector3, dir: Vector3, n: int, v: float, vida: float, col: Color, gordo: float) -> void:   # rayitas largas: salen disparadas, se frenan y se encogen
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _quad(); mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var m := _shm("chispa"); m.set_shader_parameter("tapa", .85); m.render_priority = 7; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 30, 40)); mi.position = P
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); var L := []
	for i in n:
		var a := rnd(0, TAU); var el := rnd(-.15, .95); var d := (Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el)) + dir * (.9 if i % 3 else -.2)).normalized(); L.append([d * rnd(.3, .6), d * v * rnd(.55, 1.25), vida * rnd(.55, 1.0), rnd(.045, .085) * gordo])
	fxfn(func(q, dt):
		var cam := get_viewport().get_camera_3d(); var vista: Vector3 = (cam.global_position - P).normalized() if cam else Vector3.UP; var vivo := false
		for i in n:
			var z: Array = L[i]; var k: float = q.t / z[2]
			if k >= 1.0: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
			vivo = true; var u: Vector3 = z[1]; z[1] = u * exp(-5.5 * dt) + Vector3(0, -2.0 * dt, 0); z[0] += u * dt; var pos: Vector3 = z[0]
			if pos.y + P.y < .06: pos.y = .06 - P.y
			var y := u.normalized(); var x := y.cross(vista).normalized(); var l := (.55 + u.length() * .085) * (1.0 - k * .75)
			mm.set_instance_transform(i, Transform3D(Basis(x * float(z[3]) * (1.0 - .55 * k), y * l, vista), pos)); mm.set_instance_color(i, Color(col.r, col.g, col.b, 1.0 - smoothstep(.55, 1.0, k)))
		return vivo
	, mi)
func _vaho(P: Vector3, dir: Vector3, n: int, tam: float, fuerza := .62) -> void:
	if st is SuperRayo and (st.on or st.osc > .02 or st.bano > .02): return   # con la cancha oscura se ve como pedazos blancos
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _quad(); mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var m := _shm("vaho"); m.render_priority = 4; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 12, 16)); mi.position = P; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); var L := []
	for i in n:
		var a := rnd(0, TAU); L.append([Vector3(cos(a), rnd(-.5, .8), sin(a)) * .45, dir * rnd(1.5, 7.0) + Vector3(cos(a) * 3.4, rnd(-.6, 3.0), sin(a) * 3.0), rnd(.45, .80), tam * rnd(.7, 1.25), randf()])
	fxfn(func(q, dt):
		var vivo := false
		for i in n:
			var z: Array = L[i]; var k: float = q.t / z[2]
			if k >= 1.0: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
			vivo = true; var u: Vector3 = z[1]; z[1] = u * exp(-5.0 * dt) + Vector3(0, 1.1 * dt, 0); z[0] += u * dt; var w: float = z[3] * (.55 + .75 * (1.0 - pow(1.0 - k, 2.5)))
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * w), z[0])); mm.set_instance_color(i, Color(z[4], k, 1.0 - smoothstep(.0, .28, k), fuerza * smoothstep(0.0, .06, k)))
		return vivo
	, mi)
static var _brizna_g: ArrayMesh = null
static var _brizna_m: StandardMaterial3D = null
func _brizna() -> ArrayMesh:   # brizna de pasto: delgada, con punta y tantito doblada
	if _brizna_g: return _brizna_g
	_brizna_m = StandardMaterial3D.new(); _brizna_m.vertex_color_use_as_albedo = true; _brizna_m.cull_mode = BaseMaterial3D.CULL_DISABLED; _brizna_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _brizna_m.vertex_color_is_srgb = true
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in [[Vector3(-.030, -.11, 0), Vector3(.030, -.11, 0), Vector3(.026, .02, .02)], [Vector3(-.030, -.11, 0), Vector3(.026, .02, .02), Vector3(-.022, .02, .02)], [Vector3(-.022, .02, .02), Vector3(.026, .02, .02), Vector3(.004, .15, .07)]]:
		for v in t: st.set_normal(Vector3(0, .6, .8)); st.add_vertex(v)
	_brizna_g = st.commit(); return _brizna_g
# el portero cae: hojitas de pasto que brincan hacia donde se arrastra. fz 0..1
func caida_pasto(x: float, z: float, d: Vector3, fz: float) -> void:
	var n := int(7 + 17 * fz); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _brizna(); mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _brizna_m; mi.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 6, 12)); mi.position = Vector3(x, 0, z); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); var L := []
	for i in n:
		var a := rnd(0, TAU); var s := rnd(.6, 1.8 + 2.4 * fz); L.append([Vector3(cos(a) * rnd(.1, .8), .06, sin(a) * rnd(.1, .8)), Vector3(cos(a) * s, rnd(1.6, 3.0 + 3.0 * fz), sin(a) * s) + d * 2.4 * fz, rnd(.55, 1.0), rnd(1.0, 1.8), Vector3(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU)), Vector3(rnd(-9, 9), rnd(-6, 6), rnd(-9, 9))])
		mm.set_instance_color(i, [Color("#7db83c"), Color("#a9dc63"), Color("#4f8a2c"), Color("#7a5630")][randi() % (4 if fz > .6 else 3)])
	fxfn(func(q, dt):
		var vivo := false
		for i in n:
			var z_: Array = L[i]; var k: float = q.t / z_[2]
			if k >= 1.0: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
			vivo = true; var v: Vector3 = z_[1]; var pos: Vector3 = z_[0]
			if v != Vector3.ZERO:
				v = v * exp(-1.6 * dt) + Vector3(0, -13.0 * dt, 0); pos += v * dt; z_[4] += z_[5] * dt
				if pos.y < .05: pos.y = .05; v = Vector3.ZERO; z_[4] = Vector3(PI / 2, z_[4].y, 0)
			z_[0] = pos; z_[1] = v; mm.set_instance_transform(i, Transform3D(Basis.from_euler(z_[4]).scaled(Vector3.ONE * float(z_[3]) * (1.0 - smoothstep(.75, 1.0, k))), pos))
		return vivo
	, mi)
	if fz > .5 and not (st and st.on): _vaho(Vector3(x, .22, z), d * .4, 3, .8 + .3 * fz, .16)
# granos encendidos: saltan, caen, dan un rebote y se quedan en el pasto apagándose
func brasas(P: Vector3, dir: Vector3, n: int) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _quad(); mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var m := _shm("ascua"); m.render_priority = 5; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-15, -5, -15), Vector3(30, 20, 30)); mi.position = P
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); var L := []
	for i in n:
		var a := rnd(0, TAU); var s := rnd(1.0, 4.6); L.append([Vector3.ZERO, Vector3(cos(a) * s, rnd(1.5, 6.5), sin(a) * s) + dir * rnd(0, 5), rnd(1.0, 2.0), rnd(.26, .60), rnd(0, TAU)])
	fxfn(func(e, dt):
		var cam := get_viewport().get_camera_3d(); var B := cam.global_basis if cam else Basis(); var vivo := false
		for i in n:
			var q: Array = L[i]; var k: float = e.t / q[2]
			if k >= 1.0: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
			vivo = true; var v: Vector3 = q[1]; var pos: Vector3 = q[0]
			if v != Vector3.ZERO:
				v.y -= 24.0 * dt; pos += v * dt
				if pos.y + P.y < .07: pos.y = .07 - P.y; v = Vector3.ZERO if absf(v.y) < 3.0 else Vector3(v.x * .45, -v.y * .3, v.z * .45)
			q[0] = pos; q[1] = v; var w: float = q[3] * (1.0 - .45 * k)
			mm.set_instance_transform(i, Transform3D(Basis(B.x * w, B.y * w, B.z * w), pos))
			var c := Color(1.0, .72, .22).lerp(Color(.95, .20, .04), smoothstep(.1, .6, k)); c.a = (1.0 - smoothstep(.55, 1.0, k)) * (.82 + .18 * sin(e.t * 17.0 + q[4])); mm.set_instance_color(i, c)
		return vivo
	, mi)
# v349: el cuerpo pega con el pecho y se arrastra: nube donde cae, tierra y pasto que empuja el hombro hasta que para (sin surco)
func tumbo(p, ps: float) -> void:
	var v := Vector2(p.vx, p.vz); var d := v.normalized(); var P := Vector3(p.x + d.x * .7, 0, p.z + d.y * .7)
	nube_tierra(P + Vector3(0, .3, 0), 2.3 + 1.1 * ps, .6, Vector3(-d.x, 0, -d.y) * 1.2, .6); terrones(P.x, P.z, .4, int(3 + 4 * ps), 5.0, 2.0)
	var pol := [0.0]
	fxfn(func(e, dt):
		var s := Sim.hypot(p.vx, p.vz)
		if not (p.tumb > 0) or e.t > 1.6 or s < .6: return false
		var q := Vector3(p.x + d.x * .7, 0, p.z + d.y * .7); var k := clampf(s / 7.0, 0, 1)
		if randf() < k * .9: part(q.x + rnd(-.3, .3), .12, q.z + rnd(-.3, .3), d.x * s * .5 + rnd(-2, 2), rnd(1.5, 3.8), d.y * s * .5 + rnd(-2, 2), [0x5a3a1c, 0x7cc84a, 0x6b4522][randi() % 3], .5, 12, rnd(.4, .8))
		pol[0] -= dt
		if pol[0] <= 0 and k > .3: pol[0] = .1; nube_tierra(Vector3(p.x - d.x * .5, .15, p.z - d.y * .5), 1.5 + ps * .6, .5, Vector3.ZERO, .42 * k)
		return true
	)
func tumbo_piernas(p, ps: float) -> void:
	var x: float = p.x - sin(p.face) * .7; var z: float = p.z - cos(p.face) * .7
	nube_tierra(Vector3(x, .15, z), 1.3 + .8 * ps, .5, Vector3.ZERO, .5)
	for i in 5: part(x + rnd(-.4, .4), .1, z + rnd(-.4, .4), rnd(-1.5, 1.5), rnd(1, 2.4), rnd(-1.5, 1.5), 0x7cc84a, .45, 12, rnd(.35, .6))
func raya(p) -> void:   # marca de la barrida: zanja que crece mientras barre
	var R := rastro(0, 6.0, .3)
	fxfn(func(e, _dt):
		if p.act != "slide" or e.t > 1.0 or not R.vivo: return false
		R.punto(p.x, p.z, .95)
		if randf() < .6: part(p.x, .15, p.z, rnd(-2.5, 2.5), rnd(1.5, 3.5), rnd(-2.5, 2.5), [0x5a3a1c, 0x7cc84a][randi() % 2], .5, 12, rnd(.35, .7))
		return true
	)
