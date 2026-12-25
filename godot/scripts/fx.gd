# Efectos del partido: hojas de sprites de la web (fb) + efectos estilo Strikers (assets/fx/strikers.js)
class_name MatchFX
extends Node3D

const FBDEF := {"explosion": [4, 4, 0], "humo": [4, 4, 0], "polvo": [4, 4, 0], "chispas": [4, 4, 1], "impacto": [4, 4, 1], "hielo": [4, 4, 1], "onda": [4, 4, 1], "rayos": [2, 2, 1]}
const CFG := {"destino": {"r": .9, "grosor": .16, "pulso": .1, "alto": .05}, "posesion": {"r": .78, "grosor": .14, "alto": .045, "pop": .35},
	"flechas": {"n": 3, "sep": .9, "largo": .55, "ancho": .5}, "estela": {"jugador": 12, "velJugador": 8.5, "anchoJugador": .55}, "destello": {"dur": .16, "tam": 1.4}, "vida": {"rebote": .022, "aplasta": .16, "dur": .2}}
var tex := {}; var list: Array = []; var quad := QuadMesh.new()
var sh: Shader; var sh_add: Shader
var TC := [Color("#2f7bff"), Color("#ff3b4e")]
var dest: MeshInstance3D; var dest_in: MeshInstance3D; var pos: MeshInstance3D; var pos_in: MeshInstance3D
var chev: Array = []; var trails := {}; var flashes: Array = []; var st := {}
var last_owner = null; var pos_pop := 0.0; var dest_a := 0.0
var flash_tex: Texture2D

func _ready() -> void:
	sh = load("res://shaders/flipbook.gdshader"); sh_add = load("res://shaders/flipbook_add.gdshader")
	for k in FBDEF: tex[k] = load("res://vfx/%s.webp" % k)
	dest = _ring(CFG.destino.r, CFG.destino.grosor); dest_in = _circle(CFG.destino.r * .55)
	pos = _ring(CFG.posesion.r, CFG.posesion.grosor); pos_in = _circle(CFG.posesion.r - CFG.posesion.grosor)
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d = Vector2(x - 32, y - 32).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, .9, clampf(1.0 - d, 0, 1) ** 1.5))
	flash_tex = ImageTexture.create_from_image(img)

func _mat(col := Color.WHITE, a := 1.0, add := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(col.r, col.g, col.b, a)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.render_priority = 3; return m
func _ring(r: float, w: float) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); var tm = TorusMesh.new(); tm.inner_radius = r - w; tm.outer_radius = r; tm.rings = 40; tm.ring_segments = 4; mi.mesh = tm
	mi.scale = Vector3(1, .02, 1); mi.material_override = _mat(); mi.visible = false; add_child(mi); return mi
func _circle(r: float) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); var cm = CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = .005; cm.radial_segments = 32; mi.mesh = cm
	mi.material_override = _mat(Color.WHITE, .25); mi.visible = false; add_child(mi); return mi

# ---------- fb: hoja de sprites animada ----------
func fb(k: String, p: Vector3, size: float, dur := .35, o := {}) -> bool:
	if not tex.has(k) or list.size() > 70: return false
	var d: Array = FBDEF[k]
	var mi = MeshInstance3D.new(); mi.mesh = quad
	var m = ShaderMaterial.new(); m.shader = sh_add if d[2] else sh; m.render_priority = 5
	m.set_shader_parameter("map", tex[k]); m.set_shader_parameter("cols", float(d[0])); m.set_shader_parameter("rows", float(d[1]))
	m.set_shader_parameter("tint", o.get("tint", Color.WHITE)); m.set_shader_parameter("billboard", 0.0 if o.get("ground") else 1.0)
	m.set_shader_parameter("frame", float(o.get("frame", 0)))
	mi.material_override = m; mi.position = p; mi.scale = Vector3(size * o.get("sx", 1.0), size * o.get("sy", 1.0), 1)
	if o.get("ground"): mi.rotation.x = -PI / 2
	add_child(mi)
	list.append({"m": mi, "mat": m, "t": -o.get("delay", 0.0), "dur": dur, "frames": d[0] * d[1], "fixed": o.get("frame"), "fade": o.get("fade", false), "follow": o.get("follow")})
	return true

func dust(x: float, z: float) -> void: fb("polvo", Vector3(x, .45, z), 1.6, .5)
func _tc(t) -> Color: return TC[1 if t == 1 else 0]

# ---------- cada cuadro ----------
func tick(dt: float, sim, T: float, titans: Dictionary) -> void:
	for i in range(list.size() - 1, -1, -1):
		var f = list[i]; f.t += dt
		if f.t < 0: f.m.visible = false; continue
		f.m.visible = true; var k: float = f.t / f.dur
		if k >= 1: f.m.queue_free(); list.remove_at(i); continue
		f.mat.set_shader_parameter("frame", float(f.fixed) if f.fixed != null else minf(f.frames - 1, k * f.frames))
		if f.fade: f.mat.set_shader_parameter("opacity", 1.0 - k)
		if f.follow: f.m.position.x = f.follow.x; f.m.position.z = f.follow.z
	var ball = sim.ball; var play: bool = sim.state == "play"; var owner = ball.owner if ball.owner else (ball.gk if ball.gk else null)
	# 1) aro de destino
	var tg = null
	if play and not owner and not ball.isShot and (ball.passTo or ball.cross or Sim.hypot(ball.vx, ball.vz) > 6): tg = _target(sim, ball)
	dest_a += ((1.0 if tg else 0.0) - dest_a) * minf(1, dt * (14.0 if tg else 8.0))
	if tg:
		dest.position = Vector3(tg.x, CFG.destino.alto, tg.z); dest_in.position = Vector3(tg.x, CFG.destino.alto - .005, tg.z)
		var c = _tc(tg.team); dest.material_override.albedo_color = Color(c, .95 * dest_a); dest_in.material_override.albedo_color = Color(c, .25 * dest_a)
	dest.visible = dest_a > .02; dest_in.visible = dest.visible
	var pul = 1 + sin(T * 9) * CFG.destino.pulso; dest.scale = Vector3(1, .02, 1) * pul * (.6 + .4 * dest_a); dest.scale.y = .02; dest_in.scale = Vector3(pul, 1, pul)
	# 2) aro de posesión
	if owner != last_owner:
		pos_pop = 1.0
		if owner: _st(owner).sq = CFG.vida.aplasta * .6; _st(owner).sqT = 0.0
		last_owner = owner
	pos_pop = maxf(0, pos_pop - dt * 4)
	if owner and play:
		var c2 = _tc(owner.team); pos.visible = true; pos_in.visible = true
		pos.position = Vector3(owner.x, CFG.posesion.alto, owner.z); pos_in.position = Vector3(owner.x, CFG.posesion.alto - .005, owner.z)
		pos.material_override.albedo_color = Color(c2, .95); pos_in.material_override.albedo_color = Color(c2, .28)
		var sc = 1 + CFG.posesion.pop * smoothstep(0, 1, pos_pop) + sin(T * 7) * .03; pos.scale = Vector3(sc, .02, sc); pos_in.scale = Vector3(sc, 1, sc)
	else: pos.visible = false; pos_in.visible = false
	# 3) flechas de barrida
	var ci = 0
	for p in sim.players:
		var sliding: bool = p.act == "slide" or p.act == "body" or (p.tChg > 0 and p.tChg < 5)
		if not sliding or not play: continue
		var d = p.actDir if p.actDir and p.act else {"x": sin(p.face), "z": cos(p.face)}
		var a = atan2(d.x, d.z)
		for k2 in CFG.flechas.n:
			if ci >= chev.size(): chev.append(_chevron())
			var m: MeshInstance3D = chev[ci]; ci += 1; m.visible = true
			var off: float = .9 + k2 * CFG.flechas.sep + fmod(T * 3, 1.0) * .25
			m.position = Vector3(p.x + d.x * off, .06, p.z + d.z * off); m.rotation = Vector3(0, a, 0)
			m.material_override.albedo_color = Color(_tc(p.team), .85 * (1 - k2 / float(CFG.flechas.n + 1)))
	for i in range(ci, chev.size()): chev[i].visible = false
	# 4) estelas de los titanes (al barrer o a toda velocidad)
	for p in sim.players:
		var sp: float = Sim.hypot(p.vx, p.vz); var dash: bool = p.act == "slide" or p.act == "body" or (p.burst > 0 and sp > 6) or sp > CFG.estela.velJugador
		var R = trails.get(p)
		if not R:
			if not dash: continue
			R = {"pts": [], "fade": 0.0, "mi": MeshInstance3D.new(), "im": ImmediateMesh.new()}; R.mi.mesh = R.im; R.mi.material_override = _mat(Color.WHITE, 1, true); R.mi.material_override.vertex_color_use_as_albedo = true; add_child(R.mi); trails[p] = R
		_ribbon(R, Vector3(p.x, .55, p.z), CFG.estela.anchoJugador, _tc(p.team), play and dash, dt)
	# 5) destello al golpear
	for p in sim.players:
		var s = _st(p); var kk: bool = p.kickT > 0
		if kk and not s.kick and play: _flash(Vector3(ball.x, maxf(.27, ball.y), ball.z), ball.isShot or ball.super, Color("#ffd23a") if ball.super else Color.WHITE); s.sq = -CFG.vida.aplasta * .7; s.sqT = 0.0
		s.kick = kk
	for i in range(flashes.size() - 1, -1, -1):
		var f2 = flashes[i]; f2.t += dt; var u: float = f2.t / CFG.destello.dur
		if u >= 1: f2.s.queue_free(); f2.r.queue_free(); flashes.remove_at(i); continue
		f2.s.pixel_size = CFG.destello.tam * f2.big * (.5 + u) / 64.0; f2.s.modulate.a = 1 - u
		f2.r.scale = Vector3(.4 + u * 1.8 * f2.big, .02, .4 + u * 1.8 * f2.big); f2.r.material_override.albedo_color.a = .9 * (1 - u)
	# 6) vida: aplastado/estirado al caer y al recibir golpes, rebote suave en espera
	for p in sim.players:
		var t: Titan = titans.get(p)
		if not t: continue
		var s2 = _st(p); var fly: float = p.flyY
		if s2.fly > .3 and fly <= .02: s2.sq = CFG.vida.aplasta; s2.sqT = 0.0
		s2.fly = fly; var stun: bool = p.stun > 0
		if stun and not s2.stun: s2.sq = CFG.vida.aplasta * 1.2; s2.sqT = 0.0
		s2.stun = stun; s2.sqT += dt
		var e: float = s2.sq * sin(PI * s2.sqT / CFG.vida.dur) * (1 - s2.sqT / CFG.vida.dur * .5) if s2.sqT < CFG.vida.dur else 0.0
		var sp2: float = Sim.hypot(p.vx, p.vz); var idle: bool = sp2 < .6 and not (p.kickT > 0) and not p.windK and not stun
		var bob: float = absf(sin(T * 5.5 + s2.ph)) * CFG.vida.rebote if idle else 0.0
		t.scale = Vector3(1 + e * .5, 1 - e, 1 + e * .5); t.position.y += bob
func _st(p) -> Dictionary:
	if not st.has(p): st[p] = {"sq": 0.0, "sqT": 9.0, "fly": 0.0, "stun": false, "kick": false, "ph": randf() * 6}
	return st[p]
func _target(sim, ball):
	var hs = Sim.hypot(ball.vx, ball.vz); var r = ball.passTo
	if r and ball.cross and r.crossSpot: return {"x": r.crossSpot.x, "z": r.crossSpot.z, "team": r.team}
	if ball.y > .7 or ball.vy > 2: var l: Dictionary = sim.landing_(ball); return {"x": l.x, "z": l.z, "team": ball.lastTeam}
	if hs < 1.5: return null
	var ux: float = ball.vx / hs; var uz: float = ball.vz / hs; var stop = hs / 1.05
	if r: var s = clampf((r.x - ball.x) * ux + (r.z - ball.z) * uz, .5, stop); return {"x": ball.x + ux * s, "z": ball.z + uz * s, "team": r.team}
	return {"x": ball.x + ux * stop, "z": ball.z + uz * stop, "team": ball.lastTeam}
func _chevron() -> MeshInstance3D:
	var a: float = CFG.flechas.ancho; var l: float = CFG.flechas.largo
	var pts = PackedVector2Array([Vector2(-a, 0), Vector2(0, l), Vector2(a, 0), Vector2(a * .62, 0), Vector2(0, l * .55), Vector2(-a * .62, 0)])
	var st_ = SurfaceTool.new(); st_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx = Geometry2D.triangulate_polygon(pts)
	for i in idx: st_.add_vertex(Vector3(pts[i].x, 0, pts[i].y))
	var mi = MeshInstance3D.new(); mi.mesh = st_.commit(); mi.material_override = _mat(Color.WHITE, .85); add_child(mi); return mi
func _ribbon(R: Dictionary, head: Vector3, width: float, col: Color, alive: bool, dt: float) -> void:
	var n: int = CFG.estela.jugador
	if not R.pts.is_empty() and head.distance_to(R.pts[0]) > 3.0: R.pts.clear()   # saque/reacomodo: no estirar la estela por toda la cancha
	if alive:
		R.pts.push_front(head)
		if R.pts.size() > n: R.pts.pop_back()
		R.fade = 1.0
	else:
		R.fade -= dt * 5
		if not R.pts.is_empty(): R.pts.pop_back()
	var im: ImmediateMesh = R.im; im.clear_surfaces()
	if R.pts.size() < 2 or R.fade <= 0:
		if R.fade <= 0: R.pts.clear()
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var m = R.pts.size()
	for i in m:
		var k = i / float(n - 1); var w = width * (1 - k * .85) * .5; var a = (1 - k) * (1 - k) * clampf(R.fade, 0, 1)
		var c = Color(col.r * (1 + a * .6), col.g * (1 + a * .6), col.b * (1 + a * .6), a)
		im.surface_set_color(c); im.surface_add_vertex(R.pts[i] + Vector3(0, w, 0))
		im.surface_set_color(c); im.surface_add_vertex(R.pts[i] - Vector3(0, w, 0))
	im.surface_end()
func _flash(p: Vector3, big: bool, col: Color) -> void:
	var s = Sprite3D.new(); s.texture = flash_tex; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.modulate = col; s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED; s.position = p; s.render_priority = 6; add_child(s)
	var r = _ring(1.0, .12); r.visible = true; r.position = Vector3(p.x, .07, p.z); r.material_override.albedo_color = Color(col, .9); r.material_override.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flashes.append({"s": s, "r": r, "t": 0.0, "big": 1.6 if big else 1.0})

# ---------- arco del súper tiro (arcBuild/arcDraw de la web) ----------
var arc: Node3D; var arc_g := -1.0; var arc_green: MeshInstance3D; var arc_needle: Node3D; var arc_pop := 0.0; var arc_p = null
func _sector(r0: float, r1: float, a0: float, a1: float, col: Color, a := .92) -> MeshInstance3D:
	var st_ = SurfaceTool.new(); st_.begin(Mesh.PRIMITIVE_TRIANGLES); var n = 24
	for i in n:
		var t0 = lerpf(a0, a1, i / float(n)); var t1 = lerpf(a0, a1, (i + 1) / float(n))
		var p0 = Vector3(cos(t0) * r0, 0, -sin(t0) * r0); var p1 = Vector3(cos(t0) * r1, 0, -sin(t0) * r1); var p2 = Vector3(cos(t1) * r1, 0, -sin(t1) * r1); var p3 = Vector3(cos(t1) * r0, 0, -sin(t1) * r0)
		for v in [p0, p1, p2, p0, p2, p3]: st_.add_vertex(v)
	var mi = MeshInstance3D.new(); mi.mesh = st_.commit(); var m = _mat(col, a); m.render_priority = 8; mi.material_override = m; return mi
func _arc_build(g: float) -> void:
	if arc: arc.queue_free()
	arc = Node3D.new(); add_child(arc); arc_g = g
	var S = PI * .9; var ang = func(n: float) -> float: return S / 2 - n * S
	var R0 = 2.1; var R1 = 3.05
	arc.add_child(_sector(R0 - .14, R1 + .14, ang.call(1.0) - .05, ang.call(0.0) + .05, Color("#10131c"), .55))
	var cut = [0.0, .5 - g - Sim.ARC_Y, .5 - g, .5 + g, .5 + g + Sim.ARC_Y, 1.0]; var col = [Color("#ff3b4e"), Color("#ffcc33"), Color("#3ccf5a"), Color("#ffcc33"), Color("#ff3b4e")]
	for i in 5:
		var a0: float = ang.call(cut[i + 1]); var a1: float = ang.call(cut[i])
		var z = _sector(R0 - .06 if i == 2 else R0, R1 + .06 if i == 2 else R1, a0, a1 - .012, col[i]); z.position.y = .005; arc.add_child(z)
		if i == 2: arc_green = z
	arc_needle = Node3D.new(); arc.add_child(arc_needle)
	var bar = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = Vector3(R1 - R0 + .9, .01, .22); bar.mesh = bm; bar.position = Vector3((R0 + R1) / 2, .01, 0); bar.material_override = _mat(Color.WHITE, .95); arc_needle.add_child(bar)
	arc_needle.set_meta("ang", ang)
func arc_on(u, on: bool) -> void:
	if on:
		if u.team != 0 or arc_p: return
		arc_p = u; arc_pop = 0.0
	elif arc_p == u or not arc_p: arc_p = null
func arc_draw(sim, dt: float) -> void:
	var u = arc_p
	var a = (u.gkArc if u.gkArc else (u.aim.arc if u.aim else null)) if u else null
	if not a or sim.state != "play":
		if arc: arc.visible = false
		if arc_p: arc_p = null
		return
	if not arc or absf(arc_g - a.g) > 1e-4: _arc_build(a.g)
	arc.visible = true; arc_pop = minf(1, arc_pop + dt * 7)
	var n = minf(1, a.t / Sim.ARC_DUR)
	var d = {"x": float(Sim.dirOf(u.team)), "z": 0.0} if u.gkArc or not u.aim else u.aim.dir
	arc.position = Vector3(u.x, .08, u.z); arc.rotation.y = -atan2(d.z, d.x); arc.scale = Vector3.ONE * (.6 + .4 * arc_pop * (2 - arc_pop))
	arc_needle.rotation.y = arc_needle.get_meta("ang").call(n)
	arc_green.material_override.albedo_color = Color("#9dffa0") if sim.arcZone(n, a.g) == "g" else Color("#3ccf5a")
