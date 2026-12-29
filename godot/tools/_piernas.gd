extends SceneTree
# v358: ¿piernas chuecas? Un titán de cerca, de frente/atrás/lado, corriendo en su lugar. ID= ANIM= VEL= ; imprime rodilla y pie (grados hacia afuera +, hacia adentro -)
var t: Titan; var n := 0; var V := 7.0; var x := 0.0; var AN := OS.get_environment("ANIM"); var M := {}
func _init():
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.24, .48, .18); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.8, .85, .95); e.ambient_light_energy = .7; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 25, 0); l.light_energy = .8; root.add_child(l)
	for i in 30:
		var pm := PlaneMesh.new(); pm.size = Vector2(40, 2); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.27, .5, .19) if i % 2 == 0 else Color(.32, .56, .22); var mi := MeshInstance3D.new(); mi.mesh = pm; mi.material_override = mt; mi.position.z = i * 2.0; root.add_child(mi)
	t = Titan.new(); root.add_child(t); V = float(OS.get_environment("VEL")); var c := Camera3D.new(); c.name = "Cam"; c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 2.7; root.add_child(c)
func _process(_d):
	n += 1
	if n == 1: t.setup(OS.get_environment("ID")); return false
	if n == 3: t.goA(AN, {"fade": 0.0}, 0.0)
	var vista := (n - 3) / 60; var dt := 1.0 / 60.0; x += V * dt; if x > 30: x -= 20.0; t._ik_prev.z -= 20.0 if x < 12.0 and n > 5 and t.position.z > 28 else 0.0
	t.position = Vector3(0, 0, x + 5); t.rotation = Vector3(0, 0, 0)
	if n >= 3:
		var m := t.meta(AN); var hh: float = t.hips_rest.y * t.model.scale.y; t.ap.speed_scale = clampf(V / maxf(.5, Vector2(m.root[0], m.root[1]).length() / float(m.dur) * hh), .6, 1.4); t.step(dt)
		if n > 20:
			for s in ["Left", "Right"]:
				var P := []
				for h in ["UpLeg", "Leg", "Foot", "ToeBase"]: P.append(t.to_local(t.skel.global_transform * t.skel.get_bone_global_pose(t.skel.find_bone(s + h)).origin))
				var sg := 1.0 if s == "Left" else -1.0; var u: Vector3 = (P[2] - P[0]).normalized(); var k: Vector3 = P[1] - P[0]; k -= u * k.dot(u); var pie: Vector3 = P[3] - P[2]
				var flex := rad_to_deg((P[1] - P[0]).angle_to(P[2] - P[1]))
				if P[2].y < .3 and absf(P[2].z - P[0].z) < .12: M.get_or_add("apoyo", []).append(flex)
				var R: Array = M.get(s, [[], [], [], []])
				if flex > 20: R[0].append(rad_to_deg(asin(clampf(k.normalized().x * sg, -1, 1))))
				if Vector2(pie.x, pie.z).length() > .04: R[1].append(rad_to_deg(atan2(pie.x * sg, absf(pie.z))) )
				R[2].append(rad_to_deg(atan2((P[2].x - P[0].x) * sg, absf(P[0].y - P[2].y)))); R[3].append(P[2].x * sg * 100); M[s] = R
	var c: Camera3D = root.get_node("Cam"); var ce := Vector3(0, .95, x + 5); c.position = ce + [Vector3(0, .5, 6), Vector3(0, .5, -6), Vector3(6, .5, 0)][mini(vista, 2)]; c.look_at(ce)
	if n >= 183:
		if M.has("apoyo"): var ap_: Array = M.apoyo; ap_.sort(); print("PIERNA doblez de la rodilla al pasar por el apoyo: %d..%d med %d" % [ap_[0], ap_[-1], ap_[ap_.size() / 2]]); M.erase("apoyo")
		for s in M:
			var o := "%s %s %s " % [OS.get_environment("ID"), AN, s]; var nm := ["rodilla", "pie", "pierna", "cm al centro"]
			for i in 4: var a: Array = M[s][i]; a.sort(); o += " %s %d..%d (med %d)" % [nm[i], a[a.size() / 20], a[a.size() * 19 / 20], a[a.size() / 2]]
			print("PIERNA ", o)
		return true
	return false
