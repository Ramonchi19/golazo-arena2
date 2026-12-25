extends SceneTree
func _init():
	await process_frame
	var sc: Node3D = load("res://arenas/mansion.glb").instantiate(); root.add_child(sc); await process_frame
	var n := 0
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var g: AABB = mi.global_transform * mi.get_aabb(); var c := g.get_center()
		if absf(c.z) > 17 and absf(c.z) < 40 and absf(c.x) < 30 and g.size.y < 8:
			n += 1
			if n < 40: print(mi.name, " c=", c.snapped(Vector3(.1,.1,.1)), " s=", g.size.snapped(Vector3(.1,.1,.1)))
	print("total ", n)
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://arenas/mansion.json"))
	print(d.keys())
	quit()
