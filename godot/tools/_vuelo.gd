extends SceneTree
# v363: recorrido de cámara por el estadio, sin botones. ARENA, CUADROS
var s; var n := 0; var cam: Camera3D
var P := [[Vector3(-30, 4, -6), Vector3(20, 6, 4)], [Vector3(-8, 5, 9), Vector3(4, 7, -24)], [Vector3(14, 9, 10), Vector3(-6, 5, -20)], [Vector3(6, 20, 26), Vector3(4, 0, -6)], [Vector3(-34, 30, 0), Vector3(6, 0, 0)]]
func _init():
	if OS.get_environment("RUTA") != "":   # RUTA="x,y,z,tx,ty,tz;..."
		P = []
		for L in OS.get_environment("RUTA").split(";"): var v := L.split_floats(","); P.append([Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5])])
	seed(9); root.content_scale_size = Vector2i(1280, 720); s = load("res://partido.tscn").instantiate(); root.add_child(s); cam = Camera3D.new(); cam.fov = 55; cam.far = 700; root.add_child(cam)
func _process(_dt: float) -> bool:
	n += 1
	if s.sim: s.sim.AI0 = true
	if n == 3:
		for c in root.find_children("*", "CanvasLayer", true, false): if c.layer >= 0: c.visible = false
		for c in s.get_children(): if c is Control: c.visible = false
	var u := clampf(float(n - 4) / float(int(OS.get_environment("CUADROS")) - 6), 0.0, .9999) * (P.size() - 1); var i := int(u); var t := smoothstep(0.0, 1.0, u - i)
	cam.look_at_from_position((P[i][0] as Vector3).lerp(P[i + 1][0], t), (P[i][1] as Vector3).lerp(P[i + 1][1], t)); cam.make_current(); return n >= int(OS.get_environment("CUADROS"))
