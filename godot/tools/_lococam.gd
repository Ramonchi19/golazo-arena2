extends SceneTree
# graba de cerca: IDX=-1 sigue a tu jugador y lo mueve con teclas (derecha, frenón a la izquierda, curvas); si no, sigue al jugador IDX
var keys := {}
func _key(k: int, on: bool) -> void:
	if keys.get(k, false) == on: return
	keys[k] = on; var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e)
func _init():
	change_scene_to_file("res://partido.tscn")
	await process_frame; await process_frame
	var mv = current_scene
	var cam := Camera3D.new(); mv.add_child(cam); cam.current = true; cam.fov = 40
	var idx := int(OS.get_environment("IDX"))
	var n := 0
	var plan := [[KEY_D], [KEY_D], [KEY_A], [KEY_A], [KEY_W], [KEY_W, KEY_D], [KEY_S], [KEY_S, KEY_A], [KEY_D], [KEY_A], [KEY_W], [KEY_S]]
	while true:
		await process_frame
		n += 1
		if mv.sim == null: continue
		var p = mv.sim.user if idx < 0 else mv.sim.players[idx]
		if p == null: continue
		if idx < 0 and n > 40:
			var paso: Array = plan[(n / 25) % plan.size()]
			for k in [KEY_W, KEY_A, KEY_S, KEY_D]: _key(k, k in paso)
		var tgt := Vector3(p.x, 1.0, p.z)
		var want := tgt + Vector3(0, 5.5, 8.5)
		cam.position = want if n < 3 else cam.position.lerp(want, 0.2)
		cam.look_at(tgt); cam.current = true
