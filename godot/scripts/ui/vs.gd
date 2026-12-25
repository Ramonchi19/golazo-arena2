# VS = PANT.vs de la web (p_partida.js): tu capitán contra el del rival, con sus 4 titanes, y cuenta regresiva
extends Control
var st: Control
var num: Label
var t := 5.0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var E: Dictionary = Partida.eq if not Partida.eq.is_empty() else Partida.armar_equipos()
	st = W.lienzo(self)
	# fondo azul | rojo con corte inclinado (linear-gradient 100deg)
	var f := Control.new(); f.size = Vector2(1600, 900); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; st.add_child(f)
	f.draw.connect(func():
		var tt := 79.0
		f.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(800 + tt - 3, 0), Vector2(800 - tt - 3, 900), Vector2(0, 900)]), PackedColorArray([Color("5fa8ff"), Color("1f5bff"), Color("1f5bff"), Color("4a96ff")]))
		f.draw_polygon(PackedVector2Array([Vector2(800 + tt + 3, 0), Vector2(1600, 0), Vector2(1600, 900), Vector2(800 - tt + 3, 900)]), PackedColorArray([Color("e3261c"), Color("9a1010"), Color("9a1010"), Color("d0221a")]))
		f.draw_line(Vector2(800 + tt, 0), Vector2(800 - tt, 900), W.INK, 7.0))
	_lado(E.yo, 50.0, true)
	_lado(E.riv, 1600 - 50 - 560, false)
	# VS
	var g := W.radial(st, Rect2(560, 220, 480, 400), Vector2(240, 200), [Color("fff6a0"), Color(1, 0.78, 0.16, 0.0), Color(1, 0.78, 0.16, 0.0)], [150.0, 151.0])
	g.pivot_offset = Vector2(240, 200)
	var tg := g.create_tween().set_loops(); tg.tween_property(g, "scale", Vector2(1.12, 1.12), 0.5).set_trans(Tween.TRANS_SINE); tg.tween_property(g, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	var vs := W.t(st, "VS", Rect2(640, 300, 320, 240), 170, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	vs.pivot_offset = Vector2(160, 120); vs.rotation = deg_to_rad(-6)
	vs.label_settings.outline_size = 22; vs.label_settings.shadow_offset = Vector2(0, 12); vs.label_settings.shadow_size = 22
	vs.scale = Vector2(2.4, 2.4); vs.modulate.a = 0.0
	var tw := vs.create_tween(); tw.tween_interval(0.4); tw.tween_property(vs, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(vs, "modulate:a", 1.0, 0.15)
	# cuenta
	var cu := Control.new(); cu.position = Vector2(650, 900 - 40 - 200); cu.size = Vector2(300, 200); st.add_child(cu); W.entra(cu, "u", 5)
	W.t(cu, "LA PARTIDA EMPIEZA EN", Rect2(-40, 0, 380, 34), 26, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	num = W.t(cu, "5", Rect2(0, 30, 300, 170), 150, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); num.pivot_offset = Vector2(150, 85)
	num.label_settings.outline_size = 20; num.label_settings.shadow_offset = Vector2(0, 10); num.label_settings.shadow_size = 20

func _lado(j: Dictionary, x: float, yo: bool) -> void:
	var d := "l" if yo else "r"
	var cs := [Color("a8d4ff"), Color("3b7dff"), Color("123a9c")] if yo else [Color("ffb39a"), Color("f0402c"), Color("8a0e0e")]
	var gr := Control.new(); gr.position = Vector2(x + 45, 30); gr.size = Vector2(470, 520); st.add_child(gr); W.entra(gr, d)
	W.plano(gr, Rect2(0, 0, 470, 520), W.INK, {"rad": 22.0, "drop": 10.0, "bw": 3.0})
	var cr := W.recorte(gr, Rect2(3, 3, 464, 514), 19.0, cs[2])
	MW.radial(cr, Rect2(0, 0, 464, 514), Vector2(0.5, 0.35), cs, [0.55, 1.0])
	var ts := MenuTitan.new(); cr.add_child(ts); ts.build(String(j.cap), Vector2(464, 514), Vector3(0, 2.15, 4.1), Vector3(0, 1.95, 0), 26.0)
	ts.arrastra = false
	if not yo: ts.base_rot += 0.0
	var tag := W.plano(gr, Rect2(14, 12, 130, 36), Color("ffd23a"), {"rad": 10.0, "bw": 3.0})
	W.t(tag, "CAPITÁN", Rect2(0, 0, 130, 36), 20, "0", W.INK, HORIZONTAL_ALIGNMENT_CENTER)
	var pl := W.plano(st, Rect2(x + 25, 30 + 540, 510, 78), W.INK, {"rad": 16.0, "bw": 0.0}); W.entra(pl, d, 2)
	W.t(pl, String(j.n), Rect2(22, 0, 300, 78), 36, "")
	var tr := W.t(pl, str(int(j.tr)), Rect2(300, 0, 188, 78), 30, "", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	W.img(pl, "res://ui/i/trofeo.webp", Rect2(488 - tr.get_minimum_size().x - 46, 19, 40, 40))
	var ids: Array = j.eq
	for i in mini(4, ids.size()):
		var cx := x + 25 + i * ((510 - 112) / 3.0)
		var ch := Control.new(); ch.position = Vector2(cx, 30 + 640); ch.size = Vector2(112, 140); st.add_child(ch); W.entra(ch, "u", 3 + i)
		W.plano(ch, Rect2(0, 0, 112, 140), W.INK, {"rad": 14.0, "drop": 6.0, "bw": 3.5})
		var cc := W.recorte(ch, Rect2(3.5, 3.5, 105, 133), 11.0, cs[2])
		MW.radial(cc, Rect2(0, 0, 105, 133), Vector2(0.5, 0.35), cs, [0.6, 1.0])
		if ResourceLoader.exists("res://ui/c/%s.webp" % ids[i]): W.img(cc, "res://ui/c/%s.webp" % ids[i], Rect2(0, 0, 105, 133), true)

func _process(dt: float) -> void:
	var a := int(ceil(t)); t -= dt; var b := int(ceil(t))
	if b != a and b > 0:
		num.text = str(b); num.scale = Vector2(1.5, 1.5)
		num.create_tween().tween_property(num, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if t <= 0 and OS.get_environment("VS_QUIETO") == "":
		set_process(false); UIK.cambiar("res://partido.tscn")
