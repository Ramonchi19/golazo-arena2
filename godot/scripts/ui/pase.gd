# PASE TITÁN: tarjeta del pase a la izquierda (titán 3D respirando) y camino de niveles con scroll de lado.
# Arriba las recompensas del pase (con candado si no está activo), en medio la línea de niveles y abajo las gratis.
extends Control
var D: Dictionary
var st: Control
var track: Control
var x_min := 0.0
var drag := false
var dx0 := 0.0
var vel := 0.0
var movio := 0.0
const NIVEL := 11          # nivel actual del pase (provisional)
const XP := [350, 950]
const N := 30
const COL := 285.0
const TITAN := "reina"     # titán de la temporada
const PIEL := "s_reina_nieves"   # su aspecto de temporada
var chis: Control
var vistas := []   # titanes 3D del camino: solo se dibujan si se ven
var brillos := []

func _ready() -> void:
	D = Partida.datos(); set_anchors_preset(PRESET_FULL_RECT)
	st = W.lienzo(self)
	W.fondo(st, [Color("a040ff"), Color("6a1ee8"), Color("3a0caa")], 165.0, 0.5)
	W.vgrad(st, Rect2(0, 380, 1600, 330), [[0.0, Color(1, 0.3, 0.9, 0.0)], [0.5, Color(1, 0.4, 0.95, 0.75)], [1.0, Color(1, 0.3, 0.9, 0.0)]])
	# camino (va debajo de todo lo demás)
	var hs := Control.new(); hs.position = Vector2(470, 150); hs.size = Vector2(1130, 750); hs.clip_contents = true; hs.mouse_filter = Control.MOUSE_FILTER_PASS; st.add_child(hs)
	hs.gui_input.connect(_arrastre)
	track = Control.new(); track.mouse_filter = Control.MOUSE_FILTER_PASS; hs.add_child(track)
	_camino()
	x_min = minf(0, 1130 - (40 + N * COL + 40))
	track.position.x = clampf(-(NIVEL - 2) * COL, x_min, 0)
	# encabezado
	W.header(st, "", D, func(): UIK.cambiar("res://lobby.tscn"), func(): UIK.cambiar("res://lobby.tscn"))
	var tt := W.t(st, "REINO DE HIELO", Rect2(122, 6, 520, 64), 54, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.105); W.entra(tt, "l", 1)
	var tm := W.t(st, "TEMPORADA 1", Rect2(126, 64, 500, 34), 24, "s", Color("c9b8ff"), HORIZONTAL_ALIGNMENT_LEFT, 0.105); W.entra(tm, "l", 2)
	_pestanas()
	_barra_xp()
	_tarjeta_pase()
	chis = Control.new(); chis.size = Vector2(1600, 900); chis.mouse_filter = Control.MOUSE_FILTER_IGNORE; st.add_child(chis)
	for i in 26: brillos.append({"p": Vector2(470 + randf() * 1130, 130 + randf() * 740), "t": randf() * 3.0, "T": 1.6 + randf() * 1.8, "s": 8 + randf() * 12})
	chis.draw.connect(_brillos)

func _pestanas() -> void:
	var a := W.btn(st, Rect2(560, 8, 260, 66), "oro", {"rads": Vector4(12, 0, 0, 12)}); W.t(a, "RECOMPENSAS", Rect2(0, -2, 260, 66), 28, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var b := W.btn(st, Rect2(820, 8, 230, 66), "back", {"rads": Vector4(0, 12, 12, 0)}); W.t(b, "MISIONES", Rect2(0, -2, 230, 66), 28, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.tag(b, "NUEVO", Rect2(160, -14, 92, 30), "rojo")
	b.pressed.connect(func(): W.toast(self, "Misiones: pronto"))
	W.entra(a, "d"); W.entra(b, "d", 1)

func _barra_xp() -> void:
	var c := Control.new(); c.position = Vector2(600, 84); c.size = Vector2(460, 56); st.add_child(c); W.entra(c, "d", 2)
	var bg := W.plano(c, Rect2(40, 8, 330, 42), Color("1a0b40"), {"rad": 10.0, "bw": 3.0})
	W.grad(bg, Rect2(3, 3, 324 * float(XP[0]) / XP[1], 36), Color("ffd84a"), Color("ff8a1a"), {"rad": 8.0, "bw": 0.0, "inset_t": 4.0})
	W.t(bg, "%d / %d" % XP, Rect2(0, 0, 330, 42), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.img_sombra(c, "res://ui/i/experiencia.webp", Rect2(0, 0, 58, 58), 3, 0.4)
	var fl := Control.new(); fl.position = Vector2(378, 12); fl.size = Vector2(24, 34); c.add_child(fl)
	fl.draw.connect(func(): fl.draw_colored_polygon(PackedVector2Array([Vector2(2, 2), Vector2(22, 17), Vector2(2, 32)]), Color.WHITE))
	var nv := WBox.new(); c.add_child(nv); nv.setup(Rect2(408, 2, 54, 54), 3, [Color("3a3f6a"), Color("14163a")], {"rad": 27.0, "drop": 0.0, "inset_b": 0.0, "inset_t": 0.0})
	W.t(nv, str(NIVEL), Rect2(0, 0, 54, 54), 28, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)

func _tarjeta_pase() -> void:
	W.radial(st, Rect2(-120, 40, 560, 420), Vector2(200, 200), [Color(1, 0.92, 0.4, 0.8), Color(1, 0.7, 0.2, 0.0)], [40.0, 260.0])
	var de := Control.new(); de.position = Vector2(34, 200); de.size = Vector2(410, 680); de.pivot_offset = de.size * 0.5; de.rotation = deg_to_rad(-2.0); st.add_child(de)
	W.plano(de, Rect2(-14, -14, 438, 708), Color.WHITE, {"rad": 16.0, "drop": 10.0, "dropc": W.INK, "bw": 3.0})
	W.grad(de, Rect2(-6, -6, 422, 692), Color("fff07a"), Color("ffb000"), {"rad": 12.0, "bw": 0.0})
	var rc := W.recorte(de, Rect2(0, 0, 410, 680), 8)
	W.radial(rc, Rect2(0, 0, 410, 680), Vector2(205, 330), [Color("8fd3ff"), Color("2f7bff"), Color("1a3fb8")], [120.0, 460.0],
		{"rayos": Vector2(8, 18), "rc": Vector2(205, 330), "ra": 0.1, "vel": 5.0})
	var ts := MenuTitan.new(); de.add_child(ts); ts.position = Vector2(20, -96); ts.grosor = 0.003; ts.duro = true; ts.piel = PIEL
	ts.build(TITAN, Vector2(520, 700), Vector3(0, 1.66, 5.2), Vector3(0, 1.5, 0), 27.0)
	ts.arrastra = false; ts.mouse_filter = Control.MOUSE_FILTER_IGNORE; ts.poster = true
	# boleto
	var tk := Control.new(); tk.position = Vector2(-26, -62); tk.size = Vector2(200, 170); tk.rotation = deg_to_rad(-4); de.add_child(tk)
	W.grad(tk, Rect2(0, 20, 190, 96), Color("fff07a"), Color("ffb80f"), {"rad": 12.0, "bw": 3.0, "drop": 5.0, "dropc": W.INK})
	W.img(tk, "res://ui/i/capitan.webp", Rect2(18, 26, 86, 86))
	W.t(tk, "PASE TITÁN", Rect2(36, -20, 260, 40), 30, "s", Color("ffe95a"), HORIZONTAL_ALIGNMENT_LEFT, 0.12)
	for k in 6: W.plano(tk, Rect2(124 + k * 9, 36, 5, 64), W.INK, {"rad": 0.0, "bw": 0.0})
	var tr := W.plano(tk, Rect2(6, 122, 180, 40), Color("05060f"), {"rad": 6.0, "bw": 0.0})
	W.img(tr, "res://ui/i/reloj.webp", Rect2(8, 4, 32, 32)); W.t(tr, "23d 11h", Rect2(44, 0, 130, 40), 24, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	# muescas de boleto a los lados
	var mu := Control.new(); mu.size = de.size; mu.mouse_filter = Control.MOUSE_FILTER_IGNORE; de.add_child(mu)
	mu.draw.connect(func():
		for q in [[-14.0, -PI * 0.5], [424.0, PI * 0.5]]:
			var c := Vector2(q[0], 452)
			mu.draw_circle(c, 24, Color("6e2be2"))
			mu.draw_arc(c, 24, q[1], q[1] + PI, 24, Color.WHITE, 6.0, true)
			mu.draw_arc(c, 27.5, q[1], q[1] + PI, 24, W.INK, 2.0, true))
	# placa del titán y botón
	var pl := W.plano(de, Rect2(20, 486, 370, 56), Color(0.02, 0.03, 0.12, 0.8), {"rad": 8.0, "bw": 0.0})
	var p := Partida.titan(TITAN)
	W.t(pl, "%s · %s" % [String(p.get("n", TITAN)).to_upper(), UIK.RARN.get(p.get("r", ""), "")], Rect2(0, 0, 370, 56), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var ac := W.btn(de, Rect2(30, 564, 350, 92), "oro"); W.t(ac, "ACTIVAR", Rect2(0, -2, 350, 92), 44, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	ac.pressed.connect(func(): W.toast(self, "Comprar el Pase: pronto"))
	W.entra(de, "l")

# premio de cada nivel: [ícono, cantidad, texto]
func _premio(n: int, pase: bool) -> Array:
	if pase:
		if n == N: return ["titan", "", "LEGENDARIO"]
		if n == 10: return ["aspecto", "REINA SOMBRA", "", Color(0.62, 0.5, 1.0)]
		if n == 20: return ["aspecto", "REINA DORADA", "", Color(1.3, 1.02, 0.42)]
		if n % 10 == 0: return ["res://ui/pk/g4.webp", "100", ""]
		match n % 5:
			0: return ["res://ui/i/regalo.webp", "", "COFRE ÉPICO"]
			1: return ["res://ui/pk/m3.webp", "1500", ""]
			2: return ["res://ui/i/energia.webp", "300", ""]
			3: return ["res://ui/pk/g2.webp", "30", ""]
			_: return ["res://ui/i/cartas.webp", "8", ""]
	match n % 4:
		0: return ["res://ui/i/regalo.webp", "", "COFRE"]
		1: return ["res://ui/pk/m1.webp", "500", ""]
		2: return ["res://ui/i/energia.webp", "100", ""]
		_: return ["res://ui/pk/g1.webp", "10", ""]

func _camino() -> void:
	# línea de niveles: avance en naranja hasta el nivel actual
	var ln := Control.new(); ln.position = Vector2(0, 384); ln.size = Vector2(40 + N * COL + 40, 30); ln.mouse_filter = Control.MOUSE_FILTER_IGNORE; track.add_child(ln)
	var hasta := 40 + (NIVEL - 1) * COL + 117 + 40
	ln.draw.connect(func():
		ln.draw_rect(Rect2(0, 2, ln.size.x, 26), Color("1a0b40"))
		ln.draw_rect(Rect2(0, -6, hasta, 42), Color(1, 0.75, 0.2, 0.25))
		ln.draw_rect(Rect2(0, 2, hasta, 26), Color("ff9a1a"))
		ln.draw_rect(Rect2(0, 2, hasta, 9), Color("ffe36a")))
	for i in N:
		var n := i + 1
		var x := 40 + i * COL
		var hecho := n <= NIVEL
		# recompensa del pase (arriba)
		_carta(Vector2(x, 14), _premio(n, true), true, hecho, n == N)
		# recompensa gratis (abajo)
		_carta(Vector2(x + 14, 456), _premio(n, false), false, hecho, false)
		# número de nivel
		var cn := WBox.new(); track.add_child(cn)
		var cols := [Color("fff58a"), Color("ffb80f")] if hecho else [Color("2c2f5a"), Color("0c0e2a")]
		cn.setup(Rect2(x + 80, 362, 74, 74), 3, cols, {"rad": 37.0, "drop": 5.0, "dropc": W.INK, "inset_b": 0.0, "inset_t": 0.0, "bw": 4.0, "ink": Color.WHITE if hecho else W.INK})
		if hecho: W.t(cn, str(n), Rect2(0, 0, 74, 74), 38, "0", W.INK, HORIZONTAL_ALIGNMENT_CENTER)
		else: W.t(cn, str(n), Rect2(0, 0, 74, 74), 34, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)

	_globo(40 + (NIVEL - 1) * COL + 117 + 64)

func _globo(x: float) -> void:
	var g := Control.new(); g.position = Vector2(x, 370); g.size = Vector2(110, 60); track.add_child(g)
	var fl := Control.new(); fl.size = Vector2(20, 60); fl.position = Vector2(-14, 0); g.add_child(fl)
	fl.draw.connect(func():
		fl.draw_colored_polygon(PackedVector2Array([Vector2(16, 14), Vector2(0, 30), Vector2(16, 46)]), W.INK)
		fl.draw_colored_polygon(PackedVector2Array([Vector2(18, 18), Vector2(5, 30), Vector2(18, 42)]), Color.WHITE))
	W.plano(g, Rect2(0, 0, 110, 60), Color.WHITE, {"rad": 10.0, "bw": 3.0, "drop": 5.0, "dropc": W.INK})
	var c := WBox.new(); g.add_child(c); c.setup(Rect2(8, 6, 48, 48), 3, [Color("3a3f6a"), Color("14163a")], {"rad": 24.0, "drop": 0.0, "inset_b": 0.0, "inset_t": 0.0})
	W.t(c, str(NIVEL), Rect2(0, 0, 48, 48), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.t(g, "TÚ", Rect2(58, 0, 48, 60), 22, "0", W.INK, HORIZONTAL_ALIGNMENT_CENTER)
	var tw := g.create_tween().set_loops(); tw.tween_property(g, "position:x", x + 8, 0.6).set_trans(Tween.TRANS_SINE); tw.tween_property(g, "position:x", x, 0.6).set_trans(Tween.TRANS_SINE)

func _carta(pos: Vector2, pr: Array, pase: bool, hecho: bool, leg: bool) -> void:
	var sz := Vector2(250, 334) if pase else Vector2(222, 252)
	var c := Control.new(); c.position = pos; c.size = sz; c.mouse_filter = Control.MOUSE_FILTER_PASS; track.add_child(c)
	var a: Color; var b: Color
	var asp: bool = pr[0] == "aspecto"
	if leg: a = Color("fff27a"); b = Color("ffb000")
	elif asp: a = Color("f3dcff"); b = Color("a564ff")
	elif pase: a = Color("6fd8ff"); b = Color("1c5cff")
	else: a = Color("6a48e8"); b = Color("3a1f9a")
	var skw := -0.07
	if pase: W.grad(c, Rect2(10, 10, sz.x, sz.y), b.lightened(0.35), b, {"rad": 8.0, "bw": 5.0, "ink": Color("e8f0ff"), "sk": skw, "drop": 6.0, "dropc": Color(0, 0, 0.1, 0.5)})
	var bg := W.grad(c, Rect2(0, 0, sz.x, sz.y), a, b, {"rad": 8.0, "bw": 6.0 if pase else 4.0, "ink": Color.WHITE if pase else Color("cbbcff"), "sk": skw, "drop": 7.0, "dropc": W.INK})
	bg.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	# brillos diagonales (los rayones blancos de la referencia)
	var br := Control.new(); br.size = sz; br.mouse_filter = Control.MOUSE_FILTER_IGNORE; bg.add_child(br)
	br.draw.connect(func():
		var w := sz.x; var h := sz.y
		br.draw_colored_polygon(PackedVector2Array([Vector2(w * 0.55, 0), Vector2(w * 0.75, 0), Vector2(w * 0.25, h), Vector2(w * 0.05, h)]), Color(1, 1, 1, 0.1))
		br.draw_colored_polygon(PackedVector2Array([Vector2(w * 0.82, 0), Vector2(w * 0.88, 0), Vector2(w * 0.38, h), Vector2(w * 0.32, h)]), Color(1, 1, 1, 0.12))
		br.draw_rect(Rect2(8, 8, w - 16, h - 16), Color(1, 1, 1, 0.55), false, 3.0))
	var ic: String = pr[0]
	if asp:
		var at := MenuTitan.new(); c.add_child(at); at.position = Vector2(-50, -6); at.grosor = 0.003; at.duro = true; at.tinte = pr[3]
		at.build(TITAN, Vector2(sz.x + 100, sz.y - 30), Vector3(0, 1.75, 4.2), Vector3(0, 1.62, 0), 27.0)
		at.arrastra = false; at.mouse_filter = Control.MOUSE_FILTER_IGNORE; vistas.append(at)
		var rb := W.grad(c, Rect2(-8, sz.y - 96, sz.x + 16, 44), Color("fff07a"), Color("ffb800"), {"rad": 2.0, "bw": 3.0, "sk": -0.07, "drop": 4.0, "dropc": W.INK})
		W.t(rb, "ASPECTO DEL PASE", Rect2(0, 0, sz.x + 16, 44), 22, "0", Color("3b2400"), HORIZONTAL_ALIGNMENT_CENTER)
		W.t(c, pr[1], Rect2(0, sz.y - 50, sz.x, 40), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	elif ic == "titan":
		var p := Partida.titan(TITAN)
		var tt := MenuTitan.new(); c.add_child(tt); tt.position = Vector2(-50, -6); tt.grosor = 0.003; tt.duro = true; tt.piel = PIEL
		tt.build(TITAN, Vector2(sz.x + 100, sz.y - 30), Vector3(0, 1.75, 4.2), Vector3(0, 1.62, 0), 27.0)
		tt.arrastra = false; tt.mouse_filter = Control.MOUSE_FILTER_IGNORE; vistas.append(tt)
		var pn := W.plano(c, Rect2(-6, sz.y - 112, sz.x + 12, 54), Color(0.05, 0.03, 0.1, 0.85), {"rad": 4.0, "bw": 0.0, "sk": -0.07})
		W.t(pn, "REINA DE LAS NIEVES", Rect2(0, 0, sz.x + 12, 54), 24, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var isz := 196.0 if pase else 150.0
		W.img_sombra(c, ic, Rect2(sz.x * 0.5 - isz * 0.5, sz.y * 0.4 - isz * 0.5 - (14 if pase else 8), isz, isz), 6, 0.4)
		var txt: String = pr[1] if pr[1] != "" else pr[2]
		W.t(c, txt, Rect2(0, sz.y - 86, sz.x, 64), 50 if pr[1] != "" else 28, "xl" if pr[1] != "" else "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if leg: W.tag(c, pr[2], Rect2(sz.x * 0.5 - 80, sz.y - 30, 160, 36), "oro")
	if pase:
		W.candado(c, Rect2(-14, -16, 56, 56))
	elif hecho:
		var ok := W.img(c, "res://ui/i/listo.webp", Rect2(-18, -20, 70, 60)); ok.rotation = deg_to_rad(-10)
		c.modulate = Color(0.85, 0.85, 0.95)

func _arrastre(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		drag = e.pressed
		if e.pressed: dx0 = e.position.x; movio = 0; vel = 0
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and drag:
		var d: float = e.position.x - dx0; dx0 = e.position.x; movio += absf(d)
		track.position.x = clampf(track.position.x + d, x_min - 80, 80); vel = d

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed: drag = false

func _brillos() -> void:
	for b in brillos:
		var k: float = fmod(b.t, b.T) / b.T; var a := sin(k * PI)
		var r: float = b.s * (0.4 + 0.6 * a); var p: Vector2 = b.p
		var c := Color(1, 1, 1, a * 0.9)
		chis.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.22, 0), p + Vector2(0, r), p + Vector2(-r * 0.22, 0)]), c)
		chis.draw_colored_polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, r * 0.22), p + Vector2(r, 0), p + Vector2(0, -r * 0.22)]), c)
		chis.draw_circle(p, r * 0.5, Color(1, 0.8, 1, a * 0.25))

func _process(dt: float) -> void:
	for b in brillos: b.t += dt
	for v in vistas:
		var gx: float = v.get_global_rect().position.x; var gw: float = v.get_global_rect().size.x
		var ve := gx + gw > 0 and gx < get_viewport_rect().size.x
		v.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if ve else SubViewport.UPDATE_DISABLED
		v.set_process(ve)
	if chis: chis.queue_redraw()
	if not drag:
		track.position.x += vel; vel *= 0.9
		if track.position.x > 0: track.position.x = lerpf(track.position.x, 0, 0.2)
		if track.position.x < x_min: track.position.x = lerpf(track.position.x, x_min, 0.2)
