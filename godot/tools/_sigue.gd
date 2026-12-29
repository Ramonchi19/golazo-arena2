extends SceneTree
# v356: sigue de cerca a un titán en un partido normal (IDX, EQ) y apunta su recorrido. Para revisar cómo corre y gira
var s; var n := 0; var F := []
func _init():
	seed(7); s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_d: float) -> bool:
	if s and s.sim: s.sim.AI0 = true; s.sim.aiT0 = 9.0
	n += 1
	if n < 3: return false
	var L: Array = s.sim.players.filter(func(p): return not p.gk and p.team == int(OS.get_environment("EQ"))); var p = L[int(OS.get_environment("IDX"))]
	OS.set_environment("CAM_PUNTO", "%f,%f" % [p.x, p.z])
	F.append(s.sim.players.filter(func(q): return not q.gk).map(func(q): return [snappedf(q.x, .01), snappedf(q.z, .01), 1 if q.stun > 0 or q.act else 0]))
	if n >= int(OS.get_environment("CUADROS")):
		var f := FileAccess.open("/tmp/camino.json", FileAccess.WRITE); f.store_string(JSON.stringify(F)); f.close(); print("DE ", p.card.id); return true
	return false
