extends SceneTree
func _init():
	await process_frame
	var cam := Camera3D.new(); root.add_child(cam); cam.position = Vector3(0, 1.4, 7.4); cam.fov = 26
	var f := Aspectos._particulas(OS.get_environment("T"), 1.0, 2.8); root.add_child(f); f.position = Vector3(0, 1.4, 0)
	for k in 30: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/pt.png"); quit()
