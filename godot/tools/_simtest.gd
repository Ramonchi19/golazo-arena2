extends SceneTree
class Log:
	var n := {}
	func sfx(a, b): n[a] = n.get(a, 0) + 1
	func pop_text(t, x, y, z, c, s): n[t] = n.get(t, 0) + 1
	func goal(team, scorer): n["GOL"] = n.get("GOL", 0) + 1
func _init():
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	var C: Dictionary = D.cards
	var sq0 := {"gk": C[D.squad.gk], "f": D.squad.f.map(func(i): return C[i]), "form": "diamante"}
	var sq1 := {"gk": C[D.opp.gk], "f": D.opp.f.map(func(i): return C[i]), "form": "diamante"}
	var s := Sim.new(); var lg := Log.new(); s.fx = lg; s.AI0 = true
	s.new_match(sq0, sq1)
	var t0 := Time.get_ticks_msec()
	for i in 60 * 125: s.update(1.0 / 60); s.T += 1.0 / 60
	print("TIEMPO ms ", Time.get_ticks_msec() - t0, " marcador ", s.score, " estado ", s.state, " reloj ", s.time)
	var ks := lg.n.keys(); ks.sort_custom(func(a, b): return lg.n[a] > lg.n[b])
	print("EVENTOS ", ks.slice(0, 25).map(func(k): return "%s=%d" % [k, lg.n[k]]))
	quit()
