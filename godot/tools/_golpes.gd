extends SceneTree
# v354: choca a dos titanes con velocidades dadas dentro del partido, para ver hacia dónde y cómo sale. CASOS=pega>recibe:vx,vz:dx,dz:pw:tipo[:forzada];...  (uno cada CADA cuadros)
var s; var n := 0; var cs: PackedStringArray; var CADA := 100; var Z0 := float(OS.get_environment("Z0")); var vic
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s); cs = OS.get_environment("CASOS").split(";")
	if OS.get_environment("CADA") != "": CADA = int(OS.get_environment("CADA"))
func peso(eq: int, cual: String):
	var L := []
	for p in s.sim.players:
		if p.team == eq and not p.gk: L.append(p)
	L.sort_custom(func(a, b): return s.sim.masaDe(a) < s.sim.masaDe(b))
	return L[0] if cual == "chico" else (L[-1] if cual == "grande" else L[L.size() / 2])
func _process(_dt: float) -> bool:
	if s and s.sim: s.sim.AI0 = true
	n += 1
	if s.sim: s.sim.aiT0 = 9.0   # sin poderes de la IA en la prueba
	if n == 5: print("EQUIPOS ", s.sim.players.map(func(p): return [p.team, p.card.id, s.sim.masaDe(p)]))
	if n < 40: return false
	var j := (n - 40) / CADA; var f := (n - 40) % CADA
	if j >= cs.size(): return true
	var P := cs[j].split(":"); var qu := P[0].split(">"); var V := P[1].split(","); var D := P[2].split(","); var a = peso(1, qu[0]); var b = peso(0, qu[1])
	if f < 12:   # los dos vienen corriendo
		var t := (12 - f) / 30.0; b.stun = 0.0; b.tumb = 0; b.chqCD = 1.0; a.chqCD = 1.0; b.star = 0; b.flyY = 0.0
		b.x = -2.0 - float(V[0]) * t; b.z = Z0 - float(V[1]) * t; b.vx = float(V[0]); b.vz = float(V[1])
		if b.vx or b.vz: b.face = atan2(b.vx, b.vz)
		a.vx = float(D[0]) * 8; a.vz = float(D[1]) * 8; a.x = -2.0 - a.vx * t - float(D[0]) * 1.0; a.z = Z0 - a.vz * t - float(D[1]) * 1.0; a.face = atan2(a.vx, a.vz); a.stun = 0.0; a.act = null
		for p in s.sim.players:
			if p != a and p != b and not p.gk and Vector2(p.x + 2, p.z).length() < 9: p.z = 9.0 if p.z > 0 else -9.0; p.x = -14.0 + 3.0 * p.idx
	if f == 12:
		var pw := float(P[3]); var g: String = P[4]
		if s.sim.knock(b, float(D[0]), float(D[1]), (7.5 if g == "barrida" else 12.0) * a.fisMul * (1 + .4 * pw), .8):
			s.sim.embestido(b, float(D[0]), float(D[1]), pw, g, a)
			if P.size() > 5:
				for i in 60:
					if b.tumQ == P[5]: break
					b.vx = float(D[0]) * 12; b.vz = float(D[1]) * 12; s.sim.embestido(b, float(D[0]), float(D[1]), pw, g, a)
		s.sim._fx("golpe", [(a.x + b.x) / 2, (a.z + b.z) / 2, float(D[0]), float(D[1]), 1.2, int(OS.get_environment("NIVEL")) if OS.get_environment("NIVEL") != "" else 1 + j % 3])
		a.vx *= .4; a.vz *= .4; vic = b; print("CASO ", j, " ", a.card.id, ">", b.card.id, " ", b.tumQ, " ang ", snappedf(rad_to_deg(b.tumF), 1), " K ", snappedf(b.tumK, .01), " dist ", snappedf(b.tumK * absf(b.tumC.z[-1]), .1) if b.tumb > 0 else 0)
	OS.set_environment("CAM_PUNTO", "%f,%f" % [lerpf(-2.0, b.x, .6), b.z * .6]); return false
