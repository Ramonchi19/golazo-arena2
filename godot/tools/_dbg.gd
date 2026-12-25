extends SceneTree
func _init():
	await process_frame
	var m := MenuTitan.new(); m.piel = "s_reina_nieves"; root.add_child(m)
	m.build("reina", Vector2(300, 400), Vector3(0, 1.5, 7.4), Vector3(0, 1.42, 0), 26.0)
	for k in 10: await process_frame
	print("ap ", m.ap, " cur ", m.ap.current_animation, " list ", m.ap.get_animation_list())
	var a := m.ap.get_animation("idle")
	print("track ", a.track_get_path(1), " valid ", m.ap.get_node(m.ap.root_node).get_node_or_null(NodePath(String(a.track_get_path(1)).get_slice(":", 0))))
	var sk := m.sk
	var i := sk.find_bone("mixamorig_LeftArm")
	print("pose ", sk.get_bone_pose_rotation(i), " rest ", sk.get_bone_rest(i).basis.get_rotation_quaternion())
	quit()
