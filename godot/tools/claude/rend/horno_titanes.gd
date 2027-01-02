extends SceneTree
# v398: escoge, con los mismos puntos del modelo, una malla de entre 7 y 16 mil triángulos para el partido
func _init():
	for f in DirAccess.get_files_at("res://models"):
		if not f.ends_with(".glb"): continue
		var c := f.get_basename(); var m: Node = load("res://models/" + f).instantiate(); var sk: Skeleton3D = m.find_child("Skeleton3D", true, false)
		if sk == null: continue
		var mi: MeshInstance3D = sk.find_children("*", "MeshInstance3D", true, false)[0]; Titan._meshes.clear(); Titan.LIGERO = false
		var am := Titan.rest_mesh(c, mi.mesh, mi.skin, sk); var a := am.surface_get_arrays(0); var b := []; b.resize(Mesh.ARRAY_MAX)
		for t in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]: b[t] = a[t]
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b); im.generate_lods(60, 25, []); var n0: int = a[Mesh.ARRAY_INDEX].size() / 3; var ix := PackedInt32Array(); var e := 0.0
		for i in im.get_surface_lod_count(0):
			var e2 := im.get_surface_lod_size(0, i)
			if e < .03 and ix.size() > 0 and e2 > .0095: break   # de aquí en adelante ya se notan puntitos en la playera
			ix = im.get_surface_lod_indices(0, i); e = e2
			if ix.size() / 3 <= 9000: break
		print("TT ", c, " ", n0, " -> ", ix.size() / 3, " error ", snappedf(e, .0001), " alto ", snappedf(mi.get_aabb().size.y, .01), " sup ", am.get_surface_count())
		if e < .03 and ix.size() > 0 and ix.size() / 3 < n0: var o := FileAccess.open("res://models/%s_lig.bin" % c, FileAccess.WRITE); o.store_buffer(ix.to_byte_array()); o.close()
	quit()
