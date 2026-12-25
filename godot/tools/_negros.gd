extends SceneTree
func _init():
	await process_frame
	var sc: Node3D = load("res://arenas/mansion.glb").instantiate(); root.add_child(sc); await process_frame
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var g: AABB = mi.global_transform * mi.get_aabb()
		var d := [g.size.x, g.size.y, g.size.z]; d.sort()
		if d[0] < 2.0 and d[1] > 2.0 and d[2] > 3.5 and d[2] < 25 and g.get_center().y > 3 and absf(g.get_center().x) > 30 and (g.size.y > 2.0):
			var m = mi.mesh.surface_get_material(0)
			var info: String = (m.albedo_color.to_html(false) + " tex=" + str(m.albedo_texture != null)) if m is BaseMaterial3D else str(m)
			print(mi.name, " ", info, " c=", g.get_center().snapped(Vector3(.1,.1,.1)), " s=", g.size.snapped(Vector3(.1,.1,.1)))
	quit()
