extends SceneTree
class Lg:
	var n := 0
	func cards_changed(t): n += 1
func _init():
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json")); var C: Dictionary = D.cards
	var sq0 := {"gk": C[D.squad.gk], "f": D.squad.f.map(func(i): return C[i]), "form": D.squad.get("form", "diamante")}
	var sq1 := {"gk": C[D.opp.gk], "f": D.opp.f.map(func(i): return C[i]), "form": "diamante"}
	var out := []; var SH := []; var CR := {"c": 0, "p": 0}; var KD := {}; var RS := []
	for g in int(OS.get_environment("NG") if OS.get_environment("NG") != "" else "8"):
		var s := Sim.new(); var lg := Lg.new(); s.fx = lg; s.AI0 = true; s.new_match(sq0, sq1, OS.get_environment("DIF") if OS.get_environment("DIF") != "" else "normal", ["bomba", "cascara", "rayo", "turbo"], ["cascara", "bolapicos", "bomba", "superbalon", "tornado", "escudo"]); var shots := 0
		var res := {}; var cur = null; var pend := false; var tt := 0.0
		var add := func(k): res[k] = res.get(k, 0) + 1
		for i in 7200:
			var cr0 = s.ball.cross; var pt0 = s.ball.passTo; var b0 = s.ball.isShot; var scb: int = s.score[0] + s.score[1]
			var ks := s.players.filter(func(q): return q.gk); var sv0 := ks.map(func(q): return float(q.saveT))
			s.update(1.0 / 60); s.T += 1.0 / 60
			if s.state != "play": s.state = "play"
			if s.ball.isShot and not b0: shots += 1
			if s.ball.cross and not cr0: CR.c += 1
			if s.ball.passTo and not is_same(s.ball.passTo, pt0): CR.p += 1
			var si = s.ball.shotInfo
			if si is Dictionary and not is_same(si, cur):
				if pend: add.call("otro")
				cur = si; pend = true; tt = 0.0; var c = s.crossAt(Sim.dirOf(si.team) * Sim.L)
				SH.append([snappedf(si.dist, .1), 1 if si.sup else 0, 1 if si.perfect else 0, 1 if si.press else 0, 1 if si.turned else 0, snappedf(absf(c.z), .01) if c else -1, snappedf(c.y, .01) if c else -1, 1 if s.ball.cv else 0])
			if pend:
				tt += 1.0 / 60
				if s.score[0] + s.score[1] > scb: add.call("gol"); pend = false
				elif s.ball.gk: add.call("atrapa"); pend = false
				else:
					for j in ks.size():
						if float(ks[j].saveT) > sv0[j] + .01: add.call("k_" + str(ks[j].saveKind)); pend = false; break
					if pend and tt > 3: add.call("otro"); pend = false
		out.append([s.score, shots, lg.n, res])
	print("GODOT ", out); print("SH ", JSON.stringify(SH)); print("CR ", CR); quit()
