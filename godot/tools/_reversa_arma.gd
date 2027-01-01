extends SceneTree
# v391: agrega 'reversa' y 'reversat' (tools/claude/caida/reversa.py) a anims/movs/<titán>.res sin tocar los demás clips. ENTRADA=carpeta
func _init():
	var ent := OS.get_environment("ENTRADA"); var k := 0
	for f in DirAccess.get_files_at(ent):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ent + "/" + f)); var ru := "res://anims/movs/%s.res" % f.get_basename()
		if not d.has("reversa") or not ResourceLoader.exists(ru): continue
		var lib: AnimationLibrary = load(ru)
		for cl in ["reversa", "reversat"]:
			var c: Dictionary = d[cl]; var a := Animation.new(); a.length = (c.n - 1) / float(c.fps); a.step = 1.0 / float(c.fps)
			var tp := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, NodePath("Hips"))
			for i in int(c.n): a.position_track_insert_key(tp, i / float(c.fps), Vector3(c.x[i], c.h[i], c.z[i]))
			for b in c.q:
				var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, NodePath(b))
				for i in int(c.n): var q: Array = c.q[b][i]; a.rotation_track_insert_key(t, i / float(c.fps), Quaternion(q[0], q[1], q[2], q[3]).normalized())
			a.set_meta("v", float(c.v)); a.loop_mode = Animation.LOOP_LINEAR; a.optimize(.002, .004, 3)
			if lib.has_animation(cl): lib.remove_animation(cl)
			lib.add_animation(cl, a)
		ResourceSaver.save(lib, ru, ResourceSaver.FLAG_COMPRESS); k += 1
	print("listo ", k); quit()
