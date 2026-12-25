extends SceneTree
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); a.setup(OS.get_environment("ARENA"), false)
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb(); var c := ab.get_center()
		if ab.size.x > 60 or Vector2(c.x, c.z).length() > 70:
			var m = mi.get_active_material(0)
			print(mi.name, " ", ab, " v=", mi.mesh.surface_get_array_len(0), " ", (m.shader.code.substr(0, 60).replace("\n", " ") if m is ShaderMaterial else str(m)), " col=", m.get_shader_parameter("col") if m is ShaderMaterial else "", " tex=", m.get_shader_parameter("tex") != null if m is ShaderMaterial else "")
	quit()
