# FICHA DEL TITÁN = copia de la página del titán de la web (p_titan.js + acabado final de estilo.css).
extends Control
const POSI := {"POR": "portero", "DEF": "defensa", "MED": "velocidad", "DEL": "super-tiro"}
var D: Dictionary
var st: Control
var ts: MenuTitan
var id := "leon"
var giro := 0.0
var drag := false
var x0 := 0.0
var mov := 0.0
var acc := 0

func _ready() -> void:
	D = Partida.datos(); id = Partida.ver; set_anchors_preset(PRESET_FULL_RECT)
	var p := Partida.titan(id); var w := Partida.web(id); var T := Partida.tabla()
	var mio: bool = id in D.titanes
	var n := Partida.nivel(id); var mx := int(T.max)
	st = W.lienzo(self)
	var f := ColorRect.new(); f.size = Vector2(1600, 900); f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/titan_fondo.gdshader"); f.material = fm; st.add_child(f)
	# titán 3D (cen: 520,110 560x780; cámara de VS3D 'cuerpo')
	var gs := Gradient.new(); gs.offsets = PackedFloat32Array([0.0, 0.7]); gs.colors = PackedColorArray([Color(0, 0, 0, 0.45), Color(0, 0, 0, 0)])
	var gt := GradientTexture2D.new(); gt.gradient = gs; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	var so := TextureRect.new(); so.texture = gt; so.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; so.stretch_mode = TextureRect.STRETCH_SCALE
	so.position = Vector2(650, 798); so.size = Vector2(300, 50); so.mouse_filter = Control.MOUSE_FILTER_IGNORE; st.add_child(so)
	ts = MenuTitan.new(); st.add_child(ts); ts.position = Vector2(520, 110)
	var alto := 2.8 * float(p.get("est", 1.0))
	var dd := (3.65 / 2.0) / tan(deg_to_rad(10.0)) * 1.04
	ts.build(id, Vector2(560, 780), Vector3(0, 1.875, dd), Vector3(0, 1.775, 0), 20.0, alto)
	if not mio: ts.modulate = Color(0.45, 0.45, 0.55)
	ts.tocado.connect(func(): ts.accion())
	W.header(st, "", D, func(): UIK.cambiar("res://titanes.tscn"), func(): UIK.cambiar("res://lobby.tscn"))
	var idx := Partida.titanes().map(func(q): return q.id).find(id)
	var cnt := W.t(st, "%d / %d" % [idx + 1, Partida.titanes().size()], Rect2(156, 40, 120, 38), 26, "s"); cnt.modulate.a = 0.9; W.entra(cnt, "d")
	_izq(p, w, n, mio)
	var gi := W.t(st, "Arrastra para girar · toca para verlo en acción", Rect2(560, 844, 480, 26), 18, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); gi.modulate.a = 0.85
	_der(p, w, n, mx, mio)

func _izq(p: Dictionary, w: Dictionary, n: int, mio: bool) -> void:
	var nombre := String(p.n).to_upper()
	var tw := W.FONT.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
	var pw := 70 + tw + 40 + 6
	var pl := W.grad(st, Rect2(-16.4, 122, pw, 128), Color("ffe24a"), Color("ffbf14"), {"rad": 0.0, "bw": 3.0, "sk": -0.2126, "drop": 6.0, "dropc": W.INK})
	W.t(pl, nombre, Rect2(76.4, 13, tw + 20, 72), 72, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.2126).label_settings.outline_size = int(6 * W.OL)
	var ti := Label.new(); ti.text = String(p.t).to_upper(); var ls := LabelSettings.new(); ls.font = W.font(0.2126); ls.font_size = 24; ls.font_color = Color.WHITE; ls.outline_size = int(2.6 * W.OL) * 2; ls.outline_color = Color("8a4a00")
	ti.label_settings = ls; ti.position = Vector2(62, 87); ti.size = Vector2(pw, 26); pl.add_child(ti)
	W.entra(pl, "l")
	var rar := W.t(st, UIK.RARN[p.r], Rect2(71, 266, 140, 36), 26, "xs", Color("ffe24a"), HORIZONTAL_ALIGNMENT_LEFT, 0.14); W.entra(rar, "l", 1)
	var posn: String = w.pos
	var pw2 := 14 + 30 + 8 + W.FONT.get_string_size(posn, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14 + 5
	var po := W.plano(st, Rect2(186, 256, pw2, 44), Color(40 / 255.0, 20 / 255.0, 90 / 255.0, 0.55), {"rad": 10.0, "bw": 2.5, "drop": 4.0, "dropc": W.INK}); W.entra(po, "l", 1)
	W.img(po, "res://ui/i/%s.webp" % POSI[p.pos], Rect2(16, 7, 30, 30))
	W.t(po, posn, Rect2(54, 0, pw2, 44), 20, "xs")
	# trofeos
	var tr := Control.new(); tr.position = Vector2(34, 320); tr.size = Vector2(380, 52); st.add_child(tr); W.entra(tr, "l", 2)
	W.img_sombra(tr, "res://ui/i/trofeo.webp", Rect2(0, 0, 52, 52), 4, 0.35)
	var tro := int(Partida.tabla().trofeos[min(n, 10)])
	_barra(tr, Rect2(62, 9, 318, 34), tro / 250.0, Color("ffe25a"), Color("ffb21a"), "%d / 250" % tro)
	# descripción
	var de := Label.new(); de.text = w.desc; de.position = Vector2(34, 386); de.size = Vector2(470, 90); de.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dl := LabelSettings.new(); dl.font = W.FONT; dl.font_size = 24; dl.font_color = Color.WHITE; dl.outline_size = int(3 * W.OL * 0.5 + 0.5) * 2; dl.outline_color = W.INK
	dl.shadow_size = dl.outline_size; dl.shadow_color = W.INK; dl.shadow_offset = Vector2(0, 2); dl.line_spacing = 0.3 * 24 - 6
	de.label_settings = dl; de.custom_minimum_size = Vector2(470, 0); de.size = Vector2(470, 90); de.mouse_filter = Control.MOUSE_FILTER_IGNORE; st.add_child(de); de.set_deferred("size", Vector2(470, 90)); W.entra(de, "l", 3)
	# mini botones
	var k := 0
	for ic in ["info", "editar"]:
		var b := W.btn(st, Rect2(34 + k * 100, 680, 86, 76), "gris"); W.img(b, "res://ui/i/%s.webp" % ic, Rect2(18, 13, 50, 50)); W.entra(b, "u", 4)
		var msg: String = ["", "Aspectos: próximamente"][k]
		if k == 0: b.pressed.connect(func(): _ventana(String(p.n).to_upper(), w.desc))
		else: b.pressed.connect(func(): W.toast(self, msg))
		k += 1
	# seleccionar / precio
	if mio:
		var sb := W.btn(st, Rect2(34, 780, 300, 96), "oro"); W.t(sb, "SELECCIONAR", Rect2(0, -2, 300, 96), 36, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		sb.pressed.connect(func(): D.heroe = id; Partida.guardar(); W.toast(self, "¡%s es tu titán!" % p.n)); W.entra(sb, "u", 5)
	else:
		var mb := W.btn(st, Rect2(34, 780, 300, 96), "morado"); W.img(mb, "res://ui/i/gema.webp", Rect2(70, 20, 52, 52))
		W.t(mb, "349", Rect2(130, -2, 120, 96), 36, "s"); mb.pressed.connect(func(): W.toast(self, "Tienda: pronto")); W.entra(mb, "u", 5)

func _barra(p: Node, r: Rect2, k: float, a: Color, b: Color, txt: String) -> void:
	var ba := W.plano(p, r, Color("151d4a"), {"rad": 12.0, "bw": 2.5, "drop": 4.0, "dropc": W.INK})
	var rc := W.recorte(ba, Rect2(2.5, 2.5, r.size.x - 5, r.size.y - 5), 9.5, Color("151d4a"))
	if k > 0: W.grad(rc, Rect2(0, 0, (r.size.x - 5) * clampf(k, 0, 1), r.size.y - 5), a, b, {"bw": 0.0, "rad": 0.0, "inset_t": 4.0, "it_a": 0.45})
	W.t(ba, txt, Rect2(0, 0, r.size.x, r.size.y), 20, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)

func _der(p: Dictionary, w: Dictionary, n: int, mx: int, mio: bool) -> void:
	# habilidades
	for i in 2:
		var h: Dictionary = w.hab[i]; var si := n >= int(h.nv)
		var hb := WBox.new(); st.add_child(hb)
		var cs := [Color("fff6b0"), Color("ffc72e"), Color("ff8a00")] if si else [Color("9fb0ff"), Color("4b5cb8"), Color("26307a")]
		hb.setup(Rect2(1362 + i * 112, 122, 96, 96), 3, cs, {"rad": 48.0, "drop": 5.0, "dropc": W.INK, "inset_b": 0.0, "inset_t": 3.0, "it_a": 0.4 if not si else 0.6, "ring_w": 0.0, "soft": Vector3(0, 32, 0.45 if not si else 0.7), "rctr": Vector2(0.38, 0.3), "rr": 1.15})
		if si: W.img(hb, "res://ui/i/%s.webp" % ("estrella" if i else "energia"), Rect2(25, 25, 46, 46))
		else: W.candado(hb, Rect2(25, 25, 46, 46), Color("dfe6ff"), Color("dfe6ff"), false)
		var nv := W.plano(hb, Rect2(21, 87, 54, 20), W.INK, {"rad": 8.0, "bw": 0.0})
		W.t(nv, "NV %d" % int(h.nv), Rect2(0, 0, 54, 20), 16, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		hb.mouse_filter = Control.MOUSE_FILTER_STOP
		hb.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _ventana(String(h.n).to_upper(), String(h.d).strip_edges() + "\n\nSe desbloquea en FUERZA %d" % int(h.nv)))
		W.entra(hb, "r")
	# fuerza
	var fz := W.pan(st, Rect2(1070, 234, 500, 134), false, {"ov": 0.0})
	fz.mat.set_shader_parameter("modo", 2); fz.mat.set_shader_parameter("c1", Color(1, 1, 1, 0.2)); W.entra(fz, "r", 1)
	W.radial(fz, Rect2(-6, -8, 150, 150), Vector2(75, 75), [Color(0.745, 0.43, 1.0, 0.55), Color(0.745, 0.43, 1.0, 0.55), Color(0.745, 0.43, 1.0, 0)], [45.0, 71.0])
	var ring := WBox.new(); fz.add_child(ring); ring.setup(Rect2(13, 11, 112, 112), 2, [Color("ffe27a")], {"rad": 56.0, "bw": 3.0, "drop": 6.0, "dropc": W.INK, "inset_b": 0.0, "inset_t": 0.0, "ring_w": 0.0, "soft": Vector3.ZERO})
	var med := WBox.new(); fz.add_child(med)
	med.setup(Rect2(21, 19, 96, 96), 3, [Color("f3d6ff"), Color("c77dff"), Color("4b0fa8")], {"rad": 48.0, "drop": 0.0, "inset_b": 0.0, "inset_t": 0.0, "ring_w": 0.0, "soft": Vector3.ZERO, "rctr": Vector2(0.38, 0.3), "rr": 1.5})
	W.radial(med, Rect2(17, 10, 44, 27), Vector2(22, 4), [Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)], [26.0])
	W.t(med, str(n), Rect2(0, 0, 96, 96), 52, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.t(fz, "FUERZA", Rect2(131, 36, 200, 30), 26, "s")
	W.t(fz, "MÁX. %d" % mx, Rect2(279, 36, 200, 30), 26, "s", Color("d6a8ff"), HORIZONTAL_ALIGNMENT_RIGHT)
	for i in mx:
		var on := i < n
		var sg := W.grad(fz, Rect2(131 + i * 32, 73, 28, 22), Color("f5d4ff") if on else Color("1a2252"), Color("8a35ff") if on else Color("121941"), {"rad": 5.0, "bw": 2.0, "inset_t": 2.0 if on else 0.0, "it_a": 0.7})
	# filas de estadísticas
	var sal := func(v): return int(round(float(w.s1) * (1 + 0.1 * (v - 1))))
	var tir := func(v): return int(round(float(w.t1) * (1 + 0.1 * (v - 1))))
	var mxd := n >= mx
	var filas := [["fuerza", "SALUD", _fmt(sal.call(n)), "" if mxd else "+" + _fmt(sal.call(n + 1) - sal.call(n)), Color(1, 0.47, 0.47)],
		["super-tiro", "TIRO", _fmt(tir.call(n)), "" if mxd else "+" + _fmt(tir.call(n + 1) - tir.call(n)), Color(1, 0.67, 0.24)],
		["velocidad", "VELOCIDAD", w.vel, "", Color(0.47, 0.86, 1)], ["energia", "SÚPER", w.super, "", Color(0, 0, 0, 0)]]
	for i in 4:
		var q: Array = filas[i]
		var r := WBox.new(); st.add_child(r)
		var su := i == 3
		r.setup(Rect2(1070, 382 + i * 76, 500, 66), 4 if su else 2, [Color(1, 200 / 255.0, 60 / 255.0, 0.85), Color(1, 120 / 255.0, 60 / 255.0, 0.6)] if su else [Color(1, 1, 1, 0.18)],
			{"rad": 14.0, "bw": 2.5, "drop": 4.0, "dropc": Color(0, 0, 15 / 255.0, 0.5), "inset_b": 4.0, "ib": Color(0, 0, 20 / 255.0, 0.25), "inset_t": 2.0, "it_a": 0.28, "ring_w": 0.0, "soft": Vector3.ZERO})
		if su:
			r.mat.set_shader_parameter("modo", 5)
		if q[4].a > 0: W.radial(r, Rect2(4, -2, 70, 70), Vector2(35, 35), [Color(q[4].r, q[4].g, q[4].b, 0.6), Color(q[4].r, q[4].g, q[4].b, 0)], [30.0])
		W.img_sombra(r, "res://ui/i/%s.webp" % q[0], Rect2(18, 12, 42, 42), 3, 0.4)
		W.t(r, q[1], Rect2(72, 0, 200, 66), 20, "xs", Color("e6dcff"))
		var der := 482.0
		if q[3] != "":
			var mw := W.FONT.get_string_size(q[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			W.t(r, q[3], Rect2(der - mw, 0, mw + 4, 66), 22, "xs", Color("9dff6a")); der -= mw + 10
		if i == 2:
			for j in 3: W.grad(r, Rect2(408 + j * 26, 21, 22, 16), Color("7cf04a") if j < int(w.vel_n) else Color("1b2350"), Color("7cf04a") if j < int(w.vel_n) else Color("1b2350"), {"rad": 4.0, "bw": 3.0})
			der = 386.0
		var fs := 30 if i < 2 else 24
		var vw := W.FONT.get_string_size(String(q[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		W.t(r, String(q[2]), Rect2(der - vw, 0, vw + 6, 66), fs)
		if su:
			r.mouse_filter = Control.MOUSE_FILTER_STOP
			r.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _ventana(String(w.super), String(w.superD)))
		W.entra(r, "r", 2 + i)
	# mejorar
	var T := Partida.tabla()
	var fichas := int(T.fichas[min(n, 10)]); var costo := int(T.costo[min(n, 10)])
	var Df := Partida.datos()
	var tengo := int(Df.fichas.get(id, 0)) if Df.has("fichas") else int(round(fichas * (0.6 if n % 2 == 1 else 1.15)))
	var puede := mio and not mxd and tengo >= fichas
	var mj: WBox
	if mio and not mxd:
		mj = W.btn(st, Rect2(1070, 692, 500, 118), "verde" if puede else "gris")
		if not puede:
			mj.mat.set_shader_parameter("c1", Color("8a93b8")); mj.mat.set_shader_parameter("c2", Color("5e6890")); mj.mat.set_shader_parameter("c3", Color("373e5e"))
		W.t(mj, "MEJORAR", Rect2(0, 22, 500, 36), 34, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		W.img(mj, "res://ui/i/energia.webp", Rect2(137, 60, 34, 34)); W.t(mj, "%d/%d" % [min(tengo, fichas), fichas], Rect2(177, 60, 100, 34), 26, "xs")
		W.img(mj, "res://ui/i/moneda.webp", Rect2(279, 60, 34, 34)); W.t(mj, _fmt(costo), Rect2(319, 60, 100, 34), 26, "xs")
		mj.pressed.connect(func(): _mejorar(puede, fichas - tengo, costo, p.n, fichas))
	else:
		mj = W.btn(st, Rect2(1070, 692, 500, 118), "gris")
		mj.mat.set_shader_parameter("c1", Color("8a93b8")); mj.mat.set_shader_parameter("c2", Color("5e6890")); mj.mat.set_shader_parameter("c3", Color("373e5e"))
		W.t(mj, "FUERZA MÁXIMA" if mio else "BLOQUEADO", Rect2(0, 0, 500, 118), 34, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.entra(mj, "u", 6)
	var inf := W.btn(st, Rect2(1520, 676, 56, 56), "azul", {"rad": 28.0}); W.t(inf, "?", Rect2(0, -2, 56, 56), 26, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	inf.pressed.connect(func(): _ventana("FICHAS Y MONEDAS", "Consigue fichas de cada titán en sobres, el Pase Titán y la tienda. Junta las fichas que pide y paga con monedas para subirle la FUERZA: más salud, tiros más fuertes y nuevas habilidades."))
	if mio and not mxd:
		var pf := Control.new(); pf.position = Vector2(1070, 820); pf.size = Vector2(500, 44); st.add_child(pf); W.entra(pf, "u", 7)
		W.img(pf, "res://ui/i/energia.webp", Rect2(0, 0, 44, 44))
		_barra(pf, Rect2(54, 5, 446, 34), float(tengo) / max(1, fichas), Color("c9a6ff"), Color("8a4dff"), "%d / %d FICHAS" % [tengo, fichas])

func _mejorar(puede: bool, faltan: int, costo: int, nom: String, pide := 0) -> void:
	if not puede: W.toast(self, "Te faltan %d fichas de %s" % [faltan, nom]); return
	if int(D.monedas) < costo: W.toast(self, "Te faltan monedas"); return
	D.monedas = int(D.monedas) - costo; D.nivel[id] = Partida.nivel(id) + 1
	if D.has("fichas"): D.fichas[id] = maxi(0, int(D.fichas.get(id, 0)) - pide)
	Partida.guardar()
	W.toast(self, "¡%s subió a FUERZA %d!" % [nom, Partida.nivel(id)])
	get_tree().create_timer(1.2).timeout.connect(func(): UIK.cambiar("res://titan.tscn"))

func _fmt(v: int) -> String:
	var s := str(v)
	if v >= 1000: s = s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)
	return s

func _pasa(k: int) -> void:
	var L := Partida.titanes(); var i := L.map(func(q): return q.id).find(id)
	Partida.ver = L[(i + k + L.size()) % L.size()].id; UIK.cambiar("res://titan.tscn")



func _ventana(tit: String, txt: String) -> void:
	var v := Control.new(); v.size = Vector2(1600, 900); v.mouse_filter = Control.MOUSE_FILTER_STOP; st.add_child(v)
	var dim := ColorRect.new(); dim.color = Color(6 / 255.0, 8 / 255.0, 24 / 255.0, 0.62); dim.size = Vector2(1600, 900); v.add_child(dim)
	var pn := W.pan(v, Rect2(800 - 380, 260, 760, 380))
	W.t(pn, tit, Rect2(0, 30, 760, 60), 46, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var l := W.sub(pn, txt, Rect2(40, 100, 680, 160), 24, Color("e8eeff"), HORIZONTAL_ALIGNMENT_CENTER)
	var x := W.btn(pn, Rect2(760 - 52, -22, 74, 74), "rojo", {"rad": 37.0}); W.ico(x, "menu", Rect2(0, 0, 0, 0))
	W.t(x, "✕", Rect2(0, -2, 74, 74), 34, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	x.pressed.connect(v.queue_free)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: v.queue_free())
