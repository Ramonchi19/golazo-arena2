extends SceneTree
class V:
	var r := 0
func ang(a, b): return absf(fposmod(a - b + PI, TAU) - PI)
func _init():
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json")); var C: Dictionary = D.cards; var P := Partida.datos()
	var sq0 := {"gk": C[P.gk], "f": P.f.map(func(i): return C[i]), "form": P.form}; var sq1 := {"gk": C[D.opp.gk], "f": D.opp.f.map(func(i): return C[i]), "form": "diamante"}
	var rec := 0; var cur := 0; var seco := 0; var tot := 0; var gir := []; var vmin := []; var wmax := []; var esp := []
	for q in 3:
		seed(q + 1); var s := Sim.new(); s.fx = V.new(); s.AI0 = true
		s.new_match(sq0, sq1, "normal", [], [])
		var H := {}; var n := 0
		while s.state == "play" and n < 15000:
			s.update(Sim.SIM_STEP); s.T += Sim.SIM_STEP; n += 1
			for p in s.players:
				p.flyY = 0.0
				if p.gk: continue
				if not H.has(p): H[p] = []
				var ok: bool = not (p.stun > 0) and p.act == null
				H[p].append([p.vx, p.vz, ok])
		print("maniobras ", s.manio, " marcador ", s.score, " choques ", s.choques); var N := int(round(.5 / Sim.SIM_STEP)); var h := int(round(1.0 / Sim.SIM_STEP))
		for p in H:
			var a: Array = H[p]; var i := N
			while i < a.size() - N:
				var u = a[i - N / 2]; var w = a[i + N / 2]
				var su = Vector2(u[0], u[1]); var sw = Vector2(w[0], w[1])
				if su.length() > 3 and sw.length() > 3 and u[2] and w[2] and a[i][2]:
					var d := rad_to_deg(absf(su.angle_to(sw))); tot += 1
					if d < 6: rec += 1
					elif d < 40: cur += 1
					else:
						seco += 1; var mn := 99.0; var wm := 0.0
						for k in range(i - N / 2, i + N / 2):
							var x := Vector2(a[k][0], a[k][1]); var y := Vector2(a[k + 1][0], a[k + 1][1]); mn = minf(mn, x.length())
							if x.length() > 1: wm = maxf(wm, absf(x.angle_to(y)) / Sim.SIM_STEP)
						vmin.append(mn / ((su.length() + sw.length()) / 2)); wmax.append(rad_to_deg(wm))
				i += N / 4
	vmin.sort(); wmax.sort()
	print("IA: recto<6g/.5s %.0f%%  curva 6-40 %.0f%%  giro>40 %.0f%%  velMin en giro mediana %.2f  giro max mediana %d g/s" % [100.0 * rec / tot, 100.0 * cur / tot, 100.0 * seco / tot, vmin[vmin.size() / 2], wmax[wmax.size() / 2]])
	# jugador controlado: escalón de 90 y 180, y arranque/frenada
	for g in [45, 90, 135, 180]:
		for bal in [false]:
			var s := Sim.new(); s.fx = V.new(); s.new_match(sq0, sq1, "normal", [], [])
			var u = s.user; for p in s.players: if p != u: p.x = -28.0; p.z = 14.0; p.stun = 99.0
			s.ball.owner = null; s.ball.x = 28.0; s.ball.z = -14.0; u.x = -10.0; u.z = 0.0; u.stun = 0.0; var t := 0.0; var t9 := -1.0; var vm := 99.0; var tr := -1.0; var x0 := Vector2(); var vfull := 0.0; var ta := -1.0
			while t < 2.4:
				var a := 0.0 if t < .999 else deg_to_rad(g)
				s.joy.x = sin(a); s.joy.y = -cos(a); s.ball.x = 28.0; s.ball.z = -14.0; s.ball.owner = null
				s.stepPlayerTest(u) if s.has_method("stepPlayerTest") else s.updatePlayer(u, Sim.SIM_STEP); t += Sim.SIM_STEP
				var v := Vector2(u.vx, u.vz); var sp := v.length()
				if t < 1.0:
					vfull = maxf(vfull, sp); if g == 45 and int(t * 60) % 3 == 0 and t < .5: printraw(snappedf(sp, .1), " ")
					if ta < 0 and sp > 6.0: ta = t
					if absf(t - 1.0) < .02: x0 = Vector2(u.x, u.z)
				else:
					vm = minf(vm, sp); var dir := Vector2(cos(a), sin(a))
					if a > 0 and t9 < 0 and sp > 5 and rad_to_deg(absf(v.angle_to(dir))) < 8: t9 = t - 1.0
			print("GIRO %d: tarda %.2f s, velocidad minima %.0f%%, arranque a 6 m/s %.2f s, tope %.1f" % [g, t9, 100 * vm / vfull, ta, vfull])
	print("fin"); quit()
