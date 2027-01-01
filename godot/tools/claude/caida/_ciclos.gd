extends SceneTree
# brincos dentro de cada ciclo, a velocidad constante. ANIMS="sprint:7,jog:3.5" IK=0 quita pies clavados. negativa = de reversa
const H := ["Head", "LeftHand", "RightHand", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]
var I := []; var T := []; var n := 0; var A := []
func _init():
	for f in DirAccess.get_files_at("res://anims/movs"):
		var i: String = f.get_basename()
		if i in ["pausa", "coletazo", "gigante", "gato", "muralla"]: continue
		if OS.get_environment("IDS") != "" and not i in OS.get_environment("IDS").split(","): continue
		var t := Titan.new(); root.add_child(t); I.append(i); T.append(t)
	for a in OS.get_environment("ANIMS").split(","): A.append([a.get_slice(":", 0), float(a.get_slice(":", 1))])
func _process(_d):
	n += 1
	if n == 1:
		for k in I.size(): T[k].setup(I[k])
		Titan.IK_PIES = OS.get_environment("IK") != "0"; return false
	if n < 4: return false
	for a in A:
		var tot := 0; var malos := []
		for k in I.size():
			var t: Titan = T[k]; var V: float = a[1]
			if not t.has_anim(a[0]): continue
			var alto: float = Titan.CHAR_H.get(t.id, 2.3) * Titan.CHAR_SCALE; t.goA(a[0], {"fade": 0.0}, 0.0)
			var ts := 1.0; var m := t.meta(a[0])
			if t.prop.has(a[0]): ts = clampf(absf(V) / float(t.ap.get_animation(a[0]).get_meta("v")), .5, 1.6)
			elif a[0] in ["sprint", "jog", "trot"]: ts = t.ritmo(a[0], absf(V))
			else: ts = clampf(absf(V) / 5.0, .8, 1.6)
			t.ap.speed_scale = ts; var q := []; var c := 0; var pe := 0.0; var de := ""; var z := 0.0; var P0 := []
			for f in 200:
				z += V / 60.0; t.position = Vector3(0, 0, z); t.step(1 / 60.0); var X := t.skel.global_transform; var P := []
				for h in H: P.append((X * t.skel.get_bone_global_pose(t.skel.find_bone(h)).origin - t.position) / alto)
				q.append(P); P0.append(t.ap.current_animation_position / t.ap.current_animation_length)
				if f < 60: continue
				var L := q.size()
				for i in H.size():
					var v0: float = (q[L - 3][i] - q[L - 4][i]).length(); var v1: float = (q[L - 2][i] - q[L - 3][i]).length(); var v2: float = (q[L - 1][i] - q[L - 2][i]).length()
					if v1 > .04 and v1 > 2.0 * maxf(v0, v2):
						c += 1
						if v1 > pe: pe = v1; de = "%s f%.2f" % [H[i], P0[L - 2]]
			tot += c
			if c > 0: malos.append("%s %d(%d%% %s)" % [I[k], c, int(pe * 100), de])
		print("CIC ", a[0], " ", a[1], " total ", tot, " | ", "  ".join(malos))
	return true
