extends SceneTree
func _init():
	await process_frame
	var sc: Node3D = load("res://arenas/mansion.glb").instantiate(); root.add_child(sc); await process_frame
	var n := 0
	for sp in sc.find_children("*", "Sprite3D", true, false): n += 1; if n < 6: print("SPR ", sp.name, " ", sp.global_position.snapped(Vector3(.1,.1,.1)), " ", sp.scale)
	print("sprites ", n)
	var cas := 0
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var g: AABB = mi.global_transform * mi.get_aabb(); var c := g.get_center()
		if Vector2(c.x, c.z).length() > 45 and Vector2(c.x, c.z).length() < 95 and g.size.x < 40: cas += 1
	print("piezas afuera ", cas)
	quit()
