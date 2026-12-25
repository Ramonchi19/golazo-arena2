extends SceneTree
# dispara el balón a la red y saca capturas en los cuadros CAP
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.set_process(false); var sim = s.sim
	for k in 30: sim.update(1.0 / 60); sim.T += 1.0 / 60; s._sync(1.0 / 60)
	for q in sim.players: q.frozen = 99.0; q.x = clampf(q.x, -20, 20)
	var b = sim.ball; if b.owner: sim.loseBall(b.owner, 0, 0)
	b.gk = null; b.owner = null; b.x = Sim.L - 3; b.y = 1.2; b.z = float(OS.get_environment("BZ")) if OS.get_environment("BZ") != "" else 1.0; b.vx = 30.0; b.vy = 1.0; b.vz = 0.0
	var caps := Array(OS.get_environment("CAP").split(",")).map(func(v): return int(v))
	for f in caps.max() + 1:
		sim.update(1.0 / 60); sim.T += 1.0 / 60; s._sync(1.0 / 60); s.nets.step(1.0 / 60)
		if f in caps:
			s.cam.position = Vector3(Sim.L - 6, 3.2, 7.5); s.cam.look_at(Vector3(Sim.L + 1, 1.3, 0), Vector3.UP)
			await process_frame; await process_frame
			if DisplayServer.get_name() != "headless": root.get_viewport().get_texture().get_image().save_png("/tmp/net_%d.png" % f)
	quit()
