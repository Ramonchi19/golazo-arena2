extends SceneTree
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); a.setup("campo")
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.size.x > 300:
			var m = mi.get_active_material(0)
			print(mi.name, " ", ab, " v=", mi.mesh.surface_get_array_len(0), " ", m.shader.code.substr(0, 120).replace("\n", " ") if m is ShaderMaterial else m, " col=", m.get_shader_parameter("col") if m is ShaderMaterial else "", " vc=", m.get_shader_parameter("use_vc") if m is ShaderMaterial else "")
	quit()
