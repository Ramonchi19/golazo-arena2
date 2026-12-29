extends SceneTree
# v362: partido real con la cámara y los botones del juego, IA en los dos equipos. SEMILLA, CUADROS, SALTA (cuadros iniciales), RES. LISTA=1 solo imprime qué pasa
var s; var n := 0; var sc := [0, 0]; var ult := ""
func _init():
	if OS.get_environment("ANCHO") != "": root.content_scale_size = Vector2i(1280, 720); root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS; root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	seed(int(OS.get_environment("SEMILLA"))); s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_dt: float) -> bool:
	if s and s.sim: s.sim.AI0 = true
	if s.get("fps_lbl"): s.fps_lbl.visible = false
	n += 1
	if n == 3: print("FIRMA equipo ", s.sim.players.map(func(p): return p.card.id))
	if n > 3:
		var b = s.sim.ball
		if n % 60 == 0: print("FIRMA ", n, " ", snappedf(b.x, .01), " ", snappedf(b.z, .01))
		if s.sim.score != sc: print("EV ", n, " GOL ", s.sim.score); sc = s.sim.score.duplicate()
		var e := ""
		for p in s.sim.players:
			if p.gk and p.dive > 0: e += "atajada%d " % p.team
			if p.flyY and p.flyY > .8: e += "vuela-%s " % p.card.id
		if e != ult and e != "": print("EV ", n, " ", e)
		ult = e
	return n >= int(OS.get_environment("CUADROS"))
