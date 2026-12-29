extends SceneTree
# v363: triángulos visibles de la arena por malla. ARENA
func _init():
	await process_frame
	var a := Arena.new(); root.add_child(a); var t0 := Time.get_ticks_msec(); a.setup(OS.get_environment("ARENA"), true); print("ARMAR ms ", Time.get_ticks_msec() - t0); var L := []; var tot := 0
	for m in a.find_children("*", "GeometryInstance3D", true, false):
		if not m.is_visible_in_tree(): continue
		var me: Mesh = m.mesh if m is MeshInstance3D else (m.multimesh.mesh if m is MultiMeshInstance3D else null); if me == null: continue
		var n := 0
		for i in me.get_surface_count(): var ar := me.surface_get_arrays(i); n += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] != null else ar[Mesh.ARRAY_VERTEX].size()) / 3
		if m is MultiMeshInstance3D: n *= m.multimesh.instance_count
		tot += n; var g: AABB = m.global_transform * m.get_aabb(); L.append([n, m.name, m.cast_shadow, g.get_center().round(), g.size.round()])
	L.sort_custom(func(x, y): return x[0] > y[0]); print("TOTAL ", tot, " mallas ", L.size())
	for k in 14: print("P ", L[k])
	var ge = JSON.parse_string(FileAccess.get_file_as_string("res://arenas/gente/gente.json")); for s in ge.species: print("G ", s.name, " ", s.nt)
	quit()
