extends SceneTree
# hornea las mallas ligeras del publico: por especie, 2 niveles de indices (sin vertices repetidos de mas)
func _init():
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arenas/gente/gente.json")); var D := {}
	for s in m.species:
		var b := FileAccess.get_file_as_bytes("res://arenas/gente/%s.vat" % s.name); var nv: int = s.nv; var nt: int = s.nt; var o: Array = s.off
		var P0 := b.slice(o[2], o[3]).to_float32_array(); var UVf := b.slice(o[3], o[4]).to_float32_array(); var IDX := b.slice(o[4], o[5]).to_int32_array()
		var V := PackedVector3Array(); var U := PackedVector2Array(); var N := PackedVector3Array()
		for i in nv: V.append(Vector3(P0[i*3], P0[i*3+1], P0[i*3+2])); U.append(Vector2(UVf[i*2], UVf[i*2+1])); N.append(Vector3.ZERO)
		for t in nt:
			var n := (V[IDX[t*3+1]] - V[IDX[t*3]]).cross(V[IDX[t*3+2]] - V[IDX[t*3]])
			for k in 3: N[IDX[t*3+k]] += n
		for i in nv: N[i] = N[i].normalized()
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[0] = V; arr[1] = N; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_INDEX] = IDX
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr); im.generate_lods(60, 60, [])
		D[s.name] = [Array(im.get_surface_lod_indices(0, 1)), Array(im.get_surface_lod_indices(0, 2))]
	var f := FileAccess.open("res://arenas/gente/ligeros.json", FileAccess.WRITE); f.store_string(JSON.stringify(D)); f.close(); quit()
