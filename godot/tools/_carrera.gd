extends SceneTree
# video de prueba de la carrera: MODO=proc (hecha por código) o anim (la animación actual). VISTA=lado|tres
var t: Titan; var c: Carrera; var cam: Camera3D; var n := 0; var ph := 0.0; var v := 6.0; var modo := ""; var vista := ""
func _init():
	modo = OS.get_environment("MODO"); vista = OS.get_environment("VISTA")
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#9cc4e8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#b8c8e0"); e.ambient_light_energy = .6; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e; root.add_child(we)
	var sun := DirectionalLight3D.new(); sun.shadow_enabled = true; sun.light_energy = 1.2; root.add_child(sun); sun.rotation_degrees = Vector3(-50, 35, 0)
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64: img.set_pixel(x, y, Color("#5f9e44") if ((x / 32) + (y / 32)) % 2 == 0 else Color("#6eae50"))
	for x in 64: img.set_pixel(x, 0, Color("#e8f0e0")); img.set_pixel(0, x, Color("#e8f0e0"))
	var gm := StandardMaterial3D.new(); gm.albedo_texture = ImageTexture.create_from_image(img); gm.uv1_triplanar = true; gm.uv1_world_triplanar = true; gm.uv1_scale = Vector3.ONE * .5
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var pl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); pl.mesh = pm; pl.material_override = gm; root.add_child(pl)
	t = Titan.new(); root.add_child(t); t.setup(OS.get_environment("QUIEN"))
	for m in t.mats:
		m.set_shader_parameter("hemi_i", .75); m.set_shader_parameter("sun_i", 1.0); m.set_shader_parameter("sun_dir", -sun.global_transform.basis.z)
	cam = Camera3D.new(); cam.fov = 32; root.add_child(cam); cam.current = true
	if modo == "proc":
		t.ap.stop(); c = Carrera.new(t, Carrera.ESTILOS[OS.get_environment("QUIEN")])
	else:
		t.play("sprint", 0.0)
		var mt: Dictionary = t.meta("sprint"); var hh: float = t.hips_rest.y * t.model.scale.y
		var nat: float = Vector2(mt.root[0], mt.root[1]).length() / mt.dur * hh
		var paso: float = 1.0 if mt.has("uth") else {"gra": 1.38, "atl": 1.37, "med": 1.12, "peq": 1.22}[Titan.group_of(t.id)]
		v = nat / paso; print("VEL ", v)
func _process(dt: float) -> bool:
	if modo == "proc" and n == 0: c.calibrar(); v = c.velocidad; print("VEL ", v, " ofs ", c.ofs_y)
	if modo == "proc":
		ph = fmod(ph + dt * float(c.S.hz), 1.0)
		if OS.get_environment("FASE") != "": ph = float(OS.get_environment("FASE"))
		c.pose(ph)
	else: t.step(dt)
	t.position.z += v * dt
	var p := t.position
	if vista == "lado": cam.position = p + Vector3(7.5, 1.6, 0); cam.look_at(p + Vector3(0, 1.15, 0), Vector3.UP)
	else: cam.position = p + Vector3(4.6, 1.9, 5.4); cam.look_at(p + Vector3(0, 1.1, 0), Vector3.UP)
	n += 1
	if OS.get_environment("FIJO") != "": t.position.z = 0.0
	return n > int(OS.get_environment("CUADROS"))
