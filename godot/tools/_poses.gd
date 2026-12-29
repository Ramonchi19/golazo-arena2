extends SceneTree
# v357: compara poses de dos titanes. IDS=gigante,campeon  CLIPS=idle,shoot_power@.4   (un cuadro por clip)
var ts := []; var n := 0; var cl := OS.get_environment("CLIPS").split(",")
func _init():
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.25, .5, .2); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .5; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 25, 0); root.add_child(l)
	var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); var mi := MeshInstance3D.new(); mi.mesh = pm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.3, .55, .2); mi.material_override = mt; root.add_child(mi)
	for i in OS.get_environment("IDS").split(",").size(): var t := Titan.new(); root.add_child(t); ts.append(t)
	var c := Camera3D.new(); root.add_child(c); c.fov = 32; c.look_at_from_position(Vector3(0, 3.2, 10.5), Vector3(0, 1.3, 0))
func _process(_d):
	n += 1
	if n == 1:
		for i in ts.size(): ts[i].setup(OS.get_environment("IDS").split(",")[i]); ts[i].position = Vector3((i - (ts.size() - 1) / 2.0) * 3.8, 0, 0); ts[i].rotation.y = .7
		return false
	if n - 2 >= cl.size(): return true
	var c: PackedStringArray = cl[n - 2].split("@")
	for t in ts:
		t.lock_until = 0.0; t.play_once(c[0], 0.0); t.ap.seek(t.ap.current_animation_length * (float(c[1]) if c.size() > 1 else .5), true); t.step(.0001)
	return false
