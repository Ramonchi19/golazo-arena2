# TIENDA al estilo de la referencia (tienda de la captura del usuario): pestañas a la izquierda, tarjetas grandes con el titán animado,
# premios flotando alrededor, banda de abajo con el precio. Lienzo de 1600x900 como los demás menús.
extends Control
var D: Dictionary
var st: Control
var fila: Control
var x_min := 0.0
var drag := false
var dx0 := 0.0
var movio := 0.0
var vel := 0.0
var flot := []
var tt := 0.0

func _ready() -> void:
	D = Partida.datos(); set_anchors_preset(PRESET_FULL_RECT)
	st = W.lienzo(self)
	W.fondo(st, [Color("74d4ff"), Color("2f8dff")], 175.0)
	# panel claro del área de ofertas (con un poco de perspectiva)
	var pan := Control.new(); pan.size = Vector2(1600, 900); pan.mouse_filter = Control.MOUSE_FILTER_IGNORE; st.add_child(pan)
	pan.draw.connect(func():
		var pts := PackedVector2Array([Vector2(70, 128), Vector2(1600, 118), Vector2(1600, 880), Vector2(30, 900)])
		pan.draw_polygon(pts, PackedColorArray([Color("a6e6ff"), Color("8ad8ff"), Color("3c9cff"), Color("4aa6ff")]))
		pan.draw_polyline(PackedVector2Array([pts[0], pts[1]]), Color(1, 1, 1, 0.6), 4))
	# fila de tarjetas (se arrastra de lado)
	var zona := Control.new(); zona.position = Vector2(0, 100); zona.size = Vector2(1600, 800); zona.mouse_filter = Control.MOUSE_FILTER_PASS; st.add_child(zona)
	zona.gui_input.connect(_arrastre)
	fila = Control.new(); fila.mouse_filter = Control.MOUSE_FILTER_PASS; zona.add_child(fila)
	_pase(Vector2(250, 110))
	_oferta(Vector2(960, 110))
	_monedas(Vector2(1640, 110))
	x_min = 1600 - (1640 + 640 + 60)
	_pestanas()
	W.header(st, "TIENDA", D, func(): UIK.cambiar("res://lobby.tscn"), func(): UIK.cambiar("res://lobby.tscn"))

# ---------- piezas ----------
func _poli(p: Control, pts: Array, cols: Array, borde := 4.0) -> void:
	var pv := PackedVector2Array(); for q in pts: pv.append(q)
	var pc := PackedColorArray(); for c in cols: pc.append(c)
	p.draw_polygon(pv, pc)
	if borde > 0:
		var cl := pv.duplicate(); cl.append(pv[0]); p.draw_polyline(cl, W.INK, borde, true)

func _flota(p: Control, path: String, r: Rect2, giro := 6.0, fase := 0.0) -> void:
	var im := W.img(p, path, r); flot.append({"n": im, "y": r.position.y, "g": giro, "f": fase})

func _sombra(p: Control, r: Rect2) -> void:
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.5, 0.72]); g.colors = PackedColorArray([Color(0.16, 0, 0.24, 0.55), Color(0.16, 0, 0.24, 0.25), Color(0.16, 0, 0.24, 0)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5)
	var t := TextureRect.new(); t.texture = gt; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = r.position; t.size = r.size; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(t)

func _placa(p: Control, r: Rect2, rar: String, nombre: String) -> void:
	var cs := {"legendaria": [Color("ffe066"), Color("ffae1a")], "epica": [Color("d38cff"), Color("8a35ff")], "rara": [Color("8cf06a"), Color("2fb84a")], "comun": [Color("b8d4ee"), Color("6f93b8")]}
	var c: Array = cs.get(rar, cs.comun)
	var b := W.grad(p, r, c[0], c[1], {"rad": 6.0, "bw": 3.0, "sk": -0.18, "drop": 4.0, "dropc": W.INK})
	W.t(b, UIK.RARN[rar], Rect2(0, 4, r.size.x, 20), 16, "xs", Color("fff6c8") if rar != "comun" else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0.18)
	W.t(b, nombre.to_upper(), Rect2(0, 24, r.size.x, r.size.y - 26), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0.18)

# marco de tarjeta: fondo pintado, banda inferior con corte diagonal y caja de precio
func _tarjeta(pos: Vector2, sz: Vector2, cielo: Array, banda: Array, precio_col: Array) -> Dictionary:
	var c := Control.new(); c.position = pos; c.size = sz; c.mouse_filter = Control.MOUSE_FILTER_PASS; fila.add_child(c)
	var sombra := W.plano(c, Rect2(0, 0, sz.x, sz.y), Color(0, 0, 0, 0), {"rad": 6.0, "bw": 0.0, "drop": 10.0, "dropc": Color(0.04, 0.1, 0.3, 0.45)})
	var rc := W.recorte(c, Rect2(0, 0, sz.x, sz.y), 6, cielo[1])
	var cielo_n := Control.new(); cielo_n.size = sz; cielo_n.mouse_filter = Control.MOUSE_FILTER_IGNORE; rc.add_child(cielo_n)
	cielo_n.draw.connect(func():
		cielo_n.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x, 0), Vector2(sz.x, sz.y), Vector2(0, sz.y)]), PackedColorArray([cielo[0], cielo[0], cielo[1], cielo[1]]))
		for k in 3:   # sol suave
			cielo_n.draw_circle(Vector2(sz.x * 0.5, sz.y * 0.36), 170 - k * 26, Color(1, 0.97, 0.7, 0.25 + k * 0.18))
		for cl in [[0.12, 0.62, 70], [0.25, 0.66, 55], [0.82, 0.6, 75], [0.95, 0.66, 60], [0.68, 0.7, 50]]:   # nubes
			cielo_n.draw_circle(Vector2(sz.x * cl[0], sz.y * cl[1]), cl[2], Color(1, 1, 1, 0.28))
		# piso: loma redondeada donde se paran los titanes
		var pp := PackedVector2Array(); var pc := PackedColorArray()
		for k in 33:
			var a := PI + k * PI / 32.0
			pp.append(Vector2(sz.x * 0.5 + cos(a) * sz.x * 0.62, 470 + sin(a) * 60 + 60)); pc.append(cielo[2] if cielo.size() > 2 else cielo[1].lightened(0.25))
		pp.append(Vector2(sz.x + 40, sz.y)); pc.append(cielo[1].darkened(0.25)); pp.append(Vector2(-40, sz.y)); pc.append(cielo[1].darkened(0.25))
		cielo_n.draw_polygon(pp, pc))
	var hb := sz.y - 96.0
	var ban := Control.new(); ban.size = sz; ban.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(ban)
	ban.draw.connect(func():
		_poli(ban, [Vector2(0, hb), Vector2(sz.x, hb - 10), Vector2(sz.x, sz.y), Vector2(0, sz.y)], [banda[0], banda[0], banda[1], banda[1]], 0)
		var x0 := sz.x * 0.5
		_poli(ban, [Vector2(x0 + 34, hb - 14), Vector2(sz.x + 6, hb - 22), Vector2(sz.x + 6, sz.y + 6), Vector2(x0, sz.y + 6)], [precio_col[0], precio_col[0], precio_col[1], precio_col[1]], 5)
		var cl := PackedVector2Array([Vector2(0, 0), Vector2(sz.x, 0), Vector2(sz.x, sz.y), Vector2(0, sz.y), Vector2(0, 0)])
		ban.draw_polyline(cl, Color.WHITE, 6); ban.draw_polyline(PackedVector2Array([Vector2(-3, -3), Vector2(sz.x + 3, -3), Vector2(sz.x + 3, sz.y + 3), Vector2(-3, sz.y + 3), Vector2(-3, -3)]), W.INK, 3))
	return {"n": c, "rc": rc, "hb": hb, "ban": ban}

func _pase(pos: Vector2) -> void:
	var sz := Vector2(640, 620)
	var T := _tarjeta(pos, sz, [Color("ffb3e8"), Color("b98bff"), Color("e48ad8")], [Color("ff4fb0"), Color("b02ad6")], [Color("43f5cf"), Color("12b894")])
	var c: Control = T.n; var hb: float = T.hb
	_titan3d(T, "leon", Rect2(20, -50, 600, 620))
	_placa(c, Rect2(40, hb - 130, 200, 64), "epica", "Kragor")
	W.t(c, "¡LA MEJOR OFERTA\nDE TITAN CRASHERS!", Rect2(26, hb + 4, 320, 90), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.1)
	W.t(c, "ACTIVAR", Rect2(sz.x * 0.5 + 30, hb - 6, sz.x * 0.5 - 30, 34), 26, "0", Color("0a5c4c"), HORIZONTAL_ALIGNMENT_CENTER)
	W.t(c, "$99.00", Rect2(sz.x * 0.5 + 30, hb + 26, sz.x * 0.5 - 30, 64), 50, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	# título y corona encima del borde
	W.img(c, "res://ui/i/capitan.webp", Rect2(-34, -96, 120, 120)).rotation = deg_to_rad(-14)
	W.t(c, "PASE TITÁN", Rect2(70, -64, 600, 90), 66, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.08)
	W.tag(c, "NUEVO", Rect2(-40, 30, 92, 32), "rojo")
	# premios flotando
	_flota(c, "res://ui/pk/m2.webp", Rect2(sz.x - 90, -70, 190, 120), 8, 0.0)
	_flota(c, "res://ui/pk/g2.webp", Rect2(sz.x - 50, 140, 140, 124), -6, 1.2)
	_flota(c, "res://ui/i/regalo.webp", Rect2(sz.x - 60, 300, 120, 120), 10, 2.1)
	_flota(c, "res://ui/i/trofeo.webp", Rect2(sz.x - 40, 450, 110, 110), -8, 0.6)
	_flota(c, "res://ui/i/energia.webp", Rect2(-70, 150, 110, 110), 8, 1.7)
	_flota(c, "res://ui/i/cartas.webp", Rect2(-80, 380, 130, 130), -10, 2.6)
	c.gui_input.connect(func(e): _toca_ir(e, "res://pase.tscn"))

func _oferta(pos: Vector2) -> void:
	var sz := Vector2(620, 620)
	var T := _tarjeta(pos, sz, [Color("ffd27a"), Color("ff6fae"), Color("ff9fc0")], [Color("5a2ab0"), Color("2a1470")], [Color("43f5cf"), Color("12b894")])
	var c: Control = T.n; var hb: float = T.hb
	_titan3d(T, "nebula", Rect2(-20, 20, 380, 560), 1.0)
	_titan3d(T, "turbo", Rect2(260, 20, 380, 560), 1.12)
	_placa(c, Rect2(40, hb - 110, 190, 64), "legendaria", "Nébula")
	_placa(c, Rect2(360, hb - 110, 190, 64), "legendaria", "Volt")
	W.t(c, "2 TITANES\nLEGENDARIOS", Rect2(26, hb + 4, 300, 90), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.1)
	W.img(c, "res://ui/i/gema.webp", Rect2(sz.x * 0.5 + 60, hb + 8, 70, 70))
	W.t(c, "699", Rect2(sz.x * 0.5 + 136, hb + 4, 180, 80), 50, "", Color.WHITE)
	W.t(c, "OFERTA ESPECIAL", Rect2(10, -64, 640, 90), 60, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.08)
	var tm := W.plano(c, Rect2(20, -96, 120, 34), Color("1d2240"), {"rad": 6.0, "bw": 0.0})
	W.t(tm, "21d 3h", Rect2(0, 0, 120, 34), 20, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.tag(c, "NUEVO", Rect2(sz.x - 120, 40, 100, 34), "rojo")
	c.gui_input.connect(func(e): _toca(e, "Oferta especial: pronto"))

func _monedas(pos: Vector2) -> void:
	var sz := Vector2(640, 620)
	var T := _tarjeta(pos, sz, [Color("9ff0ff"), Color("4fb0ff")], [Color("1f6be0"), Color("123e9c")], [Color("43f5cf"), Color("12b894")])
	var c: Control = T.n; var hb: float = T.hb
	var k := 0
	for q in [["m1", "1,000", "80"], ["m2", "2,500", "180"], ["m3", "6,000", "400"]]:
		var x := 30 + k * 200
		var cj := W.pan(c, Rect2(x, 70, 180, 300), true)
		W.img(cj, "res://ui/pk/%s.webp" % q[0], Rect2(5, 30, 170, 130))
		W.t(cj, q[1], Rect2(0, 170, 180, 50), 34, "", Color("ffe95a"), HORIZONTAL_ALIGNMENT_CENTER)
		var pb := W.btn(cj, Rect2(14, 230, 152, 56), "verde"); W.img(pb, "res://ui/i/gema.webp", Rect2(18, 8, 40, 40)); W.t(pb, q[2], Rect2(56, 0, 90, 56), 28, "s")
		k += 1
	W.t(c, "MONEDAS", Rect2(10, -64, 640, 90), 60, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.08)
	W.t(c, "¡MEJORA A TUS TITANES!", Rect2(26, hb + 4, 600, 90), 30, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.1)

func _pestanas() -> void:
	var L := [["OFERTAS\nDESTACADAS", "estrella", "GRATIS"], ["PASE\nTITÁN", "corona", "NUEVO"], ["TITANES", "cartas", ""], ["MONEDAS", "moneda", ""], ["GEMAS", "gema", "NUEVO"], ["RECURSOS", "energia", ""]]
	var y := 130.0
	for i in L.size():
		var q: Array = L[i]; var sel := i == 1
		var b := W.btn(st, Rect2(-20, y, 210, 84), "oro" if sel else "gris", {"rads": Vector4(0, 14, 14, 0)})
		if not sel:
			b.mat.set_shader_parameter("c1", Color("5f6c96")); b.mat.set_shader_parameter("c2", Color("414c74")); b.mat.set_shader_parameter("c3", Color("242b4a"))
		W.t(b, q[0], Rect2(26, 0, 120, 84), 19, "xs", Color("3b2400") if sel else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.06)
		var ic: String = "res://ui/i/capitan.webp" if q[1] == "corona" else "res://ui/i/%s.webp" % q[1]
		W.img(b, ic, Rect2(140, 12, 62, 62))
		if q[2] != "": W.tag(b, q[2], Rect2(110, -16, 86, 28), "verde" if q[2] == "GRATIS" else "rojo")
		var nom: String = q[0].replace("\n", " ")
		b.pressed.connect(func(): W.toast(self, nom + ": pronto"))
		W.entra(b, "l", i)
		y += 100

func _toca(e: InputEvent, msg: String) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed) or (e is InputEventScreenTouch and not e.pressed):
		if movio < 10: W.toast(self, msg)

func _toca_ir(e: InputEvent, esc: String) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed) or (e is InputEventScreenTouch and not e.pressed):
		if movio < 10: UIK.cambiar(esc)

func _arrastre(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		drag = e.pressed
		if e.pressed: dx0 = e.position.x; movio = 0; vel = 0
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and drag:
		var d: float = e.position.x - dx0; dx0 = e.position.x; movio += absf(d)
		fila.position.x = clampf(fila.position.x + d, x_min - 80, 80); vel = d

func _process(dt: float) -> void:
	tt += dt
	for f in flot:   # premios que flotan y se mecen
		var n: Control = f.n
		n.position.y = f.y + sin(tt * 1.6 + f.f) * 10.0
		n.rotation = deg_to_rad(f.g * sin(tt * 1.1 + f.f))
	if not drag:
		fila.position.x += vel; vel *= 0.9
		if fila.position.x > 0: fila.position.x = lerpf(fila.position.x, 0, 0.2)
		if fila.position.x < x_min: fila.position.x = lerpf(fila.position.x, x_min, 0.2)

# titán 3D respirando (reposo de ida y vuelta), grande y cortado por la banda de abajo; no se gira ni reacciona
func _titan3d(T: Dictionary, id: String, r: Rect2, k := 1.0) -> void:
	var c: Control = T.n
	var ts := MenuTitan.new(); c.add_child(ts); ts.position = r.position
	var p := Partida.titan(id); var e := clampf(float(p.get("est", 1.0)), 0.85, 1.15)
	ts.build(id, r.size, Vector3(0, 1.62 * e, 5.6 * e * k), Vector3(0, 1.5 * e, 0), 27.0)
	ts.arrastra = false; ts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.move_child(T.ban, c.get_child_count() - 1)
