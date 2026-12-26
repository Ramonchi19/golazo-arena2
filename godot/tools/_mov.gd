extends SceneTree
# Revisar movimiento: MODO=regates|choques|entradas|barridas|partido, CUADROS=n
var s; var n := 0; var md := OS.get_environment("MODO"); var fijo := {}
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func pon(p, x, z, vx, vz): p.x = float(x); p.z = float(z); p.vx = float(vx); p.vz = float(vz); p.stun = 0.0; p.act = null; p.recover = 0.0; p.flyY = 0.0; p.face = atan2(p.vx, p.vz)
func _process(_dt: float) -> bool:
	n += 1; var m = s.sim
	if n < 40: return false   # pasa la pausa del saque
	var yo = m.fieldOf(0); var el = m.fieldOf(1); var b = m.ball
	if md == "partido": m.AI0 = true; return n >= int(OS.get_environment("CUADROS"))
	var c := (n - 40) % 60; var v := (n - 40) / 60
	if c == 0:   # acomoda la jugada
		for p in m.players:
			if not p.gk: pon(p, -20 + p.idx, 14 * (1 if p.team == 0 else -1), 0, 0)
		var a = yo[v % yo.size()]; var r = el[v % el.size()]; fijo = {"a": a, "r": r}
		if md == "regates": pon(a, -7, 0, 6, 0); pon(r, 3, 0, -2, 0); m.take(a); b.x = -6.4; b.z = 0.0; a.regCD = 0.0
		elif md == "choques": pon(a, -5, .2, 7, 0); pon(r, 5, 0, -7, 0); b.owner = null; b.x = 0.0; b.z = 9.0; b.vx = 0.0; b.vz = 0.0
		else: pon(r, 0, 0, 4, 0); m.take(r); b.x = .6; b.z = 0.0; r.regCD = 9.0; pon(a, -1.5, 3.2, 0, -5)
	var A = fijo.get("a"); var R = fijo.get("r")
	if A == null: return false
	m.setCtrl(0, A); m.joy.x = 0.0; m.joy.y = 0.0
	if md == "regates":
		m.joy.y = -1.0
		if c >= 20 and c < 32: m.joy = [{"x": 1.0, "y": -.25}, {"x": 0.0, "y": -1.0}, {"x": .3, "y": 1.0}, {"x": -1.0, "y": -.25}][v % 4]
		if c == 21: m.simBtnDown(0, "r")
	elif md == "choques":
		if c < 30 and A.stun <= 0 and R.stun <= 0 and not (A.chqCD > 0): A.vx = 7.0; R.vx = -7.0; A.vz = 0.0; R.vz = 0.0; R.z = A.z + .15
	elif c == 8:
		m.startAct(A, "body" if md == "entradas" else "slide", R.x + R.vx * .15 - A.x, R.z - A.z, 1.0 if v % 2 else .3)
	return n >= int(OS.get_environment("CUADROS"))
