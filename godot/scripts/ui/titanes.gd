# TITANES = copia de la colección de la web (p_personajes.js): destacado + tarjetas en columnas de 3 con scroll de lado.
extends Control
const RC := {"comun": ["9be6ff", "2fa8ff", "1458d8"], "rara": ["9dff8a", "1ed650", "07862f"], "epica": ["f09bff", "b52cff", "5f0cc8"], "legendaria": ["fff27a", "ffc800", "e07800"]}   # centro, medio, orilla
const PRECIO := {"comun": 29, "rara": 79, "epica": 169, "legendaria": 349}
var D: Dictionary
var st: Control
var track: Control
var x_min := 0.0
var drag := false
var dx0 := 0.0
var movio := 0.0
var vel := 0.0
static var EST := {}

func _ready() -> void:
	D = Partida.datos(); set_anchors_preset(PRESET_FULL_RECT)
	st = W.lienzo(self)
	W.fondo(st, [Color("2a7bff"), Color("1846d8")], 160.0)
	W.header(st, "TITANES", D, func(): UIK.cambiar("res://lobby.tscn"), func(): UIK.cambiar("res://lobby.tscn"))
	var mios := Partida.titanes().filter(func(p): return p.id in D.titanes).size()
	var n := W.t(st, "%d / %d" % [mios, Partida.titanes().size()], Rect2(380, 40, 160, 40), 28, "s", Color("7fe3ff")); W.entra(n, "d")
	_destacado()
	# scroll horizontal (hs: left 530 top 130 bottom 20)
	var hs := Control.new(); hs.position = Vector2(530, 130); hs.size = Vector2(1070, 750); hs.clip_contents = true; hs.mouse_filter = Control.MOUSE_FILTER_PASS; st.add_child(hs)
	hs.gui_input.connect(_arrastre)
	track = Control.new(); track.mouse_filter = Control.MOUSE_FILTER_PASS; hs.add_child(track)
	var L: Array = Partida.titanes().filter(func(p): return p.id in D.titanes) + Partida.titanes().filter(func(p): return not p.id in D.titanes)
	var rowh := (750.0 - 40 - 40) / 3.0
	for i in L.size():
		var c := _tarjeta(L[i], Vector2(10 + int(i / 3) * 258, 20 + (i % 3) * (rowh + 20)))
		W.entra(c, "s", min(i, 14))
	var w := 10 + ceili(L.size() / 3.0) * 258 - 22 + 60
	x_min = minf(0, 1070 - w)

func _destacado() -> void:
	var de := Control.new(); de.position = Vector2(30, 140); de.size = Vector2(470, 730); de.pivot_offset = de.size * 0.5; de.rotation = deg_to_rad(-1.5); st.add_child(de)
	var base := W.plano(de, Rect2(0, 0, 470, 730), Color("8b2be0"), {"rad": 20.0, "drop": 9.0, "dropc": W.INK, "bw": 0.0})
	var rc := W.recorte(de, Rect2(0, 0, 470, 730), 20)
	W.radial(rc, Rect2(0, 0, 470, 730), Vector2(235, 438), [Color("d58bff"), Color("8b2be0"), Color("4a12a0")], [248.0, 497.0],
		{"rayos": Vector2(7, 20), "rc": Vector2(235, 474), "ra": 0.09, "vel": 6.0})
	W.t(rc, "DESBLOQUEO\nESPECIAL", Rect2(24, 20, 420, 100), 46)
	var pb := W.plano(rc, Rect2(24, 132, 422, 46), Color("1a0b40"), {"rad": 12.0})
	W.grad(pb, Rect2(3, 3, 416 * 0.38, 40), Color("5ce1ff"), Color("1f9bff"), {"bw": 0.0, "rad": 9.0, "inset_t": 4.0, "rads": Vector4(9, 0, 0, 9)})
	W.t(pb, "38 / 100 FICHAS", Rect2(0, 0, 422, 46), 26, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	for q in [["reina", -40, 1.05], ["nebula", 170, 1.0]]:   # titanes 3D respirando
		var ts := MenuTitan.new(); rc.add_child(ts); ts.position = Vector2(float(q[1]), 186)
		ts.build(q[0], Vector2(340, 450), Vector3(0, 1.6, 5.2 * float(q[2])), Vector3(0, 1.42, 0), 27.0)
		ts.arrastra = false; ts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ya := W.grad(rc, Rect2(-3, 610, 476, 123), Color("2ff0b8"), Color("10c48d"), {"bw": 0.0, "rad": 0.0, "inset_b": 8.0, "c3": Color("0a8a62")})
	var bt := ColorRect.new(); bt.color = W.INK; bt.position = Vector2(0, 0); bt.size = Vector2(476, 5); ya.add_child(bt)
	W.t(ya, "YA:", Rect2(122, 30, 60, 60), 22, "xs")
	W.img(ya, "res://ui/i/gema.webp", Rect2(180, 30, 64, 64))
	W.t(ya, "349", Rect2(252, 26, 140, 66), 48)
	var bd := W.plano(de, Rect2(0, 0, 470, 730), Color(0, 0, 0, 0), {"rad": 20.0})
	var tap := Button.new(); tap.flat = true; tap.position = Vector2(0, 610); tap.size = Vector2(470, 120); tap.focus_mode = Control.FOCUS_NONE; de.add_child(tap)
	tap.pressed.connect(func(): W.toast(self, "Tienda: pronto"))
	W.entra(de, "l")

func _tarjeta(p: Dictionary, pos: Vector2) -> Control:
	var mio: bool = p.id in D.titanes
	var c: Array = RC[p.r]
	var card := Control.new(); card.position = pos; card.size = Vector2(236, 220); card.pivot_offset = Vector2(118, 110); card.mouse_filter = Control.MOUSE_FILTER_PASS; track.add_child(card)
	W.plano(card, Rect2(0, 0, 236, 220), Color(c[1]), {"rad": 16.0, "bw": 3.0, "drop": 7.0, "dropc": W.INK})
	var rc := W.recorte(card, Rect2(0, 0, 236, 220), 16, Color(c[1]))
	var cu := Control.new(); cu.size = Vector2(236, 220); cu.mouse_filter = Control.MOUSE_FILTER_IGNORE; rc.add_child(cu)
	W.radial(cu, Rect2(0, 0, 236, 220), Vector2(118, 80), [Color(c[0]), Color(c[1]), Color(c[2])], [60.0, 190.0])
	var hl := 1.0 if mio else 0.55   # .lock: grayscale(.85) brightness(.55) sobre el brillo y el cuerpo
	W.radial(cu, Rect2(0, 0, 236, 220), Vector2(118, 66), [Color(hl, hl, hl, 0.45), Color(hl, hl, hl, 0)], [116.0])
	# retrato de frente (ui/vs, 4:3); si falta, el render de cuerpo
	var im: TextureRect
	if ResourceLoader.exists("res://ui/vs/%s.webp" % p.id):
		im = W.img(cu, "res://ui/vs/%s.webp" % p.id, Rect2(-10, 8, 256, 191))
	else:
		var h := 330.0 * clampf(float(p.get("est", 1.0)), 0.95, 1.1); var w := h * 423.0 / 856.0
		im = W.img(cu, "res://ui/s/%s.webp" % p.id, Rect2(118 - w / 2, 357 - h, w, h))
	if not mio:
		var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/gris.gdshader"); im.material = gm
	var rb := ColorRect.new(); rb.color = Color(c[2]); rb.size = Vector2(10, 220); rb.mouse_filter = Control.MOUSE_FILTER_IGNORE; rc.add_child(rb)
	W.vgrad(rc, Rect2(0, 168, 236, 52), [[0.0, Color(5 / 255.0, 8 / 255.0, 30 / 255.0, 0)], [0.4, Color(5 / 255.0, 8 / 255.0, 30 / 255.0, 0.92)], [1.0, Color(5 / 255.0, 8 / 255.0, 30 / 255.0, 0.92)]])
	W.plano(card, Rect2(0, 0, 236, 220), Color(0, 0, 0, 0), {"rad": 16.0, "bw": 3.0})
	var libre := 214.0
	if mio:
		var tr := W.plano(card, Rect2(12, 10, 82, 34), Color(5 / 255.0, 8 / 255.0, 30 / 255.0, 0.75), {"rad": 8.0, "bw": 0.0})
		W.img(tr, "res://ui/i/trofeo.webp", Rect2(4, 2, 30, 30))
		W.t(tr, str(int(Partida.datos().get("trofeos_t", {}).get(p.id, 0))), Rect2(38, 0, 44, 34), 22, "xs")
		var nv := WBox.new(); card.add_child(nv); nv.setup(Rect2(182, 8, 46, 46), 3, [Color("d58bff"), Color("8b2be0")], {"rad": 23.0, "drop": 0.0, "inset_b": 0.0, "inset_t": 0.0})
		W.t(nv, str(int(Partida.nivel(p.id))), Rect2(0, 0, 46, 46), 24, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		W.candado(card, Rect2(10, 8, 52, 52))
		var pz := str(PRECIO[p.r]); var pw := W.FONT.get_string_size(pz, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 6
		W.t(card, pz, Rect2(236 - 10 - pw, 220 - 8 - 34, pw, 34), 24, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		W.img(card, "res://ui/i/gema.webp", Rect2(236 - 10 - pw - 2 - 30, 220 - 6 - 34, 30, 30))
		libre = 236.0 - 10 - pw - 2 - 30 - 6 - 12
	var nom: String = p.n.to_upper(); var fs := 28
	while fs > 18 and W.FONT.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6 > libre: fs -= 1
	W.t(card, nom, Rect2(12, 220 - 8 - 34, libre, 34), fs, "s")
	card.gui_input.connect(func(e): _toca_tarjeta(e, card, p.id))
	return card

func _toca_tarjeta(e: InputEvent, card: Control, id: String) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		if e.pressed: card.scale = Vector2(0.95, 0.95)
		else:
			card.scale = Vector2.ONE
			if movio < 10: Partida.ver = id; UIK.cambiar("res://titan.tscn")

func _arrastre(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		drag = e.pressed
		if e.pressed: dx0 = e.position.x; movio = 0; vel = 0
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and drag:
		var d: float = e.position.x - dx0; dx0 = e.position.x; movio += absf(d)
		track.position.x = clampf(track.position.x + d, x_min - 80, 80); vel = d

func _input(e: InputEvent) -> void:
	# el arrastre sigue aunque empiece sobre una tarjeta
	if (e is InputEventMouseMotion or e is InputEventScreenDrag) and drag:
		pass
	if e is InputEventMouseButton and not e.pressed: drag = false

func _process(dt: float) -> void:
	if not drag:
		track.position.x += vel; vel *= 0.9
		if track.position.x > 0: track.position.x = lerpf(track.position.x, 0, 0.2)
		if track.position.x < x_min: track.position.x = lerpf(track.position.x, x_min, 0.2)
