# RANKING = PANT.ranking de la web (p_varios.js)
extends Control
const RANK := [["El Titán MX", "MX", "Los Volcanes", 12840, "leon"], ["ZurdoKing", "AR", "Tango FC", 12611, "zurdito"], ["NébulaGG", "ES", "Galaxia", 12477, "nebula"],
	["Kenshi_77", "CO", "Ronin Club", 11980, "ciclon"], ["La Muralla", "MX", "Los Volcanes", 11804, "muralla"], ["VoltRápido", "CL", "Rayos", 11650, "turbo"]]
var st: Control

func _ready() -> void:
	var D := Partida.datos()
	st = MW.pantalla(self, "RANKING", [Color("4a8bff"), Color("1f5bff"), Color("1638c0")], 160.0)
	# segmentos
	var s1 := Control.new(); s1.position = Vector2(40, 140); s1.size = Vector2(520, 96); st.add_child(s1); W.entra(s1, "l", 0)
	var m := W.btn(s1, Rect2(0, 0, 260, 96), "oro", {"sk": -0.1405, "rads": Vector4(14, 0, 0, 14)})
	W.img(m, "res://ui/i/balon.webp", Rect2(26, 20, 56, 56)); W.t(m, "MUNDIAL", Rect2(86, 0, 170, 92), 32, "s")
	var mx := W.btn(s1, Rect2(260, 0, 260, 96), "gris", {"sk": -0.1405, "rads": Vector4(0, 14, 14, 0)})
	W.t(mx, "MÉXICO", Rect2(36, 0, 150, 92), 32, "s"); MW.bandera_mx(mx, Rect2(186, 32, 42, 28))
	mx.pressed.connect(func(): W.toast(st, "Próximamente"))
	var s2 := Control.new(); s2.position = Vector2(40, 262); s2.size = Vector2(520, 96); st.add_child(s2); W.entra(s2, "l", 1)
	var nombres := ["TROFEOS", "CLUBES", "TITANES"]
	for i in 3:
		var rd := Vector4(14 if i == 0 else 0, 14 if i == 2 else 0, 14 if i == 2 else 0, 14 if i == 0 else 0)
		var b := W.btn(s2, Rect2(i * 173.3, 0, 173.3, 96), "oro" if i == 0 else "gris", {"sk": -0.1405, "rads": rd})
		W.t(b, nombres[i], Rect2(0, 0, 173, 92), 26, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		if i > 0: b.pressed.connect(func(): W.toast(st, "Próximamente"))
	var pn := W.pan(st, Rect2(40, 384, 520, 362)); W.entra(pn, "l", 2)
	W.sub(pn, "TEMPORADA TERMINA EN", Rect2(0, 22, 520, 26), 22, Color("b9c6ff"), HORIZONTAL_ALIGNMENT_CENTER)
	W.t(pn, "12 d 4 h", Rect2(0, 56, 520, 60), 54, "", Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER)
	W.img_sombra(pn, "res://ui/i/trofeo.webp", Rect2(175, 128, 170, 170), 8, 0.35)
	W.t(pn, "TOP 100 = TROFEO DORADO", Rect2(0, 304, 520, 34), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	# lista
	var li := W.pan(st, Rect2(600, 130, 960, 746), true); W.entra(li, "r", 0)
	for i in RANK.size():
		_fila(li, 14 + i * 98, i, RANK[i][0], RANK[i][1], RANK[i][2], int(RANK[i][3]), RANK[i][4], false)
	_fila(li, 746 - 14 - 88, -1, String(D.nombre).to_upper(), "MX", "SIN CLUB", int(D.trofeos), String(D.get("heroe", "leon")), true)

func _fila(li: Control, y: float, i: int, n: String, pais: String, club: String, tro: int, pj: String, yo: bool) -> void:
	var a := Color("ffb04a") if yo else Color("5a6aa3"); var b := Color("ff7a1a") if yo else Color("46558f")
	var r := W.grad(li, Rect2(14, y, 932, 88), a, b, {"rad": 14.0, "inset_b": 7.0 if yo else 6.0, "c3": Color("b84a00") if yo else Color(0, 0, 0, 0.25), "drop": 5.0, "bw": 3.0})
	W.entra(r, "u" if yo else "r", 12 if yo else i + 1)
	if i >= 0 and i < 3:
		var cs := [[Color("fff3a0"), Color("ffc21a")], [Color("ffffff"), Color("b8c6dd")], [Color("ffd0a0"), Color("d77a2a")]]
		var md := WBox.new(); r.add_child(md); md.setup(Rect2(10, 11, 66, 66), 3, [cs[i][0], cs[i][1], cs[i][1]], {"rad": 33.0, "drop": 0.0, "inset_b": 5.0, "inset_t": 0.0, "soft": Vector3.ZERO, "ring_w": 0.0, "rctr": Vector2(0.35, 0.3)})
	W.t(r, "—" if i < 0 else str(i + 1), Rect2(10, 11, 66, 66), 34, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	MW.retrato(r, pj, Rect2(92, 10, 68, 68), 12.0); MW.marco(r, Rect2(92, 10, 68, 68), 12.0)
	var nl := W.t(r, n, Rect2(176, 10, 440, 36), 30, "s")
	MW.bandera(r, pais, Rect2(176 + minf(nl.get_minimum_size().x, 400) + 12, 18, 30, 20))
	W.t(r, club.to_upper(), Rect2(176, 48, 440, 26), 19, "xs", Color("fff4d0") if yo else Color("cfe0ff"))
	var nt := W.t(r, _miles(tro), Rect2(932 - 20 - 180, 0, 180, 88), 34, "", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	W.img(r, "res://ui/i/trofeo.webp", Rect2(932 - 20 - nt.get_minimum_size().x - 52, 20, 48, 48))

func _miles(n: int) -> String:
	var s := str(n); var o := ""
	while s.length() > 3: o = "," + s.substr(s.length() - 3) + o; s = s.substr(0, s.length() - 3)
	return s + o
