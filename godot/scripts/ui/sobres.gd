# Sobres del lobby (los del juego web: econ.js + openPack de index.html), versión sencilla:
# 4 lugares; un sobre cerrado se empieza a abrir (tarda unas horas) y al estar listo se abre.
class_name Sobres
const UNLOCK_H := {"bronce": 1, "plata": 3, "oro": 8, "leyenda": 24, "legendario": 24}
const P := {"bronce": {"n": "SOBRE DE BRONCE", "items": 3, "oro": [20, 40], "pE": 0.02, "pL": 0.002},
	"plata": {"n": "SOBRE DE PLATA", "items": 5, "oro": [40, 80], "pE": 0.06, "pL": 0.005},
	"oro": {"n": "SOBRE DE ORO", "items": 8, "oro": [90, 160], "pE": 0.15, "pL": 0.015, "gR": true},
	"leyenda": {"n": "SOBRE DE LEYENDA", "items": 10, "oro": [180, 300], "pE": 1.0, "pL": 0.08, "gR": true, "gE": true},
	"legendario": {"n": "SOBRE LEGENDARIO", "items": 1, "oro": [0, 0], "pE": 0.0, "pL": 1.0, "solo": "legendaria"}}
const RARE := 0.18

static func lugares() -> Array:
	var D := Partida.datos()
	if not D.has("packs") or not (D.packs is Array) or D.packs.size() != 4: D.packs = [{"t": "bronce", "at": 0}, null, null, null]
	return D.packs

static func ahora() -> int:
	return int(Time.get_unix_time_from_system())

static func estado(p) -> String:
	if p == null: return "vacio"
	if int(p.get("at", 0)) == 0: return "cerrado"
	return "listo" if ahora() >= int(p.at) else "abriendo"

static func falta(p) -> String:
	var s := maxi(0, int(p.at) - ahora())
	if s >= 3600: return "%dh %02dm" % [s / 3600, (s % 3600) / 60]
	return "%dm %02ds" % [s / 60, s % 60]

static func gemas_para(p) -> int:
	var left := (int(p.at) - ahora()) if int(p.get("at", 0)) > 0 else int(UNLOCK_H[p.t]) * 3600
	return maxi(1, int(ceil(left / 60.0 / 12.0)))

# un sobre nuevo (premio de victoria, camino de trofeos); false si no hay lugar
static func dar(t: String) -> bool:
	var L := lugares()
	for i in 4:
		if L[i] == null:
			L[i] = {"t": t, "at": 0}; Partida.guardar(); return true
	return false

# toque en un lugar: empezar a abrir, abrir ya con gemas o abrir el listo
static func tocar(i: int, pant: Control, st: Control, al_cambiar: Callable) -> void:
	var L := lugares(); var p = L[i]
	match estado(p):
		"vacio": W.toast(st, "Gana partidas para conseguir sobres")
		"cerrado":
			for q in L:
				if estado(q) == "abriendo": _ya_con_gemas(i, pant, st, al_cambiar); return
			p.at = ahora() + int(UNLOCK_H[p.t]) * 3600; Partida.guardar(); al_cambiar.call()
			W.toast(st, "Se abre en %dh" % int(UNLOCK_H[p.t]))
		"abriendo": _ya_con_gemas(i, pant, st, al_cambiar)
		"listo":
			var t: String = p.t; L[i] = null; Partida.guardar(); al_cambiar.call()
			mostrar(st, t, abrir(t), Callable())

static func _ya_con_gemas(i: int, pant: Control, st: Control, al_cambiar: Callable) -> void:
	var D := Partida.datos(); var L := lugares(); var p = L[i]; var g := gemas_para(p)
	var velo := ColorRect.new(); velo.color = Color(0.02, 0.03, 0.12, 0.7); velo.size = Vector2(1600, 900); velo.mouse_filter = Control.MOUSE_FILTER_STOP; st.add_child(velo)
	var v := W.pan(velo, Rect2(450, 220, 700, 440))
	W.t(v, String(P[p.t].n), Rect2(0, 24, 700, 60), 42, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_dibujo(v, p.t, Rect2(290, 96, 120, 160))
	var txt := ("Se abre en " + falta(p)) if estado(p) == "abriendo" else "Ya se está abriendo otro sobre"
	W.sub(v, txt, Rect2(0, 266, 700, 34), 26, Color("dfe8ff"), HORIZONTAL_ALIGNMENT_CENTER)
	var no := W.btn(v, Rect2(60, 330, 260, 84), "gris"); W.t(no, "LUEGO", Rect2(0, 0, 260, 80), 34, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); no.pressed.connect(velo.queue_free)
	var si := W.btn(v, Rect2(380, 330, 260, 84), "verde"); W.t(si, "ABRIR YA", Rect2(0, 0, 200, 80), 30, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.img(si, "res://ui/i/gema.webp", Rect2(176, 10, 34, 34)); W.t(si, str(g), Rect2(196, 0, 60, 54), 26, "xs")
	si.pressed.connect(func():
		if int(D.gemas) < g: W.toast(st, "Te faltan gemas"); return
		D.gemas = int(D.gemas) - g; var t: String = p.t; L[i] = null; Partida.guardar(); velo.queue_free(); al_cambiar.call()
		mostrar(st, t, abrir(t), Callable()))

# reparte el contenido (cartas de titanes = fichas; si es nuevo, se desbloquea) y monedas
static func abrir(t: String) -> Dictionary:
	var D := Partida.datos(); var pk: Dictionary = P.get(t, P.bronce)
	if not D.has("fichas"):   # primera vez: se guardan las fichas que ya mostraba la ficha de cada titán
		D.fichas = {}
		var T := Partida.tabla()
		for id in D.titanes:
			var n := Partida.nivel(id); var f := int(T.fichas[min(n, 10)])
			D.fichas[id] = int(round(f * (0.6 if n % 2 == 1 else 1.15)))
	var rars := []
	if pk.has("solo"): rars.append(pk.solo)
	else:
		if randf() < float(pk.pL): rars.append("legendaria")
		if pk.get("gE", false) or randf() < float(pk.pE): rars.append("epica")
		if pk.get("gR", false): rars.append("rara")
		while rars.size() < int(pk.items): rars.append("rara" if randf() < RARE else "comun")
	var got := {}
	for r in rars:
		var ops := []
		var orden := ["comun", "rara", "epica", "legendaria"]
		var k := orden.find(r)
		while ops.is_empty() and k >= 0:
			ops = Partida.titanes().filter(func(x): return x.r == orden[k]); k -= 1
		var x: Dictionary = ops[randi() % ops.size()]
		got[x.id] = int(got.get(x.id, 0)) + 1
	var items := []
	for id in got:
		var nuevo: bool = not (id in D.titanes)
		if nuevo: D.titanes.append(id)
		D.fichas[id] = int(D.fichas.get(id, 0)) + int(got[id])
		items.append({"id": id, "n": got[id], "r": Partida.titan(id).r, "nuevo": nuevo})
	var orden2 := ["legendaria", "epica", "rara", "comun"]
	items.sort_custom(func(a, b): return orden2.find(a.r) < orden2.find(b.r))
	var oro := randi_range(int(pk.oro[0]), int(pk.oro[1])) if int(pk.oro[1]) > 0 else 0
	D.monedas = int(D.monedas) + oro
	Partida.guardar()
	return {"items": items, "oro": oro}

# dibujo del sobre (packHTML): tarjeta con el logo, color por tipo
static func _dibujo(p: Node, t: String, r: Rect2) -> Control:
	var C := {"bronce": [Color("ffc08a"), Color("c8743a")], "plata": [Color("eef3fb"), Color("8d9ab6")], "oro": [Color("ffe25a"), Color("ff9d00")],
		"leyenda": [Color("e3a8ff"), Color("8b2be0")], "legendario": [Color("ffe27a"), Color("ff6a1a")]}
	var cs: Array = C.get(t, C.oro)
	var b := W.grad(p, r, cs[0], cs[1], {"rad": r.size.x * 0.08, "bw": maxf(3.0, r.size.x * 0.022), "drop": r.size.x * 0.04, "inset_t": 0.0})
	W.img(b, "res://ui/logo.webp", Rect2(r.size.x * 0.08, r.size.y * 0.34, r.size.x * 0.84, r.size.y * 0.5))
	W.img(b, "res://ui/i/estrella.webp", Rect2(r.size.x * 0.33, r.size.y * 0.07, r.size.x * 0.34, r.size.x * 0.34))
	return b

# apertura con animación (como #s-premio de la web): toca el sobre, se rompe y salen las cartas
static func mostrar(st: Control, t: String, res: Dictionary, al_cerrar: Callable, titulo := "") -> Control:
	var velo := Control.new(); velo.size = Vector2(1600, 900); velo.mouse_filter = Control.MOUSE_FILTER_STOP; st.add_child(velo)
	var fondo := ColorRect.new(); fondo.size = Vector2(1600, 900); fondo.color = Color(0.03, 0.02, 0.12, 0.85); fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE; velo.add_child(fondo)
	MW.rayos(velo, Vector2(800, 470), 1300, 0.12, 0.16, 18.0, 7.0)
	if titulo != "": var tt := W.t(velo, titulo, Rect2(40, 30, 1200, 80), 58, "", Color.WHITE); tt.rotation = deg_to_rad(-3)
	var sob := _dibujo(velo, t, Rect2(640, 180, 320, 440)); sob.pivot_offset = Vector2(160, 220)
	var tw0 := sob.create_tween().set_loops(); tw0.tween_property(sob, "rotation", deg_to_rad(3), 0.8).set_trans(Tween.TRANS_SINE); tw0.tween_property(sob, "rotation", deg_to_rad(-3), 0.8).set_trans(Tween.TRANS_SINE)
	var toca := W.t(velo, "TOCA PARA ABRIR", Rect2(0, 900 - 90 - 60, 1600, 60), 40, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var abierto := [false]
	velo.gui_input.connect(func(e):
		if abierto[0]: return
		if not ((e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed)): return
		abierto[0] = true; toca.visible = false; tw0.kill()
		var tw := sob.create_tween()
		for k in 10: tw.tween_property(sob, "position:x", 640 + (8 if k % 2 == 0 else -8), 0.045)
		tw.tween_property(sob, "scale", Vector2(1.4, 1.4), 0.25); tw.parallel().tween_property(sob, "modulate:a", 0.0, 0.25)
		tw.tween_callback(func():
			var fl := ColorRect.new(); fl.size = Vector2(1600, 900); fl.color = Color.WHITE; fl.mouse_filter = Control.MOUSE_FILTER_IGNORE; velo.add_child(fl)
			fl.create_tween().tween_property(fl, "modulate:a", 0.0, 0.7)
			_cartas(velo, res, al_cerrar)))
	return velo

static func _cartas(velo: Control, res: Dictionary, al_cerrar: Callable) -> void:
	var its: Array = res.items.duplicate()
	var celdas := its.size() + (1 if int(res.oro) > 0 else 0)
	var por := mini(celdas, 5); var filas := int(ceil(celdas / 5.0))
	var w := 220.0 if filas == 1 else 180.0; var h := w * 1.36; var gap := 26.0
	var x0 := 800 - (por * w + (por - 1) * gap) / 2; var y0 := 450 - (filas * h + (filas - 1) * gap) / 2 - 30
	var RC := {"comun": [Color("9fd0ff"), Color("3f7fd0")], "rara": [Color("7dffb5"), Color("1fc16b")], "epica": [Color("d58bff"), Color("5b1aa8")], "legendaria": [Color("ffe27a"), Color("ffa51a")]}
	for k in celdas:
		var x := x0 + (k % 5) * (w + gap); var y := y0 + (k / 5) * (h + gap)
		var c: WBox
		if k < its.size():
			var it: Dictionary = its[k]; var cs: Array = RC.get(it.r, RC.comun)
			c = W.grad(velo, Rect2(x, y, w, h), cs[0], cs[1], {"rad": 20.0, "bw": 3.0, "drop": 10.0})
			MW.retrato(c, it.id, Rect2(3, 3, w - 6, h - 6 - w * 0.36), 17.0, cs[1])
			var q := W.plano(c, Rect2(0, h - w * 0.36, w, w * 0.36), W.INK, {"rad": 0.0, "rads": Vector4(0, 0, 18, 18), "bw": 0.0})
			W.t(q, String(Partida.titan(it.id).get("n", it.id)).to_upper(), Rect2(0, 0, w, w * 0.2), int(w * 0.13), "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			W.t(q, ("x%d FICHA" if int(it.n) == 1 else "x%d FICHAS") % int(it.n), Rect2(0, w * 0.17, w, w * 0.17), int(w * 0.1), "xs", Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER)
			if it.nuevo: W.tag(c, "¡NUEVO!", Rect2(12, 12, 96, 32), "verde")
		else:
			c = W.grad(velo, Rect2(x, y, w, h), Color("fff3a8"), Color("ffb21a"), {"rad": 20.0, "bw": 3.0, "drop": 10.0})
			W.img(c, "res://ui/i/moneda.webp", Rect2(w * 0.14, w * 0.2, w * 0.72, w * 0.72))
			var q2 := W.plano(c, Rect2(0, h - w * 0.36, w, w * 0.36), W.INK, {"rad": 0.0, "rads": Vector4(0, 0, 18, 18), "bw": 0.0})
			W.t(q2, "x%d" % int(res.oro), Rect2(0, 0, w, w * 0.36), int(w * 0.18), "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		c.modulate.a = 0.0; c.pivot_offset = Vector2(w / 2, h / 2); var yy := c.position.y; c.position.y = yy + 300; c.scale = Vector2(0.3, 0.3); c.rotation = deg_to_rad(-30)
		var tw := c.create_tween(); tw.tween_interval(0.1 + k * 0.26)
		tw.tween_property(c, "position:y", yy, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(c, "rotation", 0.0, 0.7); tw.parallel().tween_property(c, "modulate:a", 1.0, 0.2)
	var b := W.btn(velo, Rect2(1600 - 50 - 340, 900 - 40 - 104, 340, 104), "azul"); W.t(b, "CONTINUAR", Rect2(0, 0, 340, 100), 42, "", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	b.modulate.a = 0.0; b.create_tween().tween_property(b, "modulate:a", 1.0, 0.3).set_delay(0.4 + celdas * 0.26)
	b.pressed.connect(func():
		velo.queue_free()
		if al_cerrar.is_valid(): al_cerrar.call())
