extends SceneTree
# el portero con el balón en las manos, visto de frente (CAP=cuadros, SIDE=x de cámara)
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.set_process(false); var sim = s.sim
	for k in 30: sim.update(1.0 / 60); sim.T += 1.0 / 60; s._sync(1.0 / 60)
	for q in sim.players:
		if not q.gk: q.frozen = 99.0
	var g = sim.keeperOf(1); var b = sim.ball
	if b.owner: sim.loseBall(b.owner, 0, 0)
	b.x = g.x; b.z = g.z; b.y = 1.0; b.vx = 0.0; b.vy = 0.0; b.vz = 0.0; sim.catchBall(g)
	var caps := Array(OS.get_environment("CAP").split(",")).map(func(v): return int(v))
	for f in caps.max() + 1:
		sim.update(1.0 / 60); sim.T += 1.0 / 60; s._sync(1.0 / 60)
		if f in caps:
			var fw := Vector3(sin(g.face), 0, cos(g.face)); var rt := Vector3(fw.z, 0, -fw.x)
			s.cam.position = Vector3(g.x, 1.7, g.z) + fw * (-5.0 if OS.get_environment("BACK") != "" else 7.0) + rt * float(OS.get_environment("SIDE") if OS.get_environment("SIDE") != "" else "0"); s.cam.look_at(Vector3(g.x, 1.3, g.z), Vector3.UP)
			await process_frame; await process_frame
			root.get_viewport().get_texture().get_image().save_png("/tmp/gk_%d.png" % f)
	quit()
