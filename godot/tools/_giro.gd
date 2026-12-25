extends SceneTree
# graba el lobby con el titán dando una vuelta completa (para el visor): 60 cuadros de espera + 72 de giro
var n := 0
var lob: Node
func _init():
	change_scene_to_file("res://lobby.tscn")
func _process(dt):
	n += 1
	if lob == null: lob = current_scene
	if lob and lob.get("ts"):
		var ts = lob.ts
		ts.auto_lobby = false
		if n > 60: ts.giro = TAU * float(n - 61) / 72.0
	return false
