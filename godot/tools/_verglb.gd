extends SceneTree
func _init():
	var r := Node3D.new(); root.add_child(r)
	var g: Node3D = load(OS.get_environment("GLB")).instantiate(); r.add_child(g)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.85,0.85,0.88); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.6; we.environment = e; r.add_child(we)
	var sun := DirectionalLight3D.new(); r.add_child(sun); sun.rotation_degrees = Vector3(-50, 30, 0)
	var cam := Camera3D.new(); r.add_child(cam); cam.fov = 35
	var v := OS.get_environment("VISTA")
	cam.look_at_from_position(Vector3(1.0, 1.0, 1.7), Vector3(0, 0.38, 0))
	for i in 20: await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT")); quit()
