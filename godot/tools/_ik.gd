extends SceneTree
# Prueba del IK de pies: un titán corre en línea recta; se mide cuánto se desliza el pie mientras está en el suelo.
var cam: Camera3D
var ruta_hd := 0.0
var t: Titan; var v := 7.5; var k := 0; var desl := 0.0; var n := 0; var prev := [null, null]
func _initialize():
	t = Titan.new(); root.add_child(t); t.setup(OS.get_environment("QUIEN") if OS.get_environment("QUIEN") != "" else "campeon")
	Titan.IK_PIES = OS.get_environment("IK_OFF") == ""
	t.play(OS.get_environment("ANIM") if OS.get_environment("ANIM") != "" else "sprint", 0.0)
	if OS.get_environment("VEL") != "": v = float(OS.get_environment("VEL"))
	t.ap.speed_scale = float(OS.get_environment("TS")) if OS.get_environment("TS") != "" else 1.4
	cam = Camera3D.new(); cam.fov = 30; root.add_child(cam)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-50, 30, 0); root.add_child(sol)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.55, .7, .85); env.environment.ambient_light_color = Color(.7, .7, .7); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; root.add_child(env)
	var piso := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 400); piso.mesh = pm; piso.position.z = 190; root.add_child(piso)
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.35, .6, .3); piso.material_override = mt
	for i in 200:   # rayas cada metro para ver si el pie patina
		var r := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(8, .01, .08); r.mesh = bm; r.position = Vector3(0, .005, i * 1.0); root.add_child(r)
		var m2 := StandardMaterial3D.new(); m2.albedo_color = Color(.9, .9, .85); r.material_override = m2
func _process(_d: float) -> bool:
	var dt := 1.0 / 60.0; k += 1
	if OS.get_environment("RUTA") != "":
		# arranca, corre, gira fuerte a la derecha, corre, frena en seco y se queda parado
		var tt := k * dt; var sp := 0.0; var hd := 0.0
		if tt < .6: sp = 0.0
		elif tt < 1.1: sp = (tt - .6) / .5 * 8.0
		elif tt < 2.0: sp = 8.0
		elif tt < 2.35: sp = 7.0; hd = -(tt - 2.0) / .35 * 2.1
		elif tt < 3.2: sp = 8.0
		elif tt < 3.5: sp = 8.0 * (1.0 - (tt - 3.2) / .3)
		else: sp = 0.0
		if tt >= 2.35: hd = -2.1
		ruta_hd = hd
		t.rotation.y = hd
		t.position += Vector3(sin(hd), 0, cos(hd)) * sp * dt
		var an := "idle" if sp < .7 else ("trot" if sp < 4.0 else "sprint")
		t.play(an, .15, 1.0 if an == "idle" else clampf(sp / 5.5, .6, 1.4))
		t.step(dt)
		cam.position = Vector3(t.position.x + 7.0, 2.6, t.position.z - 3.0); cam.look_at(Vector3(t.position.x, 1.0, t.position.z))
		if k >= 300: return true
		return false
	t.position.z += v * dt; t.step(dt)
	if OS.get_environment("FRENTE") != "": cam.position = Vector3(0, 1.1, t.position.z + 5.5); cam.look_at(Vector3(0, .8, t.position.z))
	elif OS.get_environment("CERCA") != "": cam.position = Vector3(3.2, .7, t.position.z + 1.2); cam.look_at(Vector3(0, .45, t.position.z))
	else: cam.position = Vector3(6.5, 1.3, t.position.z); cam.look_at(Vector3(0, 1.0, t.position.z))
	if k > 60:
		for i in 2:
			var b := t.skel.find_bone(["LeftFoot", "RightFoot"][i])
			var w: Vector3 = t.skel.global_transform * t.skel.get_bone_global_pose(b).origin
			if prev[i] != null and w.y < 0.2: desl += Vector2(w.x - prev[i].x, w.z - prev[i].z).length(); n += 1
			prev[i] = w
	if k % 20 == 0 and OS.get_environment("DBG") != "":
		var L = t._ik[0]
		var b := t.skel.find_bone("LeftFoot"); var w: Vector3 = t.skel.global_transform * t.skel.get_bone_global_pose(b).origin
		print("k ", k, " on ", L.on, " w ", snappedf(L.w, .01), " hmin ", snappedf(L.hmin, .01), " pie ", w.snapped(Vector3.ONE * .01), " lock ", L.lock.snapped(Vector3.ONE * .01), " cur ", t.cur)
	if k >= 420:
		print("DESLIZ pie abajo: ", desl / maxf(n, 1) * 60.0, " m/s  (cuadros ", n, ")  IK ", Titan.IK_PIES); return true
	return false
