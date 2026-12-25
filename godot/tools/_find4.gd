extends SceneTree
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); a.setup("campo", true)
	for P in [Vector3(0, 0.0, 18.5), Vector3(0, 0.6, 18.0), Vector3(0, 0.0, 19.5)]:
		print("== punto ", P)
		for mi in a.find_children("*", "MeshInstance3D", true, false):
			if not mi.visible: continue
			var ab: AABB = (mi.global_transform * mi.get_aabb()).grow(.15)
			if ab.has_point(P) and ab.size.x < 300:
				var m = mi.get_active_material(0)
				print(mi.name, " ", mi.global_transform * mi.get_aabb(), " ", (m.shader.code.substr(40, 100).replace("\n", " ") if m is ShaderMaterial else str(m)), " col=", m.get_shader_parameter("col") if m is ShaderMaterial else "")
	quit()
