extends SceneTree
# Prueba de aspecto: SKIN=res://..glb  ANIMS="res://menu3d/u_reina.glb:0@0.5,res://anims/anims.glb:sprint@0.3" OUT=/tmp/x.png
# hoja: por cada animación/tiempo, vista de frente y de lado
func _init():
	await process_frame
	var W := 300; var H := 420
	var lista := OS.get_environment("ANIMS").split(",")
	var cols := lista.size()
	var ANG := [0.0, 90.0, 180.0, 270.0]
	var img := Image.create(W * cols, H * 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.42, 0.36, 0.7))
	var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.36, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.75, 0.8); e.ambient_light_energy = 0.8
	var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var dl := DirectionalLight3D.new(); vp.add_child(dl); dl.look_at_from_position(Vector3(2, 4, 5), Vector3.ZERO, Vector3.UP); dl.light_energy = 1.2
	var m: Node3D = load(OS.get_environment("SKIN")).instantiate(); vp.add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var ap := AnimationPlayer.new(); m.add_child(ap); ap.root_node = ap.get_path_to(m)
	var lib := AnimationLibrary.new(); ap.add_animation_library("", lib)
	var skp := String(m.get_path_to(sk))
	var pre := ""
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Hips"): pre = sk.get_bone_name(i).trim_suffix("Hips")
	# caja para cámara
	var bb := AABB(); var pr := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = mi.global_transform * (mi as MeshInstance3D).get_aabb()
		if pr: bb = a; pr = false
		else: bb = bb.merge(a)
	var cam := Camera3D.new(); vp.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = bb.size.y * 1.25
	var ctr := bb.get_center()
	for c in cols:
		var spec := lista[c]; var t := float(spec.get_slice("@", 1)); var fa := spec.get_slice("@", 0)
		var file := fa.get_slice(":", 0) + ":" + fa.get_slice(":", 1); var an := fa.get_slice(":", 2)
		var sc: Node = load(file).instantiate()
		var p2: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
		var nombre := an if an != "0" else p2.get_animation_list()[0]
		var a: Animation = p2.get_animation(nombre).duplicate(true)
		var propia := file.contains("menu3d")
		for k in range(a.get_track_count() - 1, -1, -1):
			var tp := String(a.track_get_path(k))
			var hb := tp.get_slice(":", tp.get_slice_count(":") - 1) if tp.contains(":") else tp.get_slice("/", tp.get_slice_count("/") - 1)
			hb = hb.trim_prefix("mixamorig_").trim_prefix("mixamorig:")
			if a.track_get_type(k) == Animation.TYPE_POSITION_3D and not propia: a.remove_track(k); continue
			a.track_set_path(k, NodePath(skp + ":" + pre + hb))
		sc.free()
		lib.add_animation("a%d" % c, a)
		ap.play("a%d" % c); ap.seek(t * a.length, true)
		for v in 4:
			var aa := deg_to_rad(ANG[v]); var dir := Vector3(sin(aa), 0, cos(aa))
			cam.position = ctr + dir * 6; cam.look_at(ctr)
			for k in 3: await process_frame
			var fr := vp.get_texture().get_image(); fr.convert(Image.FORMAT_RGBA8)
			img.blend_rect(fr, Rect2i(0, 0, W, H), Vector2i(c * W, v * H))
	img.save_png(OS.get_environment("OUT"))
	quit()
