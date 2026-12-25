extends SceneTree
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); a.setup(OS.get_environment("ARENA") if OS.get_environment("ARENA") != "" else "campo", true)
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.size.y > .3 and ab.position.y < 1 and ab.end.z > 16.3 and ab.position.z < 19.5 and ab.size.x > 5 and ab.size.x < 120:
			var m = mi.get_active_material(0)
			var t = m.get_shader_parameter("tex") if m is ShaderMaterial else null
			print(mi.name, " ", ab, " col=", m.get_shader_parameter("col") if m is ShaderMaterial else "", " tex=", t.resource_path if t else "", " ", t.get_size() if t else "")
			print("   ", m.shader.code.substr(40, 90).replace("\n", " ") if m is ShaderMaterial else m, " vc=", m.get_shader_parameter("use_vc") if m is ShaderMaterial else "")
	quit()
