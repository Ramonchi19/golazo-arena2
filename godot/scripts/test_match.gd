extends Node3D
# Prueba: Campo + los titanes tal cual estaban en la web en el mismo instante (posición, giro, animación y cuadro). Captura y sale.
func _ready():
	var ar := Arena.new(); add_child(ar); ar.setup("campo")
	for p in ar.data.get("players", []):
		var t := Titan.new(); add_child(t); t.setup(p["id"], "%s_%s" % [p["kit"], p["side"]])
		for m in t.mats: ar.titan_light(m)
		t.position = Vector3(p["pos"][0], p["pos"][1], p["pos"][2]); t.rotation.y = p["ry"]
		var an: String = p["anim"] if p["anim"] != null else "idle"
		if not t.ap.has_animation(an): an = "gk_base" if t.ap.has_animation("gk_base") and p["gk"] else "idle"
		t.play(an, 0.0); t.ap.seek(p["at"], true); t.step(0.0)
	var c: Dictionary = ar.data["cam"]
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(c["p"][0], c["p"][1], c["p"][2]); cam.quaternion = Quaternion(c["q"][0], c["q"][1], c["q"][2], c["q"][3])
	cam.fov = c["fov"]; cam.near = 1.5; cam.far = 1000.0; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	if OS.get_environment("NOGRADE") == "": add_child(ar.grade_layer())
	if OS.get_environment("NOGLOW") != "": ar.env.glow_enabled = false
	if OS.get_environment("AMB") != "": ar.env.ambient_light_energy = float(OS.get_environment("AMB"))
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") if OS.get_environment("OUT")!="" else "/tmp/match.png")
	get_tree().quit()
