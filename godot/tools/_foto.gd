extends SceneTree
# v363: fotos de la arena en partido. ARENA, SEMILLA, CUADROS (lista de cuadros), OUT, LIBRE="x,y,z,tx,ty,tz[;...]" = cámaras sueltas
func _init():
	root.content_scale_size = Vector2i(1280, 720); root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	seed(int(OS.get_environment("SEMILLA"))); var s = load("res://partido.tscn").instantiate(); root.add_child(s); var o := OS.get_environment("OUT"); var n := 3
	for k in 3: await process_frame
	print("TIEMPO arena ", Time.get_ticks_msec(), " lugares ", s.arena.lugares_extra.size())
	RenderingServer.render_loop_enabled = false   # con --fixed-fps: solo se dibuja lo que se guarda
	for q in OS.get_environment("CUADROS").split(","):
		while n < int(q) - 3: s.sim.AI0 = true; await process_frame; n += 1
		RenderingServer.render_loop_enabled = true
		if s.get("fps_lbl"): s.fps_lbl.visible = false
		for k in 3: s.sim.AI0 = true; await process_frame; n += 1
		root.get_texture().get_image().save_png("%s_%s.png" % [o, q]); print("DIBUJO ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " llamadas"); RenderingServer.render_loop_enabled = false
	if OS.get_environment("LIBRE") != "":
		RenderingServer.render_loop_enabled = true; var cam := Camera3D.new(); cam.fov = 50; cam.far = 600; root.add_child(cam); var i := 0
		for L in OS.get_environment("LIBRE").split(";"):
			var v := L.split_floats(","); cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5])); cam.make_current(); s.set_process(false)
			for k in 3: cam.make_current(); await process_frame
			root.get_texture().get_image().save_png("%s_l%d.png" % [o, i]); i += 1
	quit()
