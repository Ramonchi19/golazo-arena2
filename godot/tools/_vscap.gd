extends SceneTree
func _init():
	var s = load("res://vs.tscn").instantiate(); root.add_child(s)
	for k in int(OS.get_environment("FR")): await process_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
