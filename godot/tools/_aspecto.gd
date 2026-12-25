extends SceneTree
# render de un aspecto: ID=leon A=0 (índice, -1 = normal) OUT=png  (fondo transparente, cuerpo entero, pose de póster)
func _init():
	var id := OS.get_environment("ID"); var ai := int(OS.get_environment("A")) if OS.get_environment("A") != "" else 0
	var W := 600; var H := 800
	root.size = Vector2i(W, H); root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.transparent_bg = true
	var m := MenuTitan.new()
	if ai >= 0: m.aspecto = Aspectos.de(id)[ai]
	m.poster = true; m.duro = true; m.grosor = 0.0028
	await process_frame
	root.add_child(m)
	var p := Partida.titan(id); var e := clampf(float(p.get("est", 1.0)), 0.85, 1.15)
	m.build(id, Vector2(W, H), Vector3(0, 1.5, 7.4), Vector3(0, 1.42, 0), 26.0)
	m.arrastra = false
	for k in 50: await process_frame
	m.vp.get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
