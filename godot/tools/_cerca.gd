extends SceneTree
# foto de cerca de un titán en el partido: QUIEN=leon (o el primero), CAMD=distancia
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.set_process(false)
	for k in int(OS.get_environment("ADV")): s.sim.update(1.0 / 60); s.sim.T += 1.0 / 60; s._sync(1.0 / 60)
	var q = null
	for p in s.sim.players:
		if not p.gk and (q == null or (p.card and p.card.id == OS.get_environment("QUIEN"))): q = p
	var t = s.titans[q]
	var d := float(OS.get_environment("CAMD")) if OS.get_environment("CAMD") != "" else 4.6
	var yaw: float = t.rotation.y + .6
	s.cam.fov = 40
	s.cam.position = t.position + Vector3(sin(yaw) * d, 1.9, cos(yaw) * d); s.cam.look_at(t.position + Vector3(0, 1.25, 0), Vector3.UP)
	if OS.get_environment("LADO") != "":
		await process_frame
		var bi: int = t.skel.find_bone(OS.get_environment("LADO") + "Hand")
		var hp: Vector3 = t.skel.global_transform * t.skel.get_bone_global_pose(bi).origin
		print("HP ", hp, " T ", t.position, " bi ", bi, " ", q.card.id); var a := float(OS.get_environment("ANG")); s.cam.fov = 30; s.cam.near = .05
		var dd := float(OS.get_environment("DD")) if OS.get_environment("DD") != "" else 1.7; s.cam.position = hp + Vector3(sin(yaw + a) * dd, .3, cos(yaw + a) * dd); s.cam.look_at(hp, Vector3.UP)
	for i in 4: await process_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); print("OK ", q.card.id)
	quit()
