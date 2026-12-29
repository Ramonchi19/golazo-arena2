extends SceneTree
# pasos por segundo: cruces de los pies en la animación pura × la velocidad de animación. Muestra también cuántos pasos trae cada clip
var n := 0; var ts := {}
func _init():
	for id in OS.get_environment("IDS").split(","): var t := Titan.new(); root.add_child(t); ts[id] = t
func _process(_d):
	n += 1
	if n == 1:
		for id in ts: ts[id].setup(id)
		return false
	for id in ts:
		var t: Titan = ts[id]; var s := ""
		for an in ["sprint", "jog", "trot"]:
			if not t.has_anim(an): continue
			t.goA(an, {"fade": 0.0}, 0.0); var m: Dictionary = t.meta(an); var hh: float = t.hips_rest.y * t.model.scale.y
			var nat := maxf(.5, Vector2(m.root[0], m.root[1]).length() / float(m.dur) * hh) if m.has("root") else (3.4 if an == "jog" else 7.6)
			var paso: float = 1.0 if m.has("uth") else {"atl jog": 1.22, "gra jog": 1.22, "med jog": 1.15, "peq jog": 1.34, "peq trot": 1.03, "atl sprint": 1.37, "gra sprint": 1.38, "med sprint": 1.12, "peq sprint": 1.22}.get(Titan.group_of(id) + " " + an, 1.0)
			var L := t.ap.current_animation_length; var a := t.skel.find_bone("LeftFoot"); var b := t.skel.find_bone("RightFoot"); var pr := 0.0; var c := 0; var mx := 0.0; var D := []
			for i in 240:
				t.ap.seek(fmod(L * i / 240.0, L), true); D.append(t.skel.get_bone_global_pose(a).origin.z - t.skel.get_bone_global_pose(b).origin.z); mx = maxf(mx, absf(D[-1]))
			for i in 480:
				var df: float = D[i % 240]
				if absf(df) > mx * .35:
					if df * pr < 0 and i >= 240: c += 1
					pr = df
			s += " | %s x%d" % [an, c]
			for V in ([6.0, 7.3, 8.5] if an == "sprint" else [3.0, 4.2]):
				var viejo := clampf(V / nat * paso, .6, 1.4); s += "  %.1f: %.1f>%.1f" % [V, c / L * viejo, c / L * (viejo if t.prop.has(an) else t.ritmo(an, V))]
		print("RIT ", id, s)
	return true
