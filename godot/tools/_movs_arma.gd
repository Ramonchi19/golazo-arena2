extends SceneTree
# v356: pasa los movimientos (tools/claude/caida/movs.py) a anims/movs/<titán>.res
func _init():
	var ent := OS.get_environment("ENTRADA"); DirAccess.make_dir_recursive_absolute("res://anims/movs")
	for f in DirAccess.get_files_at(ent):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ent + "/" + f)); var lib := AnimationLibrary.new()
		for cl in d:
			var c: Dictionary = d[cl]; var a := Animation.new(); a.length = (c.n - 1) / float(c.fps); a.step = 1.0 / float(c.fps)
			var tp := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, NodePath("Hips"))
			for i in int(c.n): a.position_track_insert_key(tp, i / float(c.fps), Vector3(c.x[i], c.h[i], c.z[i]))
			for b in c.q:
				var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, NodePath(b))
				for i in int(c.n): var q: Array = c.q[b][i]; a.rotation_track_insert_key(t, i / float(c.fps), Quaternion(q[0], q[1], q[2], q[3]).normalized())
			if c.has("v"): a.set_meta("v", float(c.v)); a.loop_mode = Animation.LOOP_LINEAR   # v358: trote y carrera propios
			a.optimize(.002, .004, 3); lib.add_animation(cl, a)
		ResourceSaver.save(lib, "res://anims/movs/%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS)
	print("listo"); quit()
