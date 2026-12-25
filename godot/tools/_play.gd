extends SceneTree
# corre el partido N cuadros (bots en los dos equipos si BOTS=1) y saca capturas
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	if OS.get_environment("BOTS") != "": s.sim.AI0 = true
	var adv := int(OS.get_environment("ADV")) if OS.get_environment("ADV") != "" else 0
	var after := -1
	for k in adv:
		var sc0 = s.sim.score.duplicate()
		s.sim.update(1.0 / 60); s.sim.T += 1.0 / 60
		s._sync(1.0 / 60); s._camera(1.0 / 60)
		if OS.get_environment("GOAL") != "" and after < 0 and s.sim.score != sc0: after = int(OS.get_environment("GOAL"))
		if OS.get_environment("DIVE") != "" and after < 0:
			for q in s.sim.players:
				if q.gk and (q.dive > 0 or q.prepT > 0 or q.highT > 0): after = int(OS.get_environment("DIVE")); s.set_meta("gk", q)
		if OS.get_environment("HOLD") != "" and after < 0 and s.sim.ball.gk: after = int(OS.get_environment("HOLD")); s.set_meta("gk", s.sim.ball.gk)
		if after > 0:
			after -= 1
			if after == 0: break
	if OS.get_environment("ARC") != "":
		var uu = s.sim.user; s.sim.ball.x = uu.x + sin(uu.face) * .45; s.sim.ball.z = uu.z + cos(uu.face) * .45; s.sim.ball.vx = 0.0; s.sim.ball.vz = 0.0; s.sim.ball.y = .4
		s.sim.take(uu, true); s.sim.energy[0] = 10.0; s.sim.simBtnDown(0, "a")
		for q in s.sim.players:
			if q.team == 1: q.frozen = 9.0
		for k in int(OS.get_environment("ARC")):
			s.sim.update(1.0 / 60); s.sim.T += 1.0 / 60; s._sync(1.0 / 60); s._camera(1.0 / 60); s.mfx.arc_draw(s.sim, 1.0 / 60); s.mfx.tick(1.0 / 60, s.sim, s.sim.T, s.titans)
		s.set_process(false)
	if s.has_meta("gk"):
		var q = s.get_meta("gk"); s.set_process(false)
		if OS.get_environment("BALLCAM") != "":
			var bb = s.sim.ball; s.cam.position = Vector3(bb.x - 3.5, bb.y + 1.6, bb.z + 3.5); s.cam.look_at(Vector3(bb.x, bb.y, bb.z), Vector3.UP)
		else:
			var cd := 3.5 if OS.get_environment("HOLD") != "" else 7.0
			s.cam.position = Vector3(q.x + (cd if q.team == 0 else -cd), 1.9, q.z + cd * .5); s.cam.look_at(Vector3(q.x, 1.2, q.z), Vector3.UP)
	if OS.get_environment("NETCAM") != "":
		var bb = s.sim.ball; s.set_process(false); var sx := signf(bb.x)
		s.cam.position = Vector3(sx * (Sim.L - 9), 4.0, 5.5); s.cam.look_at(Vector3(sx * (Sim.L + 1), 1.4, 0), Vector3.UP); print("BALL ", bb.x, " ", bb.y, " ", bb.z)
	if OS.get_environment("CROWDCAM") != "":
		s.set_process(false); var v := OS.get_environment("CROWDCAM").split(",")
		s.cam.position = Vector3(float(v[0]), float(v[1]), float(v[2])); s.cam.look_at(Vector3(float(v[3]), float(v[4]), float(v[5])), Vector3.UP)
		print("PUBLICO ", s.gente.count)
		for k in 30: s.gente.tick(1.0 / 60); s.amb.tick(1.0 / 60); s._sync(1.0 / 60)
	var shots := [int(OS.get_environment("S1")) if OS.get_environment("S1") != "" else 30]
	for i in (int(OS.get_environment("N")) if OS.get_environment("N") != "" else 40):
		await process_frame
		if i in shots: root.get_viewport().get_texture().get_image().save_png("/tmp/play_%d.png" % i)
	print("MARCADOR ", s.sim.score, " reloj ", s.sim.time)
	quit()
