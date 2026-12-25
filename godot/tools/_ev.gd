extends SceneTree
# corre bots hasta un evento (EV=pide|caida|cubre) y toma fotos de cerca de ese jugador
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.sim.AI0 = true; s.set_process(false)
	var ev := OS.get_environment("EV"); var q = null; var skip := int(OS.get_environment("SKIP"))
	for k in 9000:
		s.sim.update(1.0 / 60); s.sim.T += 1.0 / 60; s._sync(1.0 / 60); s._camera(1.0 / 60)
		if k < skip: continue
		for p in s.sim.players:
			if ev == "pide" and p.pide > .8: q = p
			if ev == "caida" and p.stun > .6 and not p.gk and p.flyY <= 0: q = p
			if ev == "slide" and p.act == "slide": q = p
			if ev == "corre" and Sim.hypot(p.vx, p.vz) > 7.0 and not p.gk: q = p
			if ev == "marca" and Loco.marcando(p): q = p
		if q: break
	if q == null: print("SIN EVENTO"); quit(); return
	var fr := OS.get_environment("FR").split(",")
	var i := 0; var n := 0
	while i < fr.size():
		if n == int(fr[i]):
			var tt = s.titans[q]
			s.cam.near = .05; s.cam.position = tt.position + Vector3(4.2, 2.2, 1.2); s.cam.look_at(tt.position + Vector3(0, 1.0, 0), Vector3.UP)
			await process_frame; await process_frame
			root.get_viewport().get_texture().get_image().save_png("/tmp/cmp/ev_%s_%d.png" % [ev, n]); i += 1
		if OS.get_environment("FORCE") != "": q.pide = 3.0
		s.sim.update(1.0 / 60); s.sim.T += 1.0 / 60; s._sync(1.0 / 60); n += 1
	print("OK ", q.card.id if q.card else "", " stun ", q.stun)
	quit()
