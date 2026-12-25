extends SceneTree
var s; var n := 0
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(dt: float) -> bool:
	if s and s.sim: s.sim.AI0 = true
	n += 1
	if n % 300 == 0: print("cuadro ", n, " marcador ", s.sim.score)
	return n >= int(OS.get_environment("CUADROS"))
