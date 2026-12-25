extends SceneTree
func _init():
	var t0 := Time.get_ticks_msec()
	var s = load("res://partido.tscn").instantiate()
	print("instanciado ", Time.get_ticks_msec() - t0)
	root.add_child(s)
	print("listo ", Time.get_ticks_msec() - t0)
	for i in 5:
		await process_frame
		print("cuadro ", i, " ", Time.get_ticks_msec() - t0)
	quit()
