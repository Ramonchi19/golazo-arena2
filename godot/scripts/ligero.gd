class_name Ligero extends Node
# v400: dibujo barato para gráficas modestas (medido en una Adreno 610: el pasto solo costaba 75 ms y el resto del escenario 115).
# 1) fotografía el pasto desde arriba UNA vez; 2) cambia los materiales del escenario y del público por sus gemelos con la luz en los vértices.
const PX := 4096
const GEM := {"pieza": "pieza_l", "costa": "costa_l", "mate": "mate_l", "tinte": "tinte_l", "titan_pbr": "titan_l"}
var hecho := false
func hace(mv: Node) -> void:
	if hecho: return
	hecho = true; var ar: Arena = mv.arena; var L: Vector3 = ar.sun.global_transform.basis.z.normalized(); var so: Color = ar.sun.light_color.srgb_to_linear() * ar.sun.light_energy
	RenderingServer.global_shader_parameter_set("lig_sol", Vector4(L.x, L.y, L.z, 1)); var H := {}; var pisos := []
	for g in ar.find_children("*", "MeshInstance3D", true, false):   # pisos grandes de afuera: con pocos puntos la sombra saldría borrosa, van en su propia foto
		if g.mesh == null or not g.is_visible_in_tree() or g.mesh.get_surface_count() != 1: continue
		var m = g.material_override if g.material_override else g.get_active_material(0); var b: AABB = g.global_transform * g.get_aabb()
		if m is ShaderMaterial and b.size.y < 3.0 and b.end.y < 1.2 and b.size.x > 40.0 and b.size.z > 20.0 and (GEM.has(m.shader.resource_path.get_file().get_basename()) or m.shader.has_meta("lig")): pisos.append([g, m])
	await _piso(ar, L, pisos)
	if not is_inside_tree(): return
	for g in mv.find_children("*", "GeometryInstance3D", true, false):
		if g.material_override: _gem(g.material_override, so, H)
		elif g is MeshInstance3D and g.mesh:
			for i in g.mesh.get_surface_count(): _gem(g.get_active_material(i), so, H)
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			for i in g.multimesh.mesh.get_surface_count(): _gem(g.multimesh.mesh.surface_get_material(i), so, H)
	await _foto(ar, L)
func _camara(vp: SubViewport, ar: Arena, L: Vector3, ce: Vector3, D: float) -> void:
	vp.own_world_3d = true; vp.positional_shadow_atlas_size = 0; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color.BLACK; en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color.BLACK; en.ambient_light_energy = 0.0; var we := WorldEnvironment.new(); we.environment = en; vp.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = ar.sun.light_color; s.light_energy = ar.sun.light_energy; s.light_specular = 0.0; vp.add_child(s)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = D; c.near = .1; c.far = 100.0; vp.add_child(c); add_child(vp)
	s.look_at_from_position(L * 20.0, Vector3.ZERO); c.look_at_from_position(ce + Vector3.UP * 50.0, ce, Vector3.FORWARD)
func _piso(ar: Arena, L: Vector3, pisos: Array) -> void:
	if pisos.is_empty(): return
	var W := 92.0; var D := 60.0; var vp := SubViewport.new(); vp.size = Vector2i(3072, int(3072 * D / W) / 4 * 4)
	for q in pisos: var n := MeshInstance3D.new(); n.mesh = q[0].mesh; n.material_override = q[1]; vp.add_child(n); n.transform = q[0].global_transform
	var gp := _pasto(ar)
	if gp: var n2 := MeshInstance3D.new(); n2.mesh = gp.mesh; var mp: ShaderMaterial = ar.pasto_mat.duplicate(); mp.set_shader_parameter("horno", 1.0); mp.set_shader_parameter("orilla_l", 0.0); mp.next_pass = null; n2.material_override = mp; vp.add_child(n2); n2.transform = gp.global_transform; n2.position.y -= .3
	var nb := Vector4(); var en: Environment = ar.env
	if en.fog_enabled: var nc := en.fog_light_color.srgb_to_linear() * en.fog_light_energy; nb = Vector4(nc.r, nc.g, nc.b, en.fog_density)
	RenderingServer.global_shader_parameter_set("una_niebla", Vector4()); _camara(vp, ar, L, Vector3.ZERO, D)
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	RenderingServer.global_shader_parameter_set("una_niebla", nb)
	if not is_inside_tree(): return
	var im := vp.get_texture().get_image(); vp.queue_free(); im.convert(Image.FORMAT_RGB8); im.generate_mipmaps(); var tx := ImageTexture.create_from_image(im)
	if OS.get_environment("VER") != "": im.save_png("/tmp/lod/piso.png"); print("FOT piso ", pisos.size())
	for q in pisos:
		var m: ShaderMaterial = q[1].duplicate(); m.set_shader_parameter("piso", tx); m.set_shader_parameter("piso_caja", Vector4(-W * .5, -D * .5, 1.0 / W, 1.0 / D)); m.set_shader_parameter("piso_k", 1.0)
		if q[0].material_override: q[0].material_override = m
		else: q[0].set_surface_override_material(0, m)
func _gem(m: Material, so: Color, H: Dictionary) -> void:
	if not m is ShaderMaterial or m.shader == null or H.has(m): return
	H[m] = true; var n: String = m.shader.resource_path.get_file().get_basename()
	if GEM.has(n): m.shader = load("res://shaders/%s.gdshader" % GEM[n]); m.set_shader_parameter("sol", Vector3(so.r, so.g, so.b)); m.set_shader_parameter("vis_px", 1.0 if n in ["mate", "tinte"] else 0.0)
	elif m.shader.has_meta("lig"): m.shader = m.shader.get_meta("lig"); if m.get_shader_parameter("uJ0") == null: m.set_shader_parameter("vis_px", 1.0)
func _foto(ar: Arena, L: Vector3) -> void:
	var P: ShaderMaterial = ar.pasto_mat; var g := _pasto(ar)
	if g == null or not P.shader.resource_path.ends_with("grass2.gdshader"): return
	var b: AABB = g.global_transform * g.get_aabb(); var W := b.size.x; var D := b.size.z
	var vp := SubViewport.new(); vp.size = Vector2i(PX, int(round(PX * D / W / 4.0)) * 4); var m: ShaderMaterial = P.duplicate(); m.set_shader_parameter("horno", 1.0); m.next_pass = null
	var q2 := MeshInstance3D.new(); q2.mesh = g.mesh; q2.material_override = m; vp.add_child(q2); q2.transform = g.global_transform; _camara(vp, ar, L, b.get_center(), D)
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var im := vp.get_texture().get_image(); vp.queue_free(); im.convert(Image.FORMAT_RGB8); im.generate_mipmaps()
	if OS.get_environment("VER") != "": im.save_png("/tmp/lod/foto.png"); print("FOT foto ", im.get_size())
	var r := ShaderMaterial.new(); r.shader = load("res://shaders/pasto_foto.gdshader"); r.set_shader_parameter("foto", ImageTexture.create_from_image(im)); r.set_shader_parameter("caja", Vector4(b.position.x, b.position.z, 1.0 / W, 1.0 / D))
	for k in ["brillo_col", "brillo_k", "poda_k", "poda_m", "cerca_k", "lejos_k", "orilla_l"]: var x = P.get_shader_parameter(k); if x != null: r.set_shader_parameter(k, x)
	var nu := func(k: String, x: float) -> float: var y = P.get_shader_parameter(k); return x if y == null else float(y)
	var co := func(k: String, x: Color) -> Color: var y = P.get_shader_parameter(k); return (x if y == null else Color(y))
	var A: Color = co.call("amb", Color(.55, .60, .70)); var S: Color = co.call("sol", Color(1.0, .96, .86)); var ak: float = nu.call("amb_k", .52); var sk: float = nu.call("sol_k", .6); var bk: float = nu.call("sombra_k", 0.0)
	var ea := A.g * ak * (1.0 - bk); var es := Color(S.g * (sk + bk * ak / .75) * L.y, 0, 0).linear_to_srgb().r; r.set_shader_parameter("total", 1.0 / maxf(ea + es, .1)); r.set_shader_parameter("amb_f", ea / maxf(ea + es, .1))
	g.material_override = r; r.next_pass = P.next_pass
func _pasto(ar: Arena) -> MeshInstance3D:
	var g: MeshInstance3D
	for q in ar.find_children("*", "MeshInstance3D", true, false):
		if q.mesh and q.is_visible_in_tree() and q.mesh.get_surface_count() > 0 and (q.material_override == ar.pasto_mat or q.get_active_material(0) == ar.pasto_mat): g = q
	return g
