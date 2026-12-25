# CAMBIAR NOMBRE = PANT.nombre de la web (p_perfil.js)
extends Control
var st: Control

func _ready() -> void:
	var D := Partida.datos()
	st = MW.pantalla(self, "CAMBIAR NOMBRE", [Color("2a7bff"), Color("1846d8")], 160.0, true)
	var ts := MW.titan3d(st, String(D.get("heroe", "leon")), Rect2(10, 230, 520, 670), 0.95, true, true); W.entra(ts, "l")
	var l := W.t(st, "¡No uses tu nombre real! Escribe un apodo nuevo:", Rect2(560, 300, 920, 40), 30, "s", Color("7fe3ff"), HORIZONTAL_ALIGNMENT_CENTER); W.entra(l, "u")
	var caja := W.grad(st, Rect2(560, 362, 920, 110), Color.WHITE, Color("e9eeff"), {"rad": 16.0, "bw": 3.5, "drop": 7.0}); W.entra(caja, "u", 1)
	var le := LineEdit.new(); le.position = Vector2(10, 5); le.size = Vector2(900, 100); le.max_length = 15; le.text = String(D.nombre).to_upper()
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER; le.add_theme_font_override("font", W.FONT); le.add_theme_font_size_override("font_size", 44)
	le.add_theme_color_override("font_color", Color("18245a")); le.add_theme_color_override("caret_color", Color("18245a"))
	var vacio := StyleBoxEmpty.new(); for k in ["normal", "focus", "read_only"]: le.add_theme_stylebox_override(k, vacio)
	caja.add_child(le)
	var b := W.btn(st, Rect2(810, 532, 420, 110), "azul"); W.t(b, "CONTINUAR", Rect2(0, 0, 420, 106), 46, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); W.entra(b, "u", 2)
	b.pressed.connect(func():
		var n := le.text.strip_edges()
		if n.length() < 3: W.toast(st, "Mínimo 3 letras"); return
		D.nombre = n; Partida.guardar(); UIK.atras())
	le.text_submitted.connect(func(_t): b.pressed.emit())
