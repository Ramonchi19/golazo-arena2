extends Node3D
# Vista del Campo en Godot: la arena de la web, los titanes como estaban en la web y la misma cámara.
# Los titanes siguen animándose; arriba a la izquierda se ven los cuadros por segundo.
var titans: Array[Titan] = []
var fps: Label
func _ready():
	var ar := Arena.new(); add_child(ar); ar.setup("campo")
	for p in ar.data.get("players", []):
		var t := Titan.new(); add_child(t); t.setup(p["id"], "%s_%s" % [p["kit"], p["side"]])
		for m in t.mats: ar.titan_light(m)
		t.position = Vector3(p["pos"][0], p["pos"][1], p["pos"][2]); t.rotation.y = p["ry"]
		var an: String = p["anim"] if p["anim"] != null else "idle"
		if not t.ap.has_animation(an) or not t.ap.get_animation(an).loop_mode: an = "gk_base" if p["gk"] and t.ap.has_animation("gk_base") else ("trot" if t.ap.has_animation("trot") else "idle")
		t.play(an, 0.0); t.ap.seek(randf() * 0.5, true); titans.append(t)
	var c: Dictionary = ar.data["cam"]
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(c["p"][0], c["p"][1], c["p"][2]); cam.quaternion = Quaternion(c["q"][0], c["q"][1], c["q"][2], c["q"][3])
	cam.fov = c["fov"]; cam.near = 1.5; cam.far = 1000.0; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(ar.grade_layer())
	var ui := CanvasLayer.new(); add_child(ui); fps = Label.new(); fps.position = Vector2(12, 8); fps.add_theme_font_size_override("font_size", 28); ui.add_child(fps)
func _process(dt):
	for t in titans: t.step(dt)
	fps.text = "%d cuadros/s" % Engine.get_frames_per_second()
