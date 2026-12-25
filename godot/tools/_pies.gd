extends SceneTree
# patinado de pies: velocidad horizontal del pie de apoyo (el más bajo) mientras corre; ideal = 0
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	await process_frame
	s.sim.AI0 = true; s.set_process(false)
	var acc := {}; var prev := {}
	for k in 3600:
		s.sim.update(1.0 / 60); s.sim.T += 1.0 / 60; s._sync(1.0 / 60)
		for p in s.sim.players:
			var t = s.titans[p]
			if not (t.cur in ["jog", "sprint", "trot"]) or s.T < t.lock_until: prev.erase(p); continue
			var sk: Skeleton3D = t.skel
			var lf: int = sk.find_bone("LeftFoot"); var rf: int = sk.find_bone("RightFoot")
			if lf < 0: lf = sk.find_bone("LeftToeBase")
			var L: Vector3 = sk.global_transform * sk.get_bone_global_pose(lf).origin; var R: Vector3 = sk.global_transform * sk.get_bone_global_pose(rf).origin
			var lo: Vector3 = L if L.y < R.y else R; var lado := 0 if L.y < R.y else 1
			var pv = prev.get(p)
			prev[p] = [lo, lado, t.position]
			if pv == null or pv[1] != lado: continue
			var bvec := Vector2(t.position.x - pv[2].x, t.position.z - pv[2].z) * 60.0; var bv := bvec.length()
			var rel := Vector2(lo.x - pv[0].x, lo.z - pv[0].z) * 60.0 - bvec   # velocidad del pie respecto al cuerpo
			var fv: float = -rel.dot(bvec.normalized())   # cuánto va el pie hacia atrás (debería igualar al cuerpo)
			if fv < .3: continue
			if bv < 1.0: continue
			var key: String = "%s %s" % [Titan.group_of(t.id), t.cur]
			var a: Array = acc.get(key, [0.0, 0.0, 0]); a[0] += fv; a[1] += bv; a[2] += 1; acc[key] = a
	for k2 in acc:
		var a: Array = acc[k2]; print("PIES ", k2, " pie_atras ", snappedf(a[0] / a[2], .01), " cuerpo ", snappedf(a[1] / a[2], .01), " factor ", snappedf(a[1] / a[0], .01), " n ", a[2])
	quit()
