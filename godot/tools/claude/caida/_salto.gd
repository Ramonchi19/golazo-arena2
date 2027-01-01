extends SceneTree
# ¿brinca la pose? Un salto = una parte del cuerpo se mueve en UN cuadro mucho más que en el anterior y el siguiente. SEMILLA, CUADROS
const H := ["Hips", "Spine", "Head", "LeftHand", "RightHand", "LeftForeArm", "RightForeArm", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]
var s; var n := 0; var M := {}; var K := {}; var tam := {}; var ej := {}; var seg := 0.0; var tot := 0; var V := {}
var UM := .055; var hs := 0; var nn := 0
func _init(): seed(int(OS.get_environment("SEMILLA"))); s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_d):
	n += 1
	if n < 10: return false
	var S = s.sim; S.AI0 = true
	hs = 5 if S.hitstop > 0 else hs - 1
	for p in S.players:
		var t: Titan = s.titans[p]; var alto: float = Titan.CHAR_H.get(t.id, 2.3) * Titan.CHAR_SCALE
		if S.state != "play": M.erase(p); continue
		if not M.has(p):
			var b := []
			for h in H: b.append(t.skel.find_bone(h))
			M[p] = {"b": b, "q": []}
		var m: Dictionary = M[p]; var P := []; var X: Transform3D = t.skel.global_transform; var o := Vector3(p.x, 0, p.z) if not p.gk else Vector3()
		for b in m.b: P.append((X * t.skel.get_bone_global_pose(b).origin - o) / alto if b >= 0 else Vector3())
		m.q.append([P, t.cur, o, t.ap.current_animation_position, t.rotation.y, t.congelado])
		seg += 1.0 / 60.0
		if m.q.size() > 4: m.q.pop_front()
		if m.q.size() == 4:
			var a = m.q[0]; var b2 = m.q[1]; var c = m.q[2]; var d = m.q[3]; var peor := 0.0; var que := ""
			if (c[2] - b2[2]).length() > 1.2: continue
			for i in H.size():
				var v0: float = (b2[0][i] - a[0][i]).length(); var v1: float = (c[0][i] - b2[0][i]).length(); var v2: float = (d[0][i] - c[0][i]).length()
				if v1 > UM and v1 > 2.2 * maxf(v0, v2) and v1 > peor: peor = v1; que = H[i]
			if peor > 0.0 and hs <= 0:
				var QA := OS.get_environment("QA"); var par: String = b2[1] + ">" + c[1]
				if QA != "" and par in QA.split(",") and nn < 14:
					nn += 1; print("DET ", par, " ", t.id, " n", n - 1, " ", que, " pos ", snappedf(b2[3], .003), "->", snappedf(c[3], .003), " ts ", snappedf(t.ap.speed_scale, .01), " yaw ", snappedf(c[4] - b2[4], .01), " raiz ", snappedf((b2[2] - a[2]).length(), .01), "/", snappedf((c[2] - b2[2]).length(), .01))
					for i in H.size(): print("DET   ", H[i], " ", snappedf((b2[0][i] - a[0][i]).length(), .001), " ", snappedf((c[0][i] - b2[0][i]).length(), .001), " ", snappedf((d[0][i] - c[0][i]).length(), .001), "  dy ", snappedf(c[0][i].y - b2[0][i].y, .001))
				tot += 1; var tag := ("GK " if p.gk else "") + ("%s > %s" % [b2[1], c[1]] if b2[1] != c[1] else ("%s > %s" % [a[1], c[1]] if a[1] != c[1] else "%s (dentro)" % c[1]))
				if absf(wrapf(c[4] - b2[4], -PI, PI)) > .25: tag += " [giro]"
				K[tag] = K.get(tag, 0) + 1; tam[tag] = maxf(tam.get(tag, 0.0), peor); ej[tag] = "%s n%d #%d %s" % [que, n - 1, S.players.find(p), t.id]
	if n >= int(OS.get_environment("CUADROS")):
		print("SALTO total %d en %.1f min-titan = %.2f por titan por minuto" % [tot, seg / 60.0, tot / (seg / 60.0)])
		var L := K.keys(); L.sort_custom(func(a, b): return K[a] > K[b])
		for x in L: print("SALTO| %d | %s | max %d%% | %s" % [K[x], x, int(tam[x] * 100), ej[x]])
		return true
	return false
