extends SceneTree
func _init():
	await process_frame
	var sc: Node3D = load("res://arenas/mansion.glb").instantiate(); root.add_child(sc); await process_frame
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var g: AABB = mi.global_transform * mi.get_aabb(); var c := g.get_center()
		if c.distance_to(Vector3(48.0, 16.0, -26.1)) < 7.0: print(mi.name, " c=", c.snapped(Vector3(.1,.1,.1)), " s=", g.size.snapped(Vector3(.1,.1,.1)))
	quit()
