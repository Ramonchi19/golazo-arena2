extends SceneTree
# foto de una pantalla: ESC=res://x.tscn OUT=/tmp/x.png [ESPERA=frames]
func _init():
	change_scene_to_file(OS.get_environment("ESC"))
	var n := int(OS.get_environment("ESPERA")) if OS.get_environment("ESPERA") != "" else 90
	for i in n: await process_frame
	var im := root.get_texture().get_image(); im.save_png(OS.get_environment("OUT")); quit()
