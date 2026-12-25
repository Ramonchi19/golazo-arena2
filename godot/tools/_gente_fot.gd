extends SceneTree
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.set_process(false)
	s.cam.fov = 40; s.cam.position = Vector3(-6, 12, -10); s.cam.look_at(Vector3(4, 5, -27), Vector3.UP)
	for i in 8:
		for k in 5: s.gente.tick(1.0 / 30)
		await process_frame; await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/cmp/gf_%d.png" % i)
	print("OK")
	quit()
