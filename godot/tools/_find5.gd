extends SceneTree
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); a.setup("campo", true)
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.size.x > 400 and ab.size.y < 1:
			var m = mi.get_active_material(0)
			print(mi.name, " ", m, " ", m.shader.code.substr(0, 300) if m is ShaderMaterial else "", " ovr=", mi.get_surface_override_material(0), " mesh_mat=", mi.mesh.surface_get_material(0))
	quit()
