# VICTORIA / DERROTA = PANT.victoria de la web (victoriaJuego de p_partida.js): tu equipo festejando, marcador y premios
extends Control
var st: Control

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var D := Partida.datos()
	var E: Dictionary = Partida.eq if not Partida.eq.is_empty() else Partida.armar_equipos()
	var R: Dictionary = Partida.res if not Partida.res.is_empty() else {"a": 0, "b": 0}
	var a := int(R.a); var b := int(R.b)
	var g := a > b; var em := a == b
	# premios (una sola vez por partido)
	var tr0 := int(D.trofeos)
	var dt := 8 if g else (0 if em else -5)
	var oro := 40 if g else (20 if em else 15)
	var xp := 20 if g else 8
	var sobre := ""
	if not R.get("pagado", false):
		D.trofeos = maxi(0, tr0 + dt); D.monedas = int(D.monedas) + oro
		D.record = maxi(int(D.get("record", 0)), int(D.trofeos)); D.goles = int(D.get("goles", 0)) + a
		if g:
			D.victorias = int(D.get("victorias", 0)) + 1
			sobre = "plata" if int(D.victorias) % 3 == 0 else "bronce"
			if not Sobres.dar(sobre): sobre = "lleno"
		Partida.guardar(); R.pagado = true; R.sobre = sobre; R.tr0 = tr0; Partida.res = R
	else:
		sobre = R.get("sobre", ""); tr0 = int(R.get("tr0", tr0))
	dt = int(D.trofeos) - tr0
	st = W.lienzo(self)
	var cs := [Color("7fc4ff"), Color("2a6bff"), Color("122f8a")] if (g or em) else [Color("8a90a8"), Color("4a4f68"), Color("23263a")]
	MW.radial(st, Rect2(0, 0, 1600, 900), Vector2(0.35, 0.55), cs, [0.45, 1.0])
	var ry := MW.rayos(st, Vector2(450, 450), 760, 0.10 if (g or em) else 0.03, 0.2, 20.0, 10.0)
	var tit := W.t(st, "¡VICTORIA!" if g else ("EMPATE" if em else "DERROTA"), Rect2(40, 24, 900, 130), 110, "xl", Color("ffd23a") if g else Color("cfd3e0"))
	tit.rotation = deg_to_rad(-4); tit.label_settings.outline_size = 17; tit.label_settings.shadow_offset = Vector2(0, 9); W.entra(tit, "l")
	var co := Control.new(); co.position = Vector2(60, 150); co.size = Vector2(300, 70); st.add_child(co); W.entra(co, "l", 2)
	W.img(co, "res://ui/i/trofeo.webp", Rect2(0, 5, 60, 60)); W.t(co, ("+" if dt > 0 else ("−" if dt < 0 else "")) + str(absi(dt)), Rect2(68, 0, 220, 70), 44, "")
	# tu equipo en 3D: capitán al frente y los demás detrás, más oscuros
	var esc := Control.new(); esc.position = Vector2(0, 120); esc.size = Vector2(1000, 700); st.add_child(esc); W.entra(esc, "u", 1)
	var mates: Array = E.yo.eq
	var pos := [Rect2(220, 300, 160, 250), Rect2(620, 300, 160, 250), Rect2(80, 315, 160, 250), Rect2(760, 315, 160, 250)]
	for i in range(mini(4, mates.size()) - 1, -1, -1):
		var m := MW.titan3d(esc, String(mates[i]), pos[i], 0.8, false, false)
		m.modulate = Color(0.62, 0.62, 0.7) if g else Color(0.45, 0.45, 0.5)
	MW.titan3d(esc, String(E.yo.cap), Rect2(300, 120, 400, 560), 0.72, true, true)
	# panel
	var pn := W.pan(st, Rect2(1030, 160, 540, 560)); W.entra(pn, "r", 3)
	W.t(pn, String(E.yo.n), Rect2(26, 22, 150, 90), 22, "xs")
	W.t(pn, "%d - %d" % [a, b], Rect2(150, 12, 240, 110), 84, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	W.t(pn, String(E.riv.n), Rect2(364, 22, 150, 90), 22, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	var filas := [["trofeo", "Copas", "%d → %d" % [tr0, int(D.trofeos)]], ["balon", "Goles", str(a)], ["estrella", "Mejor titán", String(Partida.titan(String(E.yo.cap)).get("n", "")).to_upper()]]
	if sobre != "": filas.append(["regalo", "Premio", "¡Sin lugar para sobres!" if sobre == "lleno" else (String(Sobres.P[sobre].n).to_lower().substr(0, 1).to_upper() + String(Sobres.P[sobre].n).to_lower().substr(1))])
	for i in filas.size():
		var f := W.plano(pn, Rect2(26, 132 + i * 62, 488, 52), Color(0, 0, 0, 0.25), {"rad": 12.0, "bw": 0.0})
		W.img(f, "res://ui/i/%s.webp" % filas[i][0], Rect2(14, 9, 34, 34)); W.t(f, filas[i][1], Rect2(56, 0, 250, 52), 26, "xs")
		W.t(f, filas[i][2], Rect2(200, 0, 274, 52), 26, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	var pr := [["moneda", "+%d" % oro], ["experiencia", "+%d" % xp], ["trofeo", ("+" if dt > 0 else "") + str(dt)]]
	for i in 3:
		var px := 26 + i * 163.0
		W.img(pn, "res://ui/i/%s.webp" % pr[i][0], Rect2(px + 10, 450, 40, 40)); W.t(pn, pr[i][1], Rect2(px + 56, 440, 110, 60), 34, "xs")
	var b1 := W.btn(st, Rect2(1600 - 30 - 300 - 16 - 300, 900 - 16 - 84, 300, 84), "azul"); W.t(b1, "VOLVER A JUGAR", Rect2(0, 0, 300, 80), 32, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); W.entra(b1, "u", 6)
	b1.pressed.connect(func(): Partida.res = {}; UIK.cambiar("res://buscar.tscn"))
	var b2 := W.btn(st, Rect2(1600 - 30 - 300, 900 - 16 - 84, 300, 84), "oro"); W.t(b2, "SALIR", Rect2(0, 0, 300, 80), 32, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); W.entra(b2, "u", 7)
	b2.pressed.connect(func(): Partida.res = {}; UIK.cambiar("res://lobby.tscn"))
