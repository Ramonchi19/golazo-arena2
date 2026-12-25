# NOTICIAS = PANT.noticias de la web (p_varios.js): carrusel, notas de versión y tarjetas
extends Control
const NOT := [["a7", "¡TEMPORADA DEL VOLCÁN!", "leon"], ["a3", "LLEGA LA PLAYA PIRATA", "cazador"], ["a5", "NUEVA LEGENDARIA: REINA", "reina"]]
var st: Control
var slides := []
var puntos := []
var k := 0

func _ready() -> void:
	st = MW.pantalla(self, "", [Color("6a3aff"), Color("3a1ac0"), Color("26108a")], 160.0, true)
	# pestañas
	var tb := Control.new(); tb.position = Vector2(300, 20); tb.size = Vector2(800, 70); st.add_child(tb); W.entra(tb, "d")
	var x := 0.0
	for n in [["NOVEDADES", "oro", 230.0], ["CREADORES", "gris", 220.0], ["TORNEOS", "gris", 196.0]]:
		var b := W.btn(tb, Rect2(x, 0, n[2], 70), n[1], {"sk": -0.1405}); W.t(b, n[0], Rect2(0, 0, n[2], 66), 28, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		if n[0] == "TORNEOS": W.tag(b, "NUEVO", Rect2(n[2] - 64, -18, 84, 30), "rojo")
		if n[1] == "gris": b.pressed.connect(func(): W.toast(st, "Próximamente"))
		x += n[2] + 10
	# carrusel
	var car := W.recorte(st, Rect2(60, 140, 960, 480), 20.0, Color("5a1a8a")); W.entra(car, "l")
	for i in NOT.size():
		var s := Control.new(); s.size = Vector2(960, 480); car.add_child(s); s.visible = i == 0
		MW.radial(s, Rect2(0, 0, 960, 480), Vector2(0.7, 0.4), [Color("ffcf6a"), Color("ff6a3a"), Color("5a1a8a")], [0.4, 1.0])
		var ry := MW.rayos(s, Vector2(672, 216), 900, 0.1, 0.0, 20.0, 7.0)
		W.img(s, "res://ui/ar/%s.webp" % NOT[i][0], Rect2(500, 20, 430, 430))
		var ts := MW.titan3d(s, NOT[i][2], Rect2(110, 0, 420, 560), 0.86, false, true)
		var cap := W.grad(s, Rect2(0, 0, 10, 70), Color("ffe25a"), Color("ffbe1a"), {"rad": 14.0, "inset_b": 7.0, "c3": Color("c27a00"), "drop": 6.0, "bw": 3.5, "sk": -0.105})
		var tl := W.t(cap, NOT[i][1], Rect2(0, 0, 10, 70), 40, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		var w := tl.get_minimum_size().x + 60
		cap.size.x = w; cap.position = Vector2(480 - w / 2, 480 - 44 - 70); tl.size.x = w
		cap.bg.size.x = w + 60; cap.mat.set_shader_parameter("sz", Vector2(w, 70)); cap.pivot_offset = Vector2(w / 2, 35)
		slides.append(s)
	var dots := Control.new(); dots.position = Vector2(480 - 68, 456); car.add_child(dots)
	for i in 3:
		var d := W.plano(dots, Rect2(i * 48, 0, 40, 10), Color(1, 1, 1, 1.0 if i == 0 else 0.4), {"rad": 5.0, "bw": 0.0}); puntos.append(d)
	var tm := Timer.new(); tm.wait_time = 3.2; tm.autostart = true; add_child(tm); tm.timeout.connect(_siguiente)
	# notas de versión
	var la := W.pan(st, Rect2(1060, 140, 480, 480)); W.entra(la, "r", 2)
	var im := W.recorte(la, Rect2(3, 3, 474, 270), 13.0, Color("1a8a3a"))
	W.vgrad(im, Rect2(0, 0, 474, 270), [[0.0, Color("5fe33a")], [1.0, Color("1a8a3a")]])
	var lg := W.img(im, "res://ui/logo.webp", Rect2(72, 35, 330, 200)); lg.rotation = deg_to_rad(-4)
	W.plano(la, Rect2(3, 270, 474, 5), W.INK, {"rad": 0.0, "bw": 0.0})
	W.tag(la, "NUEVO", Rect2(480 - 12 - 84, 12, 84, 30), "oro")
	W.t(la, "ACTUALIZACIÓN", Rect2(22, 292, 300, 26), 20, "xs", Color("ffcf3a"))
	W.sub(la, "HACE 2 DÍAS", Rect2(240, 292, 218, 26), 16, Color("b9c6ff"), HORIZONTAL_ALIGNMENT_RIGHT)
	var nv := W.t(la, "NOTAS DE LA VERSIÓN 2.3", Rect2(22, 328, 440, 80), 34, "s"); nv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nv.size = Vector2(440, 80)
	la.mouse_filter = Control.MOUSE_FILTER_STOP
	la.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): MW.ventana_ok(self, "NOVEDADES", "Ahora juegan 4 de campo + portero.\nCada arena tiene su propio estadio.\nLas recompensas llegan en sobres."))
	# tarjetas
	var nc := [["nebula", "COMUNIDAD", "¡VOTA POR LA PRÓXIMA ARENA!", 60.0], ["vikingo", "VIDEO", "CORTO: EL ORIGEN DE KRAGOR", 600.0]]
	for i in 2:
		var c := W.pan(st, Rect2(nc[i][3], 660, 500, 220)); W.entra(c, "u", 3 + i)
		var ii := W.recorte(c, Rect2(3, 3, 200, 214), 13.0, Color("2a5bd0"))
		MW.radial(ii, Rect2(0, 0, 200, 214), Vector2(0.5, 0.5), [Color("7fd0ff"), Color("2a5bd0")], [1.0])
		if ResourceLoader.exists("res://ui/c/%s.webp" % nc[i][0]): W.img(ii, "res://ui/c/%s.webp" % nc[i][0], Rect2(0, 0, 200, 214), true)
		W.plano(c, Rect2(200, 3, 5, 214), W.INK, {"rad": 0.0, "bw": 0.0})
		W.t(c, nc[i][1], Rect2(223, 18, 260, 26), 20, "xs", Color("d58bff"))
		var tt := W.t(c, nc[i][2], Rect2(223, 52, 260, 140), 30, "s"); tt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tt.vertical_alignment = VERTICAL_ALIGNMENT_TOP; tt.size = Vector2(260, 140)
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.gui_input.connect(func(e):
			if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): W.toast(st, "Próximamente"))
	# síguenos
	var sg := Control.new(); sg.position = Vector2(1150, 680); sg.size = Vector2(320, 200); st.add_child(sg); W.entra(sg, "u", 5)
	W.t(sg, "SÍGUENOS", Rect2(0, 0, 320, 50), 44, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		var b := W.btn(sg, Rect2(i * 112, 68, 96, 96), "azul", {"rad": 48.0})
		var ic := Control.new(); ic.size = Vector2(96, 92); ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(ic)
		var kk := i
		ic.draw.connect(func():
			var c0 := Vector2(48, 46)
			if kk == 0:
				var tri := PackedVector2Array([c0 + Vector2(-12, -18), c0 + Vector2(20, 0), c0 + Vector2(-12, 18)])
				ic.draw_colored_polygon(tri, Color.WHITE); var t2 := tri.duplicate(); t2.append(tri[0]); ic.draw_polyline(t2, W.INK, 4, true)
			elif kk == 1:
				ic.draw_arc(c0, 18, 0, TAU, 32, W.INK, 11, true); ic.draw_arc(c0, 18, 0, TAU, 32, Color.WHITE, 6, true); ic.draw_circle(c0, 6, Color.WHITE)
			else:
				for cp in [[W.INK, 12.0], [Color.WHITE, 6.0]]:
					ic.draw_line(c0 + Vector2(-14, -14), c0 + Vector2(14, 14), cp[0], cp[1], true); ic.draw_line(c0 + Vector2(14, -14), c0 + Vector2(-14, 14), cp[0], cp[1], true))
		b.pressed.connect(func(): W.toast(st, "Próximamente"))

func _siguiente() -> void:
	slides[k].visible = false; puntos[k].mat.set_shader_parameter("c1", Color(1, 1, 1, 0.4))
	k = (k + 1) % slides.size()
	var s: Control = slides[k]; s.visible = true; s.modulate.a = 0.0; s.scale = Vector2(1.04, 1.04); s.pivot_offset = Vector2(480, 240)
	var tw := s.create_tween(); tw.tween_property(s, "modulate:a", 1.0, 0.5); tw.parallel().tween_property(s, "scale", Vector2.ONE, 0.6)
	puntos[k].mat.set_shader_parameter("c1", Color(1, 1, 1, 1))
