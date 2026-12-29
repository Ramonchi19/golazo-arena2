extends SceneTree
func _process(_d):
	for id in Titan.CHAR_H if OS.get_environment("IDS") == "" else OS.get_environment("IDS").split(","):
		var t := Titan.new(); root.add_child(t); t.setup(id); var s := t.skel
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			var sk: Skin = mi.skin; var mp := []
			for i in sk.get_bind_count(): mp.append(s.get_bone_name(sk.get_bind_bone(i)) if sk.get_bind_bone(i) >= 0 else String(sk.get_bind_name(i)))
			for su in mi.mesh.get_surface_count():
				var a: Array = mi.mesh.surface_get_arrays(su); var P: PackedVector3Array = a[0]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var nw := B.size() / P.size()
				var dom := func(v): 
					var b := 0
					for k in nw: if W[v*nw+k] > W[v*nw+b]: b = k
					return mp[B[v*nw+b]]
				var c := {}; var ys := []
				for j in range(0, I.size(), 3):
					var d := [dom.call(I[j]), dom.call(I[j+1]), dom.call(I[j+2])]
					for L in ["Left", "Right"]:
						if (L+"Leg") in d and not (L+"UpLeg") in d and d.any(func(x): return x in ["Hips", "Spine", "Spine01", "Spine02"] or x.begins_with("Tail") or x.begins_with("tail")):
							var q := " ".join(d); c[q] = c.get(q, 0) + 1
							for z in 3: if not d[z].ends_with("Leg"): ys.append(P[I[j+z]].snapped(Vector3.ONE*.01))
				if c.size(): print(id, " ", c, " ", ys.slice(0, 14))
	quit(); return true
