extends SceneTree
# v356: pone a un titán (o varios) a correr con una palanca simulada, de cerca. IDS, GUION="s:ang,..." (segundo:ángulo o x=soltar), CON=1 con balón
var s; var n := 0; var P := []; var gu := []; var U = null; var pa := []; var pat := {}
func _init():
	seed(3); var q := OS.get_environment("QUIEN"); var D := Partida.datos(); var L: Array = D.f; if q != "" and not q in L: L[0] = q; D.f = L
	if D.gk == q: D.gk = "muralla" if q != "muralla" else "gigante"
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
	for g in OS.get_environment("GUION").split(","): var a := g.split(":"); gu.append([float(a[0]), a[1]])
func _process(_d: float) -> bool:
	n += 1
	if n < 3: return false
	var S0 = s.sim
	if U == null:
		U = S0.user
		for p in S0.players: if p.team == 0 and not p.gk and p.card.id == OS.get_environment("QUIEN"): U = p
	var u = U; S0.user = u; u.stun = 0.0
	if n == 3:
		S0.AI0 = false
		for p in S0.players:
			if p != u: p.x = -30.0 + p.idx; p.z = 15.0 * (1 if p.team == 0 else -1); p.stun = 999.0
		u.x = float(OS.get_environment("X0")); u.z = 0.0; u.vx = 0.0; u.vz = 0.0; u.face = PI / 2
	s.joy_touch = 0; S0.CTRL_LOCK = [true, true]; S0.time = 60.0; S0.pause = 0.0; S0.user = u
	for p in S0.players:
		p.star = 0.0
		if p != u: p.stun = 999.0; p.x = -31.0 + p.idx * .5; p.z = 15.0 * (1 if p.team == 0 else -1); p.vx = 0.0; p.vz = 0.0
	S0.user = u
	if OS.get_environment("CON") == "": S0.ball.owner = null; S0.ball.x = 31.0; S0.ball.z = 15.0; S0.ball.vx = 0.0; S0.ball.vz = 0.0
	elif S0.ball.owner != u and n < 6: S0.ball.owner = u; S0.ball.x = u.x + .5; S0.ball.z = u.z
	var tt: Titan = s.titans[u]; var pf := []
	for q in ["LeftFoot", "RightFoot"]: pf.append(tt.skel.global_transform * tt.skel.get_bone_global_pose(tt.skel.find_bone(q)).origin)
	if not pa.is_empty():
		var i := 0 if pf[0].y < pf[1].y else 1   # el pie de apoyo: el más bajo
		var d := Vector2(pf[i].x - pa[i].x, pf[i].z - pa[i].z).length() * 30.0; var k := tt.cur
		if absf(pf[i].y - pa[i].y) < .03: if not pat.has(k): pat[k] = []
		if absf(pf[i].y - pa[i].y) < .03: pat[k].append(d)
	pa = pf
	if n == int(OS.get_environment("CUADROS")):
		for k in pat: pat[k].sort(); print("PATINA ", k, " mediana ", snappedf(pat[k][pat[k].size() / 2], .01), " p80 ", snappedf(pat[k][int(pat[k].size() * .8)], .01), " m/s")
	var t := (n - 30) / 30.0; var a := "x"
	for g in gu: if t >= g[0]: a = g[1]
	if a == "x": S0.joy.x = 0.0; S0.joy.y = 0.0
	else: var r := deg_to_rad(float(a)); S0.joy.x = sin(r); S0.joy.y = -cos(r)
	OS.set_environment("CAM_PUNTO", "%f,%f" % [u.x + u.vx * .3 - .6, u.z + u.vz * .3])
	if n % 6 == 0 and OS.get_environment("DBG") != "": print(snappedf(t, .01), " ", s.titans[u].cur, " v ", snappedf(Vector2(u.vx, u.vz).length(), .1), " dueño ", S0.ball.owner == u)
	return n >= int(OS.get_environment("CUADROS"))
