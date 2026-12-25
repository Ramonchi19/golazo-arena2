extends SceneTree
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.sim.AI0 = true
	var c := {"slide": 0, "body": 0, "shove": 0, "pide": 0, "side": 0, "goles": 0, "stun": 0}
	var prev := {}
	var N := int(OS.get_environment("N"))
	for k in N:
		s.sim.update(1.0 / 60); s.sim.T += 1.0 / 60
		if k % 2 == 0: s._sync(1.0 / 30)
		for p in s.sim.players:
			var pv: Dictionary = prev.get(p, {})
			if p.act == "slide" and pv.get("act") != "slide": c.slide += 1
			if p.act == "body" and pv.get("act") != "body": c.body += 1
			if p.shoveT > 0 and pv.get("sh", 0.0) <= 0: c.shove += 1
			if p.pide > .85 and pv.get("pide", 0.0) <= .85: c.pide += 1
			if p._sideT > .25 and pv.get("side", 0.0) <= .25: c.side += 1
			if p.stun > 0 and pv.get("stun", 0.0) <= 0: c.stun += 1
			prev[p] = {"act": p.act, "sh": p.shoveT, "pide": p.pide, "side": p._sideT, "stun": p.stun}
			if p.shoveT > 0: p.shoveT -= 1.0 / 60
	print("STATS ", c, " score ", s.sim.score, " T ", s.sim.T)
	quit()
