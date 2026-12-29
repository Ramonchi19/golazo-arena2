extends SceneTree
# v348: embestidas de prueba, de izquierda a derecha en pantalla. EQUIPO0=primero pega; CAE=índice del rival; INTER=1 los cambia; FZA=0..1
var s; var n := 0
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_dt: float) -> bool:
	n += 1; var m = s.sim
	if n < 40: return false
	var a = m.fieldOf(0)[0]; var r = m.fieldOf(1)[int(OS.get_environment("CAE"))]
	if OS.get_environment("INTER") == "1": var q = a; a = r; r = q
	for p in m.players:
		if p != a and p != r and not p.gk: p.x = -20.0 + p.idx * 1.5; p.z = 11.0 * (1 if p.team == 0 else -1); p.vx = 0.0; p.vz = 0.0
	var c := (n - 40) % 90; var L: String = ["atras", "frente", "lado"][((n - 40) / 90) % 3]
	if c == 0:
		for p in [a, r]: p.stun = 0.0; p.tumb = 0; p.tropT = 0.0; p.act = null; p.recover = 0.0; p.flyY = 0.0; p.flyVy = 0.0; p.vx = 0.0; p.vz = 0.0
		a.x = 0.0; a.z = -5.5; r.x = 0.0; r.z = -2.6; m.ball.owner = null; m.ball.x = -9.0; m.ball.z = 6.0; m.ball.vx = 0.0; m.ball.vz = 0.0
	if c < 14 and r.stun <= 0:
		a.chqCD = 1.0; r.chqCD = 1.0; r.regCD = 9.0; r.dodge = -9.0; r.face = {"atras": 0.0, "frente": PI, "lado": PI / 2}[L]; r.x = 0.0; r.vx = 0.0; r.vz = 0.0
		if c < 6: a.x = 0.0; a.face = 0.0; a.vx = 0.0; a.vz = 5.0
	if c == 6: m.startAct(a, "body", 0.0, 1.0, float(OS.get_environment("FZA")))
	if c > 25: a.vx = 0.0; a.vz = 0.0
	return n >= int(OS.get_environment("CUADROS"))
