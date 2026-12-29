extends SceneTree
# v357: desfile de carreras de cerca. IDS=a,b,c,d corren lado a lado (VEL m/s). FRENTE=1 = cámara de frente. SINESTILO=1 = como antes
var AN := "sprint" if OS.get_environment("ANIM") == "" else OS.get_environment("ANIM"); var ts := []; var n := 0; var ids: PackedStringArray; var x := 0.0; var V := 7.0; var cod := {}
func _init():
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.24, .48, .18); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.8, .85, .95); e.ambient_light_energy = .7; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-52, 35, 0); l.light_energy = .95; l.shadow_enabled = true; root.add_child(l)
	for i in 60:
		var pm := PlaneMesh.new(); pm.size = Vector2(2, 40); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.27, .54, .19) if i % 2 == 0 else Color(.32, .60, .22); var mi := MeshInstance3D.new(); mi.mesh = pm; mi.material_override = mt; mi.position = Vector3(i * 2 - 10, 0, 0); root.add_child(mi)
	ids = OS.get_environment("IDS").split(","); if OS.get_environment("VEL") != "": V = float(OS.get_environment("VEL"))
	for id in ids: var t := Titan.new(); root.add_child(t); ts.append(t)
	var c := Camera3D.new(); c.fov = 28.0 if OS.get_environment("FOV") == "" else float(OS.get_environment("FOV")); c.name = "Cam"; root.add_child(c)
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		for i in ts.size(): ts[i].setup(ids[i])
		return false
	var dt := 1.0 / 30.0; x += V * dt; var fr := OS.get_environment("FRENTE") != ""; var sep := (3.0 if OS.get_environment("SEP") == "" else float(OS.get_environment("SEP"))) if not fr else 3.2
	for i in ts.size():
		var t: Titan = ts[i]
		if n == 3:
			if OS.get_environment("SINESTILO") != "": t._es_ini(); t._es.d = {}
			t.goA(AN, {"fade": 0.0}, 0.0)
		if n < 3: continue
		if fr: t.position = Vector3((i - (ts.size() - 1) / 2.0) * sep + 50, 0, x - 18); t.rotation = Vector3(.12, 0, 0)
		else: t.position = Vector3(x + (i - (ts.size() - 1) / 2.0) * sep, 0, 0); t.rotation = Vector3(.12, PI / 2, 0)
		var m: Dictionary = t.meta(AN); var hh: float = t.hips_rest.y * t.model.scale.y; var nat := maxf(.5, Vector2(m.root[0], m.root[1]).length() / float(m.dur) * hh) if m.has("root") else 7.6
		var g := Titan.group_of(ids[i]); var paso: float = 1.0 if m.has("uth") else {"atl": 1.37, "gra": 1.38, "med": 1.12, "peq": 1.22}[g]
		t.ap.speed_scale = clampf(V / nat * paso, .6, 1.4) * (t.cadencia() if OS.get_environment("SINESTILO") == "" else 1.0)
		if OS.get_environment("RVIEJO") == "" and not t.prop.has(AN): t.ap.speed_scale = t.ritmo(AN, V)
		t.step(dt)
		if n > 40 and OS.get_environment("DESLIZ") != "":
			for q in 2:
				var L = t._ik[q]; var w: Vector3 = t.skel.global_transform * t.skel.get_bone_global_pose(L.f).origin
				if t.has_meta("p%d" % q) and L.on and L.w > .9: print("PIE ", ids[i], " ", snappedf(Vector2(w.x - t.get_meta("p%d" % q).x, w.z - t.get_meta("p%d" % q).z).length() / dt, .01), " k ", snappedf(t._ik_k, .01), " baja ", snappedf(t._ik_bajar, .01))
				t.set_meta("p%d" % q, w)
		if n > 40:   # codos: ¿el antebrazo dobla hacia el frente?
			for s in ["Left", "Right"]:
				var P := []
				for h in ["Arm", "ForeArm", "Hand"]: P.append(t.to_local(t.skel.global_transform * t.skel.get_bone_global_pose(t.skel.find_bone(s + h)).origin))
				var u: Vector3 = (P[1] - P[0]).normalized(); var f: Vector3 = (P[2] - P[1]).normalized(); var k: Array = cod.get(ids[i], [0, 0, 0.0]); k[0] += 1
				var ang := rad_to_deg(u.angle_to(f)); var p := f - u * f.dot(u); var fre := Vector3(0, .05, 1); fre -= u * fre.dot(u)
				if ang > 18 and p.normalized().dot(fre.normalized()) < -.1: k[1] += 1
				k[2] = maxf(k[2], ang); cod[ids[i]] = k
			for s in ["Left", "Right"]:
				var hb: int = t.skel.find_bone(s + "Hand"); var q: Quaternion = t.skel.get_bone_pose_rotation(hb); var r: Quaternion = t.skel.get_bone_rest(hb).basis.get_rotation_quaternion(); var dq := r.inverse() * q; var tw := 2.0 * atan2(dq.y, dq.w); tw = wrapf(tw, -PI, PI); var sw := dq * Quaternion(Vector3.UP, tw).inverse()
				if n % 3 == 0: print("MUN ", ids[i], " ", s, " ", n, " dobla ", roundi(rad_to_deg(sw.get_angle())), " tuerce ", roundi(rad_to_deg(tw)))
	var c: Camera3D = root.get_node("Cam"); var ce := Vector3(50, 1.25, x - 18) if fr else Vector3(x, 1.25, 0); c.position = ce + (Vector3(0, 4.2, 10.5) if fr and OS.get_environment("ATRAS") == "" else Vector3(0, 3.0, -9.0) if fr else Vector3(0, 4.2, 14.0) * (ts.size() / 4.0 * .55 + .45)); c.look_at(ce)
	if n >= int(OS.get_environment("CUADROS")):
		for k in cod: print("CODO ", k, " al reves ", roundi(100.0 * cod[k][1] / cod[k][0]), "%  max ", roundi(cod[k][2]))
		return true
	return false
