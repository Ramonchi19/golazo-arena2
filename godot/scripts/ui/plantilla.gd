# PLANTILLA: alineación (portero + 4), capitán, mazo de 4 cartas y colección de titanes y cartas.
extends Control
const TW := 108
const TH := 142
var D: Dictionary
var tab := "titanes"
var sel := {}            # {"tipo": "titan"/"carta", "id": ...} mientras se elige un puesto
var cancha: Control
var slots := {}          # "gk" / 0..3 -> Control
var mazo_slots := []
var grid: GridContainer
var scroll: ScrollContainer
var tabs := {}
var aviso: Control
var aviso_l: Label
var ficha: Control
var form_l: Label
var tt := 0.0

func _ready() -> void:
	D = Partida.datos()
	set_anchors_preset(PRESET_FULL_RECT)
	add_child(UIK.fondo())
	_header()
	_izquierda()
	_derecha()
	move_child(aviso, -1)
	_refrescar()

# ---------- cabecera ----------
func _header() -> void:
	var bar := UIK.panel(Color(0.02, 0.08, 0.25, 0.55), 0, 0, 0); bar.position = Vector2(0, 0); bar.size = Vector2(1280, 70); add_child(bar)
	var atras := UIK.btn("", UIK.AMARILLO, 20, 64, 54); atras.position = Vector2(14, 8); add_child(atras)
	var ai := UIK.img("res://ui/i/atras.webp", Vector2(40, 40)); ai.position = Vector2(12, 7); atras.add_child(ai)
	atras.pressed.connect(func(): UIK.cambiar("res://lobby.tscn"))
	var t := UIK.lab("PLANTILLA", 40); t.position = Vector2(96, 8); t.size = Vector2(400, 54); add_child(t)
	var hb := HBoxContainer.new(); hb.position = Vector2(930, 12); hb.add_theme_constant_override("separation", 14); add_child(hb)
	hb.add_child(UIK.pildora("res://ui/i/moneda.webp", str(int(D.monedas))))
	hb.add_child(UIK.pildora("res://ui/i/gema.webp", str(int(D.gemas))))

# ---------- alineación + mazo ----------
func _izquierda() -> void:
	var p := UIK.panel(Color(0.05, 0.16, 0.45, 0.85), 18, 3, 6); p.position = Vector2(16, 80); p.size = Vector2(512, 626); add_child(p)
	var tl := UIK.lab("ALINEACIÓN", 26); tl.position = Vector2(32, 84); tl.size = Vector2(240, 40); add_child(tl)
	# selector de formación
	var fl := UIK.btn("◀", UIK.AZUL, 22, 40, 36); fl.position = Vector2(282, 86); add_child(fl)
	var fr := UIK.btn("▶", UIK.AZUL, 22, 40, 36); fr.position = Vector2(478, 86); add_child(fr)
	form_l = UIK.lab("", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); form_l.position = Vector2(322, 86); form_l.size = Vector2(156, 36); add_child(form_l)
	fl.pressed.connect(func(): _form(-1)); fr.pressed.connect(func(): _form(1))
	# cancha (media cancha propia, portería abajo)
	cancha = Control.new(); cancha.position = Vector2(32, 130); cancha.size = Vector2(480, 430); cancha.draw.connect(_dibuja_cancha); add_child(cancha)
	# mazo
	var ml := UIK.lab("MAZO", 24); ml.position = Vector2(34, 566); ml.size = Vector2(120, 34); add_child(ml)
	var mi := UIK.img("res://ui/i/cartas.webp", Vector2(34, 34)); mi.position = Vector2(110, 566); add_child(mi)
	for i in 4:
		var c := Control.new(); c.position = Vector2(170 + i * 86, 568); c.size = Vector2(78, 128); add_child(c); mazo_slots.append(c)
	# aviso de "elige un puesto"
	aviso = UIK.panel(Color(0, 0, 0, 0.75), 14, 3, 0); aviso.position = Vector2(560, 630); aviso.size = Vector2(690, 70); aviso.visible = false
	aviso.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(aviso)
	aviso_l = UIK.lab("", 22, Color.WHITE); aviso_l.position = Vector2(18, 8); aviso_l.size = Vector2(520, 54); aviso.add_child(aviso_l)
	var cx := UIK.btn("CANCELAR", Color("ff5a4a"), 20, 130, 50); cx.position = Vector2(548, 10); aviso.add_child(cx)
	cx.pressed.connect(func(): sel = {}; _refrescar())

func _dibuja_cancha() -> void:
	var W := cancha.size.x; var H := cancha.size.y
	var r := Rect2(0, 0, W, H)
	cancha.draw_style_box(UIK.box(Color("2fa64a"), 14, 4, 0, 0.0, Color(0, 0, 0, 0.6)), r)
	for k in 8:   # franjas de pasto
		if k % 2 == 0: cancha.draw_rect(Rect2(4, 4 + k * (H - 8) / 8.0, W - 8, (H - 8) / 8.0), Color(1, 1, 1, 0.06))
	var lc := Color(1, 1, 1, 0.75)
	cancha.draw_rect(Rect2(14, 12, W - 28, H - 24), lc, false, 3)
	cancha.draw_arc(Vector2(W / 2, 12), 62, 0, PI, 32, lc, 3)
	cancha.draw_rect(Rect2(W / 2 - 120, H - 12 - 92, 240, 92), lc, false, 3)
	cancha.draw_rect(Rect2(W / 2 - 60, H - 12 - 36, 120, 36), lc, false, 3)

func _pos_slot(s: Array) -> Vector2:
	var W := cancha.size.x
	return Vector2(W / 2 + float(s[1]) / 8.0 * 150.0, 272.0 - (float(s[0]) + 16.0) / 13.0 * 214.0)

# ---------- colección ----------
func _derecha() -> void:
	var p := UIK.panel(Color(0.05, 0.16, 0.45, 0.85), 18, 3, 6); p.position = Vector2(544, 80); p.size = Vector2(720, 626); add_child(p)
	var x := 562
	for k in ["titanes", "cartas"]:
		var b := UIK.btn("", UIK.AZUL, 24, 220, 50, -0.15); b.position = Vector2(x, 90); add_child(b); tabs[k] = b
		b.pressed.connect(func(): tab = k; scroll.scroll_vertical = 0; _refrescar())
		x += 236
	scroll = ScrollContainer.new(); scroll.position = Vector2(552, 146); scroll.size = Vector2(708, 552)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.scroll_deadzone = 12; add_child(scroll)
	grid = GridContainer.new(); grid.columns = 6; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 10)
	var mc := MarginContainer.new()
	for k in ["top", "left"]: mc.add_theme_constant_override("margin_" + k, 12)
	mc.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(mc); mc.add_child(grid)

func _refrescar() -> void:
	var F: Dictionary = Partida.FORMS[D.form]
	form_l.text = "%s  %s" % [F.n, F.t]
	# puestos
	for c in cancha.get_children(): c.queue_free()
	slots = {}
	var gk := _carta_titan(D.gk, 82, true); gk.position = Vector2(cancha.size.x / 2 - 41, 330); cancha.add_child(gk); slots["gk"] = gk
	gk.pressed.connect(func(): _toca_slot("gk"))
	for i in 4:
		var s: Array = F.s[i]; var id: String = D.f[i]
		var c := _carta_titan(id, 82, true, s[2]); c.position = _pos_slot(s) - Vector2(41, 50); cancha.add_child(c); slots[i] = c
		c.pressed.connect(func(): _toca_slot(i))
	# mazo
	for i in 4:
		var m: Control = mazo_slots[i]
		for c in m.get_children(): c.queue_free()
		var b := _carta_poder(D.mazo[i], 78, 104); m.add_child(b)
		b.pressed.connect(func(): _toca_mazo(i))
	# pestañas
	var nt := Partida.titanes().filter(func(t): return t.id in D.titanes).size()
	tabs.titanes.text = "TITANES %d/%d" % [nt, Partida.titanes().size()]
	tabs.cartas.text = "CARTAS %d/%d" % [D.cartas.size(), Partida.POWERS.size()]
	for k in tabs:
		var on: bool = k == tab
		var col := UIK.AMARILLO if on else Color("1d4fa8")
		for st in ["normal", "hover", "pressed"]: tabs[k].add_theme_stylebox_override(st, UIK.box(col if st != "hover" else col.lightened(0.1), 12, 3, 5 if st != "pressed" else 1, -0.15))
		tabs[k].add_theme_color_override("font_color", Color.WHITE)
	# rejilla
	for c in grid.get_children(): c.queue_free()
	if tab == "titanes":
		var L := Partida.titanes().duplicate()
		var RO := {"legendaria": 0, "epica": 1, "rara": 2, "comun": 3}
		L.sort_custom(func(a, b):
			var ma: bool = a.id in D.titanes; var mb: bool = b.id in D.titanes
			if ma != mb: return ma
			if RO[a.r] != RO[b.r]: return RO[a.r] < RO[b.r]
			return a.n < b.n)
		for t in L:
			var c := _carta_titan(t.id, TW, false); grid.add_child(c)
			c.pressed.connect(func(): _abre_ficha(t.id))
	else:
		var ks := Partida.POWERS.keys()
		ks.sort_custom(func(a, b):
			var ma: bool = a in D.cartas; var mb: bool = b in D.cartas
			if ma != mb: return ma
			return Partida.POWERS[a].get("arena", 0) < Partida.POWERS[b].get("arena", 0))
		for k in ks:
			var c := _carta_poder(k, TW, TH - 4); grid.add_child(c)
			c.pressed.connect(func(): _toca_carta(k))
	# modo elegir puesto
	aviso.visible = not sel.is_empty()
	if not sel.is_empty() and sel.tipo == "titan":
		aviso_l.text = "Toca un puesto para %s" % Partida.titan(sel.id).n.to_upper()
	elif not sel.is_empty():
		aviso_l.text = "Toca una carta del mazo para cambiarla"

# carta de titán: retrato en marco de rareza, nombre abajo; en cancha muestra posición y capitán
func _carta_titan(id: String, w: int, en_cancha: bool, puesto := "") -> Button:
	var t := Partida.titan(id); var mio: bool = id in D.titanes
	var h := int(w * 1.22) if en_cancha else TH
	var b := Button.new(); b.custom_minimum_size = Vector2(w, h); b.size = Vector2(w, h); b.focus_mode = Control.FOCUS_NONE
	var col: Color = UIK.RAR[t.r]
	var st := UIK.box(col, 12, 3, 5)
	b.add_theme_stylebox_override("normal", st); b.add_theme_stylebox_override("hover", UIK.box(col.lightened(0.15), 12, 3, 5))
	b.add_theme_stylebox_override("pressed", UIK.box(col.darkened(0.1), 12, 3, 2)); b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var inner := UIK.panel(col.darkened(0.45), 9, 0, 0); inner.position = Vector2(5, 5); inner.size = Vector2(w - 10, w - 10); b.add_child(inner)
	var pic := UIK.img("res://ui/c/%s.webp" % id, Vector2(w - 10, w - 10)); pic.position = Vector2(5, 5); b.add_child(pic)
	if not mio:
		pic.modulate = Color(0.18, 0.2, 0.3); inner.modulate = Color(0.5, 0.5, 0.6)
		var lk := UIK.img("res://ui/i/candado.webp", Vector2(w * 0.42, w * 0.42)); lk.position = Vector2(w * 0.29, w * 0.2); b.add_child(lk)
	# franja de nombre
	var nb := UIK.panel(Color(0, 0, 0, 0.55), 0, 0, 0); nb.position = Vector2(3, w - 6); nb.size = Vector2(w - 6, h - w + 3); b.add_child(nb)
	var fs := 15 if en_cancha else 17
	if not mio and not en_cancha:
		var g := UIK.img("res://ui/i/gema.webp", Vector2(26, 26)); g.position = Vector2(w / 2 - 34, w - 2); b.add_child(g)
		var pl := UIK.lab(str(Partida.PRECIO[t.r]), 18, Color("7ee8ff")); pl.position = Vector2(w / 2 - 8, w - 4); pl.size = Vector2(50, 30); b.add_child(pl)
	else:
		var nl := UIK.lab(t.n.to_upper(), fs, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); nl.position = Vector2(2, w - 6); nl.size = Vector2(w - 4, h - w + 2)
		nl.clip_text = true; b.add_child(nl)
	# posición (en la cancha en rojo si juega fuera de su puesto)
	var fuera: bool = en_cancha and puesto != "" and puesto != t.pos
	var pc := UIK.panel(Color(0.1, 0.1, 0.12) if fuera else UIK.POSC[t.pos], 7, 2, 0); pc.position = Vector2(-4, -6); pc.size = Vector2(42, 22); b.add_child(pc)
	var pl2 := UIK.lab(t.pos + ("!" if fuera else ""), 13, Color("ff6a5a") if fuera else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3); pl2.position = Vector2(-4, -7); pl2.size = Vector2(42, 24); b.add_child(pl2)
	if en_cancha and id == Partida.capitan():
		var cp := UIK.img("res://ui/i/capitan.webp", Vector2(34, 34)); cp.position = Vector2(w - 24, -14); b.add_child(cp)
	if not en_cancha and mio and (id == D.gk or id in D.f):
		var ok := UIK.img("res://ui/i/listo.webp", Vector2(30, 30)); ok.position = Vector2(w - 26, -8); b.add_child(ok)
	return b

func _carta_poder(k: String, w: int, h: int) -> Button:
	var P: Dictionary = Partida.POWERS[k]; var mia: bool = k in D.cartas
	var b := Button.new(); b.custom_minimum_size = Vector2(w, h); b.size = Vector2(w, h); b.focus_mode = Control.FOCUS_NONE
	var col := Color("ff8a2a")
	b.add_theme_stylebox_override("normal", UIK.box(col, 12, 3, 5)); b.add_theme_stylebox_override("hover", UIK.box(col.lightened(0.15), 12, 3, 5))
	b.add_theme_stylebox_override("pressed", UIK.box(col.darkened(0.1), 12, 3, 2)); b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var inner := UIK.panel(Color("3a1d5c"), 9, 0, 0); inner.position = Vector2(5, 5); inner.size = Vector2(w - 10, h - 34); b.add_child(inner)
	var pic := UIK.img("res://ui/powers/%s.webp" % k, Vector2(w - 10, h - 34)); pic.position = Vector2(5, 5); b.add_child(pic)
	var nl := UIK.lab(P.n.to_upper(), 14 if w < 100 else 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); nl.position = Vector2(2, h - 30); nl.size = Vector2(w - 4, 28)
	nl.clip_text = true; b.add_child(nl)
	if mia:
		var e := UIK.img("res://ui/i/energia.webp", Vector2(34, 34)); e.position = Vector2(-8, -10); b.add_child(e)
		var el := UIK.lab(str(P.c), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); el.position = Vector2(-8, -10); el.size = Vector2(34, 34); b.add_child(el)
		if w >= 100 and k in D.mazo:
			var ok := UIK.img("res://ui/i/listo.webp", Vector2(30, 30)); ok.position = Vector2(w - 26, -8); b.add_child(ok)
	else:
		pic.modulate = Color(0.18, 0.2, 0.3)
		var lk := UIK.img("res://ui/i/candado.webp", Vector2(w * 0.4, w * 0.4)); lk.position = Vector2(w * 0.3, h * 0.16); b.add_child(lk)
		nl.text = "ARENA %d" % (P.arena + 1); nl.label_settings = UIK.ls(16, UIK.AMARILLO)
	return b

# ---------- acciones ----------
func _form(dir: int) -> void:
	var i := Partida.ORDEN_F.find(D.form)
	D.form = Partida.ORDEN_F[(i + dir + 3) % 3]; Partida.guardar(); _refrescar()

func _toca_slot(k) -> void:
	if sel.is_empty() or sel.tipo != "titan":
		_abre_ficha(D.gk if k is String else D.f[k]); return
	var id: String = sel.id; var t := Partida.titan(id)
	if (k is String) != (t.pos == "POR"):
		_flash("El portero solo puede ser un titán portero" if k is String else "Un portero no puede jugar en el campo"); return
	if k is String: D.gk = id
	else:
		var j: int = D.f.find(id)
		if j >= 0: D.f[j] = D.f[k]   # ya estaba alineado: intercambia puestos
		D.f[k] = id
	sel = {}; Partida.guardar(); _refrescar()

func _toca_carta(k: String) -> void:
	if not k in D.cartas: _flash("Se desbloquea en la Arena %d" % (Partida.POWERS[k].arena + 1)); return
	if k in D.mazo: _flash("Ya está en tu mazo"); return
	sel = {"tipo": "carta", "id": k}; _refrescar()

func _toca_mazo(i: int) -> void:
	if sel.is_empty() or sel.tipo != "carta":
		tab = "cartas"; _refrescar(); return
	D.mazo[i] = sel.id; sel = {}; Partida.guardar(); _refrescar()

func _flash(txt: String) -> void:
	var l := UIK.lab(txt, 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); l.position = Vector2(140, 300); l.size = Vector2(1000, 60); add_child(l)
	var tw := create_tween(); tw.tween_interval(1.0); tw.tween_property(l, "modulate:a", 0.0, 0.4); tw.tween_callback(l.queue_free)

func _process(dt: float) -> void:
	tt += dt
	if sel.is_empty(): return
	var pul := 0.75 + 0.25 * sin(tt * 9.0)
	if sel.tipo == "titan":
		for k in slots: slots[k].modulate = Color(1, 1, pul * 0.6 + 0.4) if (k is String) == (Partida.titan(sel.id).pos == "POR") else Color(0.55, 0.55, 0.55)
	else:
		for m in mazo_slots: m.modulate = Color(1, 1, pul * 0.6 + 0.4)

# ---------- ficha del titán (como el detalle de un personaje) ----------
func _abre_ficha(id: String) -> void:
	if ficha: ficha.queue_free()
	var t := Partida.titan(id); var mio: bool = id in D.titanes; var C: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json")).cards
	ficha = Control.new(); ficha.set_anchors_preset(PRESET_FULL_RECT); ficha.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(ficha)
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.6); dim.set_anchors_preset(PRESET_FULL_RECT); ficha.add_child(dim)
	var p := UIK.panel(Color(0.06, 0.2, 0.55), 22, 4, 8); p.position = Vector2(110, 60); p.size = Vector2(1060, 600); ficha.add_child(p)
	var fondo := UIK.fondo(); fondo.position = Vector2(114, 64); fondo.size = Vector2(1052, 592); fondo.set_anchors_preset(PRESET_TOP_LEFT); fondo.size = Vector2(1052, 592); ficha.add_child(fondo)
	# halo de rareza detrás del titán
	var col: Color = UIK.RAR[t.r]
	var halo := Control.new(); halo.position = Vector2(130, 80); halo.size = Vector2(460, 560); ficha.add_child(halo)
	halo.draw.connect(func():
		for k in 14: halo.draw_circle(Vector2(230, 300), 230 - k * 14, Color(col.r, col.g, col.b, 0.035 + k * 0.006)))
	var ts := TitanStage.new(); ts.build(id, Vector2(460, 560), 1.0); ts.position = Vector2(130, 80); ficha.add_child(ts)
	if not mio: ts.modulate = Color(0.35, 0.37, 0.5)
	# datos
	var x := 620
	var rb := UIK.panel(col, 8, 3, 3); rb.position = Vector2(x, 92); rb.size = Vector2(170, 34); ficha.add_child(rb)
	var rl := UIK.lab(UIK.RARN[t.r], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); rl.position = Vector2(x, 90); rl.size = Vector2(170, 36); ficha.add_child(rl)
	var pb := UIK.panel(UIK.POSC[t.pos], 8, 3, 3); pb.position = Vector2(x + 182, 92); pb.size = Vector2(170, 34); ficha.add_child(pb)
	var pl := UIK.lab(UIK.POSN[t.pos], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); pl.position = Vector2(x + 182, 90); pl.size = Vector2(170, 36); ficha.add_child(pl)
	var nl := UIK.lab(t.n.to_upper(), 62); nl.position = Vector2(x, 128); nl.size = Vector2(520, 76); ficha.add_child(nl)
	var tl := UIK.lab(t.t, 24, Color("bfe0ff")); tl.position = Vector2(x + 2, 198); tl.size = Vector2(520, 32); ficha.add_child(tl)
	var ST: Dictionary = C[id].st if C.has(id) else {}
	var NOM := {"vel": "VELOCIDAD", "tir": "TIRO", "pas": "PASE", "reg": "REGATE", "def": "DEFENSA", "fis": "FÍSICO"}
	var y := 246
	for k in ["vel", "tir", "pas", "reg", "def", "fis"]:
		var v := int(ST.get(k, 50))
		var sl := UIK.lab(NOM[k], 19); sl.position = Vector2(x, y); sl.size = Vector2(150, 30); ficha.add_child(sl)
		var bg := UIK.panel(Color(0, 0, 0, 0.5), 8, 2, 0); bg.position = Vector2(x + 150, y + 4); bg.size = Vector2(300, 22); ficha.add_child(bg)
		var fg := UIK.panel(UIK.AMARILLO if v >= 80 else Color("5fd0ff"), 8, 0, 0); fg.position = Vector2(x + 152, y + 6); fg.size = Vector2(296 * v / 100.0, 18); ficha.add_child(fg)
		var vl := UIK.lab(str(v), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT); vl.position = Vector2(x + 450, y); vl.size = Vector2(56, 30); ficha.add_child(vl)
		y += 38
	# botones
	if mio:
		var en: bool = id == D.gk or id in D.f
		var al := UIK.btn("CAMBIAR PUESTO" if en else "ALINEAR", UIK.VERDE, 26 if en else 28, 250, 70); al.position = Vector2(x, 500); ficha.add_child(al)
		al.pressed.connect(func(): sel = {"tipo": "titan", "id": id}; _cierra_ficha(); _refrescar())
		var es_cap := id == Partida.capitan()
		var cb := UIK.btn("CAPITÁN" if es_cap else "HACER CAPITÁN", UIK.AMARILLO, 26, 250, 70); cb.position = Vector2(x + 262, 500); ficha.add_child(cb)
		cb.disabled = es_cap or not en or t.pos == "POR"
		if es_cap: cb.add_theme_stylebox_override("disabled", UIK.box(UIK.AMARILLO.darkened(0.25), 14, 3, 6))
		cb.pressed.connect(func(): D.capitan = id; Partida.guardar(); _cierra_ficha(); _refrescar())
		var ci := UIK.img("res://ui/i/capitan.webp", Vector2(44, 44)); ci.position = Vector2(x + 262 + 214, 488); ficha.add_child(ci)
	else:
		var lb := UIK.btn("      %d" % Partida.PRECIO[t.r], Color("8a5cff"), 30, 250, 70); lb.position = Vector2(x, 500); ficha.add_child(lb)
		var gi := UIK.img("res://ui/i/gema.webp", Vector2(48, 48)); gi.position = Vector2(56, 10); lb.add_child(gi)
		lb.pressed.connect(func(): _flash("Pronto en la tienda"))
		var nt := UIK.lab("Desbloquéalo en la tienda", 20, Color("bfe0ff")); nt.position = Vector2(x + 262, 512); nt.size = Vector2(260, 44); ficha.add_child(nt)
	var cx := UIK.btn("", Color("ff5a4a"), 20, 56, 56); cx.position = Vector2(1130, 40); ficha.add_child(cx)
	var xi := UIK.img("res://ui/i/cerrar.webp", Vector2(36, 36)); xi.position = Vector2(10, 9); cx.add_child(xi)
	cx.pressed.connect(_cierra_ficha)

func _cierra_ficha() -> void:
	if ficha: ficha.queue_free(); ficha = null
