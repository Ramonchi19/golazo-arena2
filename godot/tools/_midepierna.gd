extends "res://tools/_vercaida.gd"
# v353: mide la rodilla YA en el juego (después de mezclas e IK): eje, cuánto dobla y saltos por cuadro
var ant := {}; var R := {}
func _process(d: float) -> bool:
	var fin: bool = super(d)
	if n < 3 or fin:
		if fin:
			for k in R: print(k, "  ", R[k])
		return fin
	var j := (n - 2) / DUR; var f := (n - 2) % DUR
	for i in ts.size():
		var s: Skeleton3D = ts[i].skel; s.force_update_all_bone_transforms()
		for l in ["Left", "Right"]:
			var a := s.find_bone(l + "UpLeg"); var b := s.find_bone(l + "Leg")
			var g0 := s.get_bone_global_rest(a).basis.orthonormalized(); var L := s.get_bone_pose(b).basis.orthonormalized(); var rl := s.get_bone_rest(b).basis.orthonormalized()
			var q := (g0 * L * rl.inverse() * g0.inverse()).get_rotation_quaternion(); var v := q.get_axis() * wrapf(q.get_angle(), -PI, PI) * 57.3
			var gm := (s.get_bone_global_pose(a).basis.orthonormalized() * g0.inverse()).get_rotation_quaternion()
			var u := s.get_bone_global_rest(b).origin - s.get_bone_global_rest(a).origin; var eje := u.cross(Vector3(0, 0, -1)).normalized(); if eje.x < 0: eje = -eje
			var fuera := (v - eje * v.dot(eje)).length(); var key: String = "%s %s" % [ids[i], cl[j]]; var kk: String = key + l
			if not R.has(key): R[key] = {"fuera": 0.0, "cf": 0, "salto_rod": 0.0, "cr": 0, "salto_muslo": 0.0, "cm": 0}
			var r: Dictionary = R[key]
			if fuera > r.fuera: r.fuera = snappedf(fuera, .1); r.cf = f
			if ant.has(kk) and f > 0:
				var dr: float = (v - ant[kk][0]).length(); var dm: float = rad_to_deg(gm.angle_to(ant[kk][1]))
				if dr > r.salto_rod: r.salto_rod = snappedf(dr, .1); r.cr = f
				if dm > r.salto_muslo: r.salto_muslo = snappedf(dm, .1); r.cm = f
			ant[kk] = [v, gm]
	return false
