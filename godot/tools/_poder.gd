extends SceneTree
# Lanza un poder (PODER=bomba|meteorito|rayo|tornado) cerca del centro y deja la cámara fija ahí. Para revisar efectos.
var s; var n := 0; var seg = null
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(dt: float) -> bool:
	if s and s.sim: s.sim.AI0 = true
	n += 1
	if n == 38 and OS.get_environment("JUNTAR") != "":   # prueba: junta a 4 rivales dentro de la zona
		var k := 0
		for p in s.sim.players:
			if p.team != 1 and not p.gk and k < 4: p.x = 3.0 + cos(k * 1.6) * 2.6; p.z = 2.0 + sin(k * 1.6) * 2.6; k += 1
	var px := 3.0; var pz := 2.0
	if OS.get_environment("SOBRE") != "":   # prueba: lanza encima/adelante de un rival (para trampas)
		for p in s.sim.players:
			if p.team == 0 and not p.gk: var adel := float(OS.get_environment("SOBRE")); px = p.x + p.vx * adel; pz = p.z + p.vz * adel; break
	if n == 40:
		s.sim.castSpell(OS.get_environment("PODER"), 1, px, pz)
		if OS.get_environment("SOBRE") != "": OS.set_environment("CAM_PUNTO", "%f,%f" % [px, pz])
	if OS.get_environment("PISA") != "" and n == 75:   # prueba: un rival pisa la cáscara
		for tr in s.sim.traps:
			for p in s.sim.players:
				if p.team == 0 and not p.gk: p.x = tr.x - 2.5; p.z = tr.z; p.vx = 6.0; p.vz = 0.0; break
	if OS.get_environment("JUNTAR") == "2" and n >= 40 and n < 110:   # prueba: 3 rivales de campo quietos alrededor de donde cae
		var k2 := 0
		for p in s.sim.fieldOf(0):
			if k2 < 3 and p.stun <= 0 and not (p.tumN > 0): p.x = 3.0 + cos(k2 * 2.1) * 1.9; p.z = 2.0 + sin(k2 * 2.1) * 1.9; p.vx = 0.0; p.vz = 0.0
			k2 += 1
	if OS.get_environment("CAM_PORTERO") != "" and n > 2:
		var k = s.sim.keeperOf(1); OS.set_environment("CAM_PUNTO", "%f,%f" % [k.x, k.z])
	if OS.get_environment("SIGUE") == "caido":   # sigue a uno que se cayó, hasta que ya va corriendo
		for p in s.sim.players:
			if seg == null and not p.gk and p.tumb > 0 and p.team == 0: seg = p
		if seg != null: OS.set_environment("CAM_PUNTO", "%f,%f" % [seg.x, seg.z])
	if OS.get_environment("SIGUE") != "":
		for e in s.sim.effects:
			if (e.type == "spike" or e.type == "tornado") and not e.done: OS.set_environment("CAM_PUNTO", "%f,%f" % [e.x, e.z])
	if n == int(OS.get_environment("CUADROS")) - 1: print("CAIDAS ", s.sim.tipos_c)
	return n >= int(OS.get_environment("CUADROS"))
