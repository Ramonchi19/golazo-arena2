extends SceneTree
# saca el barco de la Playa sin la isla de arena y lo guarda en arenas/extra/barco_flota.res
func _init():
	var sc: Node = load("res://arenas/playa.glb").instantiate()
	for mi in sc.find_children("*8bc1db7d*", "MeshInstance3D", true, false): print(ResourceSaver.save(sin_arena(mi.mesh), "res://arenas/extra/barco_flota.res", ResourceSaver.FLAG_COMPRESS)); break
	quit()
func sin_arena(me: Mesh) -> ArrayMesh:   # el barco venía sobre una isla: se quitan los triángulos color arena de abajo para que flote
	var A := me.surface_get_arrays(0); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var U: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]; var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var J := PackedInt32Array()
	var m0: BaseMaterial3D = me.surface_get_material(0); var img: Image = m0.albedo_texture.get_image(); if img.is_compressed(): img.decompress()
	var w := img.get_width(); var h := img.get_height()
	for i in range(0, I.size(), 3):
		var p := (V[I[i]] + V[I[i + 1]] + V[I[i + 2]]) / 3.0; var fuera := false
		if p.y < .30:
			var q := (U[I[i]] + U[I[i + 1]] + U[I[i + 2]]) / 3.0; var k := img.get_pixel(clampi(int(fposmod(q.x, 1.0) * w), 0, w - 1), clampi(int(fposmod(q.y, 1.0) * h), 0, h - 1))
			fuera = (k.v > .46 and k.r > k.b * 1.12 and k.r + k.g > .85) or k.g > k.r * 1.05
		if not fuera: J.append(I[i]); J.append(I[i + 1]); J.append(I[i + 2])
	# piezas sueltas chicas que quedaron abajo: fuera
	var id := {}; var pa: Array = []
	var raiz := func(q: int) -> int:
		while pa[q] != q: pa[q] = pa[pa[q]]; q = pa[q]
		return q
	var de := PackedInt32Array(); de.resize(V.size())
	for i in V.size():
		var ky := (V[i] * 2000.0).round()
		if not id.has(ky): id[ky] = pa.size(); pa.append(pa.size())
		de[i] = id[ky]
	for i in range(0, J.size(), 3):
		for j in [1, 2]: var x: int = raiz.call(de[J[i]]); var y: int = raiz.call(de[J[i + j]]); pa[x] = y
	var cu := {}; var hi := {}
	for i in range(0, J.size(), 3): var r: int = raiz.call(de[J[i]]); cu[r] = cu.get(r, 0) + 1; hi[r] = maxf(hi.get(r, 0.0), V[J[i]].y)
	var J2 := PackedInt32Array()
	for i in range(0, J.size(), 3):
		var r: int = raiz.call(de[J[i]]); if cu[r] < 90 and hi[r] < .34: continue
		J2.append(J[i]); J2.append(J[i + 1]); J2.append(J[i + 2])
	print("triangulos ", I.size() / 3, " -> ", J.size() / 3, " -> ", J2.size() / 3); J = J2
	A[Mesh.ARRAY_INDEX] = J; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); am.surface_set_material(0, m0); return am
