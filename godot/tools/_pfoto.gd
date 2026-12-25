extends SceneTree
# foto del partido con la cámara normal: ARENA=pueblo OUT=/tmp/x.png ESPERA=frames
func _init():
	change_scene_to_file("res://partido.tscn")
	var n := int(OS.get_environment("ESPERA")) if OS.get_environment("ESPERA") != "" else 150
	for i in n: await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT")); quit()
