extends SceneTree
# v350: catálogo de caídas, una tras otra. TIPOS=espalda,lado,... PEGA=indice CAE=indice INTER=1
var s; var n := 0; var ult := 0; const DUR := 84
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_dt: float) -> bool:
	n += 1; var m = s.sim
	if n < 40: return false
	var T: PackedStringArray = OS.get_environment("TIPOS").split(","); var v := (n - 40) / DUR; var c := (n - 40) % DUR
	if v >= T.size(): return true
	var q := T[v]; var a = m.fieldOf(0)[int(OS.get_environment("PEGA"))]; var r = m.fieldOf(1)[int(OS.get_environment("CAE"))]
	if OS.get_environment("INTER") == "1": var w = a; a = r; r = w
	for p in m.players:
		if p != a and p != r and not p.gk: p.x = -24.0 + p.idx * 1.5; p.z = 11.0 * (1 if p.team == 0 else -1); p.vx = 0.0; p.vz = 0.0
	var muro := q.begins_with("muro"); var z0: float = 14.6 if muro else 0.0
	if c == 0:
		for p in [a, r]: p.stun = 0.0; p.tumb = 0; p.tropT = 0.0; p.act = null; p.recover = 0.0; p.flyY = 0.0; p.vx = 0.0; p.vz = 0.0
		m.ball.owner = null; m.ball.x = -9.0; m.ball.z = 6.0; m.ball.vx = 0.0; m.ball.vz = 0.0; a.z = z0 - 5.6; r.z = z0 - 2.6; ult = r.tumN; print("CUADRO ", n, " ", q)
	if c < 16 and r.stun <= 0:
		a.x = 0.0; r.x = 0.0; a.chqCD = 1.0; r.chqCD = 1.0; r.regCD = 9.0; r.dodge = -9.0; r.vx = 0.0; r.vz = 0.0
		r.face = PI if q in ["espalda", "senton", "muroe"] else (-PI / 2 if q == "lado" else 0.0)
		if c < 6: a.face = 0.0; a.vx = 0.0; a.vz = 5.0
	if c == 6: m.startAct(a, "slide" if q in ["barrida", "maroma"] else "body", 0.0, 1.0, .9 if q in ["maroma", "trompo", "muro", "muroe"] else .3)
	if ult >= 0 and c < 40 and (r.tumN != ult or c == 13):
		ult = -1; r.tumK = 1.0; m._tumba(r, 0.0, "frente" if q == "muro" else ("espalda" if q == "muroe" else q), .9 if q in ["maroma", "trompo"] else .3)
	if c > 25: a.vx = 0.0; a.vz = 0.0
	return false
