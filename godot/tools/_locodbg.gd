extends SceneTree
func _init():
	change_scene_to_file("res://partido.tscn")
	for i in int(OS.get_environment("N")): await process_frame
	var mv = current_scene
	print("LOCO ", Loco.D, " marcador ", mv.sim.score, " quietos% ", 100.0 * Loco.D.quietos / maxf(1, Loco.D.campo)); quit()
