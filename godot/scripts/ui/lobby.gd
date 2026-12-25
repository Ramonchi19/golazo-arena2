# INICIO = copia del lobby de la web (assets/menu/p_lobby.js), en el lienzo de 1600x900.
# Sin los controles de prueba de la web (tira de retratos y botones VICTORIA/LAMENTO/LOBBY/CONTORNO).
extends Control
var D: Dictionary
var st: Control
var ts: MenuTitan
var chis := []
var chc: Control
var lob := []
var t_lob := 10.0
const ARENA_IMG := {"campo": "i/arena-entrenamiento", "bosque": "i/arena-bosque", "pueblo": "i/arena-pueblo", "playa": "i/arena-playa", "desierto": "i/arena-desierto", "tundra": "i/arena-tundra", "volcan": "i/arena-volcan", "leyendas": "i/arena-leyendas", "mansion": "i/arena-mansion"}
const ARENA_NOM := {"campo": "ENTRENAMIENTO", "bosque": "BOSQUE", "pueblo": "PUEBLO", "playa": "PLAYA", "desierto": "DESIERTO", "tundra": "TUNDRA", "volcan": "VOLCÁN", "leyendas": "LEYENDAS", "mansion": "MANSIÓN"}

func _ready() -> void:
	D = Partida.datos(); set_anchors_preset(PRESET_FULL_RECT)
	st = W.lienzo(self)
	var f := ColorRect.new(); f.size = Vector2(1600, 900); f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/lobby_fondo.gdshader"); f.material = m; st.add_child(f)
	# chispas que suben
	chc = Control.new(); chc.size = Vector2(1600, 900); chc.mouse_filter = Control.MOUSE_FILTER_IGNORE; st.add_child(chc)
	for i in 18: chis.append({"x": 400 + randf() * 800, "y": 900 - (150 + randf() * 80), "T": 5 + randf() * 5, "t": randf() * 8, "dx": (randf() - 0.5) * 200})
	chc.draw.connect(_chispas)
	# capitán en 3D (lienzo3d: left -380 bottom -96 de .heroe en 800,710 → 420,166 de 760x640)
	var cap: String = D.get("heroe", "leon")
	ts = MenuTitan.new(); st.add_child(ts); ts.position = Vector2(420, 166)
	ts.build(cap, Vector2(760, 640), Vector3(0, 1.75, 8.6), Vector3(0, 1.38, 0), 26.0)
	ts.auto_lobby = true
	W.entra(ts, "u", 2)
	_arriba(); _lados(); _sobres(); _abajo()

func _chispas() -> void:
	for c in chis:
		var k: float = fmod(c.t, c.T) / c.T
		var a := clampf(k / 0.1, 0, 1) * (1.0 - k)
		var p := Vector2(c.x + c.dx * k, c.y - 700 * k)
		for g in 4: chc.draw_circle(p, 4 + (4 - g) * 3.0, Color(1, 0.63, 0.24, a * 0.12))
		chc.draw_circle(p, 4, Color(1, 0.81, 0.42, a))

func _process(dt: float) -> void:
	for c in chis: c.t += dt
	chc.queue_redraw()
	t_sob += dt
	if t_sob > 1.0:   # cuenta regresiva del sobre que se está abriendo
		t_sob = 0.0
		for q in Sobres.lugares():
			if Sobres.estado(q) == "abriendo": _sobres(); break

func _ir(dest: String) -> void:
	if dest == "": return
	UIK.cambiar(dest)

func _arriba() -> void:
	# perfil
	var pf := W.btn(st, Rect2(18, 14, 340, 96), "gris"); W.entra(pf, "l")
	var av := W.plano(pf, Rect2(11, 11, 74, 74), Color("1d3fc0"), {"rad": 12.0})
	W.img(av, "res://ui/i/avatar-leon.webp", Rect2(0, 0, 74, 74))
	W.t(pf, String(D.nombre).to_upper(), Rect2(97, 22, 230, 30), 25, "s")
	var xp := W.plano(pf, Rect2(97, 56, 225, 18), Color("0b1240"), {"rad": 9.0})
	W.grad(xp, Rect2(3, 3, 219 * 0.62, 12), Color("b98cff"), Color("7a3ae0"), {"bw": 0.0, "rad": 6.0, "inset_t": 3.0})
	pf.pressed.connect(func(): _ir("res://perfil.tscn"))
	# camino de trofeos
	var cm := W.btn(st, Rect2(376, 14, 300, 96), "oro"); W.entra(cm, "d", 1)
	W.img_sombra(cm, "res://ui/i/trofeo.webp", Rect2(11, 13, 70, 70), 4, 0.4)
	W.t(cm, str(int(D.trofeos)), Rect2(89, 16, 190, 40), 38)
	var ba := W.plano(cm, Rect2(89, 57, 190, 22), Color("5a3a00"), {"rad": 11.0})
	W.grad(ba, Rect2(3, 3, 184 * 0.58, 16), Color("ff9a3c"), Color("ff6a1a"), {"bw": 0.0, "rad": 8.0, "inset_t": 3.0})
	cm.pressed.connect(func(): _ir("res://camino.tscn"))
	# dinero + menú
	var c1 := W.cur(st, Rect2(1108, 34, 170, 52), "res://ui/i/moneda.webp", str(int(D.monedas)))
	var c2 := W.cur(st, Rect2(1294, 34, 170, 52), "res://ui/i/gema.webp", str(int(D.gemas)), true)
	var mb := W.btn(st, Rect2(1490, 20, 92, 80), "gris"); W.ico(mb, "menu", Rect2(22, 16, 48, 48))
	mb.pressed.connect(func(): _ir("res://ajustes.tscn"))
	for n in [c1, c2, mb]: W.entra(n, "d", 2)

func _ib(r: Rect2, icon: String, txt: String, dir: String, d: int) -> WBox:
	var b := W.btn(st, r, "gris")
	W.img_sombra(b, "res://ui/i/%s.webp" % icon, Rect2(27, -18, 96, 96), 5, 0.45)
	W.t(b, txt, Rect2(0, 80, 150, 26), 24, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.entra(b, dir, d); return b

func _lados() -> void:
	var ti := _ib(Rect2(18, 140, 150, 118), "tienda", "TIENDA", "l", 2)
	ti.pressed.connect(func(): _ir("res://tienda.tscn"))
	var tt := _ib(Rect2(18, 280, 150, 118), "cartas", "TITANES", "l", 3); tt.pressed.connect(func(): _ir("res://titanes.tscn"))
	var rk := _ib(Rect2(18, 420, 150, 118), "ranking", "RANKING", "l", 4); rk.pressed.connect(func(): _ir("res://ranking.tscn"))
	var no := _ib(Rect2(1432, 150, 150, 118), "noticias", "NOTICIAS", "r", 2); no.pressed.connect(func(): _ir("res://noticias.tscn"))
	var am := _ib(Rect2(1432, 290, 150, 118), "amigos", "AMIGOS", "r", 3); am.pressed.connect(func(): _ir("res://amigos.tscn"))
	var fe := _ib(Rect2(1432, 430, 150, 118), "estrella", "FESTEJOS", "r", 4); fe.pressed.connect(func(): _ir("res://festejos.tscn"))

var sob: Control
var t_sob := 0.0
# SOBRES (en el juego web reemplazan a la racha del día): 4 lugares
func _sobres() -> void:
	if sob: sob.queue_free()
	var p := W.pan(st, Rect2(1182, 644, 398, 88)); sob = p
	var x := 17.0; var w := (398.0 - 6 - 24 - 32) / 5.0 * 5.0 / 4.0 - 2
	var L := Sobres.lugares()
	for i in 4:
		var e := Sobres.estado(L[i])
		var cs := [Color("3d6cff"), Color("1d3fc0")]
		if e == "vacio": cs = [Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35)]
		elif e == "listo": cs = [Color("6af04a"), Color("2bb51c")]
		elif e == "abriendo": cs = [Color("ffb43a"), Color("e07a00")]
		elif L[i].t == "plata": cs = [Color("cfd8e8"), Color("7d8aa6")]
		elif L[i].t == "oro": cs = [Color("ffe25a"), Color("e0a000")]
		elif L[i].t in ["leyenda", "legendario"]: cs = [Color("d58bff"), Color("7b2be0")]
		var n := W.grad(p, Rect2(x, 12, w, 58), cs[0], cs[1], {"rad": 10.0, "bw": 3.0})
		if e == "vacio":
			n.modulate.a = 0.7
			W.t(n, "LIBRE", Rect2(0, 0, w, 58), 13, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			W.img(n, "res://ui/i/regalo.webp", Rect2(w / 2 - 19, 3, 38, 38))
			var tx := "¡ABRIR!" if e == "listo" else (Sobres.falta(L[i]) if e == "abriendo" else "ABRIR")
			W.t(n, tx, Rect2(-4, 38, w + 8, 16), 13, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			if e == "listo":
				var tw := n.create_tween().set_loops(); tw.tween_property(n, "scale", Vector2(1.08, 1.08), 0.55); tw.tween_property(n, "scale", Vector2.ONE, 0.55)
		n.mouse_filter = Control.MOUSE_FILTER_STOP
		var k := i
		n.gui_input.connect(func(ev):
			if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed): Sobres.tocar(k, self, st, _sobres))
		x += w + 8
	var lb := W.plano(p, Rect2(199 - 70, -24, 140, 30), W.INK, {"rad": 8.0, "sk": -0.1405, "bw": 0.0})
	W.t(lb, "SOBRES", Rect2(0, 0, 140, 30), 20, "xs", W.ORO, HORIZONTAL_ALIGNMENT_CENTER, 0.14)

func _abajo() -> void:
	# pase
	var ps := W.btn(st, Rect2(18, 754, 250, 130), "oro"); W.entra(ps, "u", 3)
	var tk := Control.new(); tk.position = Vector2(39.5, -26.5); tk.size = Vector2(170, 92); tk.pivot_offset = Vector2(85, 46); tk.rotation = deg_to_rad(-8); ps.add_child(tk)
	tk.draw.connect(func(): _ticket(tk))
	W.t(ps, "PASE TITÁN", Rect2(0, 76, 250, 28), 24, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	ps.pressed.connect(func(): UIK.cambiar("res://pase.tscn"))
	# equipo (en el juego web este botón lleva a tu alineación)
	var mi := W.btn(st, Rect2(284, 766, 150, 118), "gris"); W.entra(mi, "u", 4)
	W.img(mi, "res://ui/i/cartas.webp", Rect2(33, -11, 84, 84))
	W.t(mi, "EQUIPO", Rect2(0, 78, 150, 26), 22, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	mi.pressed.connect(func(): _ir("res://plantilla.tscn"))
	# arena actual
	var ar := _siguiente_arena()
	var mo := W.pan(st, Rect2(450, 766, 716, 118), false, {"sk": -0.1405}); W.entra(mo, "u", 5)
	mo.mouse_filter = Control.MOUSE_FILTER_STOP
	mo.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): _ir("res://camino.tscn"))
	var ai := W.img_sombra(mo, "res://ui/%s.webp" % ARENA_IMG.get(ar, "i/arena-entrenamiento"), Rect2(24, -30, 136, 136), 5, 0.45)
	ai.modulate = Color(1, 1, 1)
	W.sub(mo, "ARENA ACTUAL · PRÓXIMO PARTIDO", Rect2(178, 12, 520, 20), 16, Color("ffcf6a"))
	W.t(mo, ARENA_NOM.get(ar, "ENTRENAMIENTO"), Rect2(178, 36, 520, 44), 40)
	W.t(mo, "PARTIDO 1 VS 1", Rect2(178, 82, 520, 24), 22, "xs", Color("7fe3ff"))
	# jugar
	var jg := W.btn(st, Rect2(1182, 752, 400, 132), "oro"); W.entra(jg, "r", 6)
	W.t(jg, "JUGAR", Rect2(0, 4, 400, 120), 72, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	jg.pressed.connect(func(): UIK.cambiar("res://buscar.tscn"))

func _siguiente_arena() -> String:
	var orden := ["campo", "bosque", "pueblo", "playa", "desierto", "tundra", "mansion", "volcan", "leyendas"]
	var f := FileAccess.open("user://ultima_arena.txt", FileAccess.READ)
	if f == null: return orden[0]
	var u := f.get_as_text().strip_edges(); var i := orden.find(u)
	return orden[(i + 1) % orden.size()] if i >= 0 else orden[0]

func _ticket(c: Control) -> void:
	var ink := W.INK
	var cuerpo := PackedVector2Array([Vector2(8, 8), Vector2(162, 8), Vector2(162, 32)])
	for k in 9: cuerpo.append(Vector2(162, 46) + Vector2(-sin(k * PI / 8) * 14, -cos(k * PI / 8) * 14))
	cuerpo.append_array([Vector2(162, 84), Vector2(8, 84), Vector2(8, 60)])
	for k in 9: cuerpo.append(Vector2(8, 46) + Vector2(sin(k * PI / 8) * 14, cos(k * PI / 8) * 14))
	var azul := PackedVector2Array([Vector2(112, 8), Vector2(162, 8), Vector2(162, 32)])
	for k in 9: azul.append(Vector2(162, 46) + Vector2(-sin(k * PI / 8) * 14, -cos(k * PI / 8) * 14))
	azul.append_array([Vector2(162, 84), Vector2(112, 84)])
	c.draw_colored_polygon(cuerpo, Color("ffd23a")); c.draw_colored_polygon(azul, Color("2f6bff"))
	var cc := cuerpo.duplicate(); cc.append(cuerpo[0]); c.draw_polyline(cc, ink, 6, true)
	c.draw_line(Vector2(112, 8), Vector2(112, 84), ink, 6)
	for ln in [[24, 30, 94], [24, 46, 80], [24, 62, 88]]:
		c.draw_line(Vector2(ln[0], ln[1]), Vector2(ln[2], ln[1]), Color("c98a00"), 8); c.draw_circle(Vector2(ln[0], ln[1]), 4, Color("c98a00")); c.draw_circle(Vector2(ln[2], ln[1]), 4, Color("c98a00"))
	var est := PackedVector2Array()
	for k in 10:
		var r := 15.0 if k % 2 == 0 else 6.5; var a := -PI / 2 + k * PI / 5
		est.append(Vector2(137, 44) + Vector2(cos(a), sin(a)) * r)
	c.draw_colored_polygon(est, Color.WHITE); var e2 := est.duplicate(); e2.append(est[0]); c.draw_polyline(e2, ink, 4, true)
