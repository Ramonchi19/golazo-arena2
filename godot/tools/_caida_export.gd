extends SceneTree
# v348: exporta esqueleto + malla de cada titán para calcular las caídas fuera (tools/claude/caida/caida.py)
var hecho := false
func _process(_d: float) -> bool:
	if hecho: return true
	hecho = true
	var sal := OS.get_environment("SALIDA"); var ids := []
	for g in Titan.GRPS: ids.append_array(Titan.GRPS[g])
	ids.append_array(["coletazo", "gato", "gigante", "pausa"])
	if OS.get_environment("SOLO") != "": ids = Array(OS.get_environment("SOLO").split(","))
	for id in ids:
		if not ResourceLoader.exists("res://models/%s.glb" % id): print("falta ", id); continue
		var t := Titan.new(); root.add_child(t); t.setup(id)
		var s := t.skel; var d := {"id": id, "grupo": Titan.group_of(id), "esc": t.model.scale.x, "y0": t.model.position.y, "huesos": [], "clips": {}}
		for i in s.get_bone_count():
			var r := s.get_bone_rest(i); var q := r.basis.get_rotation_quaternion(); var sc := r.basis.get_scale()
			d.huesos.append([s.get_bone_name(i), s.get_bone_parent(i), [q.w, q.x, q.y, q.z], [r.origin.x, r.origin.y, r.origin.z], [sc.x, sc.y, sc.z]])
		var P := []; var B := []; var W := []
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			var sk: Skin = mi.skin; var mapa := []
			for b in sk.get_bind_count():
				var bi := sk.get_bind_bone(b)
				mapa.append(bi if bi >= 0 else s.find_bone(sk.get_bind_name(b)))
			var bp := []
			for b in sk.get_bind_count(): bp.append(sk.get_bind_pose(b))
			for si in mi.mesh.get_surface_count():
				var a: Array = mi.mesh.surface_get_arrays(si); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var bb = a[Mesh.ARRAY_BONES]; var ww = a[Mesh.ARRAY_WEIGHTS]
				var nb: int = bb.size() / V.size(); var paso := maxi(1, V.size() / 2500)
				for k in range(0, V.size(), paso):
					# cada vértice se guarda en el espacio local de su hueso principal
					var mj := 0
					for j in nb:
						if ww[k * nb + j] > ww[k * nb + mj]: mj = j
					var b0: int = bb[k * nb + mj]; var L: Vector3 = bp[b0] * V[k]
					P.append([L.x, L.y, L.z]); B.append(mapa[b0])
		d["pts"] = P; d["pb"] = B
		for cl in ["getup_front", "sprint", "idle", "tackle2", "hitp_atras"]:
			if not t.has_anim(cl): continue
			var an := t.ap.get_animation(cl); var fr := []; var n := int(an.length * 30) + 1
			t.ap.play(cl)
			for f in n:
				t.ap.seek(minf(f / 30.0, an.length - .001), true)
				var fila := []
				for i in s.get_bone_count(): var q := s.get_bone_pose_rotation(i); fila.append([q.w, q.x, q.y, q.z])
				fr.append([s.get_bone_pose_position(t.hips).y * t.hips_rest.y / 100.0, fila])
			d.clips[cl] = fr
		var F := FileAccess.open("%s/%s.json" % [sal, id], FileAccess.WRITE); F.store_string(JSON.stringify(d)); F.close(); print(id, " ", P.size(), " esc ", t.model.scale.x)
		t.queue_free()
	return true
