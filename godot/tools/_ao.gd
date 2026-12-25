extends SceneTree
# oclusión por vértice (pliegues oscuros) para cada titán: voxeliza la malla en reposo y lanza rayos; guarda models/<id>_ao.bin
const RES := 72
const NDIR := 20
func _init():
	var ids: Array = []
	for f in DirAccess.get_files_at("res://models"):
		if f.ends_with(".glb"): ids.append(f.get_basename())
	if OS.get_environment("SOLO") != "": ids = [OS.get_environment("SOLO")]
	var dirs: Array[Vector3] = []
	for i in NDIR:   # esfera de Fibonacci
		var y := 1.0 - (i + .5) / NDIR * 2.0; var r := sqrt(1 - y * y); var a := i * 2.39996
		dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	for id in ids:
		var t0 := Time.get_ticks_msec()
		var sc: Node = load("res://models/%s.glb" % id).instantiate()
		var mis := sc.find_children("*", "MeshInstance3D", true, false)
		var out := PackedByteArray()
		var allP := []; var allN := []; var tris := []
		var lo := Vector3(1e9, 1e9, 1e9); var hi := -lo
		for mi in mis:
			var src: Mesh = mi.mesh
			for si in src.get_surface_count():
				var a := src.surface_get_arrays(si); var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				allP.append(P); allN.append(a[Mesh.ARRAY_NORMAL]); tris.append(a[Mesh.ARRAY_INDEX])
				for p in P: lo = lo.min(p); hi = hi.max(p)
		var vs: float = (hi - lo)[(hi - lo).max_axis_index()] / RES
		var dim := Vector3i(((hi - lo) / vs).ceil()) + Vector3i(3, 3, 3)
		var grid := PackedByteArray(); grid.resize(dim.x * dim.y * dim.z)
		var org := lo - Vector3.ONE * vs
		for s in allP.size():
			var P: PackedVector3Array = allP[s]; var I = tris[s]
			if I == null or (I as PackedInt32Array).size() == 0:
				I = PackedInt32Array(range(P.size()))
			for k in range(0, I.size(), 3):
				var A: Vector3 = P[I[k]]; var B: Vector3 = P[I[k + 1]]; var C: Vector3 = P[I[k + 2]]
				var n := int(ceil(maxf(A.distance_to(B), maxf(B.distance_to(C), C.distance_to(A))) / vs * 1.5)) + 1
				for u in n + 1:
					for v in n + 1 - u:
						var q := A + (B - A) * (float(u) / n) + (C - A) * (float(v) / n)
						var g := Vector3i(((q - org) / vs).floor())
						grid[g.x + dim.x * (g.y + dim.y * g.z)] = 1
		for s in allP.size():
			var P: PackedVector3Array = allP[s]; var N: PackedVector3Array = allN[s]
			var ao := PackedByteArray(); ao.resize(P.size())
			for k in P.size():
				var nrm := N[k].normalized(); var occ := 0.0; var tot := 0.0
				for d in dirs:
					var c := d.dot(nrm)
					if c <= .05: continue
					tot += c; var hit := false
					var p := P[k] + nrm * vs * 1.6
					for st in 14:
						p += d * vs
						var g := Vector3i(((p - org) / vs).floor())
						if g.x < 0 or g.y < 0 or g.z < 0 or g.x >= dim.x or g.y >= dim.y or g.z >= dim.z: break
						if grid[g.x + dim.x * (g.y + dim.y * g.z)]: hit = true; break
					if hit: occ += c
				ao[k] = int(clampf(1.0 - occ / maxf(tot, .001), 0, 1) * 255)
			out.append_array(ao)
		var f := FileAccess.open("res://models/%s_ao.bin" % id, FileAccess.WRITE); f.store_buffer(out); f.close()
		var avg := 0.0
		for b in out: avg += b
		print("AO ", id, " vertices ", out.size(), " media ", avg / maxf(1, out.size()) / 255.0, " ", Time.get_ticks_msec() - t0, " ms")
		sc.free()
	quit()
