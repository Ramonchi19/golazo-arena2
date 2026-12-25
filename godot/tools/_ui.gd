extends SceneTree
# captura de una pantalla de menú: SCENE=plantilla|inicio, ACT=acciones separadas por ; , OUT=png
func _init():
	var sc := OS.get_environment("SCENE") if OS.get_environment("SCENE") != "" else "plantilla"
	if OS.get_environment("RESET") != "": DirAccess.remove_absolute(ProjectSettings.globalize_path(Partida.F))
	if OS.get_environment("VER") != "": Partida.ver = OS.get_environment("VER")
	var s = load("res://%s.tscn" % sc).instantiate(); root.add_child(s)
	for k in 3: await process_frame
	for a in OS.get_environment("ACT").split(";", false):
		var p := a.split(":")
		match p[0]:
			"tab": s.tab = p[1]; s._refrescar()
			"ficha": s._abre_ficha(p[1])
			"sel": s.sel = {"tipo": "titan", "id": p[1]}; s._refrescar()
			"carta": s._toca_carta(p[1])
			"slot": s._toca_slot("gk" if p[1] == "gk" else int(p[1]))
			"mazo": s._toca_mazo(int(p[1]))
			"form": s._form(1)
			"lob": s.ts.ap.play("lob%s" % p[1], 0.0); s.ts.ocupado = true; s.ts.ap.seek(float(p[2]), true); s.ts.ap.speed_scale = 0.0; s.ts.ap.advance(0.0)
		for k in 2: await process_frame
	if OS.get_environment("POSTURA") == "0" and "ts" in s and s.ts is MenuTitan: s.ts.postura = false
	for k in 20: await process_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/ui.png")
	quit()
