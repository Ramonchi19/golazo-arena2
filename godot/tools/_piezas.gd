extends SceneTree
# lámina de piezas de un modelo de arena: ARENA=playa NOMBRES=a,b OUT=
func _init():
	var sc: Node3D = load("res://arenas/%s.glb" % OS.get_environment("ARENA")).instantiate(); var r := Node3D.new(); root.add_child(r); root.add_child(sc); sc.visible = false
	await process_frame
	var x := 0.0; var y := 0.0; var k := 0
	for n in OS.get_environment("NOMBRES").split(","):
		for mi in sc.find_children("*" + n + "*", "MeshInstance3D", true, false):
			var c := MeshInstance3D.new(); c.mesh = mi.mesh; c.position = Vector3(k % 6 * 1.35, -(k / 6) * 1.5, 0); c.rotation = Vector3(.35, .5, 0) if OS.get_environment("ARRIBA") == "" else Vector3(1.2, 0, 0); r.add_child(c); k += 1; print(k, " ", n, " ", mi.mesh.get_aabb(), " ", mi.global_transform.basis.get_euler(), mi.global_position); break
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.9; cam.position = Vector3(3.4, -1.1, 10); root.add_child(cam); cam.make_current()
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.8, -.5, 0); root.add_child(l); var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color(.4, .42, .5); we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color.WHITE; we.environment.ambient_light_energy = .5; root.add_child(we)
	for i in 5: await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT")); quit()
