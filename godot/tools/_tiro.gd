extends SceneTree
# Marcas del tiro: cuadro 40 tiro fuerte, cuadro 90 súper tiro
var s; var n := 0
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_dt: float) -> bool:
	n += 1
	if s.get("sim") == null: return true
	var m = s.sim
	if n == 40 or n == 95:
		var p = m.fieldOf(0)[0]
		for q in m.players:
			if not q.gk: q.x = -26.0 + q.idx; q.z = 13.0 * (1 if q.team else -1); q.vx = 0.0; q.vz = 0.0
		p.x = -4.0; p.z = -5.0 if n == 40 else 3.0; m.take(p); m.ball.x = p.x + .6; m.ball.z = p.z; m.ball.y = .4
		p.face = PI / 2; p.windK = null; p.queue = null
		if n == 95: m.superNext[0] = true
		m.shoot(p, 1.0)
	return n >= int(OS.get_environment("CUADROS"))
