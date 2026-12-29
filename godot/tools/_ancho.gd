extends SceneTree
# v362: el partido llena la pantalla y al regresar los menús vuelven a 16:9
func _init():
	var s = load("res://partido.tscn").instantiate(); root.add_child(s)
	for k in 6: await process_frame
	root.get_texture().get_image().save_png("/tmp/an1.png"); s.queue_free()
	for k in 3: await process_frame
	var l = load("res://lobby.tscn").instantiate(); root.add_child(l)
	for k in 20: await process_frame
	root.get_texture().get_image().save_png("/tmp/an2.png"); quit()
