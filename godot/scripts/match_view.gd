# Partido jugable: la simulación (scripts/sim/sim.gd, igual que la web) + titanes, balón, cámara de la web y controles táctiles.
extends Node3D

const HIT := {"shoot_run": .322, "chip": .355, "pass_r": .497, "pass_l": .497, "shoot_power": .638}   # momento del golpe en cada patada (anims_*.json hitT)
var sim := Sim.new()
var arena: Arena
# arena del partido (por ahora: campo = Entrenamiento, bosque = Bosque). Número = el de la web (lugares del público)
const ARENA_N := {"campo": 15, "bosque": 16, "pueblo": 3, "playa": 5, "desierto": 10, "tundra": 11, "mansion": 12, "volcan": 14, "leyendas": 13}
const ARENA_ORDEN := ["campo", "bosque", "pueblo", "playa", "desierto", "tundra", "mansion", "volcan", "leyendas"]
var arena_name: String = _pick_arena()
# mientras no hay menús: cada vez que se abre el partido toca la siguiente arena (las que estén en arenas/)
static func _pick_arena() -> String:
	if OS.get_environment("ARENA") != "": return OS.get_environment("ARENA")
	var hay := ARENA_ORDEN.filter(func(n): return ResourceLoader.exists("res://arenas/%s.glb" % n))
	var f := "user://ultima_arena.txt"; var last := FileAccess.get_file_as_string(f).strip_edges() if FileAccess.file_exists(f) else ""
	var n: String = hay[(hay.find(last) + 1) % hay.size()]
	var w := FileAccess.open(f, FileAccess.WRITE)
	if w: w.store_string(n)
	return n
var titans := {}          # jugador de la simulación -> Titan
var sombras := {}         # v307: sombra de contacto oscura bajo cada titán (que pese sobre el piso)
var gk2s := {}            # portero -> GK2 (portero nuevo de la web)
var ball_mesh: MeshInstance3D
var ball_off := Vector3.ZERO
var ball_sp0 := 0.0; var ball_sq_t := 0.0
var ball_ver: MeshInstance3D   # v307: silueta del balón que se ve a través de los cuerpos
var ring: MeshInstance3D
var cam: Camera3D
var camX := 0.0; var camZ := 0.0; var arc_sz := 0.0
# v311: cámara 1.35 veces más lejos (se ve más cancha y el movimiento ya no se siente acelerado); X_LIM ajustado al nuevo ancho visible
const CAM_LEJOS := 1.15
const CAM_OFF := Vector3(-27.67, 36.34, 0.0) * CAM_LEJOS; const C_OFF := 3.3; const X_LIM := 25.0; const Z_LIM := 4.5
var hud: Label; var big: Label; var big_t := 0.0
var pops: Array = []
var ui: CanvasLayer
var joy_base: Control; var joy_knob: Control; var joy_touch := -1; var joy_center := Vector2.ZERO
var btn_touch := {}   # índice de dedo -> botón
var btns := {}
var fps_lbl: Label
var ebar: ColorRect; var ebar_bg: ColorRect; var elbl: Label
var card_ui: Array = []; var sel_card := -1; var card_lista: Array = []
var fxn: Array = []   # efectos de poderes con vida limitada
var audio: GameAudio
var mfx: MatchFX
var pv: PowerView
var nets: GoalNets
var gente: Gente
var amb: Ambient

var mira_on := true
func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("una_pasada", 0.0); Titan.LIGERO = false
	if auto_n >= 0: get_viewport().scaling_3d_scale = 1.0
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP   # los menús están hechos para 16:9
func _ready() -> void:
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND   # v362: el partido llena la pantalla en celulares anchos y tabletas (sin franjas)
	Loco.limpiar()
	mira_on = true
	arena = Arena.new(); add_child(arena); arena.setup(arena_name, OS.get_environment("ATARDECER") == "")
	add_child(arena.grade_layer())
	_una_pasada()
	# Ajustes (v398): ALTA = completa; MEDIA y BAJA solo bajan un poco la nitidez del mundo 3D (ver AUTO). Nunca hay una versión fea: luz, brillo,
	# sombras y materiales van completos en las tres. SOMBRAS NO = sin sombras de los titanes
	var AJ: Dictionary = Partida.datos().get("aj", {}); var gq := int(AJ.get("graficos", 2)); calidad = 2
	if int(AJ.get("sombras", 1)) == 0: _sin_sombras()
	if gq < 2 or OS.has_feature("mobile") or OS.get_environment("NIVEL_AUTO") != "": _auto_ini(gq)
	Titan.PBR = OS.get_environment("TITAN_VIEJO") == ""   # v307: material con luz real solo en calidad alta
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	var C: Dictionary = D.cards
	var P := Partida.datos()   # alineación y mazo que eligió el jugador en PLANTILLA
	if OS.get_environment("EQUIPO0") != "": P = P.duplicate(); P.f = Array(OS.get_environment("EQUIPO0").split(","))   # pruebas: alineación forzada
	var sq0 := {"gk": C[P.gk], "f": P.f.map(func(i): return C[i]), "form": P.form}
	var sq1 := {"gk": C[D.opp.gk], "f": D.opp.f.map(func(i): return C[i]), "form": "diamante"}
	audio = GameAudio.new(); add_child(audio); audio.set_arena(arena_name)
	mfx = MatchFX.new(); add_child(mfx)
	nets = GoalNets.new(); nets.sim = sim; add_child(nets); nets.build(arena)
	if arena.pasto_mat and nets.antorchas.size() > 0:   # luz de las antorchas sobre el pasto
		var tv: Array[Vector4] = []
		for a in nets.antorchas.slice(0, 4): tv.append(Vector4(a.x, a.y, a.z, 0.35))
		arena.pasto_mat.set_shader_parameter("tor", tv); arena.pasto_mat.set_shader_parameter("tor_n", tv.size())
	pv = PowerView.new(); pv.arena = arena; pv.mv = self; pv.mfx = mfx; pv.sim = sim; add_child(pv); pv.calienta()
	mfx.golpe_cb = func(q: Vector3, big: bool, _c: Color):
		var b_ = sim.ball; var v_ := Vector3(b_.vx, b_.vy, b_.vz); pv.impacto(q, -v_, v_, 3 if b_.super else (2 if big else 0))
	sim.fx = self
	# v326: nivel de cada poder del mazo (se mejoran igual que los titanes, guardado en Partida.nivel). El rival usa
	# el nivel promedio de tus poderes para que sea parejo.
	var deck1 := ["cascara", "bolapicos", "bomba", "superbalon", "tornado", "escudo"]
	var lv0 := {}; var suma := 0
	for k in P.mazo: lv0[k] = Partida.nivel(k); suma += lv0[k]
	if OS.get_environment("NIVEL_PODER") != "":   # pruebas
		for k in Sim.CARDS: lv0[k] = int(OS.get_environment("NIVEL_PODER"))
		suma = int(OS.get_environment("NIVEL_PODER")) * maxi(1, P.mazo.size())
	var prom := int(round(float(suma) / maxi(1, P.mazo.size()))); var lv1 := {}
	for k in deck1: lv1[k] = prom
	if OS.get_environment("NIVEL_PODER") != "":
		for k in Sim.CARDS: lv1[k] = int(OS.get_environment("NIVEL_PODER"))
	sim.new_match(sq0, sq1, "normal", P.mazo.duplicate(), deck1, lv0, lv1)
	var kits := ["clasico_L", "%s_L" % D.opp.kit.id]
	if kits[1] == "clasico_L": kits[1] = "clasico_R"
	var KJ: Dictionary = Titan.kits()
	mfx.TC = [Titan.hexc(KJ[kits[0]].j), Titan.hexc(KJ[kits[1]].j)]
	amb = Ambient.new(); add_child(amb); amb.setup(arena); amb.TC = mfx.TC.duplicate()
	for i in 2:
		var kv: Dictionary = KJ[kits[i]].get("V", {}); amb.TS[i] = Color(kv.get("c2", "#ffffff"))
	gente = Gente.new(); add_child(gente)
	if OS.get_environment("NOGENTE") == "": gente.setup(arena, ARENA_N.get(arena_name, 15), kits)
	Titan.LIGERO = OS.get_environment("PESADO") == ""
	for p in sim.players:
		var t := Titan.new(); add_child(t); t.setup(p.card.id, kits[p.team], Titan.DEFNUM.get(p.card.id, 10))
		for m in t.mats:
			arena.titan_light(m)
			if somb_m: m.next_pass = somb_m
		titans[p] = t
		sombras[p] = _sombra()
		t.play("gk_base" if p.gk else "idle", 0.0)
		if p.gk: gk2s[p] = GK2.new(t, sim); gk2s[p].cae_cb = func(q: Vector3, d: Vector3, fz: float): pv.caida_pasto(q.x, q.z, d, fz)
	_make_ball(); _make_ring(); _pinta_escenario()
	cam = Camera3D.new(); add_child(cam); cam.fov = 34; cam.near = 1.5; cam.far = 1000.0; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_make_ui()
	_sync(0.0, true)
	audio.start_music(); audio.start_crowd()   # v319b: sin silbato (pedido)

# ---------- balón y anillo del jugador controlado ----------
# balón de caricatura de la web (styledBall): cubo de 14x14 por cara inflado a esfera, 6 caras dibujadas (sacadas de la web) y borde oscuro
const BALL_R := .34   # v321: balón 25% más grande (antes .27) para que se lea siempre
var ball_aura: Sprite3D; var ball_somb: MeshInstance3D
var ball_trail: MeshInstance3D; var trail_im := ImmediateMesh.new(); var trail_pts: Array = []; var trail_op := 0.0; var ball_sq := 0.0
func _make_ball() -> void:
	var R := BALL_R; var N := 14
	var faces := [["z", "y", "x", -1, -1, 1], ["z", "y", "x", 1, -1, -1], ["x", "z", "y", 1, 1, 1], ["x", "z", "y", 1, -1, -1], ["x", "y", "z", 1, -1, 1], ["x", "y", "z", -1, -1, -1]]
	var am := ArrayMesh.new()
	for f in 6:
		var F: Array = faces[f]; var V := PackedVector3Array(); var NN := PackedVector3Array(); var UV := PackedVector2Array(); var I := PackedInt32Array()
		for iy in N + 1:
			for ix in N + 1:
				var v := {"x": 0.0, "y": 0.0, "z": 0.0}
				v[F[0]] = (ix / float(N) - .5) * F[3]; v[F[1]] = (iy / float(N) - .5) * F[4]; v[F[2]] = .5 * F[5]
				var pnt := Vector3(v.x, v.y, v.z).normalized()
				V.append(pnt * R); NN.append(pnt); UV.append(Vector2(ix / float(N), iy / float(N)))
		for iy in N:
			for ix in N:
				var a := ix + (N + 1) * iy; var b := ix + (N + 1) * (iy + 1); var c := ix + 1 + (N + 1) * (iy + 1); var d := ix + 1 + (N + 1) * iy
				I.append_array([a, d, b, b, d, c])
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = NN; arr[Mesh.ARRAY_TEX_UV] = UV; arr[Mesh.ARRAY_INDEX] = I
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/ball.gdshader")
		m.set_shader_parameter("tex", load("res://ball/cara%d.png" % f)); m.set_shader_parameter("glow", load("res://ball/brillo%d.png" % f)); arena._light_params(m); m.next_pass = somb_m
		am.surface_set_material(f, m)
	ball_mesh = MeshInstance3D.new(); ball_mesh.mesh = am; add_child(ball_mesh)
	var vm := StandardMaterial3D.new(); vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; vm.no_depth_test = true; vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.albedo_color = Color(1, 1, 1, .38); vm.render_priority = 10; vm.disable_fog = true
	ball_ver = MeshInstance3D.new(); ball_ver.mesh = am; ball_ver.material_override = vm; ball_ver.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ball_ver)
	var ol := MeshInstance3D.new(); ol.mesh = am; ol.scale = Vector3.ONE * 1.06
	var om := StandardMaterial3D.new(); om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; om.albedo_color = Color("#120c0a"); om.cull_mode = BaseMaterial3D.CULL_FRONT
	ol.material_override = om; ball_mesh.add_child(ol)
	# v321: aura suave siempre puesta + sombra marcada bajo el balón (también cuando va por el aire)
	var gi := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
			gi.set_pixel(x, y, Color(1, 1, .92, clampf(1.0 - r, 0, 1) ** 2.2 * .55))
	ball_aura = Sprite3D.new(); ball_aura.texture = ImageTexture.create_from_image(gi); ball_aura.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ball_aura.pixel_size = BALL_R * 3.4 / 64.0; ball_aura.shaded = false; ball_aura.transparent = true; ball_aura.render_priority = 2
	ball_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ball_aura)
	ball_somb = _sombra(); ball_somb.scale = Vector3.ONE * .55
	ball_trail = MeshInstance3D.new(); ball_trail.mesh = trail_im
	var tm := StandardMaterial3D.new(); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tm.vertex_color_use_as_albedo = true; tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; tm.cull_mode = BaseMaterial3D.CULL_DISABLED; tm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; ball_trail.material_override = tm; add_child(ball_trail)
func squash(v) -> void: ball_sq = maxf(ball_sq, float(v))
func lanzado(u) -> void:   # v399: la Momia le pasó por debajo
	if pv.st is SuperArena: pv.st.lanza(Vector3(u.x, 0, u.z))
	sim.shakeAmt = maxf(sim.shakeAmt, .5); audio.sfx("land")
func enterrado(u) -> void:   # v402: lo agarró la bola de nieve del Yeti
	if pv.st is SuperNieve: pv.st.entierra(u)
	sim.shakeAmt = maxf(sim.shakeAmt, .5); audio.sfx("land")
func reventado(u) -> void:   # v403: lo agarró el tiro de un pesado
	if pv.st is SuperRoca: pv.st.revienta(u)
func envuelto(u) -> void:   # v400: la parvada de la Vampira
	if pv.st is SuperSombra: pv.st.envuelve(u)
func bounce(x, z) -> void: pv.caida_pasto(float(x), float(z), Vector3.ZERO, clampf(absf(_bv0.y) / 16.0, 0.0, .45)); audio.sfx("bounce")
# estela del balón (ballFx de la web): aparece con la velocidad; súper = más ancha y blanca, potente = borde amarillo
func _ball_fx(dt: float) -> void:
	var b = sim.ball; var P := ball_mesh.position
	if trail_pts.is_empty() or P.distance_to(trail_pts[0]) > 4: trail_pts.clear()
	if dt > 0: trail_pts.push_front(P)
	if trail_pts.size() > 18: trail_pts.resize(18)
	var sp := Vector3(b.vx, b.vy, b.vz).length(); var free: bool = not b.owner and not b.gk
	var want := clampf((sp - 8) / 12, 0, 1) if free and not (pv and pv.st and pv.st.on) else 0.0   # v321: también en pases
	trail_op += (want * .85 - trail_op) * minf(1, dt * 14)
	trail_im.clear_surfaces(); ball_trail.visible = trail_op > .02
	if ball_trail.visible and trail_pts.size() > 1:
		var cd := -cam.global_transform.basis.z; var strong: bool = sim.lastKickPow >= .85
		# v321: color según la fuerza: pase blanco, tiro amarillo, tiro fuerte naranja, súper morado
		var kp: float = float(sim.lastKickPow)
		var c2 := Color("#c58bff") if b.super else (Color("#ff8a1f") if kp >= .95 else (Color("#ffd23a") if kp >= .7 else Color.WHITE))
		trail_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var n := trail_pts.size()
		for i in 18:
			var a: Vector3 = trail_pts[mini(i, n - 1)]; var bb: Vector3 = trail_pts[mini(i + 1, n - 1)]
			var dv := a - bb
			if dv.length_squared() < 1e-6: dv = Vector3(b.vx if b.vx else 1.0, b.vy, b.vz)
			var sd := dv.cross(cd).normalized(); var w: float = Sim.BR * 1.6 * (1.9 if b.super else (1.25 if strong else .85)) * (1 - i / 17.0 * .85)
			var al := trail_op * pow(1 - i / 17.0, 1.6) * .8; var col := c2.lerp(Color.WHITE, (1 - i / 17.0) * .5)
			trail_im.surface_set_color(Color(col, 0.0)); trail_im.surface_add_vertex(a + sd * w)
			trail_im.surface_set_color(Color(col, al)); trail_im.surface_add_vertex(a)
		trail_im.surface_end()
		trail_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 18:
			var a2: Vector3 = trail_pts[mini(i, n - 1)]; var b2: Vector3 = trail_pts[mini(i + 1, n - 1)]
			var dv2 := a2 - b2
			if dv2.length_squared() < 1e-6: dv2 = Vector3(b.vx if b.vx else 1.0, b.vy, b.vz)
			var sd2 := dv2.cross(cd).normalized(); var w2: float = Sim.BR * 1.6 * (1.9 if b.super else (1.25 if strong else .85)) * (1 - i / 17.0 * .85)
			var al2 := trail_op * pow(1 - i / 17.0, 1.6) * .8; var col2 := c2.lerp(Color.WHITE, (1 - i / 17.0) * .5)
			trail_im.surface_set_color(Color(col2, al2)); trail_im.surface_add_vertex(a2)
			trail_im.surface_set_color(Color(col2, 0.0)); trail_im.surface_add_vertex(a2 - sd2 * w2)
		trail_im.surface_end()
	# estirado según la velocidad; aplastado al rebotar
	ball_sq = maxf(0, ball_sq - dt)
	var k := 0.0; var axis := Vector3.ZERO
	if ball_sq > 0: k = -ball_sq / .12 * .28; axis = Vector3.UP
	elif free and sp > 12: k = minf(.32, (sp - 12) / 40); axis = Vector3(b.vx, b.vy, b.vz).normalized()
	var rot := ball_mesh.basis.orthonormalized()
	if k != 0.0 and axis != Vector3.ZERO:
		var q := Quaternion(Vector3.RIGHT, axis); var B := Basis(q)
		var S := Basis.from_scale(Vector3(1 + k, 1 - k * .5, 1 - k * .5))
		ball_mesh.basis = B * S * B.transposed() * rot
	else: ball_mesh.basis = rot
var marca: Label3D
var marca_t := 0.0
var flecha: MeshInstance3D; var carga: MeshInstance3D; var carga_im := ImmediateMesh.new()
func _make_ring() -> void:
	ring = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = .96; tm.outer_radius = 1.24; tm.rings = 40; ring.mesh = tm
	ring.scale = Vector3(1, .05, 1)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1, .9, .3); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.emission_enabled = false
	ring.material_override = m; add_child(ring)
	# v321: flecha hacia donde apunta tu jugador y arco de carga del tiro a sus pies
	flecha = MeshInstance3D.new(); var fa := ArrayMesh.new(); var fv := PackedVector3Array([Vector3(-.42, 0, 1.38), Vector3(.42, 0, 1.38), Vector3(0, 0, 2.05)])
	var fx_arr := []; fx_arr.resize(Mesh.ARRAY_MAX); fx_arr[Mesh.ARRAY_VERTEX] = fv; fa.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fx_arr)
	flecha.mesh = fa; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(1, .9, .3); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	flecha.material_override = fm; flecha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(flecha)
	carga = MeshInstance3D.new(); carga.mesh = carga_im; var cmat := StandardMaterial3D.new(); cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cmat.vertex_color_use_as_albedo = true
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED; cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; carga.material_override = cmat; carga.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(carga)
	# v291: número de tu jugador arriba de la cabeza (como el "1" de Strikers)
	marca = Label3D.new(); marca.text = "1"; marca.font = load("res://ui/LilitaOne.ttf"); marca.font_size = 96; marca.pixel_size = .019
	marca.modulate = Color(1, .82, .15); marca.outline_modulate = Color(.04, .05, .12); marca.outline_size = 22
	marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED; marca.no_depth_test = true; marca.fixed_size = false; marca.render_priority = 10
	add_child(marca)

# ---------- marcador (v309): escudo + cinta con el nombre en cada esquina, placa al centro con goles, reloj y dominio ----------
# v321: estrellitas girando sobre la cabeza del aturdido; giro en el aire al salir volando; giro al resbalar
var estrellas := {}
static var _estrella_tex: ImageTexture
func _estrella_img() -> ImageTexture:
	if _estrella_tex: return _estrella_tex
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0; var r := 22.0 if i % 2 == 0 else 9.5
		pts.append(Vector2(24 + cos(a) * r, 24 + sin(a) * r))
	for y in 48:
		for x in 48:
			var q := Vector2(x + .5, y + .5)
			if Geometry2D.is_point_in_polygon(q, pts): img.set_pixel(x, y, Color(1, .86, .2))
			else:
				# borde oscuro
				var cerca := false
				for o in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
					if Geometry2D.is_point_in_polygon(q + o, pts): cerca = true
				if cerca: img.set_pixel(x, y, Color(.25, .12, 0))
	_estrella_tex = ImageTexture.create_from_image(img); return _estrella_tex
func _giros_caricatura(p, t: Titan, dt: float) -> void:
	# volando por una entrada fuerte: da vueltas
	if p.flyY > .05 and not p.gk:
		p._giro = minf(1.2, float(p._giro) + dt * 5.0)   # v343: pesado: apenas gira en el aire
		t.rotation.y += p._giro
	elif float(p._giro) != 0.0: p._giro = 0.0
	if p.regT > 0 and p.regK == "ruleta":   # v343: gira completo sobre el balón
		var kr: float = 1.0 - float(p.regT) / float(p.regT0); t.rotation.y += TAU * smoothstep(0.0, 1.0, kr)
	# resbalón (cáscara): gira patinando el primer medio segundo
	if p.slip > 0 and p._slipT and T - float(p._slipT) < .55:
		t.rotation.y += (T - float(p._slipT)) * 18.0
	# estrellitas
	var mareado: bool = p.spinT > 0 or (p.stun > .35 and p.flyY <= .05 and not p.gk and not (p.tumb > 0))
	var e: Node3D = estrellas.get(p)
	if mareado and e == null:
		e = Node3D.new(); add_child(e); estrellas[p] = e
		for i in 3:
			var s := Sprite3D.new(); s.texture = _estrella_img(); s.pixel_size = .012; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.shaded = false; s.transparent = true; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.no_depth_test = true; s.render_priority = 5; e.add_child(s)
	if e:
		e.visible = mareado
		if mareado:
			var alto: float = Titan.CHAR_H.get(t.id, 2.4) * Titan.CHAR_SCALE + .35
			e.position = Vector3(p.x, alto + p.flyY, p.z); e.rotation.y += dt * 5.0
			for i in 3:
				var a := TAU * i / 3.0; (e.get_child(i) as Sprite3D).position = Vector3(cos(a) * .55, sin(marca_t * 6.0 + i) * .08, sin(a) * .55)
# v343: dos flechas del color del equipo a los pies del que trae el balón (tuyo o rival), apuntando a donde va
var flechas: MeshInstance3D
func _flechas_upd() -> void:
	if flechas == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[1.35, .78, 1.0], [1.95, .62, .75]]:
			var z0: float = q[0]; var w: float = q[1]; var g := .3; st.set_color(Color(1, 1, 1, q[2]))
			for sx in [-1.0, 1.0]:
				var A := Vector3(0, 0, z0 + .5); var B := Vector3(sx * w, 0, z0); var C := Vector3(sx * w, 0, z0 - g); var D2 := Vector3(0, 0, z0 + .5 - g)
				for v in [A, B, C, A, C, D2]: st.add_vertex(v)
		flechas = MeshInstance3D.new(); flechas.mesh = st.commit(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.disable_fog = true; flechas.material_override = m
		flechas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(flechas)
	var o = sim.ball.owner; flechas.visible = o != null and not o.gk and sim.state == "play"
	if not flechas.visible: return
	flechas.position = Vector3(o.x, .08, o.z); flechas.rotation.y = lerp_angle(flechas.rotation.y, float(o.face), .5)
	flechas.scale = Vector3.ONE * (1.0 + sin(marca_t * 7.0) * .05); (flechas.material_override as StandardMaterial3D).albedo_color = Color(mfx._tc(o.team)).lightened(.15)
func _arco_carga(u) -> void:
	carga_im.clear_surfaces()
	var fr := -1.0
	if u.aim: fr = clampf(float(u.aim.power), 0, 1)
	carga.visible = fr >= 0
	if fr < 0: return
	carga.position = Vector3(u.x, .08, u.z)
	var r0 := 1.45; var r1 := 1.72; var n := 40
	carga_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)   # fondo oscuro del arco completo
	for i in n + 1:
		var a := -PI / 2 + TAU * i / n
		carga_im.surface_set_color(Color(0, 0, 0, .35)); carga_im.surface_add_vertex(Vector3(cos(a) * r0, 0, sin(a) * r0)); carga_im.surface_add_vertex(Vector3(cos(a) * r1, 0, sin(a) * r1))
	carga_im.surface_end()
	if fr > .01:
		var col := Color(1, .85, .2).lerp(Color(1, .45, .1), fr) if fr < .99 else Color(1, 1, .6)
		carga_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var nn := maxi(2, int(n * fr))
		for i in nn + 1:
			var a := -PI / 2 + TAU * fr * i / nn
			carga_im.surface_set_color(col); carga_im.surface_add_vertex(Vector3(cos(a) * r0, .01, sin(a) * r0)); carga_im.surface_add_vertex(Vector3(cos(a) * r1, .01, sin(a) * r1))
		carga_im.surface_end()

var mc := {}
const LILITA := "res://ui/LilitaOne.ttf"
func _lbl(t: String, sz: int, col := Color.WHITE, ol := 7) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", load(LILITA)); l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_outline_color", Color(.06, .05, .1)); l.add_theme_constant_override("outline_size", ol)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
func _poly(pts: PackedVector2Array, col: Color) -> Polygon2D:
	var p := Polygon2D.new(); p.polygon = pts; p.color = col; p.antialiased = true; return p
func _escudo(w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(w * .5, 0), Vector2(w, h * .14), Vector2(w, h * .6), Vector2(w * .5, h), Vector2(0, h * .6), Vector2(0, h * .14)])
func _marcador() -> void:
	var eqs: Dictionary = Partida.eq if Partida.eq is Dictionary else {}
	var noms := [String(eqs.get("yo", {}).get("n", "")), String(eqs.get("riv", {}).get("n", ""))]
	if noms[0] == "": noms[0] = "LOCAL"
	if noms[1] == "": noms[1] = "VISITA"
	var col: Array = mfx.TC if mfx and mfx.TC.size() == 2 else [Color("#e2442f"), Color("#2f8fe2")]
	var W := 1280.0; var SW := 64.0; var SH := 72.0; var CW := 240.0; var CH := 40.0
	for i in 2:
		var lado := Control.new(); lado.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(lado)
		var ax := 0.0 if i == 0 else 1.0
		lado.anchor_left = ax; lado.anchor_right = ax; lado.anchor_top = 0; lado.anchor_bottom = 0
		lado.offset_left = 14.0 if i == 0 else -14.0; lado.offset_right = lado.offset_left; lado.offset_top = 10; lado.offset_bottom = 10
		var c: Color = col[i]; var osc := c.darkened(.45)
		var sx := 1.0 if i == 0 else -1.0
		# cinta (detrás del escudo), con borde oscuro
		var cx0 := SW * .55; var cy0 := 16.0
		var cin := PackedVector2Array([Vector2(cx0, cy0), Vector2(cx0 + CW, cy0), Vector2(cx0 + CW - 18, cy0 + CH), Vector2(cx0, cy0 + CH)])
		var bor := PackedVector2Array([Vector2(cx0, cy0 - 3), Vector2(cx0 + CW + 4, cy0 - 3), Vector2(cx0 + CW - 16, cy0 + CH + 3), Vector2(cx0, cy0 + CH + 3)])
		for pp in [bor, cin]:
			for k in pp.size(): pp[k].x *= sx
		lado.add_child(_poly(bor, Color(.07, .06, .1))); lado.add_child(_poly(cin, c))
		var fr := PackedVector2Array([cin[0], cin[1], Vector2(cin[1].x, cin[1].y + 7), Vector2(cin[0].x, cin[0].y + 7)])
		lado.add_child(_poly(fr, Color(1, 1, 1, .22)))   # brillo arriba de la cinta
		var tx0 := SW + 16.0; var tw := cx0 + CW - 24.0 - tx0
		var nm := _lbl(noms[i].to_upper(), 24); nm.size = Vector2(tw, CH); nm.clip_text = true
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		nm.position = Vector2(tx0, cy0) if i == 0 else Vector2(-tx0 - tw, cy0); lado.add_child(nm)
		# escudo con borde
		var e0 := _escudo(SW + 8, SH + 8); var e1 := _escudo(SW, SH); var e2 := _escudo(SW - 12, SH - 14)
		var ox := 0.0 if i == 0 else -(SW + 8)
		for k in e0.size(): e0[k] += Vector2(ox, 0); e1[k] += Vector2(ox + 4, 4); e2[k] += Vector2(ox + 10, 9)
		lado.add_child(_poly(e0, Color(.07, .06, .1))); lado.add_child(_poly(e1, c)); lado.add_child(_poly(e2, osc))
		var ini := _lbl(noms[i].left(1).to_upper(), 34); ini.size = Vector2(SW, SH - 6); ini.position = Vector2(ox + 4, 4); lado.add_child(ini)
	# placa central
	var cen := Control.new(); cen.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(cen)
	cen.anchor_left = .5; cen.anchor_right = .5; cen.anchor_top = 0; cen.anchor_bottom = 0; cen.offset_left = 0; cen.offset_right = 0; cen.offset_top = 8; cen.offset_bottom = 8
	var PW := 280.0; var PH := 60.0
	cen.add_child(_poly(PackedVector2Array([Vector2(-PW / 2 - 4, -4), Vector2(PW / 2 + 4, -4), Vector2(PW / 2 - 18, PH + 4), Vector2(-PW / 2 + 18, PH + 4)]), Color(.95, .93, .9)))
	cen.add_child(_poly(PackedVector2Array([Vector2(-PW / 2, 0), Vector2(PW / 2, 0), Vector2(PW / 2 - 20, PH), Vector2(-PW / 2 + 20, PH)]), Color(.11, .1, .14)))
	var rel_bg := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color(.18, .16, .22); sb.set_corner_radius_all(9)
	rel_bg.add_theme_stylebox_override("panel", sb); rel_bg.size = Vector2(96, 40); rel_bg.position = Vector2(-48, 10); rel_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; cen.add_child(rel_bg)
	mc.reloj = _lbl("2:00", 30, Color.WHITE, 0); mc.reloj.size = Vector2(96, 40); mc.reloj.position = Vector2(-48, 9); cen.add_child(mc.reloj)
	mc.g = []
	for i in 2:
		var gl := _lbl("0", 46, col[i].lerp(Color.WHITE, .35), 8); gl.size = Vector2(70, PH); gl.position = Vector2(-PW / 2 + 22 if i == 0 else PW / 2 - 92, -2); cen.add_child(gl); mc.g.append(gl)
	# barrita de dominio
	var BW := 200.0
	cen.add_child(_poly(PackedVector2Array([Vector2(-BW / 2 - 2, PH + 7), Vector2(BW / 2 + 2, PH + 7), Vector2(BW / 2 + 2, PH + 17), Vector2(-BW / 2 - 2, PH + 17)]), Color(.07, .06, .1)))
	mc.b0 = ColorRect.new(); mc.b0.color = col[0]; mc.b0.position = Vector2(-BW / 2, PH + 9); mc.b0.size = Vector2(BW / 2, 6); cen.add_child(mc.b0)
	mc.b1 = ColorRect.new(); mc.b1.color = col[1]; mc.b1.position = Vector2(0, PH + 9); mc.b1.size = Vector2(BW / 2, 6); cen.add_child(mc.b1)
	mc.bw = BW; mc.dom = 0.5; mc.pos = [0.0, 0.0]; mc.last = [-1, -1]; mc.pulso = [0.0, 0.0]
func _marcador_upd(dt: float) -> void:
	if mc.is_empty(): return
	mc.reloj.text = "%d:%02d" % [int(sim.time) / 60, int(sim.time) % 60]
	for i in 2:
		var s: int = sim.score[i]
		if s != mc.last[i]:
			if mc.last[i] >= 0: mc.pulso[i] = 1.0
			mc.last[i] = s; mc.g[i].text = str(s)
		mc.pulso[i] = maxf(0.0, mc.pulso[i] - dt * 1.6)
		var k: float = 1.0 + .45 * sin(mc.pulso[i] * PI) * mc.pulso[i]; mc.g[i].pivot_offset = mc.g[i].size / 2; mc.g[i].scale = Vector2(k, k)
	var ow = sim.ball.owner
	if ow: mc.pos[ow.team] += dt
	var tot: float = mc.pos[0] + mc.pos[1]
	var tgt: float = mc.pos[0] / tot if tot > .5 else .5
	mc.dom = lerpf(mc.dom, tgt, minf(1.0, dt * 2.0))
	var bw: float = mc.bw; mc.b0.size.x = bw * mc.dom; mc.b1.position.x = -bw / 2 + bw * mc.dom; mc.b1.size.x = bw * (1.0 - mc.dom)

# ---------- controles ----------
func _make_ui() -> void:
	ui = CanvasLayer.new(); add_child(ui)
	hud = Label.new(); hud.add_theme_font_size_override("font_size", 34); hud.add_theme_color_override("font_outline_color", Color.BLACK); hud.add_theme_constant_override("outline_size", 8)
	hud.set_anchors_preset(Control.PRESET_CENTER_TOP); hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hud.position = Vector2(-150, 8); hud.size = Vector2(300, 50); ui.add_child(hud)
	hud.visible = false   # v309: el marcador nuevo (_marcador) reemplaza al texto
	_marcador()
	big = Label.new(); big.add_theme_font_size_override("font_size", 72); big.add_theme_color_override("font_outline_color", Color.BLACK); big.add_theme_constant_override("outline_size", 14)
	big.set_anchors_preset(Control.PRESET_CENTER); big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.size = Vector2(900, 120); big.position = Vector2(-450, -160); big.visible = false; ui.add_child(big)
	fps_lbl = Label.new(); fps_lbl.position = Vector2(14, 96); fps_lbl.add_theme_font_size_override("font_size", 20); ui.add_child(fps_lbl)
	var bm := Button.new(); bm.flat = true; bm.position = Vector2(0, 90); bm.size = Vector2(150, 70); bm.focus_mode = Control.FOCUS_NONE; ui.add_child(bm)   # v399: tocar los c/s abre el medidor
	bm.pressed.connect(func(): if med == null: med = Medidor.new(); med.mv = self; add_child(med))
	# v310: botones tipo moneda (ui/botones/*.png, hechos en /home/claude/ctrl/gen2.py). En defensa cambian de icono y color.
	joy_base = _tex("aro", 167); joy_knob = _tex("joy", 88)   # v321: 12% más chicos
	joy_base.modulate.a = .85; joy_knob.modulate.a = .85
	ui.add_child(joy_base); ui.add_child(joy_knob)
	for b in [["a", 118], ["b", 88], ["c", 88], ["r", 80]]:   # v321: 12% más chicos y un poco transparentes
		var c := Control.new(); c.size = Vector2(b[1], b[1]); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.pivot_offset = c.size / 2
		var img := _tex(BTN_ATK[b[0]], b[1]); img.name = "img"; img.pivot_offset = img.size / 2; c.add_child(img)
		var fx := Control.new(); fx.name = "fx"; fx.size = c.size; fx.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(fx)
		var kk: String = b[0]; fx.draw.connect(func(): _btn_draw(kk, fx))
		c.modulate.a = .85; ui.add_child(c); btns[b[0]] = c
	# barra de energía y cartas
	ebar_bg = ColorRect.new(); ebar_bg.color = Color(0.1, 0.08, 0.2, .8); ebar_bg.size = Vector2(340, 16); ui.add_child(ebar_bg)
	ebar = ColorRect.new(); ebar.color = Color(.75, .35, 1.0); ebar.size = Vector2(0, 12); ui.add_child(ebar)
	elbl = Label.new(); elbl.add_theme_font_size_override("font_size", 18); elbl.add_theme_color_override("font_outline_color", Color.BLACK); elbl.add_theme_constant_override("outline_size", 6); ui.add_child(elbl)
	for i in 4:
		var c := TextureRect.new(); c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; c.size = Vector2(78, 96); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cl := Label.new(); cl.add_theme_font_size_override("font_size", 18); cl.add_theme_color_override("font_outline_color", Color.BLACK); cl.add_theme_constant_override("outline_size", 6); cl.position = Vector2(4, 0); c.add_child(cl)
		ui.add_child(c); card_ui.append(c)
	get_viewport().size_changed.connect(_layout); _layout(); _cards_ui()
const BTN_ATK := {"a": "tiro", "b": "pase", "c": "centro", "r": "regate"}
const BTN_DEF := {"a": "entrada", "b": "cambiar", "c": "presion", "r": "regate"}
var btn_atk := true; var tcd_max := 1.2
func _tex(n: String, d: float) -> TextureRect:
	var t := TextureRect.new(); t.texture = load("res://ui/botones/%s.png" % n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.size = Vector2(d, d); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
func _btns_upd() -> void:
	var atk: bool = sim.attackMode(0)
	if atk != btn_atk:   # giro rápido y cambio de icono
		btn_atk = atk
		for k in btns:
			if k == "r": continue
			var img: TextureRect = btns[k].get_node("img"); var nm: String = (BTN_ATK if atk else BTN_DEF)[k]
			var tw := create_tween(); tw.tween_property(img, "scale:x", 0.0, .07)
			tw.tween_callback(func(): img.texture = load("res://ui/botones/%s.png" % nm)); tw.tween_property(img, "scale:x", 1.0, .09)
	for k in btns: (btns[k].get_node("fx") as Control).queue_redraw()
	var ur = sim.ctrlOf(0); btns["r"].modulate.a = .85 if ur and sim.ball.owner == ur else .35   # v343: regate solo con el balón
func _btn_draw(k: String, fx: Control) -> void:
	var u = sim.ctrlOf(0)
	if not u: return
	var c := fx.size * Vector2(.5, .477); var r := fx.size.x * .5
	var fr := -1.0
	if u.aim and u.aim.key == k: fr = clampf(float(u.aim.power), 0, 1)
	elif k == "a" and not btn_atk and u.tChg > 0: fr = clampf(u.tChg / .6, 0, 1)
	if fr >= 0:
		fx.draw_arc(c, r * 1.12, 0, TAU, 64, Color(0, 0, 0, .3), r * .1, true)
		if fr > .01: fx.draw_arc(c, r * 1.12, -PI / 2, -PI / 2 + TAU * fr, 64, Color(1, .82, .12) if fr < .99 else Color(1, .95, .5), r * .1, true)
	if k == "a" and not btn_atk and u.tcd > 0:   # espera de la entrada: sombra que se va recorriendo como reloj
		tcd_max = maxf(tcd_max, u.tcd); var f: float = clampf(u.tcd / tcd_max, 0, 1)
		var pts := PackedVector2Array([c]); var R := r * .82
		for i in 33: var ang := -PI / 2 + TAU * f * i / 32.0; pts.append(c + Vector2(cos(ang), sin(ang)) * R)
		if f > .02: fx.draw_colored_polygon(pts, Color(0, 0, 0, .38))
	elif k == "r" and u.regCD > 0:
		var pr := PackedVector2Array([c]); var fq: float = clampf(u.regCD / Sim.REG_CD, 0, 1)
		for i in 33: var ag := -PI / 2 + TAU * fq * i / 32.0; pr.append(c + Vector2(cos(ag), sin(ag)) * r * .82)
		if fq > .02: fx.draw_colored_polygon(pr, Color(0, 0, 0, .38))
	elif k == "a": tcd_max = 1.2
func _circle(col: Color, d: float) -> Panel:
	var p := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = col; sb.set_corner_radius_all(int(d / 2)); sb.border_color = Color(1, 1, 1, .5); sb.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", sb); p.size = Vector2(d, d); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; return p
func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	joy_center = Vector2(150, s.y - 150); joy_base.position = joy_center - joy_base.size / 2; joy_knob.position = joy_center - joy_knob.size / 2
	btns["a"].position = Vector2(s.x - 168, s.y - 188); btns["b"].position = Vector2(s.x - 300, s.y - 118); btns["c"].position = Vector2(s.x - 194, s.y - 312); btns["r"].position = Vector2(s.x - 304, s.y - 232)
	hud.position = Vector2(s.x / 2 - 150, 8); big.position = Vector2(s.x / 2 - 450, s.y / 2 - 160)
	var cx := s.x / 2 - 2 * 86
	for i in card_ui.size(): card_ui[i].position = Vector2(cx + i * 86, s.y - 104)
	ebar_bg.position = Vector2(s.x / 2 - 170, s.y - 126); ebar.position = ebar_bg.position + Vector2(2, 2); elbl.position = ebar_bg.position + Vector2(346, -6)
func _card_at(pos: Vector2) -> int:
	for i in card_ui.size():
		var c: Control = card_ui[i]
		if Rect2(c.position, c.size).has_point(pos): return i
	return -1
func _cards_ui() -> void:
	for i in card_ui.size():
		var k: String = sim.hands[0][i] if i < sim.hands[0].size() else ""
		var c: TextureRect = card_ui[i]
		c.texture = load("res://ui/powers/%s.webp" % k) if k != "" and ResourceLoader.exists("res://ui/powers/%s.webp" % k) else null
		(c.get_child(0) as Label).text = str(Sim.CARDS[k].cost) if k != "" else ""
func cards_changed(team) -> void:
	if team == 0: sel_card = -1; _cards_ui()
func _ground_at(pos: Vector2):
	var o := cam.project_ray_origin(pos); var d := cam.project_ray_normal(pos)
	if absf(d.y) < 1e-4: return null
	var t := -o.y / d.y
	return o + d * t if t > 0 else null
func _btn_at(pos: Vector2):
	for k in btns:
		var c: Control = btns[k]
		if pos.distance_to(c.position + c.size / 2) < c.size.x * .62: return k
	return null
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			var ci := _card_at(e.position)
			if ci >= 0:
				var ck: String = sim.hands[0][ci]
				if Sim.CARDS[ck].get("target", false): sel_card = -1 if sel_card == ci else ci
				else: sim.playCard(0, ci, 0, 0)
				return
			if sel_card >= 0 and _btn_at(e.position) == null and e.position.x > get_viewport().get_visible_rect().size.x * .2:
				var g = _ground_at(e.position)
				if g != null and sim.playCard(0, sel_card, g.x, g.z): sel_card = -1; return
			var kp = sim.keeperOf(0)
			if kp and kp.gkArc: sim.simGkTap(0); return
			var k = _btn_at(e.position)
			if k: btn_touch[e.index] = k; sim.simBtnDown(0, k); _btn_vis(k, true)
			elif e.position.x < get_viewport().get_visible_rect().size.x * .5 and joy_touch < 0:
				joy_touch = e.index; joy_center = e.position; joy_base.position = joy_center - joy_base.size / 2; _joy(e.position)
		else:
			if btn_touch.has(e.index): var k2 = btn_touch[e.index]; btn_touch.erase(e.index); sim.simBtnUp(0, k2); _btn_vis(k2, false)
			if e.index == joy_touch: joy_touch = -1; _joy(joy_center)
	elif e is InputEventScreenDrag and e.index == joy_touch: _joy(e.position)
	elif e is InputEventKey and not e.echo:
		var map := {KEY_J: "a", KEY_K: "b", KEY_L: "c", KEY_SPACE: "a", KEY_I: "r"}
		if map.has(e.keycode):
			if e.pressed: sim.simBtnDown(0, map[e.keycode])
			else: sim.simBtnUp(0, map[e.keycode])
func _btn_vis(k, on: bool) -> void: btns[k].scale = Vector2(.92, .92) if on else Vector2.ONE
# joystick: arriba de la pantalla = hacia la portería rival (como la web: x = -J.y, z = J.x)
func _joy(pos: Vector2) -> void:
	var d := pos - joy_center; var r := 65.0
	if d.length() > r: d = d.normalized() * r
	joy_knob.position = joy_center + d - joy_knob.size / 2
	sim.joy.x = d.x / r; sim.joy.y = d.y / r
func _keys() -> void:
	if joy_touch >= 0: return
	var v := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if v.length() > 0: v = v.normalized()
	if prueba_joy is Vector2: v = prueba_joy
	sim.joy.x = v.x; sim.joy.y = v.y

# ---------- cada cuadro ----------
# ================== v398: el estadio se dibuja una sola vez ==================
# Con la sombra del sol prendida Godot dibuja todo dos veces. Aquí el sol ya no hace sombra: cada titán y el balón aplastan su silueta
# sobre el pasto (shaders/sombra_plana) y los materiales suman la luz igual que antes (shaders/inc/una_pasada). Los materiales normales de Godot se cambian por shaders/mate.
var somb_m: ShaderMaterial
func _una_pasada() -> void:
	if not arena.sun.shadow_enabled or arena.pasto_mat == null or OS.get_environment("DOS_PASADAS") != "": return
	arena.sun.shadow_enabled = false; RenderingServer.global_shader_parameter_set("una_pasada", 1.0)
	var en: Environment = arena.env; var nc := en.fog_light_color.srgb_to_linear() * en.fog_light_energy
	RenderingServer.global_shader_parameter_set("una_niebla", Vector4(nc.r, nc.g, nc.b, en.fog_density if en.fog_enabled else 0.0)); RenderingServer.global_shader_parameter_set("una_niebla_r", Vector4(en.fog_depth_begin, en.fog_depth_end, en.fog_depth_curve, 0))
	somb_m = ShaderMaterial.new(); somb_m.shader = load("res://shaders/sombra_plana.gdshader"); somb_m.render_priority = -1
	var L: Vector3 = arena.sun.global_transform.basis.z.normalized(); somb_m.set_shader_parameter("sol", L)
	# qué tanto oscurece: lo que le queda al pasto sin sol, en pantalla
	var g := arena.pasto_mat; var N := func(k: String, x: float) -> float: var q = g.get_shader_parameter(k); return x if q == null else float(q)
	var C := func(k: String, x: Color) -> Color: var q = g.get_shader_parameter(k); return (x if q == null else Color(q)).srgb_to_linear()
	var A: Color = C.call("amb", Color(.55, .60, .70)); var S: Color = C.call("sol", Color(1.0, .96, .86)); var ak: float = N.call("amb_k", .52); var sk: float = N.call("sol_k", .6); var bk: float = N.call("sombra_k", 0.0)
	var t := Vector3()
	for i in 3:
		var c: float = [.20, .33, .12][i]; var e: float = c * A[i] * ak * (1.0 - bk); var d := Color(c * S[i] * (sk + bk * ak / .75) * L.y, 0, 0).linear_to_srgb().r
		t[i] = e / maxf(e + d, .01)
	somb_m.set_shader_parameter("oscura", clampf(1.0 - (t.x + t.y * 2.0 + t.z) / 4.0 - .20, .40, .72))   # .20 menos: la de antes tenía la orilla suave
	if OS.get_environment("VER") != "": print("FOT sombra ", somb_m.get_shader_parameter("oscura"))

func _pinta_escenario() -> void:   # ya con las porterías puestas
	if somb_m == null: return
	var H := {}
	for g in arena.find_children("*", "GeometryInstance3D", true, false) + nets.find_children("*", "GeometryInstance3D", true, false):
		if g.material_override is BaseMaterial3D: g.material_override = _mate(g.material_override, H); continue
		if g.material_override or not (g is MeshInstance3D or g is MultiMeshInstance3D): continue
		if g is MeshInstance3D and g.mesh:
			for i in g.mesh.get_surface_count(): var m = g.get_active_material(i); if m is BaseMaterial3D and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED: g.set_surface_override_material(i, _mate(m, H))
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh and g.multimesh.mesh.get_surface_count() == 1: var m = g.multimesh.mesh.surface_get_material(0); if m is BaseMaterial3D: g.material_override = _mate(m, H)
	if OS.get_environment("SIN_REPARTE") == "": var t0 := Time.get_ticks_msec(); Reparte.hace(arena); if OS.get_environment("VER") != "": print("FOT reparte ms ", Time.get_ticks_msec() - t0)
	sf = SombraFija.new(); add_child(sf); sf.pinta(arena, arena.sun.global_transform.basis.z.normalized(), nets)
	_ligero()
var sf: SombraFija; var lig: Ligero
func _ligero() -> void:   # v400: del escalón 1 para abajo
	if auto_n < 1 or sf == null or lig: return
	if not sf.listo: await sf.lista
	if lig == null and is_inside_tree(): lig = Ligero.new(); add_child(lig); lig.hace(self)
func _mate(m: BaseMaterial3D, H: Dictionary) -> Material:
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED: return m
	if H.has(m): return H[m]
	var r := ShaderMaterial.new(); r.shader = load("res://shaders/mate.gdshader"); r.render_priority = m.render_priority; r.next_pass = m.next_pass; r.set_shader_parameter("col", m.albedo_color)
	if m.albedo_texture: r.set_shader_parameter("tex", m.albedo_texture)
	if m.emission_enabled: var e := m.emission.srgb_to_linear() * m.emission_energy_multiplier; r.set_shader_parameter("emi", Vector3(e.r, e.g, e.b))
	r.set_shader_parameter("uvs", m.uv1_scale); r.set_shader_parameter("uvo", m.uv1_offset); r.set_shader_parameter("tri", 1.0 if m.uv1_triplanar else 0.0); r.set_shader_parameter("vc", 1.0 if m.vertex_color_use_as_albedo else 0.0)
	r.set_shader_parameter("cara", [1.0, -1.0, 0.0][m.cull_mode]); H[m] = r; return r

# ================== v397: el juego se acomoda al celular ==================
# Mide cuánto tarda cada cuadro y, si el aparato no puede, baja un escalón: primero la nitidez del mundo 3D (los botones y letras no se tocan),
# y el suavizado de orillas, hasta un piso que todavía se ve bien. Nunca sube a media jugada y se acuerda para el siguiente partido. Un celular que puede se queda en 0.
const AUTO := [[1.0, 2, true, true, 2], [.9, 1, true, true, 2], [.8, 1, true, true, 2]]   # nitidez, suavizado, brillo, sombras, público. PISO pedido por el usuario: nunca una versión fea; luz, sombras, brillo y materiales SIEMPRE completos
var auto_n := -1; var auto_l: Array = []; var auto_u := 0; var auto_s := 0.0; var auto_gq := 2
func _auto_ini(gq: int) -> void:
	auto_gq = gq; var D0: Dictionary = Partida.datos().get("auto", {})
	if int(D0.get("v", 0)) == 398: auto_n = int(D0.get("n", 0))
	else:
		var g := RenderingServer.get_video_adapter_name().to_lower(); auto_n = 0   # gráficas modestas conocidas: empiezan abajo para que no arranque a tirones
		for k in ["adreno (tm) 3", "adreno (tm) 4", "adreno (tm) 5", "adreno (tm) 60", "adreno (tm) 61", "mali-t", "mali-4", "mali-g31", "mali-g51", "mali-g52", "mali-g57", "powervr"]:
			if g.contains(k): auto_n = 2
	if OS.get_environment("NIVEL_AUTO") != "": auto_n = int(OS.get_environment("NIVEL_AUTO"))
	auto_n = clampi(maxi(auto_n, 2 - auto_gq), 0, AUTO.size() - 1); _auto_pon()
func _auto_pon() -> void:
	var A: Array = AUTO[auto_n]; var v := get_viewport()
	v.scaling_3d_scale = A[0]; v.msaa_3d = A[1] as Viewport.MSAA
	if not A[2]: arena.env.glow_enabled = false
	if not A[3]: _sin_sombras()
	if gente: gente.detalle(A[4])
	else: Gente.DETALLE = A[4]
	_ligero(); auto_l.clear(); auto_u = 0; auto_s = -1.5   # deja pasar segundo y medio antes de volver a medir
# sin sombras Godot junta la luz del sol de otra forma y todo salía un 20 % más oscuro: se compensa con la exposición
func _sin_sombras() -> void:
	if somb_m:
		if int(Partida.datos().get("aj", {}).get("sombras", 1)) == 0: somb_m.set_shader_parameter("oscura", 0.0)
		return
	if arena.sun.shadow_enabled: arena.sun.shadow_enabled = false; arena.env.tonemap_exposure *= 1.6
func _auto_tick() -> void:
	var a := Time.get_ticks_usec(); var d := (a - auto_u) / 1000.0 if auto_u > 0 else 0.0; auto_u = a
	if d <= 0.0 or d > 1500.0: return
	auto_s += d / 1000.0
	if auto_s < 0.0: return
	auto_l.append(d)
	if auto_s < 1.5 or auto_l.size() < 5: return
	auto_l.sort(); var m: float = auto_l[auto_l.size() / 2]; auto_l.clear(); auto_s = 0.0   # el cuadro de en medio: un tirón suelto no cuenta
	if m < 25.0 or auto_n >= AUTO.size() - 1: return
	auto_n = mini(AUTO.size() - 1, auto_n + (1 if m < 45.0 else 2)); _auto_pon()
	Partida.datos()["auto"] = {"v": 398, "n": auto_n}; Partida.guardar()

var med: Medidor
func _process(dt: float) -> void:
	if med:
		if not med.calc: return
		if not med.fin: med.np += 1
		med.m("")
	_keys()
	sim.step(dt)
	if med: med.m("reglas e IA")
	_sync(dt)
	if med: med.m("titanes")
	_btns_upd()
	if med: med.m("botones")
	# v319: el público sube cuando alguien llega al área rival con el balón
	# v319b: el público suena siempre parejo (sin subidas por jugada)
	_bv0 = Vector3(sim.ball.vx, sim.ball.vy, sim.ball.vz) if not sim.ball.gk else _bv0
	mfx.tick(dt, sim, sim.T, titans); mfx.arc_draw(sim, dt); pv.tick(dt); nets.step(dt); gente.tick(dt); amb.tick(dt)
	if med: med.m("efectos")
	_camera(dt)
	var u = sim.ball.gk if sim.gkManejando(0) else sim.user   # v389: con el balón en las manos el "1" es el portero
	_tiempo_gk()
	ring.visible = u != null and sim.state == "play"
	if not ring.visible: flecha.visible = false; carga.visible = false
	marca.visible = ring.visible
	marca_t += dt
	if u:
		if sim.gkManejando(0): ring.visible = false
		ring.position = Vector3(u.x, .06, u.z)
		var pul := 1.0 + sin(marca_t * 6.0) * .06; ring.scale = Vector3(pul, .05, pul)
		flecha.visible = ring.visible and sim.ball.owner != u and sim.ball.gk != u; flecha.position = Vector3(u.x, .07, u.z); flecha.rotation.y = float(u.face)
		_arco_carga(u)
		var tu: Titan = titans.get(u)
		var alto: float = (Titan.CHAR_H.get(tu.id, 2.4) * Titan.CHAR_SCALE if tu else 2.6) + .75
		marca.position = Vector3(u.x, alto + u.flyY + absf(sin(marca_t * 4.0)) * .18, u.z)
	_flechas_upd()
	hud.text = "%d  %d:%02d  %d" % [sim.score[0], int(sim.time) / 60, int(sim.time) % 60, sim.score[1]]
	_marcador_upd(dt)
	if med and not med.fin: med.m("marcador")
	fps_lbl.text = ("%d c/s" % Engine.get_frames_per_second()) + (" · n%d" % auto_n if auto_n >= 0 else "") + "\nMEDIR"
	if auto_n >= 0: _auto_tick()
	ebar.size.x = 336.0 * sim.energy[0] / 10.0; elbl.text = str(int(sim.energy[0]))
	for i in card_ui.size():
		var k: String = sim.hands[0][i] if i < sim.hands[0].size() else ""
		var c: TextureRect = card_ui[i]
		var lista: bool = k != "" and Sim.CARDS[k].cost <= sim.energy[0]
		c.modulate = Color(1, 1, 1) if lista else Color(.45, .45, .5)
		# v321: cuando la carta se llena da un saltito con destello
		if card_lista.size() <= i: card_lista.append(lista)
		if lista and not card_lista[i]:
			c.pivot_offset = c.size / 2; var tw := create_tween()
			tw.tween_property(c, "scale", Vector2(1.2, 1.2), .1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(c, "self_modulate", Color(1.8, 1.8, 1.5), .1)
			tw.tween_property(c, "scale", Vector2.ONE, .22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(c, "self_modulate", Color.WHITE, .3)
		card_lista[i] = lista
		c.position.y = get_viewport().get_visible_rect().size.y - (124 if i == sel_card else 104)
	for i in range(fxn.size() - 1, -1, -1):
		var f = fxn[i]; f.t += dt
		if f.has("grow"): f.n.scale = Vector3.ONE * (1 + f.t * f.grow)
		if f.has("fade") and f.n is MeshInstance3D: f.n.transparency = clampf(f.t / f.life, 0, 1)
		if f.t >= f.life:
			if is_instance_valid(f.n): f.n.queue_free()
			fxn.remove_at(i)
	if big_t > 0:
		big_t -= dt
		if big_t <= 0: big.visible = false
	for i in range(pops.size() - 1, -1, -1):
		var pp = pops[i]; pp.t += dt; pp.l.position.y -= dt * 40; pp.l.modulate.a = clampf(1.6 - pp.t, 0, 1)
		if pp.t > 1.6: pp.l.queue_free(); pops.remove_at(i)
		else: pp.l.position = cam.unproject_position(pp.w) - pp.l.size / 2 + Vector2(0, -pp.t * 40)

func _sync(dt: float, first := false) -> void:
	if arena: arena.screens_follow(Vector3(sim.ball.x, 0, sim.ball.z))
	var b = sim.ball
	ball_mesh.position = Vector3(b.x, maxf(b.y, BALL_R) - (.16 if b.owner or b.gk == null and b.y <= Sim.BR + .01 else 0.0), b.z)
	if b.owner or b.y <= Sim.BR + .02: ball_mesh.position.y = BALL_R
	# v307: al conducir, el balón se dibuja delante del cuerpo (desde la cámara de arriba el dueño lo tapaba ~15% del tiempo)
	var want := Vector3.ZERO
	if b.owner and not b.owner.gk:
		var fw := Vector3(sin(b.owner.face), 0, cos(b.owner.face)); var al: float = (b.x - b.owner.x) * fw.x + (b.z - b.owner.z) * fw.z
		want = fw * maxf(0.0, .72 - al)
	ball_off = ball_off.lerp(want, minf(1.0, dt * 12.0)); ball_mesh.position += ball_off
	if ball_aura:
		ball_aura.position = ball_mesh.position; ball_aura.visible = not b.gk
		var hh: float = maxf(0.0, ball_mesh.position.y - BALL_R); var kk := clampf(1.0 - hh / 7.0, .4, 1.0)
		ball_somb.position = Vector3(ball_mesh.position.x, .035, ball_mesh.position.z); ball_somb.scale = Vector3.ONE * .62 * kk; ball_somb.transparency = (1.0 - kk) * .7
		ball_somb.visible = not b.owner and not b.gk
	if ball_ver:
		ball_ver.global_transform = ball_mesh.global_transform; ball_ver.visible = false
		var C: Vector3 = cam.global_position; var P: Vector3 = ball_mesh.position; var D := (P - C).normalized(); var Lc := C.distance_to(P)
		for q in sim.players:   # solo se ve la silueta si un cuerpo tapa el balón
			if absf(q.x - P.x) > 3.0 or absf(q.z - P.z) > 3.0: continue
			for h in [.55, 1.05, 1.5]:
				var Q := Vector3(q.x, q.flyY + h, q.z); var tt := (Q - C).dot(D)
				if not b.gk and tt > 0 and tt < Lc - .3 and (C + D * tt).distance_to(Q) < .4: ball_ver.visible = true
	var sp := Sim.hypot(b.vx, b.vz)
	if sp > .1: ball_mesh.basis = Basis(Vector3(b.vz, 0, -b.vx).normalized(), sp / BALL_R * dt) * ball_mesh.basis.orthonormalized()
	# v307: el balón se aplasta al patearlo y se estira al salir
	if sp - ball_sp0 > 7.0: ball_sq_t = .16
	ball_sp0 = sp
	if ball_sq_t > 0:
		ball_sq_t -= dt; var k: float = ball_sq_t / .16; var a: float = sin(k * PI) * .28
		ball_mesh.basis = ball_mesh.basis.orthonormalized().scaled(Vector3(1.0 + a, 1.0 - a, 1.0 + a))
	_ball_fx(dt); pv.tiro_tick(b, dt)
	for p in sim.players:
		var t: Titan = titans[p]
		# vuelo al ser derribado (en la web lo integra el dibujo)
		if (p.flyY > 0 or p.flyVy > 0) and not (p.tumb > 0):
			p.flyVy -= 34 * dt; p.flyY = maxf(0, p.flyY + p.flyVy * dt)
			if p.flyY <= 0: p.flyVy = 0
		var g: GK2 = gk2s.get(p)
		if g:   # v333: portero congelado: se queda en su pose y se vuelve de hielo
			t.hielo_upd(float(p.frozen) > 0, dt)
			if t.congelado:
				t.position = Vector3(p.x + g.off.x + g._px.x, p.flyY, p.z + g.off.z + g._px.y); _sombra_pos(p, t); continue
		if g and g.anim(p, dt):
			t.position = Vector3(p.x + g.off.x + g._px.x, p.flyY, p.z + g.off.z + g._px.y); t.rotation.y = g.face + g.off.y
			_sombra_pos(p, t)
			if g.abz <= 0 and b.gk == p and p.distrib: ball_mesh.position = g.palma_bola(p); ball_ver.position = ball_mesh.position
			if g.abz > 0 and b.gk == p: b.x = g.bola.x; b.y = g.bola.y; b.z = g.bola.z; ball_mesh.position = g.bola; ball_ver.position = g.bola   # v384: el balón va con las manos en el mismo cuadro
			continue
		t.position = Vector3(p.x, p.flyY, p.z)
		_sombra_pos(p, t)
		if float(p.aireLibre) > 0 and p.flyY > .6 and randf() < dt * 10.0: mfx.fb("onda", Vector3(p.x, p.flyY + 1.2, p.z), randf_range(3.0, 4.6), .3, {"ground": true, "tint": Color(.7, 1.0, 1.0)})   # v347: aros de viento al salir del tornado
		if not t.congelado: t.rotation = Loco.orientar(self, p, t, dt)   # v333: congelado no gira
		if not t.congelado: _giros_caricatura(p, t, dt)
		_pose_fx(p, t, dt)
		_anim(p, t)
		t.hielo_upd(float(p.frozen) > 0, dt)
		t.lead = wrapf(float(p.lead) + float(p.face) - t.rotation.y, -PI, PI) if not p.gk and not (p.stun > 0) and p.act == null else 0.0   # v356: la cabeza y los hombros voltean antes que las piernas
		t.step(dt * ((.35 if t.cur.begins_with("c/") else .06) if sim.hitstop > 0 else 1.0))   # v307: el golpe congela también los cuerpos
		# mira al balón: sin balón y sin estar haciendo una acción (en gráficos bajos se apaga)
		var libre: bool = b.owner != p and p.windK == null and p.remK == null and not (p.kickT > 0) and p.act == null and not (p.stun > 0) and not (p.flyY > 0) and not (p.slip > 0) and not (p.spinT > 0) and not (p.react is String) and T >= t.lock_until
		if mira_on: t.mirar(dt, Vector3(b.x, maxf(b.y, .35), b.z), libre and Sim.hypot(b.x - p.x, b.z - p.z) < 26.0)
		t.brazo(dt, false)   # v308: ya no levanta el brazo para pedir el balón
		# _pisadas(p, t)   # v313b: polvo de pisadas quitado (pedido)
		audio.arrastre(p, t.global_position, Sim.hypot(p.vx, p.vz) if p.act == "slide" or (p.tumb > 0 and p._tuF == 1) else 0.0)

# ---------- v313: golpecito de tierra en cada pisada ----------
# Cada titán tiene 2 emisores chiquitos (uno por pie). Al apoyar un pie corriendo, sale una nube de partículas.
var _pis := {}
var calidad := 2
var _pis_mat: StandardMaterial3D
func _polvo_col() -> Color:
	match arena_name:
		"tundra": return Color(.95, .97, 1.0, .8)
		"desierto": return Color(.93, .8, .58, .8)
		"playa": return Color(.95, .88, .7, .8)
		"volcan": return Color(.86, .76, .6, .9)
	return Color(.9, .85, .7, .88)
func _pis_emisor() -> CPUParticles3D:
	if _pis_mat == null:
		_pis_mat = StandardMaterial3D.new(); _pis_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _pis_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pis_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; _pis_mat.vertex_color_use_as_albedo = true
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(.5, 0); gt.width = 32; gt.height = 32
		_pis_mat.albedo_texture = gt
	var e := CPUParticles3D.new(); e.emitting = false; e.one_shot = true; e.amount = 8; e.explosiveness = 1.0; e.lifetime = .55
	var q := QuadMesh.new(); q.size = Vector2(.75, .75); q.material = _pis_mat; e.mesh = q
	e.direction = Vector3(0, 1, 0); e.spread = 75.0; e.initial_velocity_min = .9; e.initial_velocity_max = 2.1; e.gravity = Vector3(0, -2.5, 0)
	e.damping_min = 2.0; e.damping_max = 3.5; e.scale_amount_min = .7; e.scale_amount_max = 1.3
	var sc := Curve.new(); sc.add_point(Vector2(0, .5)); sc.add_point(Vector2(.3, 1.0)); sc.add_point(Vector2(1, 1.25)); e.scale_amount_curve = sc
	var cr := Gradient.new(); var c := _polvo_col(); cr.set_color(0, c); cr.set_color(1, Color(c.r, c.g, c.b, 0)); e.color_ramp = cr
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; e.emission_sphere_radius = .15
	add_child(e); return e
func _pisadas(p, t: Titan) -> void:
	if calidad < 1 or p.flyY > .05 or p.gk: return
	var sp: float = Sim.hypot(p.vx, p.vz)
	if not _pis.has(t):
		_pis[t] = {"e": [_pis_emisor(), _pis_emisor()], "b": [t.skel.find_bone("LeftFoot"), t.skel.find_bone("RightFoot")], "abajo": [true, true], "ymin": 9.0}
	var d: Dictionary = _pis[t]
	for i in 2:
		var bi: int = d.b[i]
		if bi < 0: continue
		var wp: Vector3 = t.skel.global_transform * t.skel.get_bone_global_pose(bi).origin
		var h: float = wp.y - t.global_position.y
		d.ymin = minf(d.ymin, h) if h > -1 else d.ymin
		var abajo: bool = h < d.ymin + .14
		if OS.get_environment("DBG_PIS") != "" and Engine.get_process_frames() % 30 == 0 and i == 0: print("PIE ", t.id, " h ", snappedf(h, .01), " ymin ", snappedf(d.ymin, .01), " sp ", snappedf(sp, .1))
		if abajo and not d.abajo[i] and sp > 3.2:
			var e: CPUParticles3D = d.e[i]; e.global_position = Vector3(wp.x, t.global_position.y + .08, wp.z)
			e.amount = 10 if sp > 6.0 else 7; e.restart(); e.emitting = true
			if OS.get_environment("DBG_PIS") != "": print("PISADA ", t.id, " h ", h, " ymin ", d.ymin, " sp ", sp)
		if abajo: d.abajo[i] = true
		elif h > d.ymin + .22: d.abajo[i] = false

# girando en el tornado y electrocutado (fxPose de la web)
func _pose_fx(p, t: Titan, dt: float) -> void:
	if p.spinT > 0:
		p.spinT -= dt; t.set_meta("spin", float(t.get_meta("spin", 0.0)) + dt * 20)
		t.rotation.y += t.get_meta("spin")
	elif t.has_meta("spin"): t.remove_meta("spin")
	if p.elecT > 0:
		p.elecT -= dt; var on := sin(T * 55 + int(p.idx)) > 0
		_titan_flash(t, Vector3(.55, .95, 1.1) if on else Vector3(.05, .25, .35))
		if randf() < .07: mfx.fb("chispas", Vector3(p.x, 1.2, p.z), 1.6, .3)
		if p.elecT <= 0: _titan_flash(t, Vector3.ZERO)
func _titan_flash(t: Titan, v: Vector3) -> void:
	for m in t.mats: m.set_shader_parameter("flash", v)
func zap_player(p) -> void: arena.muro_golpe(Vector3(p.x, 1.0, p.z))

# ---- derrape, pasto y humo (Loco) ----
func derrape(p, t: Titan, yaw: float) -> void:
	if t.has_anim("brake") and T >= t.lock_until:
		var mt: Dictionary = t.meta("brake"); var k: float = mt.get("key", .35)
		t.goA("brake", {"from": maxf(0, k - .2), "ts": 1.9, "lock": .3, "fade": .07, "restart": true}, T)
	pv.caida_pasto(p.x + sin(yaw) * .5, p.z + cos(yaw) * .5, Vector3(sin(yaw), 0, cos(yaw)), .5)
	if randf() < .5: audio.sfx("slide")
func pasto(p) -> void:
	var a := randf() * TAU; pv.caida_pasto(p.x + cos(a) * .3, p.z + sin(a) * .3, Vector3.ZERO, 0.0)
func barrida(p, inicio: bool) -> void:
	if inicio:
		pv.caida_pasto(p.x, p.z, Vector3(sin(p.face), 0, cos(p.face)), .8)
		for i in 4: pasto(p)
	else:
		if randf() < .5: pv.caida_pasto(p.x, p.z, Vector3(sin(p.face), 0, cos(p.face)), .1)
		if randf() < .6: pasto(p)
func humo(p, vx: float, vz: float) -> void:
	return   # v322: sin estela de humo de color detrás de los jugadores (pedido)
	var l := maxf(.01, sqrt(vx * vx + vz * vz))
	mfx.fb("humo", Vector3(p.x - vx / l * .7 + randf_range(-.2, .2), .7 + randf() * .4, p.z - vz / l * .7 + randf_range(-.2, .2)), 1.0 + randf() * .45, .45, {"tint": Color(mfx._tc(p.team).lightened(.2), .8)})

# ================== ANIMACIONES (libEvents + libLoco de index.html) ==================
const HAPPY := ["saltos", "avion", "rodillas", "puno"]
const SHOWMAN := {"zurdito": 0, "expreso": 1, "rey": 1, "coletazo": 1, "malabares": 1, "turbo": 1}
const BIGARMS := {"gigante": 1, "muralla": 1, "coletazo": 1, "toro": 1, "sangre": 1}
const KFOOT := {"zurdito": "l"}
const REMK := {"primera": 1, "volea": 1, "tijera": 1, "cabezazo": 1, "chilena": 1}
const LOCO := ["trot", "jog", "sprint", "turbo_run"]
# animaciones de pie que se sueltan si el jugador ya corre (segundos mínimos que deben verse)
const SUELTA := {"brake": .18, "pass_r": .3, "pass_l": .3, "receive": .12, "sad1": 0.0, "sad2": 0.0, "disappointed": 0.0, "fistpump": .2, "cheer": .2, "penalty": .3, "shoot_run": .35, "idle": 0.0, "idle_ball": 0.0}
# v307: corrección de zancada medida en partido (el pie de apoyo debe ir hacia atrás a la misma velocidad que avanza el cuerpo)
const PASO := {"atl jog": 1.22, "gra jog": 1.22, "med jog": 1.15, "peq jog": 1.34, "peq trot": 1.03, "atl sprint": 1.37, "gra sprint": 1.38, "med sprint": 1.12, "peq sprint": 1.22}
const REMATE := 0.65   # v318: velocidad del remate después del golpe (más lento = se lee mejor)
const DIRS := ["jog_back", "run_back", "strafe_l", "strafe_r", "back_diag_l", "back_diag_r"]
var T := 0.0
func pick(a: Array): return a[randi() % a.size()]
# v397: la regla de "ya va corriendo" cortaba las patadas: el súper tiro empezaba tan adelantado que se soltaba a los dos cuadros (1 de 17 se veía) y al pase le quitaba el remate.
# Una patada se respeta hasta el golpe y un poco después, medido desde el golpe y no desde donde empezó el clip
const REMATA := {"pass_r": .26, "pass_l": .26, "shoot_run": .36, "chip": .34, "shoot_power": .48, "penalty": .52}
func _pateando(p, t: Titan) -> bool:
	var c := String(t.cur).trim_suffix("_L")
	if not REMATA.has(c) or p.stun > 0: return false
	if p.windK or p.remK: return true
	return t._post_key >= 0.0 and t.ap.current_animation_position < t._post_key + float(REMATA[c])
func _anim(p, t: Titan) -> void:
	T = sim.T
	_events(p, t)
	var spd: float = Sim.hypot(p.vx, p.vz)
	if T < t.lock_until and not p.gk and spd > 2.2 and not _pateando(p, t) and SUELTA.has(t.cur) and t.ap.current_animation_position / maxf(t.ap.speed_scale, .01) > SUELTA[t.cur]:
		t.lock_until = T; t.cur = ""   # v307: ya va corriendo: no seguir en una pose de estar parado (se veía deslizándose tieso)
	_maniobra(p, t, spd)
	if T >= t.lock_until: _loco(p, t, spd)
# v356: arrancar, frenar, cortar y dar media vuelta. La simulación dice cuál y cuándo; aquí se escoge el lado y se empata con la carrera
func _maniobra(p, t: Titan, sp: float) -> void:
	if p.gk or not t.tiene_movs(): return
	var en: bool = t.cur.begins_with("c/m_")
	if p.mov:
		if p._moE != p.movN:
			p._moE = p.movN; p._arE = p.arrN; var k: String = p.mov.k; var esp: bool = float(p.mov.e) < 0.0 if k != "frena" else t.pie_delante() == 0
			var cl := t.clip_caida("m_" + k, esp); var ts: float = t.ap.get_animation(cl).length / (float(p.mov.dur) + .07)   # v391: +.07: la maniobra no alcanza a quedarse quieta antes de seguir corriendo
			t.goA(cl, {"from": 0.0, "ts": ts, "lock": float(p.mov.dur), "fade": .06, "restart": true}, T); t.lead = 0.0
			if k != "corte" and float(p.mov.s0) > 5.5:
				var g := t.global_position; pv.caida_pasto(g.x + sin(p.mov.d0) * .6, g.z + cos(p.mov.d0) * .6, Vector3(sin(p.mov.d0), 0, cos(p.mov.d0)), .25 if k == "vuelta" else .15)
				if randf() < .5: audio.sfx("slide")
		return
	var libre: bool = not (p.stun > 0) and p.act == null and not (p.kickT > 0) and p.windK == null and p.remK == null and not (p.regT > 0) and not (p.slip > 0) and not (p.elecT > 0)
	if en and t.cur.begins_with("c/m_arranca"):
		if not libre or sp < .3 and t.ap.current_animation_position > .15: t.lock_until = T
	elif en: t.lock_until = T   # se arrepintió o terminó: sale corriendo
	if p._arE != p.arrN:
		p._arE = p.arrN
		if libre and not _pateando(p, t) and (T >= t.lock_until or SUELTA.has(t.cur)) and sp < 4.0:
			var ca := t.clip_caida("m_arranca", t.pie_delante() == 1); t.goA(ca, {"from": .03, "ts": 1.0, "lock": t.ap.get_animation(ca).length - .05, "fade": .09, "restart": true}, T)
func ev(t: Titan, n: String, o: Dictionary) -> void:
	o["restart"] = true; t.goA(n, o, T)
# v348: la caída de una embestida, por tiempos: vuela rasante, pega el pecho, se arrastra, caen las piernas, queda rendido y se levanta
func _tumbo(p, t: Titan) -> void:
	var gp := t.global_position; var ps: float = _peso_en(gp); var grande: bool = Titan.group_of(t.id) in ["gra", "atl"]; var q := String(p.tumQ)
	var cl: String = "%s%d" % [q, int(p.tumV) + 1]; var esp: bool = p.tumM == 1; var suave: bool = q in ["senton", "rodillas", "resbalon"]; var duro: float = float({"bomba": 1.5, "bombae": 1.5, "trapo": 1.5, "puno": 1.5, "alto": 1.8, "altoe": 1.8, "aplasta": 1.7, "rebote": 1.2, "rebotee": 1.2}.get(q, 1.0))
	if p._tuE != p.tumN:
		p._tuE = p.tumN; p._tuF = 0; p._tu2 = 0; p._flyE = 0; p._trE = 0
		ev(t, t.clip_caida(cl, esp), {"from": .0, "ts": 1.0, "lock": 9.0, "fade": .07 if q.begins_with("muro") else .06}); return
	if p._tuF == 0 and p.tumT >= float(p.tumC.ta):   # el cuerpo al piso
		p._tuF = 1; audio.caida(gp, ps, .8 if suave else 1.4); sim.shakeAmt = maxf(sim.shakeAmt, (.12 if suave else .26) * ps * duro); pv.tumbo(p, ps * (.6 if suave else 1.0) * duro)
	if p._tu2 == 0 and p.tumC.has("ta2") and p.tumT >= float(p.tumC.ta2):   # v354: segundo azote del rebote
		p._tu2 = 1; audio.caida(gp, ps, 1.1); sim.shakeAmt = maxf(sim.shakeAmt, .2 * ps); pv.tumbo(p, ps * .9)
	if p._tuF == 1 and p.tumT >= float(p.tumC.tp) and not suave:   # la última pierna azota
		p._tuF = 2; audio.caida(gp, ps * .8, .7 if grande else .35); pv.tumbo_piernas(p, ps)
		if grande: sim.shakeAmt = maxf(sim.shakeAmt, .12 * ps)
	if p.tumL > 0 and p._tuF < 3:   # la levantada empieza justo en la pose en que quedó
		p._tuF = 3; ev(t, t.clip_caida(cl + "_l", esp), {"from": .0, "ts": Sim.TUM_LEV, "lock": 9.0, "fade": 0.0})
	t.respira = p._tuF == 2
	t.lock_until = T + .05
func estampa(x, z, nx, nz) -> void:   # un titán se estampó en el muro
	var P := Vector3(x, 1.4, z); arena.muro_golpe(P); pv.estalla(P - Vector3(nx, 0, nz) * .4, -Vector3(nx, 0, nz), 2)
func _side(p, dz: float, dx := 0.0) -> String:
	return "r" if -cos(p.face) * dx + sin(p.face) * dz > 0 else "l"
func _hit_side(p) -> String:
	var dx: float = p.vx; var dz: float = p.vz
	if absf(dx) + absf(dz) < 1e-3: return pick(["hitp_frente", "hitp_atras", "hitp_der", "hitp_izq"])
	var f := (dx * sin(p.face) + dz * cos(p.face)); var l := -cos(p.face) * dx + sin(p.face) * dz
	if absf(f) > absf(l): return "hitp_atras" if f > 0 else "hitp_frente"
	return "hitp_izq" if l > 0 else "hitp_der"
func _events(p, t: Titan) -> void:
	var b = sim.ball; var M := func(n): return t.meta(n)
	if p.tumb > 0 and t.has_anim("c/embiste"): _tumbo(p, t); return
	if (p.flyVy > 0 or p.flyY > .05) and not p._flyE: p._flyE = 1; ev(t, "fly_back", {"from": .25, "ts": 1.25, "lock": 1.1, "fade": .08}); t.rebote_armar(); return
	# v343: cae pesado: azota, se queda tendido un momento y luego se levanta
	if p._flyE == 1 and not (p.flyY > .02) and not (p.flyVy > 0):
		p._flyE = 2; p._tendT = T; p._tend = 0.0; var gp := t.global_position; p.vx *= .5; p.vz *= .5; t.ap.speed_scale = 2.2; t.lock_until = T + .8
		audio.caida(gp, _peso_en(gp), 1.4); t.aterriza(1.5); pv.nube_tierra(gp + Vector3(0, .35, 0), 4.6, .8); pv.terrones(gp.x, gp.z, .5, 5, 4.0, 2.5)
		sim.shakeAmt = maxf(sim.shakeAmt, .22 * _peso_en(gp)); return
	if p._flyE == 2:
		if t.tendido() and not p._tend: p._tend = T
		if (p._tend and T - float(p._tend) > .28) or T - float(p._tendT) > .75: p._flyE = 0; ev(t, "getup", {"from": .25, "ts": 2.3, "lock": .85, "fade": .12})
		return
	if p.tropT > 0 and not p._trE: p._trE = 1; ev(t, "stumble", {"from": .1, "ts": 1.9, "lock": .38, "fade": .07}); return
	if not (p.tropT > 0): p._trE = 0
	if p.regT > 0 and p._rgE != p.regCD0:
		p._rgE = p.regCD0
		var na: String = "turn180" if p.regK == "jalar" else ("strafe_" + _side(p, p.regDir.z, p.regDir.x) if p.regK == "corte" else "")
		if na != "" and t.has_anim(na): ev(t, na, {"from": .1, "ts": 1.9, "lock": .24, "fade": .06}); return
	if p._arc and t.has_anim("penalty"):
		var an := "penalty_L" if KFOOT.get(p.card.id, "") == "l" and t.has_anim("penalty_L") else "penalty"
		if t.cur != an or not p._arcE: p._arcE = 1; ev(t, an, {"from": .74, "ts": .02, "lock": .3, "fade": .1})
		else: t.lock_until = T + .2
		return
	if not p._arc: p._arcE = 0
	if p.elecT > 0:
		p._stE = 1   # v308: el aturdido del rayo no termina en caída
		if t.cur != "electro": t.goA("electro", {"fade": .08, "lock": .2}, T)
		else: t.lock_until = T + .1
		return
	if p.slip > 0 and not p._slipE:
		p._slipE = 1; p._slipT = T; var n := "trip" if randf() < .5 else "stumble"; p._fallF = 1 if n == "trip" else 0
		if n == "trip": audio.caida(t.global_position, _peso_en(t.global_position), .8); t.aterriza(.6); pv.caida_pasto(t.global_position.x, t.global_position.z, Vector3.ZERO, .8)
		ev(t, n, {"ts": 1.3, "lock": 1.0, "fade": .08}); return
	if p.slip > 0 and p._fallF == 1 and T - p._slipT > 1.1 and t.has_anim("fallen"): p._fallF = 2; ev(t, "fallen", {"fade": .2, "lock": .3})
	if not (p.slip > 0) and p._slipE:
		p._slipE = 0
		if p._fallF and t.has_anim("standup"): p._fallF = 0; ev(t, "standup", {"from": .25, "ts": 1.7, "lock": .7, "fade": .15}); return
		p._fallF = 0
	if p.spinT > 0:
		if t.cur != "dizzy": t.goA("dizzy", {"fade": .1}, T)
		t.lock_until = T + .1; return
	if p.stun > 0 and not p._stE and not p.gk and t.has_anim("hitp_frente"):
		p._stE = 1; var n2 := _hit_side(p); ev(t, n2, {"from": 0.0, "ts": 1.0, "lock": clampf(float(p.stun) + .3, .45, maxf(1.2, M.call(n2).get("stand", 1.8))), "fade": .06}); t.rebote_armar(); return
	if not (p.stun > 0) and p._stE: p._stE = 0
	# gol: festejo o lamento
	if p.react and not p._reE:
		p._reE = 1; var happy: bool = p.react in HAPPY; var cid: String = p.card.id
		var n3: String
		if p.gk: n3 = "victory1" if happy else "sad1"
		elif happy: n3 = pick(["dance", "hiphop", "silly"]) if SHOWMAN.has(cid) and randf() < .6 else pick(["victory2", "fistpump", "victory1"] if BIGARMS.has(cid) else ["victory1", "victory2", "cheer", "cheer2", "fistpump"])
		else: n3 = pick(["sad1", "sad2", "disappointed", "angry"])
		ev(t, n3, {"fade": .25, "lock": 3.0}); return
	if not p.react: p._reE = 0
	if p.gk: _gk_events(p, t, M); return
	# jugadores de campo
	if p.act == "slide" and not p._slE:
		p._slE = 1; var n4: String = pick(["tackle1", "tackle2", "tackle3"] if t.has_anim("tackle3") else ["tackle1", "tackle2"]); var k: float = M.call(n4).get("key", .6)
		ev(t, n4, {"from": maxf(0, k - .35), "ts": 1.5, "lock": .6, "fade": .05, "key": k, "post": .75}); return
	if p.act != "slide" and p._slE:
		p._slE = 0
		if p.recover > 0 and t.has_anim("getup"):   # v307: se levanta de la barrida y ya sale corriendo
			var gr: float = p.recover; ev(t, "getup", {"from": 1.35, "ts": clampf(2.0 / maxf(gr, .25), 2.2, 4.2), "lock": gr, "fade": .12}); return
	if p.act == "body" and not p._bdE and t.has_anim("c/embiste"): p._bdE = 1; ev(t, "c/embiste", {"from": .0, "ts": 1.2, "lock": .52, "fade": .05}); return
	if p.act == "body" and not p._bdE: p._bdE = 1; ev(t, "tackle2", {"from": .2, "ts": 1.8, "lock": .4, "fade": .05}); return
	if p.act != "body": p._bdE = 0
	if not b.owner and not b.gk and Sim.hypot(b.x - p.x, b.z - p.z) < 3: p._rcvY = b.y
	var WK = p.windK if p.windK else p.remK
	if WK and REMK.has(WK.kind) and (not is_same(p._wK, WK) or p._wKk != WK.kind):
		p._wK = WK; p._wKk = WK.kind; p._wKT = T; var rem := maxf(.05, WK.dur - WK.t); var Lf: bool = WK.foot == "l"; var run: bool = Sim.hypot(p.vx, p.vz) > 3.2
		var n5: String = {"primera": "shoot_run", "tijera": "r_tijera", "cabezazo": "r_cabezazo", "chilena": "bicycle"}.get(WK.kind, "r_volea_corr" if run and t.has_anim("r_volea_corr") else "r_volea")
		if not t.has_anim(n5): n5 = "header" if WK.kind in ["cabezazo", "chilena"] else "shoot_run"
		if Lf and t.has_anim(n5 + "_L"): n5 += "_L"
		var mt: Dictionary = M.call(n5); var hT: float = mt.get("hitT", mt.get("key", .5)) if mt.get("hitT") != null else mt.get("key", .5)
		var ts := clampf(hT / rem, .75, 1.7); var from := maxf(0, hT - rem * ts)
		if from == 0: ts = hT / rem
		ev(t, n5, {"from": from, "ts": ts, "lock": rem + minf(.95, (mt.get("dur", hT + .5) - hT) / ts * .7 / REMATE), "fade": .1, "key": hT, "post": REMATE}); return
	if WK and not REMK.has(WK.kind) and not is_same(p._wK, WK):
		p._wK = WK; p._wKT = T; var rem2 := maxf(.04, WK.dur - WK.t); var Lf2: bool = WK.foot == "l"
		var n6 := ("pass_l" if Lf2 else "pass_r") if WK.kind == "pase" else ("chip" if WK.kind == "centro" else (("penalty" if t.has_anim("penalty") else "shoot_power") if WK.kind == "super" else "shoot_run"))
		if Lf2 and n6 in Titan.KICK_L and t.has_anim(n6 + "_L"): n6 += "_L"
		if not t.has_anim(n6): n6 = "shoot_run"
		var mt2: Dictionary = M.call(n6); var hT2: float = mt2.get("hitT") if mt2.get("hitT") != null else mt2.get("key", .5)
		var ts2 := clampf(hT2 / rem2, .85, 1.9); var from2 := maxf(0, hT2 - rem2 * ts2)
		if from2 == 0: ts2 = hT2 / rem2
		ev(t, n6, {"from": from2, "ts": ts2, "lock": rem2 + minf(.62, (mt2.get("dur", hT2 + .5) - hT2) / ts2 * .6 / REMATE), "fade": .06, "key": hT2, "post": REMATE}); return
	if p.kickT > 0 and not p._kE and p._wKT and T - p._wKT < 2.1: p._kE = 1
	if p.kickT > 0 and not p._kE:
		p._kE = 1; var high: bool = b.y > 1.4; var pw: float = p.kickPow if p.kickPow else 1.0; var n7 := "shoot_run"; var ts3 := 1.5; var lock := .45
		if high: n7 = "bicycle" if b.y > 2.15 else "header"
		elif pw < .6 and t.has_anim("pass_r"): n7 = "pass_r"; ts3 = 1.45; lock = .3
		else: n7 = "shoot_run" if pw >= 1 or pw <= .6 else "chip"
		var k2: float = M.call(n7).get("key", .5); var air := n7 == "header" or n7 == "bicycle"; var W := 0.0 if air else (.09 if n7.begins_with("pass") else .13)
		ev(t, n7, {"from": maxf(0, k2 - (.1 if air else W + .02) * ts3), "ts": ts3, "lock": (1.1 if n7 == "bicycle" else (lock + W) / REMATE), "fade": .04, "key": k2, "post": REMATE}); return
	if not (p.kickT > 0): p._kE = 0
	var spd := Sim.hypot(p.vx, p.vz)
	if spd > 3.2: p._fastT = T
	if b.owner == p and not p._ownE:
		p._ownE = 1; var y: float = p._rcvY / (t.CHAR_H.get(t.id, 2.4) / 2.4); p._rcvY = 0
		if y > 1.35 and t.has_anim("chest"): ev(t, "chest", {"from": M.call("chest").get("key", 2.2) - .25, "ts": 1.6, "lock": .45, "fade": .08})
		elif y > .6 and t.has_anim("knee_r"):
			var nk := "knee_l" if randf() < .5 else "knee_r"; ev(t, nk, {"from": maxf(0, M.call(nk).get("key", .4) - .2), "ts": 1.4, "lock": .35, "fade": .08})
		elif spd < 2.5: ev(t, "receive", {"from": .35, "ts": 1.4, "lock": .35, "fade": .1})
	if b.owner != p: p._ownE = 0
func _gk_events(p, t: Titan, M: Callable) -> void:
	var b = sim.ball
	if p.dive > 0 and not p._dvE:
		p._dvE = 1; var sd := _side(p, p.diveDir if p.diveDir else 1.0); var h: float = p.diveH if p.diveH else 1.0
		var n := ("gk_dive_low_" if h < .6 and t.has_anim("gk_dive_low_" + sd) else ("gk_dive_high_" if h > 1.3 and t.has_anim("gk_dive_high_" + sd) else "gk_dive_")) + sd
		var mt: Dictionary = M.call(n); var take: float = mt.get("key", .3); var arr := maxf(.05, p.diveArrive if p.diveArrive else .08); p.diveArrive = 0
		var from := maxf(0, take - arr); var ts := clampf((take - from) / arr, .5, 2.6)
		ev(t, n, {"from": from, "ts": ts, "lock": maxf(1.1, arr + .6), "fade": .05}); return
	if not (p.dive > 0): p._dvE = 0
	if p.smother > 0 and not p._smE:
		p._smE = 1; var n2: String = "gk_block_" + _side(p, p.smDir if p.smDir else 1.0); ev(t, n2, {"from": maxf(0, M.call(n2).get("key", 1.0) - .45), "ts": 1.5, "lock": 1.0, "fade": .05}); return
	if not (p.smother > 0): p._smE = 0
	var clip := func(y: float) -> String:
		if y > 2.05 and t.has_anim("gk_catch_jump"): return "gk_catch_jump"
		if y > 1.65: return "gk_catch_high"
		if y > 1.05 and t.has_anim("gk_catch_chest"): return "gk_catch_chest"
		if y > .4 and t.has_anim("gk_catch_belly"): return "gk_catch_belly"
		return "gk_scoop"
	var play_catch := func(n: String, lead: float):
		var k: float = M.call(n).get("key", .6); var ts: float = maxf(.45, k / maxf(.05, lead)) if lead * 1.25 > k else 1.25
		ev(t, n, {"from": maxf(0, k - maxf(.06, lead) * ts), "ts": ts, "lock": maxf(.5, lead + .35), "fade": .06})
	if p.prepT > 0 and not p._prE:
		p._prE = 1; p._hiE = 1; p._blE = 1
		var slap = null
		if p.prepSlap: slap = "gk_slap_high" if (p.prepY if p.prepY else 1.0) > 1.55 and t.has_anim("gk_slap_high") else ("gk_block_" + _side(p, p.prepZ if p.prepZ else 1.0) if t.has_anim("gk_block_l") else null)
		play_catch.call(slap if slap else clip.call(p.prepY if p.prepY else 1.0), p.prepT); return
	if p._prE and not (p.prepT > 0) and not (p.highT > 0) and not (p.blockT > 0) and not p.alert: p._prE = 0
	if p.highT > 0 and not p._hiE: p._hiE = 1; play_catch.call(clip.call(maxf(1.7, p.diveH if p.diveH else (p.catchY if p.catchY else 1.8))), .12); return
	if not (p.highT > 0) and not p._prE: p._hiE = 0
	if p.blockT > 0 and not p._blE: p._blE = 1; play_catch.call(clip.call(p.catchY if p.catchY else 1.0), .08); return
	if not (p.blockT > 0) and not p._prE: p._blE = 0
	if p.saveT > 0 and p.saveKind == "fallo" and not (p.dive > 0) and not p._miE and or0(p.saveY) > 1.6 and t.has_anim("gk_miss"):
		p._miE = 1; ev(t, "gk_miss", {"from": maxf(0, M.call("gk_miss").get("key", .6) - .15), "ts": 1.3, "lock": 1.0, "fade": .06}); return
	if not (p.saveT > 0): p._miE = 0
	if p.distrib and not p._diE:
		p._diE = 1; var ty: String = p.distrib.type; var n3 := "gk_throw" if ty == "mano" else ("gk_roll" if ty == "corto" else "gk_dropkick"); var rel := .38 if ty == "mano" else (.75 if ty == "corto" else .32)
		var k3: float = M.call(n3).get("key", 1.3); ev(t, n3, {"from": maxf(0, k3 - rel * 1.6), "ts": 1.6, "lock": rel + .5, "fade": .08}); return
	if not p.distrib: p._diE = 0
func or0(v): return v if v else 0
func _loco(p, t: Titan, sp: float) -> void:
	var b = sim.ball; var n := ""; var ts := 1.0
	if p.gk:
		if b.gk == p and not p.distrib:
			if t.cur != "gk_hold": t.goA("gk_throw", {"from": .33, "ts": .0001, "fade": .28}, T); t.cur = "gk_hold"
			return
		elif p.backT > 0 and sp > .8 and t.has_anim("gk_backpedal"): n = "gk_backpedal"; ts = clampf(sp / 3.2, .7, 1.5)
		elif p.setPos:
			var lat: float = -cos(p.face) * p.vx + sin(p.face) * p.vz
			n = ("gk_step_r" if lat > 0 else "gk_step_l") if absf(lat) > .9 else "gk_idle_low"; ts = 1.0 if n == "gk_idle_low" else clampf(absf(lat) / 3, .7, 1.5)
		else: n = "sprint" if sp > 4.5 else ("jog" if sp > 1.2 else "gk_idle")
	elif sp < 2.2 and Loco.marcando(p) and t.has_anim("ready"): n = "ready"   # v307: agachado, piernas abiertas, esperando al rival
	elif sp < (.45 if t.cur in LOCO or t.cur in DIRS else .9): n = "idle_ball" if b.owner == p and t.has_anim("idle_ball") else "idle"
	elif Loco.anim_dir(p) != "" and t.has_anim(Loco.anim_dir(p)):
		n = Loco.anim_dir(p); ts = clampf(sp / 5.0, .8, 1.6)
		if n == "jog_back" and t.prop.has("run_back"):   # v391: trote o carrera de reversa, según lo rápido que va (con holgura para que no brinque de una a otra)
			if sp > (3.0 if t.cur == "run_back" else 4.2): n = "run_back"
			ts = clampf(sp / float(t.ap.get_animation(n).get_meta("v")), .72, 1.3)
	else:
		var r: float = sp / (Sim.RUN * (p.spdMul if p.spdMul else 1.0))
		# v358: el que arranca a correr sostiene la carrera (antes cambiaba de marcha cada 0.4 s y se veía nervioso)
		var va: bool = sim.user != p and p._r is Dictionary and float(p._r.get("spd", 0.0)) > 6.2   # v390: si ya decidió correr entra directo a la carrera y no la suelta por aflojar en una curva
		if t.corre:
			t.corre = r > .54 or (r > .34 and (va or T - t.corre_t < .60))
			if not t.corre: t.corre_t = T
		elif (r > .78 or (va and r > .46)) and (T - t.corre_t > .40 or r > .88): t.corre = true; t.corre_t = T
		n = "sprint" if t.corre else ("trot" if r < (.66 if t.cur == "trot" else .52) and Titan.group_of(t.id) == "peq" else "jog")
	if sp < .7: t.corre = false
	if not t.has_anim(n): n = "idle"
	var nat := func(k: String) -> float:
		var mt: Dictionary = t.meta(k)
		if not mt.has("dur") or not mt.has("root"): return 3.4 if k == "jog" else 7.6
		var hh: float = t.hips_rest.y * t.model.scale.y / 1.0
		return maxf(.5, Sim.hypot(mt.root[0], mt.root[1]) / mt.dur * hh)
	if n in LOCO: ts = clampf(sp / nat.call(n) * (1.0 if t.meta(n).has("uth") else float(PASO.get(Titan.group_of(t.id) + " " + n, 1.0))), .6, 1.4)   # v312: tope 1.4 (antes 2.4): piernas menos aceleradas   # v307: pie plantado (medido)
	if n in LOCO and not t.prop.has(n): ts = t.ritmo(n, sp)   # v362
	var from := -1.0; var fade := .14
	if n in DIRS or t.cur in DIRS: fade = .2
	if n in ["jog_back", "run_back"] and t.cur in ["jog_back", "run_back"] and t.cur != n and t.prop.has(n): from = fmod(t.ap.current_animation_position / maxf(t.ap.current_animation_length, .01), 1.0) * t.ap.get_animation(n).length; fade = .24   # sigue en el mismo paso
	if n in LOCO and t.cur in LOCO and t.cur != n:
		var pl: float = t.ap.current_animation_length; from = fmod(t.ap.current_animation_position, pl) / pl * t.ap.get_animation(n).length; fade = .22
	if t.cur.begins_with("c/m_") and n in LOCO: from = t.fase_como(n); fade = .12   # v356: entra a la carrera en el paso en que quedó
	if t.cur != n:
		var o := {"fade": .25 if n == "idle" else fade}
		if from >= 0: o["from"] = from
		t.goA(n, o, T)
	if n in LOCO: ts *= t.cadencia()
	t.ap.speed_scale = ts

var lead_x := 0.0
var area_k := 0.0   # v335: cuánto se va la cámara hacia la portería que está en juego
var cam_vx := 0.0
const CAM_VMAX := 20.0; const CAM_ACC := 70.0
func _camera(dt: float) -> void:
	var b = sim.ball
	var bvx := clampf(b.vx, -30, 30); var bx: float = b.x + bvx * .3; var bz: float = b.z + clampf(b.vz, -14, 14) * .12
	if b.owner:   # v291: se adelanta hacia donde va el que lleva el balón
		lead_x += (clampf(b.owner.vx, -10, 10) * .45 - lead_x) * minf(1, dt * 2.0)
	else: lead_x += (0.0 - lead_x) * minf(1, dt * 1.5)
	bx += lead_x
	# v335: con tiro o con el balón cerca de una portería, la cámara se corre hacia ella para que se vea completa; llega rápido y regresa lento
	var lado := 1.0 if b.x >= 0 else -1.0; var tiro: bool = b.owner == null and absf(b.vx) > 14.0
	if tiro: lado = signf(b.vx)
	var quiere := .55 if tiro and b.x * lado > -6.0 else (.3 if Sim.L - absf(b.x) < 13.0 else 0.0)
	area_k += (quiere - area_k) * minf(1, dt * (7.0 if quiere > area_k else 1.6))
	bx = lerpf(bx, lado * Sim.L, area_k)
	if OS.get_environment("CAM_PUNTO") != "": var cp := OS.get_environment("CAM_PUNTO").split(","); bx = float(cp[0]); bz = float(cp[1])   # pruebas: cámara fija
	var cRate := 3.2 + minf(6, absf(bvx) * .25)
	var want_vx: float = clampf((clampf(bx, -X_LIM, X_LIM) - camX) * cRate, -CAM_VMAX, CAM_VMAX)   # v307: nunca barre media cancha de golpe
	cam_vx = move_toward(cam_vx, want_vx, CAM_ACC * dt); camX += cam_vx * dt; camZ += (clampf(bz * .75, -Z_LIM, Z_LIM) - camZ) * minf(1, dt * 2.6)
	# arco del súper tiro: la cámara se acerca al que tira (como la web)
	var ap = mfx.arc_p
	arc_sz += ((1.0 if ap else 0.0) - arc_sz) * minf(1, dt * (7.0 if ap else 5.0))
	if ap and arc_sz > .01:
		camX += (clampf(ap.x, -X_LIM, X_LIM) - camX) * minf(1, dt * 9) * arc_sz; camZ += (clampf(ap.z * .75, -Z_LIM, Z_LIM) - camZ) * minf(1, dt * 4) * arc_sz
	var zoom := 1 - .32 * arc_sz
	var sh: float = sim.shakeAmt
	var tgt := Vector3(camX - C_OFF * zoom, 0, camZ)
	if OS.get_environment("CAM_ZOOM") != "": zoom = float(OS.get_environment("CAM_ZOOM"))   # pruebas: acercar
	cam.position = tgt + CAM_OFF * zoom + Vector3(randf_range(-sh, sh) * .6, randf_range(-sh, sh) * .6, 0)
	cam.look_at(tgt, Vector3.UP)
	audio.oido_en(tgt + Vector3(0, 6.0, 0), cam.global_transform.basis)
	sim.shakeAmt = maxf(0, sim.shakeAmt - dt * 2.5)

# ---------- lo que pide la simulación (efectos) ----------
# onomatopeyas: no se muestran (pedido del usuario, v243)
const ONOMA := ["¡PUM!", "¡ZAS!", "¡CRACK!", "¡BAM!", "¡TRAS!", "¡ZAP!", "¡KO!", "¡POW!", "¡BUM!", "¡KABOOM!", "¡Wiii!", "¡Ouch!", "¡Chuza!", "¡Bomba!", "¡Rayo!", "¡Meteorito!", "¡REBOTE!"]
func pop_text(t, x, y, z, col := "#fff", size := 18) -> void:
	_marca(x, y, z)
	if str(t) in ONOMA or OS.get_environment("POPS") == "": return   # v307: sin textos encima de la jugada
	var l := Label.new(); l.text = str(t); l.add_theme_font_size_override("font_size", int(size * 1.6)); l.add_theme_color_override("font_color", Color.html(col))
	l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 8); ui.add_child(l)
	pops.append({"l": l, "t": 0.0, "w": Vector3(x, y, z)})
func show_big(t, col := "#fff") -> void:
	return   # v319b: sin letreros grandes en el partido (¡Gol de oro!, etc.) hasta que haya celebración
	big.text = t; big.add_theme_color_override("font_color", Color.html(col)); big.visible = true; big_t = 2.0
func goal(team, scorer) -> void:
	sim.shakeAmt = 1.2; audio.goal()   # v319b: sin letrero de ¡GOL! hasta que haya celebración; gente.react("gol", int(team)); amb.on_goal(int(team))
# v319: cada sonido suena desde donde pasó (el último efecto que pidió el sim en este cuadro, o el balón),
# con la fuerza del momento (pausa/temblor que pidió el sim) y el peso del titán más cercano
var _fx_pos := Vector3(); var _fx_f := -1
func _marca(x, y, z) -> void: _fx_pos = Vector3(float(x), float(y), float(z)); _fx_f = Engine.get_process_frames()
func _donde() -> Vector3:
	if _fx_f == Engine.get_process_frames(): return _fx_pos
	var b = sim.ball; return Vector3(b.x, b.y, b.z)
func _peso_en(pos: Vector3) -> float:
	var mejor := 1e9; var g := "med"
	for p in sim.players:
		var d := Vector2(p.x - pos.x, p.z - pos.z).length_squared()
		if d < mejor and titans.has(p): mejor = d; g = Titan.group_of(titans[p].id)
	return {"peq": .78, "med": 1.0, "atl": 1.15, "gra": 1.35}.get(g, 1.0)
func sfx(n, v = null) -> void:
	var pos := _donde(); var nn := str(n)
	var fuerza: float = clampf(.45 + sim.hitstop * 8.0 + sim.shakeAmt * .5, .4, 1.5)
	if nn in ["kick", "kickHard", "pass", "cross"]: fuerza = clampf(float(sim.lastKickPow) * 1.2, .4, 1.5) if nn != "kickHard" else maxf(fuerza, 1.0)
	audio.sfx(nn, pos, fuerza, _peso_en(pos))
func psfx(n) -> void: audio.psfx(str(n), _donde())
func post(b, bar) -> void:
	audio.sfx("post")
	if nets: nets.sacudir(1 if b.x > 0 else -1, clampf(Vector3(b.vx, b.vy, b.vz).length() / 10.0, 0.4, 2.0))
func wide(x, b) -> void: pass   # v319b: sin lamento del público
func big_save(a = null, b = null) -> void: pass   # v319b: sin lamento ni reacción del público
func end_game(a, b) -> void:
	audio.play_file("fin_rugido", .8)   # v319b: sin silbato ni letrero
	if get_tree().current_scene == self:   # de vuelta al inicio (no en las pruebas)
		Partida.res = {"a": int(a), "b": int(b)}
		get_tree().create_timer(4.0).timeout.connect(func(): get_tree().change_scene_to_file("res://victoria.tscn"))
# ---------- dibujo sencillo de los poderes (la lógica es la de la web) ----------
func _mat(col: Color, a := 1.0, unlit := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(col.r, col.g, col.b, a)
	if unlit: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
func _disc(x: float, z: float, r: float, col: Color, a := .45) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = .04; mi.mesh = cm
	mi.material_override = _mat(col, a); mi.position = Vector3(x, .05, z); add_child(mi); return mi
func _sph(p: Vector3, r: float, col: Color, a := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2; mi.mesh = sm
	mi.material_override = _mat(col, a, a >= 1); mi.position = p; add_child(mi); return mi
func _tmp(n: Node3D, life: float, extra := {}) -> Node3D:
	var f := {"n": n, "t": 0.0, "life": life}; f.merge(extra); fxn.append(f); return n
func vx(n: String, a: Array):
	match n:
		"bomb": return pv.bomb(a[0], a[1], a[2], a[3], a[4])
		"peel": return pv.peel(a[0], a[1])
		"storm": pv.storm(a[0], a[1], a[2]); return null
		"bolt":
			pv.rayo3d(a[0], a[1])   # v322: rayo 3D con ramas que parpadea
			mfx.fb("onda", Vector3(a[0], .12, a[1]), 3.4, .4, {"ground": true}); mfx.fb("impacto", Vector3(a[0], 1.6, a[1]), 3.0, .25, {"tint": Color("#bff6ff")})
			pv.rayo_marca(a[0], a[1])   # v346: sin estrella; ramas quemadas
			return null
		"ice_zone": return pv.ice_zone(a[0], a[1], a[2])
		"freeze": pv.freeze(a[0], a[1]); return null
		"turbo": pv.turbo(a[0], a[1]); return null
		"shield": pv.shield(a[0]); return null
		"shield_hit": pv.shield_hit(a[0], a[1], a[2]); return null
		"super_aura": pv.super_aura(a[0]); return null
		"glove": return pv.glove(a[0], a[1], a[2])
		"tornado": return pv.tornado(a[0], a[1])
		"meteor": return pv.meteor(a[0], a[1], a[2])
		"meteor_warn": return pv.meteor_warn(a[0], a[1], a[2] if a.size() > 2 else 6.5)
		"blast": pv.blast(a[0], a[1], a[2], a[3] if a.size() > 3 else 1); return null
		"mud": return pv.mud(a[0], a[1], a[2])
		"vines": return pv.vines(a[0], a[1], a[2])
		"wrap": pv.wrap(a[0], a[1]); return null
		"gust": return pv.gust(a[0], a[1], a[2], a[3], a[4], a[5])
		"magnet": return pv.magnet(a[0])
		"spike": return pv.spike(a[0], a[1])
	return null
func vx_remove(m) -> void:
	if m is Node and is_instance_valid(m): m.queue_free()
func vx_move(m, x, y, z) -> void:
	if m is Node3D and is_instance_valid(m): m.position = Vector3(x, y, z)
func vx_glove(e, k, tx, tz) -> void: pv.glove_move(e, k, tx, tz)
func vx_glove_after(e, dt) -> void: pv.glove_after(e, dt)
func vx_tornado(e, dt) -> void: pv.tornado_upd(e, dt)
func vx_meteor(e, k, dt) -> void: pv.meteor_upd(e, k, dt)
func vx_spike(e, dt) -> void: pv.spike_upd(e, dt)
func vx_spike_break(x, z) -> void: pv.spike_break(x, z)
func vx_zone(z) -> void: pv.zone(z)
func peel_fly(g, vx, vz) -> void: pv.peel_fly(g, float(vx), float(vz))
func vx_gust(e, dt) -> void: pv.gust_upd(e, dt)
func vx_magnet(e, tgt, dt) -> void: pv.magnet_upd(e, tgt, dt)
func target_fx(x, z, r, col, d) -> void: pv.target_fx(x, z, r, col, d)
func net_collide(dt) -> void: nets.collide(dt)
func ball_in_net(dt) -> void: nets.ball_in_net(dt)
func sky_flash(a = null) -> void: pv.sky(float(a) if a != null else .2)
func burst(x, y, z, col, n = 6, s = 3.0) -> void: _marca(x, y, z); pv.burst(x, y, z, col, n, s)
func ring_fx(x, z, r, col, d) -> void:
	mfx.fb("onda", Vector3(x, .08, z), float(r) * 2.0, float(d) + .1, {"ground": true, "tint": Color.hex((int(col) << 8) | 0xff)})
# v389: aro bajo el portero que se va vaciando: el tiempo que queda para sacar
var gk_aro: MeshInstance3D; var gk_aro_m: ShaderMaterial
func _tiempo_gk() -> void:
	var k = sim.ball.gk; var on: bool = sim.gkManejando(0) and sim.state == "play" and not k.distrib
	if not gk_aro:
		if not on: return
		gk_aro_m = ShaderMaterial.new(); gk_aro_m.shader = load("res://shaders/aro_tiempo.gdshader"); gk_aro_m.render_priority = 3; var q := QuadMesh.new(); q.size = Vector2(3.5, 3.5); q.orientation = PlaneMesh.FACE_Y
		gk_aro = MeshInstance3D.new(); gk_aro.mesh = q; gk_aro.material_override = gk_aro_m; gk_aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(gk_aro)
	gk_aro.visible = on
	if on: gk_aro.position = Vector3(k.x, .075, k.z); gk_aro_m.set_shader_parameter("queda", clampf(float(k.hold) / Sim.GK_PASEO, 0.0, 1.0)); gk_aro_m.set_shader_parameter("t", marca_t)
var prueba_joy = null   # solo para grabar pruebas
var _bv0 := Vector3.ZERO   # velocidad del balón en el cuadro anterior
func fb(k, p = null, size = 2.0, b = null) -> void:
	if p is Vector3 and k == "impacto":   # v388: golpe del balón: por dónde venía y a dónde salió
		var b_ = sim.ball; var sz := float(size); pv.impacto(p, _bv0, Vector3(b_.vx, b_.vy, b_.vz) if not b_.gk else Vector3.ZERO, 3 if sz >= 3.0 else (2 if sz >= 1.9 else (1 if sz >= 1.2 else 0)))
	elif p is Vector3: mfx.fb(str(k), p, float(size), .35)
	elif p != null and k is String: mfx.fb(k, Vector3(p.x, 1.3, p.z), float(size), .4)
func dust(x, z) -> void: pv.caida_pasto(float(x), float(z), Vector3.ZERO, .15)
func arc_fx(u, on) -> void:
	mfx.arc_on(u, bool(on))
	if on and u.team == 0: audio.play_file("super_lenta", .9); audio.play_file("super_carga", .75)
func start_qte(k) -> void:
	if k.team == 0: mfx.arc_on(k, true); audio.play_file("super_lenta", .9)
	else: pass
func gk_arc_fx(k, zn) -> void:
	mfx.arc_on(k, false)
	pass   # v319b: sin letreros de "¡Atajado!/¡Casi!/¡No!"
func zap(x, y, z) -> void:   # v321: choque del balón con la valla: chispas y golpe seco (antes sonaba eléctrico)
	var P := Vector3(x, y, z); arena.muro_golpe(P); pv.impacto(P, _bv0, Vector3(sim.ball.vx, sim.ball.vy, sim.ball.vz), 1, Color(.80, .94, 1.0))
	var b = sim.ball; audio.sfx("wall", P, clampf(Vector3(b.vx, b.vy, b.vz).length() / 18.0, .5, 1.4))
func golpe(x, z, dx, dz, fz, nivel, y = 1.15) -> void: pv.golpe(float(x), float(z), float(dx), float(dz), float(fz), int(nivel), float(y))
func raya(p) -> void: pv.raya(p)
func shot_scar(x, z, dx, dz, sup) -> void: pv.tiro_marca(float(x), float(z), float(dx), float(dz), bool(sup))
func regate_fx(p) -> void:
	p.regCD0 = sim.T
	for i in 3: pasto(p)
func land(x, z, iv) -> void: pv.caida_pasto(float(x), float(z), Vector3.ZERO, .6)
func hand_pos(k, which):
	var t: Titan = titans.get(k)
	if not t: return null
	var bn := "RightHand" if which == "r" else ("LeftHand" if which == "l" else "")
	if bn == "":
		var g: GK2 = gk2s.get(k)
		if g and g.abz > .001 and g.on: return g.bola
		if g and g.on and k.distrib: return g.palma_bola(k)
		var a := t.skel.get_bone_global_pose(t.skel.find_bone("LeftHand")).origin; var c := t.skel.get_bone_global_pose(t.skel.find_bone("RightHand")).origin
		return t.skel.global_transform * ((a + c) / 2)
	if bn == "RightHand" and gk2s.has(k) and gk2s[k].on: return gk2s[k].palma_bola(k)
	return t.skel.global_transform * t.skel.get_bone_global_pose(t.skel.find_bone(bn)).origin


# ---- sombra de contacto (v307): mancha oscura y suave pegada a los pies; se achica y aclara cuando vuela ----
static var _sombra_mat: StandardMaterial3D
func _sombra() -> MeshInstance3D:
	if _sombra_mat == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
				img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - r, 0, 1) ** 1.4 * .85))
		_sombra_mat = StandardMaterial3D.new(); _sombra_mat.albedo_texture = ImageTexture.create_from_image(img)
		_sombra_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _sombra_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sombra_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; _sombra_mat.render_priority = -1
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(1.5, 1.5); m.mesh = q; m.material_override = _sombra_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m
func _sombra_pos(p, t: Titan) -> void:
	var m: MeshInstance3D = sombras.get(p)
	if m == null: return
	var h: float = t.position.y; var k := clampf(1.0 - h / 2.5, .35, 1.0)
	m.position = Vector3(t.position.x, .03, t.position.z); m.scale = Vector3.ONE * k * (1.2 if p.gk else 1.0); m.transparency = 1.0 - k
