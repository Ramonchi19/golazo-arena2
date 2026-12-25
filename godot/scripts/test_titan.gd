extends Node3D
# Prueba: titanes en fila con distintas animaciones, captura y salir.
var titans := []
func _ready():
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45,0.62,0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1,1,1); e.ambient_light_energy = 0.6
	env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); sun.light_energy = 1.2; add_child(sun)
	var floor := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30,30); floor.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.3,0.6,0.25); floor.material_override = fm; add_child(floor)
	var ids: Array = OS.get_environment("TITANS").split(",") if OS.get_environment("TITANS") != "" else ["leon","campeon","duende","toro","muralla"]
	var an := OS.get_environment("ANIM") if OS.get_environment("ANIM") != "" else "idle"
	for i in ids.size():
		var t := Titan.new(); add_child(t); t.setup(ids[i]); t.position = Vector3((i - (ids.size()-1)/2.0) * 2.2, 0, 0)
		t.play(an, 0.0); titans.append(t)
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(0, 2.2, 9); cam.look_at(Vector3(0, 1.4, 0)); cam.fov = 45
	var T := float(OS.get_environment("T")) if OS.get_environment("T") != "" else 0.5
	for t in titans: t.step(T)
	await get_tree().process_frame; await get_tree().process_frame; await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") if OS.get_environment("OUT")!="" else "/tmp/titans.png")
	get_tree().quit()
