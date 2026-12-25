extends SceneTree
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); a.setup("campo")
	var nc := 0; var nb := 0
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb(); var c := ab.get_center()
		if Vector2(c.x, c.z).length() > 140 and c.y > 50: nc += 1; if nc < 4: print("NUBE ", mi.get_path(), " ", ab, " parent ", mi.get_parent().name)
		elif c.y > 18 and ab.size.length() < 3: nb += 1; print("PAJARO? ", mi.get_path(), " ", ab, " v=", mi.mesh.surface_get_array_len(0))
	print("nubes ", nc, " pajaros ", nb)
	for s in a.find_children("*", "Sprite3D", true, false): print("SPRITE ", s.get_path())
	quit()
