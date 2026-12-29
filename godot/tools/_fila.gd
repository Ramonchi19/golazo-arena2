extends SceneTree
# v361: todos los titanes corriendo, uno por renglón de cuadros, cámara pegada. LADO=atras|lado|frente, ANIM, VEL, ZOOM. Guarda 6 cuadros por titán
var ids: PackedStringArray; var n := 0; var k := 0; var t: Titan; var c: Camera3D; var V := 7.0; var AN := "sprint"; var L := "atras"
func _init():
	ids = OS.get_environment("IDS").split(","); if OS.get_environment("VEL") != "": V = float(OS.get_environment("VEL"))
	if OS.get_environment("ANIM") != "": AN = OS.get_environment("ANIM")
	if OS.get_environment("LADO") != "": L = OS.get_environment("LADO")
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(1, .2, 1) if OS.get_environment("ROSA") != "" else Color(.35, .6, .25); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.9, .92, 1); e.ambient_light_energy = 1.0; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, {"atras": 200, "lado": 60, "frente": 20}[L], 0); l.light_energy = .8; root.add_child(l)
	c = Camera3D.new(); c.fov = 26.0; root.add_child(c)
func _process(_d: float) -> bool:
	if t == null:
		if k >= ids.size(): return true
		t = Titan.new(); root.add_child(t); t.setup(ids[k]); n = 0; return false
	n += 1; var dt := 1.0 / 30.0
	if n == 2: t.goA(AN, {"fade": 0.0}, 0.0)
	if n < 3: return false
	var m: Dictionary = t.meta(AN); var hh: float = t.hips_rest.y * t.model.scale.y; var nat := maxf(.5, Vector2(m.root[0], m.root[1]).length() / float(m.dur) * hh) if m.has("root") else 7.6
	var paso: float = 1.0 if m.has("uth") else {"atl": 1.37, "gra": 1.38, "med": 1.12, "peq": 1.22}[Titan.group_of(ids[k])]
	if n == 3:
		for i in 26: t.position.z += V * dt; t.ap.speed_scale = clampf(V / nat * paso, .6, 1.4); t.step(dt)
	t.position.z += V * dt; t.rotation = Vector3(.12, 0, 0); t.ap.speed_scale = clampf(V / nat * paso, .6, 1.4) * t.cadencia(); t.step(dt)
	var H: float = Titan.CHAR_H.get(ids[k], 2.3) * 1.12; var ce := t.position + Vector3(0, H * .52, 0); var D := H * 2.7
	if OS.get_environment("MANO") != "":
		var hp: Vector3 = t.skel.global_transform * t.skel.get_bone_global_pose(t.skel.find_bone("RightHandMiddle1")).origin; ce = hp; D = H * .62
	c.position = ce + {"atras": Vector3(0, .32, -1), "lado": Vector3(1, .2, 0), "frente": Vector3(0, .3, 1)}[L].normalized() * D; c.look_at(ce)
	if n >= 5 + 24:
		t.queue_free(); t = null; k += 1
	return false
