extends SceneTree
func _init():
	var s = load("res://pase.tscn").instantiate(); root.add_child(s)
	for k in 60: await process_frame
	s.track.position.x = s.x_min if OS.get_environment("X") == "min" else float(OS.get_environment("X")); s.vel = 0; s.vel = 0
	for k in 10: await process_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
