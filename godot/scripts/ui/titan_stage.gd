# Un titán en 3D dentro de la interfaz (inicio y ficha): su propio mundo, luz de estudio y fondo transparente.
class_name TitanStage
extends SubViewportContainer
var vp: SubViewport
var t: Titan
var cam: Camera3D
var tt := 0.0
var gira := true

func build(cid: String, sz: Vector2, zoom := 1.0, anim := "idle") -> void:
	stretch = true; custom_minimum_size = sz; size = sz; mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(sz); add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.82, 1.0); e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 28, 0); sun.light_energy = 1.35; sun.light_color = Color(1, 0.96, 0.88)
	sun.shadow_enabled = true; vp.add_child(sun)
	var rim := DirectionalLight3D.new(); rim.rotation_degrees = Vector3(-15, 200, 0); rim.light_energy = 0.7; rim.light_color = Color(0.55, 0.75, 1.0); vp.add_child(rim)
	# sombra redonda en el piso
	var sh := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(2.4, 2.4); sh.mesh = q
	var sm := ShaderMaterial.new(); var s := Shader.new()
	s.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never; void fragment(){ float d = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.0); ALPHA = 0.45 * (1.0 - smoothstep(0.35, 1.0, d)); }"
	sm.shader = s; sh.material_override = sm; sh.position.y = 0.02; vp.add_child(sh)
	t = Titan.new(); vp.add_child(t); t.setup(cid); t.play(anim, 0.0)
	for m in t.mats:   # luz de estudio: sol de frente-izquierda, cielo azulado
		m.set_shader_parameter("sun_dir", Vector3(-0.45, 0.6, 0.65).normalized()); m.set_shader_parameter("sun_col", Color(1, 0.95, 0.86))
		m.set_shader_parameter("sun_i", 0.8); m.set_shader_parameter("hemi_sky", Color(0.82, 0.88, 1.0)); m.set_shader_parameter("hemi_ground", Color(0.45, 0.5, 0.7))
		m.set_shader_parameter("rim", 0.45); m.set_shader_parameter("rim_col", Color(0.7, 0.85, 1.0))
	var h: float = Titan.CHAR_H.get(cid, 2.3) * Titan.CHAR_SCALE
	cam = Camera3D.new(); vp.add_child(cam); cam.fov = 30
	var dist := h * 2.35 / zoom
	cam.position = Vector3(0, h * 0.62, dist); cam.look_at(Vector3(0, h * 0.5, 0))
	t.step(0.01)

func _process(dt: float) -> void:
	if t == null: return
	tt += dt; t.step(dt)
	if gira: t.rotation.y = sin(tt * 0.45) * 0.42

# cámara y tamaño como LOBBY3D de la web: modelo de 2.8 de alto, cámara fov 26 en (0,1.75,8.6) mirando a (0,1.38,0)
func web(cpos := Vector3(0, 1.75, 8.6), look := Vector3(0, 1.38, 0), fov := 26.0, alto := 2.8, sube := 0.27) -> void:
	var h: float = Titan.CHAR_H.get(t.id, 2.3) * Titan.CHAR_SCALE
	t.scale = Vector3.ONE * (alto / h) * 1.04
	t.position.y = sube
	for m in t.mats:   # en los menús: playera original del modelo y luces de COLOR3D.luces (vs3d.js, modo vivo)
		m.set_shader_parameter("kit_on", 0.0); m.set_shader_parameter("sat", 1.35)
		m.set_shader_parameter("hemi_sky", Color("eef4ff")); m.set_shader_parameter("hemi_ground", Color("3a3050")); m.set_shader_parameter("hemi_i", 0.75)
		m.set_shader_parameter("sun_col", Color("fff4e6")); m.set_shader_parameter("sun_i", 1.25); m.set_shader_parameter("sun_dir", Vector3(2.5, 5, 6).normalized())
		m.set_shader_parameter("pl_pos", [Vector4(-400, 300, -500, 0), Vector4(400, 200, -400, 0)])
		m.set_shader_parameter("pl_col", [Color(Color("9fd8ff").srgb_to_linear(), 1.0), Color(Color("ffc89a").srgb_to_linear() * 0.8, 1.0)]); m.set_shader_parameter("pl_n", 2)
		m.set_shader_parameter("shade", 0.8); m.set_shader_parameter("rim", 0.0); m.set_shader_parameter("spec", 0.0)
	cam.fov = fov; cam.position = cpos; cam.look_at(look)
	gira = false

# animaciones extra de la web (lobby de los capitanes)
func extra(nombres: Array) -> Array:
	var ok := []
	var lib: AnimationLibrary = t.ap.get_animation_library("")
	var sk := String(t.model.get_path_to(t.skel))
	for n in nombres:
		var path := "res://anims/menu/%s.glb" % n
		if not ResourceLoader.exists(path): continue
		var sc: Node = load(path).instantiate()
		var ap_: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
		if ap_ and ap_.get_animation_list().size() > 0:
			var a: Animation = ap_.get_animation(ap_.get_animation_list()[0]).duplicate(true)
			for k in a.get_track_count():
				var p := String(a.track_get_path(k))
				var bn := p.get_slice("/", p.get_slice_count("/") - 1).get_slice(":", 0).replace("mixamorig_", "").replace("mixamorig:", "")
				a.track_set_path(k, NodePath(sk + ":" + bn))
			if lib.has_animation(n): lib.remove_animation(n)
			lib.add_animation(n, a); ok.append(n)
		sc.free()
	return ok
