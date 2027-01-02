class_name Medidor extends CanvasLayer
# v399: medidor de velocidad. Se abre tocando los "c/s" en el partido: apaga una cosa a la vez, cronometra y saca una tabla para mandar por captura.
var mv: Node; var P: Array = []; var i := -1; var t := 0.0; var L: Array = []; var u0 := 0; var tx: Label; var fondo: ColorRect; var R: Array = []
var calc := true; var partes := {}; var np := 0; var ult := 0; var rcpu := 0.0; var rset := 0.0; var fin := false; var nivel := 0; var guarda := {}
func m(k: String) -> void:   # marca de tiempo de cada parte de los cálculos
	var a := Time.get_ticks_usec()
	if k != "": partes[k] = partes.get(k, 0) + a - ult
	ult = a
func _ready() -> void:
	layer = 100; fondo = ColorRect.new(); fondo.color = Color(0, 0, 0, .75); fondo.size = Vector2(560, 46); fondo.position = Vector2(360, 330); add_child(fondo)
	tx = Label.new(); tx.position = Vector2(380, 338); tx.add_theme_font_size_override("font_size", 22); add_child(tx)
	var v := get_viewport(); var ar: Node3D = mv.arena; RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	nivel = mv.auto_n; mv.auto_n = -1; mv.sim.time = maxf(mv.sim.time, 115.0); mv.sim.AI0 = true   # mientras mide juega solo y no cambia la calidad
	var grade: Array = mv.get_children().filter(func(c): return c is CanvasLayer and c.layer == -1)
	var ver := func(n: Array) -> Array: return [func(): for x in n: x.visible = false, func(): for x in n: x.visible = true]
	var pasto: GeometryInstance3D
	for g in ar.find_children("*", "MeshInstance3D", true, false):
		if g.mesh and g.mesh.get_surface_count() > 0 and (g.material_override == ar.pasto_mat or g.get_active_material(0) == ar.pasto_mat or g.material_override is ShaderMaterial and g.material_override.shader.resource_path.ends_with("pasto_foto.gdshader")): pasto = g
	var muro := []; var lejos := []
	for g in ar.find_children("*", "GeometryInstance3D", true, false):
		if not g.visible: continue
		var mt = g.material_override; if mt == null and g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0: mt = g.get_active_material(0)
		if mt is ShaderMaterial and mt.shader.resource_path.get_file().begins_with("muro"): muro.append(g)
		elif (g.global_transform * g.get_aabb()).size.x > 150.0: lejos.append(g)
	var liso := StandardMaterial3D.new(); liso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; liso.albedo_color = Color("#6f8f45")
	guarda.g = ar.env.glow_enabled; guarda.m = v.msaa_3d; guarda.s = v.scaling_3d_scale; guarda.v = DisplayServer.window_get_vsync_mode(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var pos := func(brillo: bool, filtro: bool, suav: int, nit: float) -> void:
		ar.env.glow_enabled = brillo and guarda.g; v.msaa_3d = suav as Viewport.MSAA; v.scaling_3d_scale = nit
		for x in grade: x.visible = filtro
	var nor := func(): pos.call(true, true, guarda.m, guarda.s)
	var todo3d: Array = [ar, mv.gente, mv.nets, mv.pv, mv.mfx, mv.amb].filter(func(x): return x is Node3D) + mv.titans.values()
	var lisos := []
	for t in mv.titans.values(): for m in t.mats: lisos.append(m)
	P = [["TODO PRENDIDO", nor, nor],
		["sin suavizado", func(): pos.call(true, true, 0, guarda.s), nor],
		["nitidez 65%", func(): pos.call(true, true, guarda.m, .65), nor],
		["nitidez 50%", func(): pos.call(true, true, guarda.m, .5), nor],
		["sin brillo", func(): pos.call(false, true, guarda.m, guarda.s), nor],
		["sin filtro de color", func(): pos.call(true, false, guarda.m, guarda.s), nor],
		["RECETA A: sin bri/fil/suav", func(): pos.call(false, false, 0, guarda.s), nor],
		["RECETA B: A y 65%", func(): pos.call(false, false, 0, .65), nor],
		["RECETA C: A y 50%", func(): pos.call(false, false, 0, .5), nor],
		["RECETA D: brillo y 65%", func(): pos.call(true, false, 0, .65), nor],
		["sin publico"] + ver.call([mv.gente]),
		["sin titanes"] + ver.call(mv.titans.values()),
		["sin sombra de titanes", func(): for m in lisos: m.next_pass = null, func(): for m in lisos: m.next_pass = mv.somb_m],
		["sin escenario"] + ver.call([ar]),
		["pasto liso", func(): if pasto: guarda.p = pasto.material_override; pasto.material_override = liso, func(): if pasto: pasto.material_override = guarda.p],
		["sin muro de luz"] + ver.call(muro),
		["sin cielo ni lejos"] + ver.call(lejos),
		["sin porterias y efectos"] + ver.call([mv.nets, mv.pv, mv.mfx, mv.amb].filter(func(x): return x is Node3D)),
		["3D vacio"] + ver.call(todo3d),
		["3D vacio y RECETA B", func(): pos.call(false, false, 0, .65); for x in todo3d: x.visible = false, func(): nor.call(); for x in todo3d: x.visible = true],
		["sin calculos del juego", func(): calc = false, func(): calc = true],
		["sin mundo 3D", func(): v.disable_3d = true, func(): v.disable_3d = false],
		["sin 3D ni calculos", func(): v.disable_3d = true; calc = false, func(): v.disable_3d = false; calc = true],
		["TODO PRENDIDO otra vez", func(): pass, func(): pass]]
	_sig()
func _sig() -> void:
	if i >= 0: (P[i][2] as Callable).call()
	i += 1; L.clear(); t = 0.0; u0 = 0
	if i >= P.size(): _tabla(); return
	(P[i][1] as Callable).call(); tx.text = "Midiendo %d de %d... no toques nada" % [i + 1, P.size()]
func _process(_d: float) -> void:
	if fin: return
	var a := Time.get_ticks_usec(); var d := (a - u0) / 1000.0 if u0 > 0 else 0.0; u0 = a; t += d / 1000.0
	if t < .7 or d <= 0.0: return
	L.append(d)
	if i == 0: var r := get_viewport().get_viewport_rid(); rcpu += RenderingServer.viewport_get_measured_render_time_cpu(r); rset += RenderingServer.get_frame_setup_time_cpu()
	if t < 2.4 or L.size() < 6: return
	L.sort(); R.append([P[i][0], L[L.size() / 2]])
	if i == 0: guarda.n = L.size()
	_sig()
func _tabla() -> void:
	fin = true; DisplayServer.window_set_vsync_mode(guarda.v); fondo.position = Vector2.ZERO; fondo.size = Vector2(2000, 1200); fondo.color = Color(0, 0, 0, .94); var b: float = (R[0][1] + R[-1][1]) * .5
	var s := ""
	for q in R: s += "%-27s %6.1f ms  %5.1f c/s  %s\n" % [q[0], q[1], 1000.0 / maxf(q[1], .01), ("ahorra %d%%" % int(round(100.0 * (b - q[1]) / b))) if not q[0].begins_with("TODO") else ""]
	tx.position = Vector2(24, 14); tx.add_theme_font_size_override("font_size", 18); tx.text = s
	var f := SystemFont.new(); f.font_names = PackedStringArray(["monospace", "Droid Sans Mono"]); tx.add_theme_font_override("font", f)
	var w := Label.new(); w.position = Vector2(820, 14); w.add_theme_font_size_override("font_size", 19); w.add_theme_font_override("font", f); add_child(w); var o := "CALCULOS (por cuadro)\n"; var tt := 0.0
	for k in partes: var ms: float = partes[k] / 1000.0 / maxi(np, 1); tt += ms; o += "%-12s %6.1f ms\n" % [k, ms]
	var n: int = guarda.get("n", 1); var v := get_viewport()
	o += "%-12s %6.1f ms\n\nDIBUJO\nprocesador   %6.1f ms\npreparar     %6.1f ms\npiezas %d\ntriangulos %d\n\n" % ["total", tt, rcpu / n, rset / n, v.get_render_info(0, 2), v.get_render_info(0, 1)]
	o += "dibujo %s, n%d\n" % ["LIGERO" if mv.lig else "completo", nivel]
	o += "%s\n%s\n%s\n%s, %d nucleos\n%s\npantalla %s\n%s\nv401 %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version().left(40), OS.get_model_name(), OS.get_processor_name().left(30), OS.get_processor_count(), "Android %s" % OS.get_version().left(12), str(DisplayServer.window_get_size()), "DESDE EL EDITOR DE GODOT" if OS.has_feature("editor") else ("APK de prueba" if OS.is_debug_build() else "APK final"), mv.arena_name]
	w.text = o
	var c := Button.new(); c.text = "CERRAR"; c.position = Vector2(1060, 640); c.custom_minimum_size = Vector2(190, 60); c.add_theme_font_size_override("font_size", 24); add_child(c); c.pressed.connect(func(): mv.sim.AI0 = false; mv.med = null; queue_free())
