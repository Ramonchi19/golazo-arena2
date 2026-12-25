extends SceneTree
# lanza un poder (PW) y saca capturas en los cuadros CAP (ej. "10,30,60")
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.set_process(false); var sim = s.sim
	for k in 90: sim.update(1.0 / 60); sim.T += 1.0 / 60; s._sync(1.0 / 60)
	var pw := OS.get_environment("PW"); var team := int(OS.get_environment("TEAM")) if OS.get_environment("TEAM") != "" else 0
	var tgt = null
	for q in sim.players:
		if q.team != team and not q.gk: tgt = q; break
	if tgt: tgt.frozen = 0.0
	var x: float = tgt.x if tgt else 0.0; var z: float = tgt.z if tgt else 0.0
	if OS.get_environment("X") != "": x = float(OS.get_environment("X")); z = float(OS.get_environment("Z"))
	sim.castSpell(pw, team, x, z)
	var caps := Array(OS.get_environment("CAP").split(",")).map(func(v): return int(v))
	var far := float(OS.get_environment("FAR")) if OS.get_environment("FAR") != "" else 1.0
	for f in caps.max() + 1:
		sim.update(1.0 / 60); sim.T += 1.0 / 60; s._sync(1.0 / 60); s.mfx.tick(1.0 / 60, sim, sim.T, s.titans); s.pv.tick(1.0 / 60)
		if f in caps:
			s.cam.position = Vector3(x - 10 * far, 11 * far, z + 3 * far); s.cam.look_at(Vector3(x, 1.5, z), Vector3.UP)
			await process_frame; await process_frame
			if DisplayServer.get_name() != "headless": root.get_viewport().get_texture().get_image().save_png("/tmp/pw_%s_%d.png" % [pw, f])
	quit()
