extends SceneTree
# v361: por titán: vértices que mueven los dedos y orillas abiertas (huecos) de la malla cerca de la cintura
var n := 0; var ts := {}
func _init():
	for id in OS.get_environment("IDS").split(","): var t := Titan.new(); root.add_child(t); ts[id] = t
func _process(_d):
	n += 1
	if n == 1:
		for id in ts: ts[id].setup(id)
		return false
	for id in ts:
		var t: Titan = ts[id]; var mi: MeshInstance3D = t.skel.find_children("*", "MeshInstance3D", true, false)[0]; var a := mi.mesh.surface_get_arrays(0)
		var P: PackedVector3Array = a[0]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var nb := B.size() / P.size()
		var nom := []
		for b in mi.skin.get_bind_count(): nom.append(t.skel.get_bone_name(mi.skin.get_bind_bone(b)) if mi.skin.get_bind_bone(b) >= 0 else String(mi.skin.get_bind_name(b)))
		var ded := 0; var man := 0
		for v in P.size():
			var bw := 0.0; var bn := ""
			for q in nb:
				if W[v * nb + q] > bw: bw = W[v * nb + q]; bn = nom[B[v * nb + q]]
			if bn.contains("Hand"):
				if bn.ends_with("Hand"): man += 1
				else: ded += 1
		var ll := {}; var id_de := PackedInt32Array(); id_de.resize(P.size())
		for v in P.size():
			var k := Vector3i((P[v] * 20000.0).round()); if not ll.has(k): ll[k] = v
			id_de[v] = ll[k]
		var E := {}
		for f in I.size() / 3:
			for q in 3:
				var x := id_de[I[f * 3 + q]]; var y := id_de[I[f * 3 + (q + 1) % 3]]
				if x == y: continue
				var k := Vector2i(mini(x, y), maxi(x, y)); E[k] = E.get(k, 0) + 1
		var ady := {}
		for k in E:
			if E[k] == 1: ady.get_or_add(k.x, []).append(k.y); ady.get_or_add(k.y, []).append(k.x)
		var bb := mi.get_aabb(); var vis := {}; var L := []
		for v0 in ady:
			if vis.has(v0): continue
			var pila := [v0]; vis[v0] = 1; var bx := AABB(P[v0], Vector3.ZERO); var c := 0
			while pila.size():
				var v: int = pila.pop_back(); bx = bx.expand(P[v]); c += 1
				for w in ady[v]:
					if not vis.has(w): vis[w] = 1; pila.append(w)
			var y0 := (bx.position.y - bb.position.y) / bb.size.y; var y1 := (bx.end.y - bb.position.y) / bb.size.y
			if c > 5: L.append([c, "y%.2f-%.2f" % [y0, y1], "ancho %.2f" % (bx.size.x / bb.size.x), "z%.2f..%.2f" % [bx.position.z, bx.end.z]])
		var hy := (t.skel.get_bone_global_rest(t.hips).origin.y * (1.0 if true else 0.0))
		print("HUE ", id, " v", P.size(), " mano ", man, " dedos ", ded, " caderaY ", snappedf((t.skel.get_bone_global_rest(t.hips).origin.y - bb.position.y) / bb.size.y, .01), " ", L)
	return true
