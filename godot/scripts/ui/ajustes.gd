# AJUSTES = PANT.ajustes de la web (p_varios.js): barras de sonido y música, interruptores y botones.
extends Control
var st: Control
var D: Dictionary

func _ready() -> void:
	D = Partida.datos()
	if not D.has("aj"): D.aj = {"sonido": 80.0, "musica": 62.0, "vibracion": 1, "sombras": 1, "zurdo": 0, "fps": 0, "graficos": 2}
	st = MW.pantalla(self, "AJUSTES", [Color("2a7bff"), Color("1846d8")], 160.0, true)
	_riel(0, "sonido", "EFECTOS DE SONIDO", "res://ui/i/sonido.webp")
	_riel(1, "musica", "MÚSICA", "res://ui/caras/nota.png")
	var cw := (1280.0 - 4 * 24) / 5.0
	var ops := [["VIBRACIÓN", "vibracion"], ["SOMBRAS", "sombras"], ["MODO ZURDO", "zurdo"], ["MEDIDOR FPS", "fps"]]
	for i in 4:
		var x := 160 + i * (cw + 24)
		var g := Control.new(); g.position = Vector2(x, 418); g.size = Vector2(cw, 120); st.add_child(g); W.entra(g, "u", 2 + i)
		W.t(g, ops[i][0], Rect2(0, 0, cw, 26), 24, "xs", Color("cfe0ff"), HORIZONTAL_ALIGNMENT_CENTER)
		var k: String = ops[i][1]
		MW.sw(g, Rect2(0, 34, cw, 80), ["SÍ", "NO"], 0 if int(D.aj[k]) == 1 else 1, 32, func(s): D.aj[k] = 1 if s == 0 else 0; Partida.guardar())
	var g5 := Control.new(); g5.position = Vector2(160 + 4 * (cw + 24), 418); g5.size = Vector2(cw, 120); st.add_child(g5); W.entra(g5, "u", 6)
	W.t(g5, "GRÁFICOS", Rect2(0, 0, cw, 26), 24, "xs", Color("cfe0ff"), HORIZONTAL_ALIGNMENT_CENTER)
	MW.sw(g5, Rect2(0, 34, cw, 80), ["BAJA", "MEDIA", "ALTA"], int(D.aj.graficos), 20, func(s): D.aj.graficos = s; D.erase("auto"); Partida.guardar())
	var bts := ["IDIOMA\nESPAÑOL", "CONTROLES", "CÓMO JUGAR", "AYUDA Y\nSOPORTE", "CRÉDITOS", "PRIVACIDAD", "CONDICIONES", "PRUEBA DE\nCONEXIÓN", "CUENTA\nGOOGLE ✓", "CERRAR\nSESIÓN"]
	for i in bts.size():
		var x := 160 + (i % 5) * (cw + 24); var y := 556 + (i / 5) * (108 + 24)
		var b := W.btn(st, Rect2(x, y, cw, 108), "rojo" if i == 9 else "azul"); W.entra(b, "u", 7 + i)
		var l := W.t(b, bts[i], Rect2(6, 0, cw - 12, 104), 28, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		var nombre: String = bts[i].replace("\n", " ")
		b.pressed.connect(func(): _boton(nombre))

func _riel(i: int, k: String, lbl: String, icono: String) -> void:
	var y := 150.0 + i * 130.0
	var fila := Control.new(); fila.position = Vector2(160, y); fila.size = Vector2(1280, 96); st.add_child(fila); W.entra(fila, "l", i)
	# rombo blanco con el ícono
	var rom := Control.new(); rom.position = Vector2(0, -8); rom.size = Vector2(96, 96); fila.add_child(rom)
	var cuad := W.plano(rom, Rect2(0, 0, 96, 96), Color.WHITE, {"rad": 14.0, "bw": 3.5, "drop": 6.0}); cuad.rotation = deg_to_rad(45)
	W.img(rom, icono, Rect2(13, 13, 70, 70))
	var rx := 96.0 + 22; var rw := 1280.0 - rx
	var riel := MW.hueco(fila, Rect2(rx, 0, rw, 80), 14.0)
	W.t(fila, lbl, Rect2(rx, -40, rw, 34), 30, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var v: float = float(D.aj[k]) / 100.0
	var lleno := W.grad(riel, Rect2(0, 0, rw * v, 80), Color("7cf04a"), Color("3fcb27"), {"rad": 14.0, "inset_b": 7.0, "c3": Color("178a10"), "inset_t": 3.0, "it_a": 0.5, "bw": 0.0})
	var per := W.btn(riel, Rect2(rw * v - 90, -8, 180, 96), "verde")
	W.img(per, "res://ui/caras/flechas.png", Rect2(42, 24, 96, 48))
	riel.mouse_filter = Control.MOUSE_FILTER_STOP
	var mueve := func(px: float):
		var nv := clampf(px / rw, 0.0, 1.0)
		D.aj[k] = round(nv * 100.0)
		lleno.size.x = rw * nv; lleno.bg.size.x = rw * nv + 60; lleno.mat.set_shader_parameter("sz", Vector2(rw * nv, 80))
		per.position.x = rw * nv - 90; per._y0 = per.position.y
	riel.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or e is InputEventScreenTouch: mueve.call(e.position.x)
		elif (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT) or e is InputEventScreenDrag: mueve.call(e.position.x)
		if (e is InputEventMouseButton and not e.pressed) or (e is InputEventScreenTouch and not e.pressed): Partida.guardar())
	per.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _boton(n: String) -> void:
	match n:
		"CÓMO JUGAR": MW.ventana_ok(self, "CÓMO JUGAR", "Joystick: mueve a tu titán. Con balón: tiro (mantén para cargar), pase y centro.\nSin balón: entrada y cambiar de jugador. Poderes: toca una carta y luego la cancha.")
		"CRÉDITOS": MW.ventana_ok(self, "CRÉDITOS", "Titan Crashers\nHecho con cariño en México.")
		_: W.toast(st, "Próximamente")
