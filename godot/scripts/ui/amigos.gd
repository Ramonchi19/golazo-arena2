# AMIGOS = PANT.amigos de la web (p_perfil.js)
extends Control
var st: Control

func _ready() -> void:
	var D := Partida.datos()
	st = MW.pantalla(self, "AMIGOS", [Color("2a7bff"), Color("1846d8")], 160.0)
	var tabs := [["AMIGOS", "oro"], ["SUGERIDOS", "gris"], ["INVITACIONES", "gris"]]
	for i in 3:
		var b := W.btn(st, Rect2(30, 140 + i * 114, 320, 96), tabs[i][1], {"sk": -0.105}); W.t(b, tabs[i][0], Rect2(0, 0, 320, 92), 32, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); W.entra(b, "l", i)
		if i == 2: W.badge(b, "3")
		if i > 0: b.pressed.connect(func(): W.toast(st, "Próximamente"))
	var cab := W.t(st, "AMIGOS (3)", Rect2(400, 140, 600, 40), 34, ""); W.entra(cab, "u")
	var am := [["ramoncasr", "avatar-dragon", "10214", "En línea", Color("8dff5c")], [String(D.nombre), "avatar-leon", str(int(D.trofeos)), "", Color.WHITE], ["ElChaparro", "avatar-lobo", "2310", "Jugando · Volcán", Color("ffcf3a")], ["Mariana_9", "avatar-aguila", "5120", "Hace 2 h", Color("9fb6ff")]]
	for i in am.size():
		var yo: bool = am[i][3] == ""
		var y := 196 + i * 120.0
		var r: WBox
		if yo: r = W.grad(st, Rect2(400, y, 1140, 104), Color("ffe25a"), Color("ffc21a"), {"rad": 16.0, "inset_b": 7.0, "c3": Color("c27a00"), "drop": 7.0, "bw": 3.0})
		else: r = W.pan(st, Rect2(400, y, 1140, 104))
		W.entra(r, "r", i + 1)
		var av := W.plano(r, Rect2(10, 12, 80, 80), Color("1d3fc0"), {"rad": 12.0, "bw": 3.0}); W.img(av, "res://ui/i/%s.webp" % am[i][1], Rect2(3, 3, 74, 74))
		W.t(r, am[i][0], Rect2(108, 14 if not yo else 0, 600, 44 if not yo else 104), 34, "s")
		if not yo: W.t(r, "● " + am[i][3], Rect2(108, 60, 600, 26), 20, "xs", am[i][4])
		var tx := 1140 - 22 - (170 if not yo else 0)
		var nt := W.t(r, am[i][2], Rect2(tx - 200, 0, 200, 104), 36, "", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		W.img(r, "res://ui/i/trofeo.webp", Rect2(tx - nt.get_minimum_size().x - 60, 26, 52, 52))
		if not yo:
			var bb := W.btn(r, Rect2(1140 - 22 - 150, 16, 150, 72), "verde"); W.t(bb, "INVITAR" if i == 0 else "VER", Rect2(0, 0, 150, 68), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			bb.pressed.connect(func(): W.toast(st, "Próximamente"))
	var add := W.btn(st, Rect2(30, 740, 320, 120), "verde"); W.entra(add, "u", 3)
	W.img(add, "res://ui/i/invitar.webp", Rect2(118, -40, 84, 84)); W.t(add, "AÑADIR AMIGO", Rect2(0, 44, 320, 70), 34, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	add.pressed.connect(func(): W.toast(st, "Próximamente"))
