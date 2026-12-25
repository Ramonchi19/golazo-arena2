extends SceneTree
func _init():
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json")); var C: Dictionary = D.cards
	var sq0 := {"gk": C[D.squad.gk], "f": D.squad.f.map(func(i): return C[i]), "form": D.squad.get("form", "diamante")}
	var sq1 := {"gk": C[D.opp.gk], "f": D.opp.f.map(func(i): return C[i]), "form": "diamante"}
	var s := Sim.new(); s.new_match(sq0, sq1, "normal", [], [])
	var K := ["shotErr", "shotMul", "passErr", "speed", "maxSp", "acc", "gkReact", "tackle", "lvl"]
	var out := []
	for q in s.players:
		if q.gk: out.append(s.gkP(q))
	print(JSON.stringify(out)); quit()
