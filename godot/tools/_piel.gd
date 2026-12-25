extends SceneTree
# PIEL=s_reina_nieves ID=reina T=pose|lob0|lob1|idle OUT=png
func _init():
	var W := 600; var H := 800
	root.size = Vector2i(W, H); root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; root.transparent_bg = true
	await process_frame
	var m := MenuTitan.new(); m.piel = OS.get_environment("PIEL")
	var t := OS.get_environment("T")
	m.poster = t == "pose"; m.duro = true; m.grosor = 0.0028
	root.add_child(m)
	var id := OS.get_environment("ID")
	m.build(id, Vector2(W, H), Vector3(0, 1.5, 7.4), Vector3(0, 1.42, 0), 26.0)
	m.arrastra = false
	for k in 20: await process_frame
	if t.begins_with("lob") and m.lob.size() > 0:
		m.ap.play(m.lob[int(t.substr(3)) % m.lob.size()])
		for k in int(OS.get_environment("F") if OS.get_environment("F") != "" else "60"): await process_frame
	elif t == "lado":
		m.modelo.rotation.y = deg_to_rad(70)
	for k in 30: await process_frame
	m.vp.get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
