extends SceneTree
func _init():
	await process_frame
	var sc: Node3D = load("res://arenas/mansion.glb").instantiate(); root.add_child(sc); await process_frame
	var seen := {}
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var m = mi.mesh.surface_get_material(0)
		if m is BaseMaterial3D:
			var c: Color = m.albedo_color
			var k := c.to_html(false) + " tex=" + str(m.albedo_texture != null)
			if c.r > c.g * 1.6 and not seen.has(k): seen[k] = 1; print(mi.name, " ", k, " ", (mi.global_transform * mi.get_aabb()).get_center().snapped(Vector3(.1,.1,.1)))
	quit()
