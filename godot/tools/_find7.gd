extends SceneTree
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); a.setup(OS.get_environment("ARENA"), false)
	var best := []
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.end.y > 14 and ab.size.x < 150: best.append([ab.end.y, str(mi.name), ab])
	best.sort(); best.reverse()
	for b in best.slice(0, 12): print("ALTO ", b)
	quit()
