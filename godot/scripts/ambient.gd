class_name Ambient extends Node3D
# Vida de la arena (de la web: update() de assets/arenas/arena15.js y confettiBurst/updateStandFX de index.html):
# nubes que dan la vuelta al cielo, mariposas, pájaros y confeti de los colores del equipo cuando hay gol.
var T := 0.0
var goal_t := 0.0
var chorros: ShaderMaterial   # v380: fuentes de Leyendas
var clouds: Array = []
var butterflies: Array = []
var birds: Array = []
var conf_mm: MultiMesh
var conf: Array = []
var TC := [Color("#2f7bff"), Color("#ff3b4e")]
var TS := [Color.WHITE, Color.WHITE]

func setup(arena: Arena) -> void:
	chorros = arena.chorros_mat
	# nubes: la arena trae cada bolita de nube suelta; se juntan por cercanía y cada nube gira alrededor del centro
	var parts := []
	for mi in arena.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb(); var c := ab.get_center()
		if Vector2(c.x, c.z).length() > 140 and c.y > 50: parts.append({"mi": mi, "c": c})
	for p in parts:
		var g = null
		for cl in clouds:
			if cl.c.distance_to(p.c) < 30: g = cl; break
		if g == null: g = {"c": p.c, "list": []}; clouds.append(g)
		g.list.append(p.mi)
	for cl in clouds:
		var pivot := Node3D.new(); add_child(pivot)
		var R := Vector2(cl.c.x, cl.c.z).length(); var a := atan2(cl.c.z / .85, cl.c.x)
		for mi in cl.list:
			var gt: Transform3D = mi.global_transform; mi.get_parent().remove_child(mi); pivot.add_child(mi); mi.global_transform = gt
			mi.position -= Vector3(cl.c.x, 0, cl.c.z)
		cl.merge({"p": pivot, "R": R, "a": a, "y": 0.0, "sp": .004 + randf() * .004})
		pivot.position = Vector3(cos(a) * R, 0, sin(a) * R * .85)
	# mariposas: los sprites chiquitos de la arena (alto .35)
	for sp in arena.find_children("*", "Sprite3D", true, false):
		if absf(sp.scale.y - .35) < .01:
			butterflies.append({"sp": sp, "x": sp.position.x, "z": sp.position.z, "w": sp.scale.x, "r": 1 + randf() * 2, "ph": randf() * 6, "s": .5 + randf() * .5})
	var noche: bool = arena.E.get("luna", false) or arena.E.get("estrellas", false)
	if noche:   # de noche: sin mariposas ni pájaros; luciérnagas (Bosque), chispas de fuego (Volcán), destellos verde agua (Mansión)
		for b in butterflies: b.sp.visible = false
		butterflies.clear()
		if not arena.E.has("fortaleza"): _fireflies(arena.arena_name)   # v379: en la Tundra cae nieve (fortaleza.gd)
	# pájaros
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color("#4a3a32"); bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in (0 if noche or arena.E.has("colinas") else 7):   # v363: en el estadio cerrado pasaban pegados a la cámara
		var g := Node3D.new(); add_child(g); g.scale = Vector3.ONE * 1.3; var wings := []
		for s in [-1, 1]:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var pts := [Vector2(0, 0)]
			for k in range(1, 9): var u := k / 8.0; pts.append(Vector2(s * .9 * u, (1 - u) * u * 2 * .18 + u * u * .05))
			pts.append_array([Vector2(s * .5, -.05), Vector2(0, -.08)])
			for k in range(1, pts.size() - 1):
				for q in [pts[0], pts[k], pts[k + 1]]: st.add_vertex(Vector3(q.x, 0, -q.y))
			var w := MeshInstance3D.new(); w.mesh = st.commit(); w.material_override = bm; var pv := Node3D.new(); pv.add_child(w); g.add_child(pv); wings.append([pv, s])
		var body := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .13; sm.height = .26; sm.radial_segments = 6; sm.rings = 5; body.mesh = sm; body.material_override = bm; g.add_child(body)
		for parte in g.find_children("*", "GeometryInstance3D", true, false): parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # v376: su sombra en la cancha parecía basura
		birds.append({"g": g, "w": wings, "cx": (randf() - .5) * 12, "cz": (randf() - .5) * 12, "r": 58 + randf() * 22, "h": 22 + randf() * 14, "s": .25 + randf() * .25, "ph": randf() * 6, "dir": -1.0 if randf() < .5 else 1.0})
	# confeti (520 papelitos)
	conf_mm = MultiMesh.new(); conf_mm.transform_format = MultiMesh.TRANSFORM_3D; conf_mm.use_colors = true
	var qm := QuadMesh.new(); qm.size = Vector2(.26, .14); conf_mm.mesh = qm; conf_mm.instance_count = 520
	var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.vertex_color_use_as_albedo = true; cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 520: conf_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); conf.append({"life": 0.0})
	var cmi := MultiMeshInstance3D.new(); cmi.multimesh = conf_mm; cmi.material_override = cm; cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cmi.custom_aabb = AABB(Vector3(-60, -5, -40), Vector3(120, 30, 80)); add_child(cmi)

# ---- luciérnagas (noche mágica): puntitos de luz amarillo verde que flotan alrededor de la cancha y las gradas ----
var flies: Array = []; var fly_mm: MultiMesh
var fly_up := 0.0
func _fireflies(an := "bosque") -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for j in 64:
		for i in 64:
			var r := Vector2(i + .5 - 32, j + .5 - 32).length() / 32.0
			var a := clampf(1.0 - r, 0, 1); a = a * a * (0.4 + 0.6 * (1.0 if r < .18 else 0.0) + 0.6 * a)
			img.set_pixel(i, j, Color(1, 1, 1, clampf(a, 0, 1)))
	var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(img); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.vertex_color_use_as_albedo = true; m.disable_fog = true; m.render_priority = 2
	fly_mm = MultiMesh.new(); fly_mm.transform_format = MultiMesh.TRANSFORM_3D; fly_mm.use_colors = true
	var qm := QuadMesh.new(); qm.size = Vector2(1.3, 1.3); fly_mm.mesh = qm; fly_mm.instance_count = 140
	for i in 140:
		var side := -1.0 if randf() < .5 else 1.0; var x: float; var z: float
		if randf() < .7: x = randf_range(-40, 40); z = side * randf_range(17, 27)   # junto a las gradas
		else: x = side * randf_range(33, 40); z = randf_range(-16, 16)               # detrás de las porterías
		var col := Color(1.0, .95, .45) if randf() < .6 else Color(.6, 1.0, .55)
		if an == "volcan": col = Color(1.0, .55, .15) if randf() < .6 else Color(1.0, .8, .3)
		elif an == "mansion": col = Color(.45, 1.0, .9) if randf() < .6 else Color(.9, .5, 1.0)
		flies.append({"c": Vector3(x, randf_range(.6, 6.5), z), "r": randf_range(.6, 2.2), "ph": randf() * 6.28, "sp": randf_range(.3, .8), "bl": randf_range(1.5, 4.0), "col": col, "up": randf_range(.8, 2.0) if an == "volcan" else 0.0})
	var mi := MultiMeshInstance3D.new(); mi.multimesh = fly_mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, -5, -40), Vector3(120, 30, 80)); add_child(mi)

func on_goal(team: int) -> void:
	goal_t = 2.8
	var cols := [TC[team], TS[team], TC[team].darkened(.35), Color.WHITE]; var n := 0
	for i in conf.size():
		var d: Dictionary = conf[i]
		if d.life > 0 or n >= 480: continue
		n += 1; var side := -1.0 if randf() < .5 else 1.0
		d.merge({"x": randf_range(-Sim.L, Sim.L), "y": randf_range(7, 13), "z": side * randf_range(Sim.HW + 1.5, Sim.HW + 6), "vx": randf_range(-.6, .6), "vz": -side * randf_range(.4, 1.4),
			"rx": randf_range(0, 6), "ry": randf_range(0, 6), "sp": randf_range(4, 9), "ph": randf_range(0, 6), "life": randf_range(7, 10), "ground": false}, true)
		conf_mm.set_instance_color(i, cols[i % cols.size()])

func tick(dt: float) -> void:
	dt = minf(.05, dt); T += dt; var gk := goal_t / 2.8 if goal_t > 0 else 0.0
	if goal_t > 0:
		goal_t -= dt
		if chorros: chorros.set_shader_parameter("sube", 1.0 + 1.5 * smoothstep(0.0, 1.0, goal_t) * smoothstep(2.8, 2.4, goal_t))   # con el gol suben los chorros
	for c in clouds:
		c.a += c.sp * dt; c.p.position = Vector3(cos(c.a) * c.R, 0, sin(c.a) * c.R * .85)
	for b in butterflies:
		var a: float = T * b.s + b.ph
		b.sp.position = Vector3(b.x + cos(a) * b.r, .9 + sin(a * 2.7) * .4 + gk * 2, b.z + sin(a * 1.3) * b.r)
		b.sp.scale.x = b.w * (.35 + absf(sin(T * 14 + b.ph)) * .65)
	for b in birds:
		var a: float = T * b.s * (1 + gk * 1.5) * b.dir + b.ph
		b.g.position = Vector3(b.cx + cos(a) * b.r, b.h + sin(a * 2) * 1.2, b.cz + sin(a) * b.r)
		b.g.rotation.y = -a * b.dir + (PI if b.dir < 0 else 0.0)
		for w in b.w: w[0].rotation.z = w[1] * sin(T * 9 + b.ph) * .6
	for i in flies.size():
		var f: Dictionary = flies[i]; var a: float = T * f.sp + f.ph
		var p: Vector3 = f.c + Vector3(cos(a) * f.r, sin(a * 1.7) * .6 + gk * 1.5, sin(a * 1.3) * f.r)
		if f.up > 0: p.y = fmod(f.c.y + T * f.up, 9.0) + .3   # chispas del volcán: suben y vuelven a salir de abajo
		var k: float = .5 + .5 * pow(.5 + .5 * sin(T * f.bl + f.ph * 3.0), 3.0)
		fly_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (.6 + .5 * k)), p)); fly_mm.set_instance_color(i, Color(f.col.r, f.col.g, f.col.b, k))
	for i in conf.size():
		var d: Dictionary = conf[i]
		if d.life <= 0: continue
		d.life -= dt
		if not d.ground:
			d.ph += dt * d.sp; d.y -= dt * (1.1 + .5 * sin(d.ph)); d.x += (d.vx + sin(d.ph * .7) * .6) * dt; d.z += d.vz * dt; d.rx += dt * d.sp; d.ry += dt * d.sp * .6
			if d.y <= .03: d.y = .03; d.ground = true; d.rx = PI / 2; d.ry = randf_range(0, 6)
		var sc: float = maxf(0, d.life / 1.5) if d.life < 1.5 else 1.0
		if d.life <= 0: sc = 0.0
		conf_mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(d.rx, d.ry, 0)).scaled(Vector3.ONE * sc), Vector3(d.x, d.y, d.z)))
