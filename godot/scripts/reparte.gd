class_name Reparte
# v398: acomoda el escenario para que el celular dibuje solo lo que ve. La imagen no cambia.
# - lo repetido (árboles, orillas...) se parte en cuadros de terreno: los que quedan fuera de la cámara no se dibujan
# - las piezas sueltas con el mismo material se juntan por cuadro (Volcán traía 3,250 y cada una le costaba al procesador)
const C := 26.0
static func celda(p: Vector3) -> Vector2i: return Vector2i(floori((p.x + C * .5) / C), floori(p.z / C))
static func hace(ar: Arena) -> void:
	for g in ar.find_children("*", "MultiMeshInstance3D", true, false): _parte(g)
	_junta(ar)
static func _tris(me: Mesh) -> int:
	var t := 0
	if me is ArrayMesh:
		for i in me.get_surface_count(): t += maxi((me as ArrayMesh).surface_get_array_index_len(i), 0) / 3
	return t
static func _parte(g: MultiMeshInstance3D) -> void:
	var mm := g.multimesh
	if mm == null or mm.mesh == null or not g.visible or mm.use_colors or mm.use_custom_data or mm.instance_count < 4 or mm.visible_instance_count >= 0 or g.custom_aabb != AABB() or _tris(mm.mesh) * mm.instance_count < 8000: return
	var L := {}
	for i in mm.instance_count:
		var X := mm.get_instance_transform(i); var k := celda(X.origin)
		if not L.has(k): L[k] = []
		L[k].append(X)
	if L.size() < 2: return
	for k in L:
		var m2 := MultiMesh.new(); m2.transform_format = MultiMesh.TRANSFORM_3D; m2.mesh = mm.mesh; m2.instance_count = L[k].size()
		for i in L[k].size(): m2.set_instance_transform(i, L[k][i])
		var n := MultiMeshInstance3D.new(); n.multimesh = m2; n.material_override = g.material_override; n.cast_shadow = g.cast_shadow; n.layers = g.layers; n.extra_cull_margin = maxf(g.extra_cull_margin, .5); g.get_parent().add_child(n); n.transform = g.transform
	g.visible = false
static func _junta(ar: Arena) -> void:
	var CC := 14.0
	var F := {}; var K := {}; var opacos := {}
	for k in Arena._sh: if not (Arena._sh[k] as Shader).code.contains("ALPHA") and not (Arena._sh[k] as Shader).code.contains("blend_add"): opacos[Arena._sh[k]] = k
	for g in ar.find_children("*", "MeshInstance3D", true, false):
		if not (g.mesh is ArrayMesh) or not g.is_visible_in_tree() or g.material_override or g.get_child_count() > 0: continue
		var X: Transform3D = g.global_transform; var e := X.basis.get_scale(); var b: AABB = X * g.get_aabb(); var ce := b.get_center()
		if absf(e.x - e.y) > e.x * .01 or absf(e.x - e.z) > e.x * .01 or X.basis.determinant() <= 0.0 or b.size.x > C or b.size.z > C or _tris(g.mesh) > 1500: continue   # lo grande se queda suelto: así se descarta si no se ve
		if absf(ce.x) > Sim.L - 1.5 and absf(ce.x) < Sim.L + 3.5 and absf(ce.z) < Sim.GW + 1.5: continue   # porterías
		var me: ArrayMesh = g.mesh; var va := true
		for i in me.get_surface_count(): var m = g.get_active_material(i); va = va and m is ShaderMaterial and opacos.has(m.shader) and m.next_pass == null and me.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES
		if not va: continue
		for i in me.get_surface_count():
			var m: ShaderMaterial = g.get_active_material(i)
			if not K.has(m):
				var s := str(m.shader.get_rid())
				for u in m.shader.get_shader_uniform_list(): var q = m.get_shader_parameter(u.name); s += "|" + (str(q.get_rid()) if q is Resource else str(q))
				K[m] = s
			var k := "%s#%s#%d#%d" % [K[m], Vector2i(floori(ce.x / CC), floori(ce.z / CC)), g.cast_shadow, g.layers]
			if not F.has(k): F[k] = [m, g.cast_shadow, g.layers, []]
			F[k][3].append([me, i, X, g])
	var oc := {}
	for k in F:
		var L: Array = F[k][3]
		if L.size() < 2: continue
		var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var Q := PackedColorArray(); var I := PackedInt32Array()
		for q in L:
			var a: Array = (q[0] as ArrayMesh).surface_get_arrays(q[1]); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var k0 := V.size(); var X: Transform3D = q[2]
			V.append_array(X * v); N.append_array(Transform3D(X.basis.orthonormalized(), Vector3()) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			if a[Mesh.ARRAY_TEX_UV] != null: U.append_array(a[Mesh.ARRAY_TEX_UV])
			else: var z := PackedVector2Array(); z.resize(v.size()); U.append_array(z)
			if a[Mesh.ARRAY_COLOR] != null: Q.append_array(a[Mesh.ARRAY_COLOR])
			else: var z2 := PackedColorArray(); z2.resize(v.size()); z2.fill(Color.WHITE); Q.append_array(z2)
			if a[Mesh.ARRAY_INDEX] != null:
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for j in ix.size(): ix[j] += k0
				I.append_array(ix)
			else: for j in v.size(): I.append(k0 + j)
			if not oc.has(q[3]): oc[q[3]] = 0
			oc[q[3]] += 1
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = Q; A[Mesh.ARRAY_INDEX] = I
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); var n := MeshInstance3D.new(); n.mesh = am; n.material_override = F[k][0]; n.cast_shadow = F[k][1]; n.layers = F[k][2]; ar.add_child(n); n.global_transform = Transform3D()
	# una pieza con varias superficies solo se esconde si todas se juntaron; si no, las juntadas se apagan con un material invisible
	for g in oc:
		if oc[g] == g.mesh.get_surface_count(): g.visible = false
		else:
			for k in F:
				if F[k][3].size() < 2: continue
				for q in F[k][3]: if q[3] == g: g.set_surface_override_material(q[1], _nada())
static var _na: ShaderMaterial
static func _nada() -> ShaderMaterial:
	if _na == null: _na = ShaderMaterial.new(); _na.shader = Shader.new(); _na.shader.code = "shader_type spatial; render_mode unshaded, shadows_disabled; void vertex(){ POSITION = vec4(2.0, 2.0, 2.0, 1.0); } void fragment(){ discard; }"
	return _na
