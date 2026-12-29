extends SceneTree
# v384: pasa los lances del portero (tools/claude/caida/lanzada.py) a anims/portero/<titán>.res
func _init():
	var ent := OS.get_environment("ENTRADA"); DirAccess.make_dir_recursive_absolute("res://anims/portero")
	for f in DirAccess.get_files_at(ent):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ent + "/" + f)); var lib := AnimationLibrary.new()
		for cl in d:
			var c: Dictionary = d[cl]; var a := Animation.new(); a.length = (c.n - 1) / float(c.fps); a.step = 1.0 / float(c.fps)
			var tp := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, NodePath("Hips"))
			for i in int(c.n): a.position_track_insert_key(tp, i / float(c.fps), Vector3(c.x[i], c.h[i], c.z[i]))
			for b in c.q:
				var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, NodePath(b))
				for i in int(c.n): var q: Array = c.q[b][i]; a.rotation_track_insert_key(t, i / float(c.fps), Quaternion(q[0], q[1], q[2], q[3]).normalized())
			a.optimize(.002, .004, 3); var B := PackedVector3Array(); for v in c.bola: B.append(Vector3(v[0], v[1], v[2]))
			a.set_meta("bola", B); a.set_meta("mano", PackedFloat32Array(c.mano)); a.set_meta("tc", float(c.tc)); a.set_meta("caer", float(c.caer)); a.set_meta("piso", float(c.piso)); a.set_meta("tj", float(c.tj)); lib.add_animation(cl, a)
		ResourceSaver.save(lib, "res://anims/portero/%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS)
	print("listo"); quit()
