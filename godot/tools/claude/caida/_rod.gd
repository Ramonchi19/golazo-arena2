extends SceneTree
var I := []; var T := []; var n := 0
func _init():
	for f in DirAccess.get_files_at("res://anims/movs"):
		var i: String = f.get_basename()
		if i in ["pausa", "coletazo", "gigante", "gato", "muralla"]: continue
		var t := Titan.new(); root.add_child(t); I.append(i); T.append(t)
func _process(_d):
	n += 1
	if n == 1:
		for k in I.size(): T[k].setup(I[k])
		return false
	if n < 4: return false
	for a in [["jog", 3.5], ["sprint", 7.0], ["jog_back", -2.8], ["run_back", -5.2]]:
		var o := []; var ds := []
		for k in I.size():
			var t: Titan = T[k]; var V: float = a[1]
			if not t.has_anim(a[0]): continue
			t.goA(a[0], {"fade": 0.0}, 0.0); t.ap.speed_scale = clampf(absf(V) / float(t.ap.get_animation(a[0]).get_meta("v")), .5, 1.6) if t.prop.has(a[0]) else t.ritmo(a[0], absf(V)); var z := 0.0; var mi := 99.0; var chu := 0.0
			for f in 200:
				z += V / 60.0; t.position = Vector3(0, 0, z); t.step(1 / 60.0)
				if f < 60: continue
				var P := []
				for h in ["LeftLeg", "RightLeg", "LeftUpLeg", "LeftFoot", "RightUpLeg", "RightFoot"]: P.append(t.skel.global_transform * t.skel.get_bone_global_pose(t.skel.find_bone(h)).origin)
				mi = minf(mi, (P[0].x - P[1].x) * 100)
				for s in 2:   # rodilla fuera del plano de la pierna: hacia adentro (-) en grados
					var A: Vector3 = P[2 + s * 2]; var B: Vector3 = P[s]; var C: Vector3 = P[3 + s * 2]; var u := (C - A).normalized(); var kk := (B - A) - u * (B - A).dot(u)
					if kk.length() > .05: chu = minf(chu, rad_to_deg(asin(clampf(kk.normalized().x * (1.0 if s == 0 else -1.0), -1, 1))))
			o.append("%s %d/%d" % [I[k], mi, chu]); ds.append(mi)
		ds.sort(); print("ROD ", a[0], " min ", int(ds[0]), " med ", int(ds[ds.size() / 2]), " | ", " ".join(o))
	return true
