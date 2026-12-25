extends SceneTree
# foto de la arena sin jugadores ni HUD (solo público): ARENA=volcan OUT=/tmp/x.png ESPERA=frames POS=centro|area
func _init():
	change_scene_to_file("res://partido.tscn")
	var n := int(OS.get_environment("ESPERA")) if OS.get_environment("ESPERA") != "" else 90
	for i in n: await process_frame
	var mv = current_scene
	for c in root.find_children("*", "", true, false):
		if c is Titan: c.visible = false
	for k in ["ring", "marca", "ui", "ball_mi"]:
		if k in mv and mv.get(k) != null: mv.get(k).visible = false
	for c in mv.get_children():
		if c is MeshInstance3D and c != null and c.get_parent() == mv and not (c is Arena): c.visible = false
		if c is CanvasLayer and c.layer != 0 and c != mv.get("ui"): pass
	for c in root.find_children("*", "", true, false):
		if c is MatchFX or c is Label3D: c.visible = false
	mv.process_mode = Node.PROCESS_MODE_DISABLED
	print("CAM ", mv.cam.position)
	if OS.get_environment("CAMDX") != "": mv.cam.position.x += float(OS.get_environment("CAMDX"))
	if OS.get_environment("CAMX") != "": mv.cam.position = Vector3(float(OS.get_environment("CAMX")), 36.34, 0.0)
	if OS.get_environment("CAMP") != "":
		var a := OS.get_environment("CAMP").split(","); var b := OS.get_environment("LOOK").split(",")
		mv.cam.fov = float(OS.get_environment("FOV")) if OS.get_environment("FOV") != "" else 50.0
		mv.cam.far = 900.0
		mv.cam.look_at_from_position(Vector3(float(a[0]), float(a[1]), float(a[2])), Vector3(float(b[0]), float(b[1]), float(b[2])))
	await process_frame; await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT")); quit()
