# BUSCANDO RIVAL = PANT.buscar de la web (p_partida.js)
extends Control
var st: Control
var bt: Label
var reloj: Label
var t := 0.0
var hay := 2.5
var listo := false
var pts := []

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var E := Partida.armar_equipos()
	hay = 2.5 + randf() * 2.0
	st = W.lienzo(self)
	W.vgrad(st, Rect2(0, 0, 1600, 900), [[0.0, Color("2a1050")], [0.4, Color("7a2a8a")], [0.75, Color("ff7a45")], [1.0, Color("ffc65a")]])
	# sol de rayas
	var sol := Control.new(); sol.position = Vector2(560, 250); sol.size = Vector2(480, 480); sol.mouse_filter = Control.MOUSE_FILTER_IGNORE; st.add_child(sol)
	sol.draw.connect(func():
		var y := 0.0
		while y < 480.0:
			var y2 := minf(y + 34, 480.0)
			var a := 0.85 * clampf((0.95 - (y + 17) / 480.0) / 0.55, 0.0, 1.0)
			for yy in range(int(y), int(y2), 2):
				var dy := yy + 1 - 240.0; var hw := sqrt(maxf(0.0, 240.0 * 240.0 - dy * dy))
				sol.draw_rect(Rect2(240 - hw, yy, hw * 2, 2), Color(1, 0.95, 0.63, a))
			y += 48.0)
	for q in [["a3", Vector2(120, 120), 260.0, 0.0], ["a5", Vector2(1180, 90), 280.0, 3.0]]:
		var im := W.img(st, "res://ui/ar/%s.webp" % q[0], Rect2(q[1], Vector2(q[2], q[2]))); im.modulate.a = 0.9
		var tw := im.create_tween().set_loops(); tw.tween_interval(q[3] * 0.0); tw.tween_property(im, "position:y", q[1].y - 14, 3.0).set_trans(Tween.TRANS_SINE); tw.tween_property(im, "position:y", q[1].y, 3.0).set_trans(Tween.TRANS_SINE)
	W.plano(st, Rect2(0, 564, 1600, 6), Color("ff9a5a"), {"rad": 0.0, "bw": 0.0})
	W.vgrad(st, Rect2(0, 570, 1600, 330), [[0.0, Color("3a1846")], [1.0, Color("140a22")]])
	MW.titan3d(st, String(E.yo.cap), Rect2(540, 10, 520, 640), 0.82, true, true)
	var bx := Control.new(); bx.position = Vector2(0, 40); bx.size = Vector2(1600, 80); st.add_child(bx); W.entra(bx, "d")
	bt = W.t(bx, "BUSCANDO RIVAL", Rect2(0, 0, 1600, 80), 64, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var w := bt.get_minimum_size().x
	for i in 3:
		var p := W.t(bx, ".", Rect2(800 + w / 2 + i * 22, 0, 30, 80), 64, "xl"); pts.append(p)
		var tw := p.create_tween().set_loops(); tw.tween_interval(i * 0.2)
		tw.tween_property(p, "modulate:a", 1.0, 0.25); tw.parallel().tween_property(p, "position:y", -10.0, 0.25)
		tw.tween_property(p, "modulate:a", 0.2, 0.5); tw.parallel().tween_property(p, "position:y", 0.0, 0.5); tw.tween_interval(0.45 - i * 0.2)
	reloj = W.t(st, "0:00", Rect2(0, 130, 1600, 44), 34, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); reloj.modulate.a = 0.9; W.entra(reloj, "d", 1)
	var tip := W.t(st, "Mantén presionado el tiro para cargarlo: entre más cargado, más fuerte sale el balón.", Rect2(300, 900 - 44 - 80, 1000, 80), 30, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tip.size = Vector2(1000, 80); W.entra(tip, "u", 2)
	var sa := W.btn(st, Rect2(40, 900 - 36 - 96, 220, 96), "rojo"); W.t(sa, "SALIR", Rect2(0, 0, 220, 92), 40, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); W.entra(sa, "l")
	sa.pressed.connect(func(): UIK.cambiar("res://lobby.tscn"))
	var ru := WBox.new(); st.add_child(ru); ru.setup(Rect2(1440, 750, 110, 110), 3, [Color("ffd23a"), Color("ffd23a"), Color("c27a00")], {"rad": 55.0, "drop": 0.0, "inset_b": 0.0, "inset_t": 0.0, "soft": Vector3.ZERO, "ring_w": 0.0, "rctr": Vector2(0.5, 0.5), "rr": 1.0})
	W.img(ru, "res://ui/i/balon.webp", Rect2(20, 20, 70, 70))
	var arco := Control.new(); arco.position = Vector2(55, 55); arco.mouse_filter = Control.MOUSE_FILTER_IGNORE; ru.add_child(arco)
	arco.draw.connect(func(): arco.draw_arc(Vector2.ZERO, 65, -PI / 2, 0, 24, Color("ffd23a"), 8, true))
	var ta := arco.create_tween().set_loops(); ta.tween_property(arco, "rotation", TAU, 1.0).from(0.0)

func _process(dt: float) -> void:
	t += dt
	if not listo: reloj.text = "0:%02d" % int(t)
	if not listo and t > hay:
		listo = true; bt.text = "¡RIVAL ENCONTRADO!"; bt.label_settings.font_color = Color("8dff5c")
		for p in pts: p.visible = false
		bt.pivot_offset = Vector2(800, 40); bt.scale = Vector2(1.2, 1.2); bt.create_tween().tween_property(bt, "scale", Vector2.ONE, 0.4)
		get_tree().create_timer(1.1).timeout.connect(func(): UIK.cambiar("res://vs.tscn"))
