class_name SombraFija extends Node
# v398: la sombra que el escenario se hace a sí mismo (gradas, muros, árboles) no cambia nunca: se pinta UNA vez al cargar, vista desde el sol,
# y los materiales la leen como una foto (shaders/inc/una_pasada). Antes se volvía a calcular en cada cuadro.
const LADO := 128.0; const LEJOS := 200.0; const PX := 2048
static var tex: ImageTexture
func pinta(arena: Node3D, sol: Vector3, redes: Node3D) -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(PX, PX); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; vp.positional_shadow_atlas_size = 0; vp.msaa_3d = Viewport.MSAA_DISABLED
	var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color.WHITE; var we := WorldEnvironment.new(); we.environment = en; vp.add_child(we)
	var m := ShaderMaterial.new(); m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled; void fragment(){ float d = clamp(-VERTEX.z / %.1f, 0.0, 0.999) * 255.0; ALBEDO = vec3(floor(d) / 255.0, fract(d), 0.0); }" % LEJOS
	for g in arena.find_children("*", "GeometryInstance3D", true, false) + redes.find_children("*", "MeshInstance3D", true, false):
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not g.is_visible_in_tree(): continue
		var q: GeometryInstance3D
		if g is MultiMeshInstance3D and g.multimesh: q = MultiMeshInstance3D.new(); q.multimesh = g.multimesh
		elif g is MeshInstance3D and g.mesh: q = MeshInstance3D.new(); q.mesh = g.mesh
		else: continue
		var b: AABB = g.global_transform * g.get_aabb()
		if b.size.y < .05 or b.size.x > 400.0: continue
		q.material_override = m; q.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000); vp.add_child(q); q.transform = g.global_transform
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = LADO; c.near = .1; c.far = LEJOS; vp.add_child(c)
	add_child(vp); c.look_at_from_position(sol * 100.0, Vector3.ZERO, Vector3.UP if absf(sol.y) < .95 else Vector3.RIGHT)
	var V := c.global_transform.affine_inverse()   # mundo -> foto (0..1) y distancia (0..1)
	var K := Transform3D(Basis(Vector3(1.0 / LADO, 0, 0), Vector3(0, -1.0 / LADO, 0), Vector3(0, 0, -1.0 / LEJOS)), Vector3(.5, .5, 0))
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RG8); tex = ImageTexture.create_from_image(im)
	RenderingServer.global_shader_parameter_set("sombra_fija", tex); RenderingServer.global_shader_parameter_set("sombra_fija_m", Projection(K * V)); RenderingServer.global_shader_parameter_set("una_pasada", 2.0)
	if OS.get_environment("VER") != "": im.save_png("/tmp/lod/fija.png"); print("FOT fija lista")
	vp.queue_free()
	listo = true; lista.emit()
signal lista
var listo := false
