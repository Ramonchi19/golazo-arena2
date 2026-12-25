extends SceneTree
func _init():
	await process_frame
	for n in ["campo","bosque","pueblo","playa","desierto","tundra","mansion","volcan","leyendas"]:
		var sc: Node3D = load("res://arenas/%s.glb" % n).instantiate(); root.add_child(sc); await process_frame
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			var g: AABB = mi.global_transform * mi.get_aabb()
			if n == "volcan" and g.size.y < 1.0 and (g.size.x > 30 or g.size.z > 30):
				var mats := []
				for si in mi.mesh.get_surface_count():
					var m = mi.mesh.surface_get_material(si); mats.append((m.resource_name + ":" + str(m.albedo_color.to_html(false))) if m is BaseMaterial3D else "?")
				print(n, " ", mi.name, " pos=", g.position, " size=", g.size, " ", mats)
		sc.queue_free()
	quit()
