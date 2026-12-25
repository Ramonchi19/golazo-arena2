extends SceneTree
func _init():
	await process_frame
	var sc: Node3D = load("res://arenas/mansion.glb").instantiate(); root.add_child(sc); await process_frame
	var ab := AABB(); var first := true
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var g: AABB = mi.global_transform * mi.get_aabb(); var c := g.get_center()
		if c.x > 34.0 and absf(c.z) < 13.0 and g.size.x < 60:
			if first: ab = g; first = false
			else: ab = ab.merge(g)
	print("CASA ", ab.position.snapped(Vector3(.1,.1,.1)), " end ", ab.end.snapped(Vector3(.1,.1,.1)))
	# plataforma: islas
	var g2: Node3D = load("res://arenas/extra/mansion/pieza_2.glb").instantiate(); root.add_child(g2); await process_frame
	var m: Mesh = g2.find_children("*", "MeshInstance3D", true, false)[0].mesh
	var arr := m.surface_get_arrays(0); var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var par := PackedInt32Array(); par.resize(V.size())
	for i in V.size(): par[i] = i
	var key := {}
	for i in V.size():
		var k := V[i].snapped(Vector3(.0005, .0005, .0005))
		if key.has(k): par[i] = key[k]
		else: key[k] = i
	var find := func(x): 
		return x
	# union por triángulos
	var p := par
	for t in range(0, I.size(), 3):
		var a := _f(p, I[t]); var b := _f(p, I[t + 1]); var c := _f(p, I[t + 2])
		p[b] = a; p[c] = a
		p[_f(p, I[t + 1])] = a; p[_f(p, I[t + 2])] = a
	var islas := {}
	for t in range(0, I.size(), 3):
		var r := _f(p, I[t])
		if not islas.has(r): islas[r] = AABB(V[I[t]], Vector3.ZERO)
		for k in 3: islas[r] = islas[r].expand(V[I[t + k]])
	print("islas ", islas.size(), " verts ", V.size(), " tris ", I.size() / 3, " surfaces ", m.get_surface_count())
	var lst := islas.values(); lst.sort_custom(func(a, b): return a.get_volume() > b.get_volume())
	for i in mini(40, lst.size()): print("I ", lst[i].get_center().snapped(Vector3(.001,.001,.001)), " s=", lst[i].size.snapped(Vector3(.001,.001,.001)))
	quit()
func _f(p: PackedInt32Array, x: int) -> int:
	while p[x] != x:
		p[x] = p[p[x]]; x = p[x]
	return x
