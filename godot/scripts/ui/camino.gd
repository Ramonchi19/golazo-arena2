# CAMINO DE TROFEOS = PANT.camino de la web (p_personajes.js): mundo que se arrastra con premios por trofeos
extends Control
const PREM := [[20, "moneda", "x50"], [40, "gema", "x10"], [60, "regalo", "SOBRE"], [100, "moneda", "x100"], [140, "super-tiro", "PODER"], [200, "gema", "x20"], [250, "regalo", "SOBRE"],
	[350, "moneda", "x200"], [450, "gema", "x30"], [550, "regalo", "SOBRE ÉPICO"], [700, "moneda", "x300"], [850, "gema", "x50"], [1000, "regalo", "LEGENDARIO"]]
const ARENAS := [["a0", "Campo de Entrenamiento", 0], ["a1", "Bosque Encantado", 300], ["a2", "Pueblo", 600], ["a3", "Playa Pirata", 1000], ["a4", "Templo del Desierto", 1500],
	["a5", "Tundra de Hielo", 2100], ["a7", "Volcán", 2800], ["a8", "Coliseo de Leyendas", 3600]]
var st: Control
var D: Dictionary
var mundo: Control
var hs: Control
var x := 0.0
var v := 0.0
var arr := false
var lx := 0.0
var movio := 0.0

func X(t: float) -> float:
	return 200.0 if t <= 0 else 200.0 + sqrt(t) * 112.0

func _ready() -> void:
	D = Partida.datos()
	if not D.has("camino"): D.camino = []
	var tro := int(D.trofeos)
	set_anchors_preset(PRESET_FULL_RECT)
	st = W.lienzo(self)
	W.vgrad(st, Rect2(0, 0, 1600, 900), [[0.0, Color("5fd0ff")], [0.5, Color("2a8bff")], [1.0, Color("1d5ae0")]])
	# mundo arrastrable
	hs = Control.new(); hs.position = Vector2(0, 110); hs.size = Vector2(1600, 670); hs.clip_contents = true; hs.mouse_filter = Control.MOUSE_FILTER_STOP; st.add_child(hs)
	mundo = Control.new(); mundo.size = Vector2(4200, 670); mundo.mouse_filter = Control.MOUSE_FILTER_IGNORE; hs.add_child(mundo)
	for n in [[120, 40, 140], [900, 70, 110], [1500, 20, 160], [2300, 60, 130], [3100, 30, 150], [3800, 70, 120]]: _nube(n[0], n[1], n[2])
	# pasto y vía
	W.plano(mundo, Rect2(0, 470, 4200, 6), W.INK, {"rad": 0.0, "bw": 0.0})
	W.vgrad(mundo, Rect2(0, 476, 4200, 200), [[0.0, Color("58d04a")], [1.0, Color("2fa82a")]])
	for i in 18: W.plano(mundo, Rect2(i * 240, 476, 120, 200), Color(1, 1, 1, 0.06), {"rad": 0.0, "bw": 0.0})
	W.plano(mundo, Rect2(0, 400, 4200, 74), Color(0, 0, 0, 0.25), {"rad": 0.0, "bw": 0.0})
	W.plano(mundo, Rect2(0, 384, 4200, 76), W.INK, {"rad": 0.0, "bw": 0.0})
	W.vgrad(mundo, Rect2(0, 390, 4200, 64), [[0.0, Color("ffdf6a")], [1.0, Color("ffb21a")]])
	W.vgrad(mundo, Rect2(0, 390, X(tro), 64), [[0.0, Color("ff8a3c")], [1.0, Color("ff5a1a")]])
	# arenas
	for i in 5:
		var ax: float = 420.0 if i == 0 else X(ARENAS[i][2])
		var a := Control.new(); a.position = Vector2(ax - 165, -24); a.size = Vector2(330, 360); a.mouse_filter = Control.MOUSE_FILTER_IGNORE; mundo.add_child(a)
		var im := W.img(a, "res://ui/ar/%s.webp" % ARENAS[i][0], Rect2(0, 0, 330, 330))
		var tw := im.create_tween().set_loops(); tw.tween_property(im, "position:y", -12.0, 3.0).set_trans(Tween.TRANS_SINE); tw.tween_property(im, "position:y", 0.0, 3.0).set_trans(Tween.TRANS_SINE)
		var nl := W.t(a, String(ARENAS[i][1]).to_upper(), Rect2(-40, 300, 410, 60), 30, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nl.size = Vector2(410, 70)
	# premios
	for i in PREM.size(): _nodo(i, tro)
	# tú
	var yo := W.plano(mundo, Rect2(X(tro) - 55, 350, 110, 110), Color("1d3fc0"), {"rad": 55.0, "bw": 3.0, "ring_w": 6.0, "ring": Color.WHITE, "drop": 8.0})
	W.img(yo, "res://ui/i/avatar-leon.webp", Rect2(0, 0, 110, 110))
	hs.gui_input.connect(_arrastre)
	x = clampf(-(X(tro) - 700), _lim(), 0.0); mundo.position.x = x
	# barra de arriba
	var bk := W.btn(st, Rect2(0, 1, 104, 84), "back", {"rads": Vector4(0, 0, 18, 0)}); W.ico(bk, "atras", Rect2(26, 22, 52, 52)); bk.pressed.connect(UIK.atras); W.entra(bk, "l")
	var tl := W.t(st, "CAMINO DE TROFEOS", Rect2(122, 14, 700, 70), 58, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.105); W.entra(tl, "l", 1)
	var tc := Control.new(); tc.position = Vector2(122 + tl.get_minimum_size().x + 16, 18); st.add_child(tc); W.entra(tc, "d")
	W.img(tc, "res://ui/i/trofeo.webp", Rect2(0, 6, 56, 56)); W.t(tc, str(tro), Rect2(62, 0, 200, 68), 40, "")
	var c1 := W.cur(st, Rect2(1122, 30, 170, 52), "res://ui/i/moneda.webp", str(int(D.monedas))); W.entra(c1, "d")
	var c2 := W.cur(st, Rect2(1308, 30, 170, 52), "res://ui/i/gema.webp", str(int(D.gemas)), true); W.entra(c2, "d")
	var hm := W.btn(st, Rect2(1496, 1, 104, 84), "back", {"rads": Vector4(0, 0, 0, 18)}); W.ico(hm, "casa", Rect2(26, 22, 52, 52)); hm.pressed.connect(func(): UIK.cambiar("res://lobby.tscn")); W.entra(hm, "r")
	# fichas de arenas y siguiente arena
	var ai := 0
	for i in ARENAS.size():
		if tro >= int(ARENAS[i][2]): ai = i
	for i in ARENAS.size():
		var ch := W.plano(st, Rect2(16 + i * 100, 806, 84, 84), Color("1d3fc0") if i <= ai else Color(0, 0, 0, 0.45), {"rad": 42.0, "bw": 4.0 if i == ai else 3.0, "ink": Color("ffd23a") if i == ai else W.INK})
		var ci := W.img(ch, "res://ui/ar/%s.webp" % ARENAS[i][0], Rect2(2, 2, 80, 80))
		if i > ai: ci.modulate = Color(0.35, 0.35, 0.45)
		W.entra(ch, "u", i)
	if ai + 1 < ARENAS.size():
		var sg := W.grad(st, Rect2(1100, 712, 470, 170), Color("3a2aa8"), Color("1d1670"), {"rad": 16.0, "bw": 3.0, "drop": 6.0, "sk": -0.105}); W.entra(sg, "r", 4)
		W.img(sg, "res://ui/ar/%s.webp" % ARENAS[ai + 1][0], Rect2(14, 14, 142, 142))
		W.sub(sg, "SIGUIENTE ARENA", Rect2(172, 22, 290, 22), 18, Color("ffcf6a"))
		var nn := W.t(sg, String(ARENAS[ai + 1][1]).to_upper(), Rect2(172, 48, 290, 76), 34, ""); nn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nn.size = Vector2(290, 80)
		W.t(sg, "%d TROFEOS" % int(ARENAS[ai + 1][2]), Rect2(172, 128, 290, 30), 24, "s", Color("7fe3ff"))

func _nube(nx: float, ny: float, w: float) -> void:
	for q in [[0, 0, w, 60], [40, -30, 70, 70], [90, 0, w * 0.6, 50]]:
		W.plano(mundo, Rect2(nx + q[0], ny + q[1], q[2], q[3]), Color(1, 1, 1, 0.85), {"rad": 35.0, "bw": 0.0})

func _nodo(i: int, tro: int) -> void:
	var t: int = PREM[i][0]
	var n := Control.new(); n.position = Vector2(X(t) - 75, 258); n.size = Vector2(150, 300); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; mundo.add_child(n)
	var hecho: bool = t in D.camino
	var lb := W.grad(n, Rect2(75 - 50, -74, 100, 44), Color("5fd6ff"), Color("1f8bff"), {"rad": 10.0, "bw": 3.0, "drop": 5.0, "sk": -0.1405})
	var lt := W.t(lb, PREM[i][2], Rect2(0, 0, 100, 44), 22, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var lw := maxf(80.0, lt.get_minimum_size().x + 32); lb.position.x = 75 - lw / 2; lb.size.x = lw; lb.bg.size.x = lw + 60; lb.mat.set_shader_parameter("sz", Vector2(lw, 44)); lt.size.x = lw
	var bo := WBox.new(); n.add_child(bo); bo.setup(Rect2(10, 0, 130, 130), 3, [Color.WHITE, Color("d8e4ff"), Color("9fb6ff")], {"rad": 65.0, "drop": 8.0, "inset_b": 0.0, "inset_t": 0.0, "soft": Vector3.ZERO, "ring_w": 0.0, "rctr": Vector2(0.35, 0.3)})
	var ic := W.img(bo, "res://ui/i/%s.webp" % PREM[i][1], Rect2(17, 17, 96, 96))
	if hecho:
		ic.modulate = Color(0.75, 0.75, 0.75)
		W.ico(n, "palomita", Rect2(70, 60, 80, 80))
	var ba := W.grad(n, Rect2(20, 154, 110, 44), Color("ffe25a"), Color("ffbe1a"), {"rad": 22.0, "bw": 3.5})
	W.t(ba, str(t), Rect2(0, 0, 110, 44), 24, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if not hecho and t <= tro:
		var rb := W.btn(n, Rect2(-25, 222, 200, 70), "oro"); W.t(rb, "RECLAMAR", Rect2(0, 0, 200, 66), 28, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		var tw := rb.create_tween().set_loops(); tw.tween_property(rb, "scale", Vector2(1.08, 1.08), 0.6).set_trans(Tween.TRANS_SINE); tw.tween_property(rb, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
		rb.pressed.connect(func(): _reclamar(i))

func _reclamar(i: int) -> void:
	if movio > 10: return
	var p: Array = PREM[i]
	D.camino.append(p[0])
	var cant := int(String(p[2]).trim_prefix("x")) if String(p[2]).begins_with("x") else 0
	if p[1] == "moneda": D.monedas = int(D.monedas) + cant
	elif p[1] == "gema": D.gemas = int(D.gemas) + cant
	elif p[1] == "regalo": Sobres.dar("oro" if "ÉPICO" in p[2] else ("legendario" if p[2] == "LEGENDARIO" else "plata"))
	Partida.guardar()
	W.toast(st, "¡Reclamado!")
	get_tree().create_timer(0.6).timeout.connect(func(): get_tree().reload_current_scene())

func _lim() -> float:
	return minf(0.0, 1600.0 - mundo.size.x)

func _arrastre(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		arr = e.pressed; lx = e.position.x; v = 0.0
		if e.pressed: movio = 0.0
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and arr:
		var dx: float = e.position.x - lx; lx = e.position.x; movio += absf(dx)
		x += dx * (0.35 if (x > 0 or x < _lim()) else 1.0); v = dx; mundo.position.x = x

func _process(_dt: float) -> void:
	if arr: return
	if absf(v) > 0.2: v *= 0.94; x += v
	if x > 0: x *= 0.82; v = 0
	elif x < _lim(): x = _lim() + (x - _lim()) * 0.82; v = 0
	mundo.position.x = x
