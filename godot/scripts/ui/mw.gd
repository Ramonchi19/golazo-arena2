# Piezas extra de las pantallas del menú web (assets/menu/p_*.js) que no estaban en W.
class_name MW

# fondo + barra de arriba (header de nucleo.js); sin_dinero = header('', {sinDinero:true})
static func pantalla(c: Control, titulo: String, cols: Array, ang := 160.0, sin_dinero := false) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	var st := W.lienzo(c)
	W.fondo(st, cols, ang, 0.45, true)
	var D := Partida.datos()
	var bk := W.btn(st, Rect2(0, 1, 104, 84), "back", {"rads": Vector4(0, 0, 18, 0)}); W.ico(bk, "atras", Rect2(26, 22, 52, 52)); bk.pressed.connect(UIK.atras); W.entra(bk, "l")
	if titulo != "":
		var tl := W.t(st, titulo, Rect2(122, 14, 900, 70), 58, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.105); W.entra(tl, "l", 1)
	if not sin_dinero:
		var c1 := W.cur(st, Rect2(1122, 30, 170, 52), "res://ui/i/moneda.webp", str(int(D.monedas)))
		var c2 := W.cur(st, Rect2(1308, 30, 170, 52), "res://ui/i/gema.webp", str(int(D.gemas)), true)
		W.entra(c1, "d"); W.entra(c2, "d")
	var hm := W.btn(st, Rect2(1496, 1, 104, 84), "back", {"rads": Vector4(0, 0, 0, 18)}); W.ico(hm, "casa", Rect2(26, 22, 52, 52)); hm.pressed.connect(func(): UIK.cambiar("res://lobby.tscn")); W.entra(hm, "r")
	return st

# .hueco: rgba(5,10,40,.55) con sombra interior arriba
static func hueco(p: Node, r: Rect2, rad := 12.0) -> WBox:
	return W.plano(p, r, Color(5 / 255.0, 10 / 255.0, 40 / 255.0, 0.55), {"rad": rad, "inset_t": 4.0, "it_a": 0.0})

# .sw: interruptor de varias opciones (SÍ/NO, BAJA/MEDIA/ALTA); al tocar llama cb(i)
static func sw(p: Node, r: Rect2, ops: Array, sel: int, fs := 32, cb := Callable()) -> Control:
	var caja := W.plano(p, r, Color("2a376b"), {"rad": 14.0, "drop": 6.0, "bw": 3.0})
	caja.mouse_filter = Control.MOUSE_FILTER_STOP
	var w := r.size.x / ops.size()
	var partes := []
	var pinta := func(k: int):
		for i in partes.size():
			var pr: Array = partes[i]
			(pr[0] as CanvasItem).visible = i == k
	for i in ops.size():
		var on := W.grad(caja, Rect2(i * w + 2, 2, w - 4, r.size.y - 4), Color("7cf04a"), Color("3fcb27"), {"rad": 11.0, "inset_b": 6.0, "c3": Color("178a10")})
		W.t(caja, ops[i], Rect2(i * w, 0, w, r.size.y), fs, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		partes.append([on])
	pinta.call(sel)
	caja.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			var k := clampi(int(e.position.x / w), 0, ops.size() - 1)
			if ops.size() == 2 and k == sel: k = 1 - sel
			sel = k; pinta.call(k)
			if cb.is_valid(): cb.call(k))
	return caja

# titán 3D respirando (en lugar de las imágenes de cuerpo de la web): llena el rectángulo, pies abajo
static func titan3d(p: Node, id: String, r: Rect2, ocupa := 0.86, girar := true, contorno := true) -> MenuTitan:
	var ts := MenuTitan.new(); p.add_child(ts); ts.position = r.position
	var fov := 26.0; var alto := 2.8
	var vis := alto / ocupa
	var d := (vis * 0.5) / tan(deg_to_rad(fov * 0.5))
	var cy := vis * 0.5 - (vis - alto) * 0.35
	ts.build(id, r.size, Vector3(0, cy + 0.12, d), Vector3(0, cy, 0), fov, alto, contorno)
	ts.arrastra = girar
	return ts

# imagen redondeada recortada (retratos .av / .c)
static func retrato(p: Node, id: String, r: Rect2, rad := 12.0, fondo := Color("1d3fc0")) -> Panel:
	var m := W.recorte(p, r, rad, fondo)
	var path := "res://ui/c/%s.webp" % id
	if ResourceLoader.exists(path): W.img(m, path, Rect2(Vector2.ZERO, r.size), true)
	return m

# borde de tinta alrededor (para .av, .c)
static func marco(p: Node, r: Rect2, rad := 12.0, grueso := 3.0) -> WBox:
	return W.plano(p, r, Color(0, 0, 0, 0), {"rad": rad, "bw": grueso})

static func cara(p: Node, tipo: String, col: String, r: Rect2) -> TextureRect:
	return W.img(p, "res://ui/caras/cara_%s_%s.png" % [tipo, col], r)

static func ventana_ok(c: Control, titulo: String, texto: String) -> void:
	var velo := ColorRect.new(); velo.color = Color(0.02, 0.03, 0.12, 0.7); velo.size = Vector2(1600, 900); velo.mouse_filter = Control.MOUSE_FILTER_STOP
	var st: Control = c.get_child(0) if c.get_child_count() > 0 else c
	st.add_child(velo)
	var v := W.pan(velo, Rect2(420, 230, 760, 400))
	W.t(v, titulo, Rect2(0, 24, 760, 60), 44, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var tx := W.sub(v, texto, Rect2(50, 100, 660, 170), 26, Color("dfe8ff"), HORIZONTAL_ALIGNMENT_CENTER)
	tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var ok := W.btn(v, Rect2(230, 290, 300, 84), "verde"); W.t(ok, "OK", Rect2(0, 0, 300, 84), 38, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	ok.pressed.connect(velo.queue_free)

# texto con varias líneas centradas en un botón
static func esc(n: String) -> String:
	return "res://%s.tscn" % n

# banderas dibujadas (los emojis no salen con la letra del juego)
static func bandera(p: Node, pais: String, r: Rect2) -> Control:
	if pais == "MX": return bandera_mx(p, r)
	var c := Control.new(); c.position = r.position; c.size = r.size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(c)
	var F := {"AR": [[Color("74acdf"), Color.WHITE, Color("74acdf")], 0], "ES": [[Color("c60b1e"), Color("ffc400"), Color("ffc400"), Color("c60b1e")], 0],
		"CO": [[Color("fcd116"), Color("fcd116"), Color("003893"), Color("ce1126")], 0], "CL": [[Color.WHITE, Color("d52b1e")], 1],
		"PE": [[Color("d91023"), Color.WHITE, Color("d91023")], 2], "US": [[Color("b22234"), Color.WHITE, Color("b22234"), Color.WHITE, Color("b22234")], 0], "VE": [[Color("ffcc00"), Color("00247d"), Color("cf142b")], 0]}
	c.draw.connect(func():
		var f: Array = F.get(pais, [[Color("9fb6ff")], 0])
		var cs: Array = f[0]
		if int(f[1]) == 2:
			var w := r.size.x / cs.size()
			for i in cs.size(): c.draw_rect(Rect2(i * w, 0, w, r.size.y), cs[i])
		else:
			var h := r.size.y / cs.size()
			for i in cs.size(): c.draw_rect(Rect2(0, i * h, r.size.x, h), cs[i])
			if int(f[1]) == 1: c.draw_rect(Rect2(0, 0, r.size.x * 0.36, r.size.y / 2), Color("0039a6"))
		c.draw_rect(Rect2(Vector2.ZERO, r.size), W.INK, false, 2.0))
	return c

static func bandera_mx(p: Node, r: Rect2) -> Control:
	var c := Control.new(); c.position = r.position; c.size = r.size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(c)
	c.draw.connect(func():
		var w := r.size.x / 3.0
		c.draw_rect(Rect2(0, 0, w, r.size.y), Color("16a34a")); c.draw_rect(Rect2(w, 0, w, r.size.y), Color.WHITE); c.draw_rect(Rect2(w * 2, 0, w, r.size.y), Color("dc2626"))
		c.draw_circle(Vector2(r.size.x / 2, r.size.y / 2), r.size.y * 0.16, Color("8a5a2a"))
		c.draw_rect(Rect2(Vector2.ZERO, r.size), W.INK, false, 2.0))
	return c

# rayos que giran (repeating-conic-gradient)
static func rayos(p: Node, ctr: Vector2, radio: float, alfa := 0.14, vel := 0.2, paso := 18.0, ancho := 7.0) -> Control:
	var c := Control.new(); c.position = ctr; c.size = Vector2.ZERO; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(c)
	c.draw.connect(func():
		var a := 0.0
		while a < 360.0:
			var a0 := deg_to_rad(a); var a1 := deg_to_rad(a + ancho)
			c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * radio, Vector2(cos(a1), sin(a1)) * radio]), Color(1, 1, 1, alfa))
			a += paso)
	var tw := c.create_tween().set_loops(); tw.tween_property(c, "rotation", TAU, TAU / maxf(vel, 0.01)).from(0.0)
	return c

# radial-gradient de CSS (circle at x% y%, colores con paradas 0..1 respecto a la esquina más lejana)
static func radial(p: Node, r: Rect2, fr: Vector2, cols: Array, paradas: Array) -> ColorRect:
	var c := fr * r.size
	var lej := 0.0
	for q in [Vector2.ZERO, Vector2(r.size.x, 0), Vector2(0, r.size.y), r.size]: lej = maxf(lej, c.distance_to(q))
	if cols.size() == 2: return W.radial(p, r, c, [cols[0], cols[1], cols[1]], [lej * float(paradas[-1]), lej * float(paradas[-1]) + 1])
	return W.radial(p, r, c, cols, [lej * float(paradas[0]), lej * float(paradas[1])])
