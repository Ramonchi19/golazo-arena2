extends SceneTree
func _init():
	root.size = Vector2i(800, 800); root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await process_frame
	var m := MenuTitan.new(); m.piel = OS.get_environment("PIEL"); root.add_child(m)
	var cy := float(OS.get_environment("CY")) if OS.get_environment("CY") != "" else 1.0
	var cx := float(OS.get_environment("CX")) if OS.get_environment("CX") != "" else 0.45
	var cd := float(OS.get_environment("CD")) if OS.get_environment("CD") != "" else 3.2
	m.build(OS.get_environment("ID"), Vector2(800, 800), Vector3(cx, cy, cd), Vector3(cx, cy, 0), 26.0)
	m.arrastra = false
	if OS.get_environment("REST") == "1": m.ap.stop(); m.postura = false
	for k in 40: await process_frame
	m.vp.get_texture().get_image().save_png(OS.get_environment("OUT")); quit()
