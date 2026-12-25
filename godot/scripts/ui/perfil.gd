# PERFIL = PANT.perfil de la web (p_perfil.js): carta con tu capitán y tus números
extends Control
var st: Control

func _ready() -> void:
	var D := Partida.datos()
	st = MW.pantalla(self, "PERFIL", [Color("2a7bff"), Color("1f5bff")], 110.0)
	# mitad morada (degradado de 110° con corte duro al 46%)
	var mor := Polygon2D.new(); mor.polygon = PackedVector2Array([Vector2(960, 0), Vector2(1600, 0), Vector2(1600, 900), Vector2(640, 900)])
	mor.vertex_colors = PackedColorArray([Color("3a1fc0"), Color("2a14a0"), Color("2a14a0"), Color("3a1fc0")])
	st.add_child(mor); st.move_child(mor, 1)
	var heroe := String(D.get("heroe", "leon"))
	# carta
	var ca := Control.new(); ca.position = Vector2(70, 150); ca.size = Vector2(620, 690); ca.pivot_offset = Vector2(310, 345); ca.rotation = deg_to_rad(-2); st.add_child(ca); W.entra(ca, "l")
	W.plano(ca, Rect2(0, 0, 620, 690), W.INK, {"rad": 20.0, "drop": 10.0, "soft": Vector3(24, 40, 0.4), "bw": 3.0})
	var cr := W.recorte(ca, Rect2(3, 3, 614, 684), 17.0, Color("1a3fc0"))
	MW.radial(cr, Rect2(0, 0, 614, 684), Vector2(0.5, 0.35), [Color("7fd0ff"), Color("2a6bff"), Color("1a3fc0")], [0.55, 1.0])
	MW.rayos(cr, Vector2(307, 274), 800, 0.09, 0.0, 20.0, 7.0)
	MW.titan3d(cr, heroe, Rect2(57, 60, 500, 510), 0.92, true, true)
	var av := W.plano(ca, Rect2(30, 30, 120, 120), Color("1d3fc0"), {"rad": 16.0, "bw": 3.5, "drop": 6.0})
	W.img(av, "res://ui/i/avatar-%s.webp" % ("leon"), Rect2(4, 4, 112, 112))
	W.t(ca, "#TC" + str(abs(hash(String(D.nombre))) % 100000000).pad_zeros(8).substr(0, 6), Rect2(30, 166, 300, 26), 22, "xs", Color("9fd0ff"))
	var pl := W.plano(ca, Rect2(3, 690 - 123, 614, 120), W.INK, {"rad": 0.0, "rads": Vector4(0, 0, 17, 17), "bw": 0.0})
	W.t(pl, String(D.nombre).to_upper(), Rect2(24, 0, 380, 120), 44, "")
	var ed := W.btn(pl, Rect2(390, 30, 60, 60), "oro", {"rad": 30.0}); ed.mat.set_shader_parameter("c1", Color.WHITE); ed.mat.set_shader_parameter("c2", Color("dfe6ff")); ed.mat.set_shader_parameter("c3", Color("9aa6d6"))
	W.img(ed, "res://ui/caras/lapiz.png", Rect2(13, 11, 34, 34))
	ed.pressed.connect(func(): UIK.cambiar("res://nombre.tscn"))
	for i in 2:
		var sl := W.plano(pl, Rect2(464 + i * 74, 25, 70, 70), Color(0, 0, 0, 0), {"rad": 12.0, "bw": 4.0, "ink": Color(1, 1, 1, 0.5)})
		W.t(sl, "+", Rect2(0, 0, 70, 66), 44, "0", Color("9fb6ff"), HORIZONTAL_ALIGNMENT_CENTER)
	# números
	var tro := int(D.trofeos); var rec := maxi(int(D.get("record", 0)), tro)
	var p1 := W.pan(st, Rect2(760, 140, 424, 190)); W.entra(p1, "r", 1)
	_grande(p1, "CAMINO DE TROFEOS", str(tro), "ARENA: " + _arena(tro), Color.WHITE)
	var p2 := W.pan(st, Rect2(1206, 140, 354, 190)); W.entra(p2, "r", 2)
	_grande(p2, "RÉCORD", str(rec), "TEMPORADA 1", Color("ffd23a"))
	var tits: Array = D.titanes
	var p3 := W.pan(st, Rect2(760, 352, 800, 206)); W.entra(p3, "r", 3)
	W.t(p3, "TITANES", Rect2(22, 18, 400, 30), 26, "xs", Color("cfe0ff"))
	W.t(p3, "%d / %d CONSEGUIDOS" % [tits.size(), Partida.titanes().size()], Rect2(380, 18, 398, 30), 26, "xs", Color("7fe3ff"), HORIZONTAL_ALIGNMENT_RIGHT)
	for i in mini(5, tits.size()):
		var c := MW.retrato(p3, tits[i], Rect2(22 + i * 108, 62, 96, 120), 12.0); MW.marco(p3, Rect2(22 + i * 108, 62, 96, 120), 12.0)
	var mas := W.plano(p3, Rect2(22 + 5 * 108, 62, 96, 120), Color(0, 0, 0, 0.35), {"rad": 12.0, "bw": 3.0})
	W.t(mas, "+%d" % maxi(0, Partida.titanes().size() - mini(5, tits.size())), Rect2(0, 0, 96, 120), 44, "0", Color("9fb6ff"), HORIZONTAL_ALIGNMENT_CENTER)
	mas.mouse_filter = Control.MOUSE_FILTER_STOP
	mas.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): UIK.cambiar("res://titanes.tscn"))
	var p4 := W.pan(st, Rect2(760, 580, 800, 176)); W.entra(p4, "r", 4)
	W.t(p4, "VICTORIAS", Rect2(22, 18, 400, 30), 26, "xs", Color("cfe0ff"))
	var vs := [["balon", int(D.get("victorias", 0)), "1 VS 1"], ["estrella", int(D.get("mvp", 0)), "MVP"], ["super-tiro", int(D.get("goles", 0)), "GOLES"]]
	var hw := (800 - 44 - 36) / 3.0
	for i in 3:
		var h := MW.hueco(p4, Rect2(22 + i * (hw + 18), 62, hw, 96))
		W.img(h, "res://ui/i/%s.webp" % vs[i][0], Rect2(18, 18, 60, 60))
		var n := W.t(h, str(vs[i][1]), Rect2(92, 0, 120, 96), 44, "")
		W.sub(h, vs[i][2], Rect2(92 + n.get_minimum_size().x + 12, 0, 120, 96), 20, Color("b9c6ff"))

func _grande(p: Control, lbl: String, v: String, sub: String, col: Color) -> void:
	W.t(p, lbl, Rect2(22, 18, 380, 30), 26, "xs", Color("cfe0ff"))
	W.img(p, "res://ui/i/trofeo.webp", Rect2(22, 58, 90, 90))
	W.t(p, v, Rect2(122, 54, 280, 96), 76, "", col)
	W.sub(p, sub, Rect2(22, 152, 380, 26), 20, Color("b9c6ff"))

func _arena(tro: int) -> String:
	var A := [[0, "ENTRENAMIENTO"], [300, "BOSQUE"], [600, "PUEBLO"], [1000, "PLAYA"], [1500, "DESIERTO"], [2100, "TUNDRA"], [2800, "VOLCÁN"], [3600, "LEYENDAS"]]
	var n := "ENTRENAMIENTO"
	for a in A:
		if tro >= int(a[0]): n = a[1]
	return n
