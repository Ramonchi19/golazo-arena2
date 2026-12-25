extends SceneTree
# graba la ficha de un titán: ID=leon
func _init():
	await process_frame
	var D := Partida.datos()
	var L: Array = Partida.titanes().filter(func(p): return p.id in D.titanes) + Partida.titanes().filter(func(p): return not p.id in D.titanes)
	if OS.get_environment("LISTA") == "1":
		var s := []
		for p in L: s.append(p.id + ":" + str(p.get("nombre", p.get("n", ""))))
		print("LISTA ", ",".join(s)); quit(); return
	Partida.ver = OS.get_environment("ID")
	change_scene_to_file("res://titan.tscn")
