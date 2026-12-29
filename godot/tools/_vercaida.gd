extends SceneTree
# v351: visor de cerca. IDS=toro,campeon  CLIPS=espalda1,lado1  (un clip tras otro, todos los titanes a la vez). Se mueve lo mismo que en el juego.
var ts := []; var n := 0; var cl: PackedStringArray; var ids: PackedStringArray; var av := {}; var muros := []; var DUR := 96 if OS.get_environment("DUR") == "" else int(OS.get_environment("DUR"))
const ATRAS := ["espalda", "senton", "muroe", "bombae", "puno", "panza", "rebotee", "rueda", "altoe"]
func _init():
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.2, .42, .16); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.8, .85, 1.0); e.ambient_light_energy = .45; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-58, 35, 0); l.light_energy = .9; l.shadow_enabled = true; root.add_child(l)
	for i in 30:   # pasto a franjas para que se note cuánto se arrastra
		var pm := PlaneMesh.new(); pm.size = Vector2(2, 40); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.25, .5, .17) if i % 2 == 0 else Color(.3, .57, .2); var mi := MeshInstance3D.new(); mi.mesh = pm; mi.material_override = mt; mi.position.x = (i - 15) * 2.0; root.add_child(mi)
	cl = OS.get_environment("CLIPS").split(","); ids = OS.get_environment("IDS").split(","); av = JSON.parse_string(FileAccess.get_file_as_string("res://anims/caidas/avance.json"))
	for id in ids:
		var t := Titan.new(); root.add_child(t); ts.append(t)
		var b := BoxMesh.new(); b.size = Vector3(.3, 2.2, 5); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.3, .7, 1.0, .45); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var mi := MeshInstance3D.new(); mi.mesh = b; mi.material_override = mt; root.add_child(mi); muros.append(mi)
	var c := Camera3D.new(); root.add_child(c); c.fov = 30.0; c.name = "Cam"
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		for i in ts.size(): ts[i].setup(ids[i])
		return false
	var j := (n - 2) / DUR; var f := (n - 2) % DUR
	if j >= cl.size(): return true
	var nom := cl[j]; var tp := nom.rstrip("0123456789"); var v := int(nom.trim_prefix(tp)) - 1; var lej := 0.0
	for i in ts.size():
		var t: Titan = ts[i]; var A: Array = av[ids[i]][tp]; var C: Dictionary = A[mini(v, A.size() - 1)]; var q := "%s%d" % [tp, mini(v, A.size() - 1) + 1]; var Z: Array = C.z
		var r0: float = -PI / 2 if tp in ATRAS else (0.0 if tp == "lado" else PI / 2); var s := (f - 6) / 30.0; var ini := float(C.fin) + .12
		var x: float = lerpf(Z[mini(int(maxf(s, 0) * 30), Z.size() - 1)], Z[-1], 0.0); var tot: float = Z[-1]; lej = maxf(lej, tot)
		if f == 0: t.lock_until = 0.0; t.play_once("idle", 0.0); t.rotation.y = r0; t._ik_prev = Vector3(1e3, 0, 0); t._ik_vel = Vector3(); t.set_meta("lv", false)
		if f == 6: t.play_once(t.clip_caida(q, false), .06)
		if s >= ini and not t.get_meta("lv"): t.set_meta("lv", true); t.rotation.y = r0 + float(C.giro); t.play_once(t.clip_caida(q + "_l", false), 0.0, 1.0)
		var lu := smoothstep(.40, .92, (s - ini) / float(C.lev)) * float(C.get("dz", 0.0)) if s >= ini else 0.0; x += sin(t.rotation.y) * lu
		t.position = Vector3(x - tot * .5, 0, (i - (ts.size() - 1) / 2.0) * (5.4 if OS.get_environment("SEP") == "" else float(OS.get_environment("SEP")))); t.step(1.0 / 30.0)
		muros[i].visible = tp.begins_with("muro"); var mx := 0.0
		for zz in Z: mx = maxf(mx, zz)
		muros[i].position = Vector3(mx - tot * .5 + .72, 1.1, t.position.z)
	var c: Camera3D = root.get_node("Cam"); var ds := (18.5 if tp in ["bomba", "bombae", "puno", "trapo"] else 15.0) + maxf(0, lej - 5) * .7; var al := 1.6 if tp == "trapo" else .5
	if OS.get_environment("CERCA") != "":   # sigue al titán, casi al ras, para ver rodillas
		var tx: Vector3 = ts[0].position; var dd := float(OS.get_environment("CERCA")); c.position = Vector3(tx.x, dd * .42 + .5, dd * .9 + ts[-1].position.z); c.look_at(Vector3(tx.x, float("1.15"), ts[-1].position.z * .3)); return false
	c.position = Vector3(0, sin(.6), cos(.6)) * ds + Vector3(0, al, 0); c.look_at(Vector3(0, al, 0)); return false
