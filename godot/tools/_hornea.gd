extends SceneTree
# saca vistas planas (solo color, sin luz) de una pieza de Tripo: ARENA PIEZA OUT
func _init():
	var sc: Node3D = load("res://arenas/%s.glb" % OS.get_environment("ARENA")).instantiate(); root.add_child(sc); sc.visible = false; root.size = Vector2i(2048, 2048)
	var vp := SubViewport.new(); vp.size = Vector2i(2048, 2048); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.0; vp.add_child(cam)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color(1, 0, 1); vp.add_child(we)
	for id in OS.get_environment("PIEZA").split(","):
		for mi in sc.find_children("*" + id + "*", "MeshInstance3D", true, false):
			var c := MeshInstance3D.new(); c.mesh = mi.mesh; var m: BaseMaterial3D = mi.mesh.surface_get_material(0).duplicate(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; c.material_override = m; vp.add_child(c); print(id, " ", m.albedo_color, " ", m.albedo_texture.get_size(), " ", mi.mesh.get_aabb())
			for v in [["frente", Vector3(0, .5, 3), Vector3(0, .5, 0), Vector3.UP], ["arriba", Vector3(0, 3, 0), Vector3.ZERO, Vector3.FORWARD]]:
				cam.look_at_from_position(v[1], v[2], v[3])
				for i in 3: await process_frame
				vp.get_texture().get_image().save_png("/tmp/ref/hor_%s_%s.png" % [id, v[0]])
			c.queue_free(); break
	quit()
