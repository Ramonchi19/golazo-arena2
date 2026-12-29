extends SceneTree
# v353: ¿la regla de "cada pie a su lado" tuerce otras animaciones? compara la rodilla con y sin agregados del juego
var t: Titan; var n := 0; var L := []; var r := {}
func _init(): t = Titan.new(); root.add_child(t)
func q(l: String) -> Quaternion: return t.skel.get_bone_pose_rotation(t.skel.find_bone(l + "Leg"))
func _process(_d: float) -> bool:
	n += 1
	if n == 1: t.setup(OS.get_environment("IDS")); for a in t.ap.get_animation_list():
		if not a in Titan.IK_ANIMS and not a.begins_with("c/"): L.append(a)
	if n < 3: return false
	var j := (n - 3) / 40; if j >= L.size():
		var o := r.keys(); o.sort_custom(func(a, b): return r[a] > r[b]); for a in o: print(a, " ", snappedf(r[a], .1))
		return true
	var f := (n - 3) % 40; if f == 0: t.play_once(L[j], 0.0)
	t.step(1 / 30.0); var an := t.ap.get_animation(L[j]); var pos := t.ap.current_animation_position
	if f < 2: return false
	for k in an.get_track_count():
		var p := String(an.track_get_path(k))
		if an.track_get_type(k) == Animation.TYPE_ROTATION_3D and (p.ends_with(":LeftLeg") or p.ends_with(":RightLeg")):
			r[L[j]] = maxf(r.get(L[j], 0.0), rad_to_deg(an.rotation_track_interpolate(k, pos).angle_to(q(p.get_slice(":", 1).trim_suffix("Leg")))))
	return false
