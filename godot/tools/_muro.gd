extends SceneTree
# Muro visto desde el pasto, como las fotos de referencia. CAMB=1: además cámara normal
var s; var n := 0; var c: Camera3D
func _init():
	s = load("res://partido.tscn").instantiate(); root.add_child(s)
func _process(_dt: float) -> bool:
	n += 1
	if n == 6:
		c = Camera3D.new(); root.add_child(c); c.fov = 42; c.position = Vector3(12, 3.0, -9); c.look_at(Vector3(33, 1.6, 7)); c.make_current(); s.ui.visible = false
	if c: c.make_current()
	return n >= int(OS.get_environment("CUADROS"))
