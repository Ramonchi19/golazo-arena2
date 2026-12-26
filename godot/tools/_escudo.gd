extends SceneTree
# Escudo: lo pone en la portería rival (o EQ=0 la propia) y le tira balones. Para revisar.
var s; var n := 0
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_dt: float) -> bool:
	n += 1; var m = s.sim
	if m: m.AI0 = true
	var t := 1
	if n == 30: m.castSpell("escudo", t, 0, 0)
	if n == 34 and m.shield[t] <= 0: m.shield[t] = 7.0; m.vx("shield", [t, 7])
	if n in [50, 85, 120]:
		var d := float(m.dirOf(t)); var b = m.ball; b.owner = null
		b.x = -d * (m.L - 13); b.z = [0, 2.5, -2.0][[50, 85, 120].find(n)]; b.y = 1.2; b.vx = -d * 26.0; b.vy = 3.0; b.vz = 0.0
	return n >= int(OS.get_environment("CUADROS"))
