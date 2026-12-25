extends SceneTree
func _init():
	await process_frame
	var sc: Node3D = load("res://arenas/mansion.glb").instantiate(); root.add_child(sc); await process_frame
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var g: AABB = mi.global_transform * mi.get_aabb(); var c := g.get_center()
		if g.size.y < 20 or absf(c.x) < 30: continue
		var d := [g.size.x, g.size.y, g.size.z]; d.sort()
		pass
		var m = mi.mesh.surface_get_material(0)
		var v := -1.0
		if m is BaseMaterial3D:
			v = m.albedo_color.v
			if m.albedo_texture: var im: Image = m.albedo_texture.get_image(); if im: im = im.duplicate(); im.decompress(); im.resize(4, 4); v = im.get_pixel(1, 1).v * v
		if true: print(mi.name, " v=", snappedf(v, .01), " c=", c.snapped(Vector3(.1,.1,.1)), " s=", g.size.snapped(Vector3(.1,.1,.1)), " surf=", mi.mesh.get_surface_count())
	quit()
