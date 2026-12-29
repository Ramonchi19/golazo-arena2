extends SceneTree
# Métricas sin gráficos (N partidos): godot --headless --path . -s tools/_bolas.gd
class V:
	var r := 0; var g := 0
	func raya(_p): r += 1
	func golpe(_a, _b, _c, _d, _e, _f, _g = 0): g += 1
	func regate_fx(p): p.regCD0 = 1.0; reg += 1
	var reg := 0
func _init():
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json")); var C: Dictionary = D.cards; var P := Partida.datos()
	var sq0 := {"gk": C[P.gk], "f": P.f.map(func(i): return C[i]), "form": P.form}; var sq1 := {"gk": C[D.opp.gk], "f": D.opp.f.map(func(i): return C[i]), "form": "diamante"}
	for q in maxi(1, int(OS.get_environment("N"))):
		seed(q + 1); var s := Sim.new(); var v := V.new(); s.fx = v; s.AI0 = true
		s.new_match(sq0, sq1, "normal", ["bomba", "cascara", "rayo", "turbo"], ["cascara", "bolapicos", "bomba", "superbalon", "tornado", "escudo"])
		var n := 0; var suma := 0; var c3 := 0; var sep := 0.0; var nan := 0
		while s.state == "play" and n < 20000:
			s.update(Sim.SIM_STEP); s.T += Sim.SIM_STEP; n += 1
			for p in s.players:
				p.flyY = 0.0
				if is_nan(p.x) or absf(p.x) > 40: nan += 1
			var cerca := 0; var mn := 99.0
			for p in s.players:
				if not p.gk and Sim.hypot(p.x - s.ball.x, p.z - s.ball.z) < 2.5: cerca += 1
				for o in s.players:
					if o != p and o.team == p.team and not o.gk and not p.gk: mn = minf(mn, s.d2(p, o))
			suma += cerca; sep += mn; c3 += 1 if cerca >= 3 else 0
		print(s.tipos_c)
		print("marcador %s  BLOQ %d  CHOQ %d  REG %d  RAYAS %d  GOLPES %d  cerca prom %.2f  3+ %.1f%%  sepMin %.2f  malos %d" % [s.score, s.bloqueos, s.choques, v.reg, v.r, v.g, float(suma) / n, 100.0 * c3 / n, sep / n, nan])
	quit()
