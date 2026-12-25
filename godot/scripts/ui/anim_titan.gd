# Titán animado con cuadros (videos de Flow convertidos): entrada una vez → respira en bucle → cada 8-15 s otra vez la entrada
class_name AnimTitan
extends TextureRect
var E: Array = []
var R: Array = []
var A: Array = []   # acción que repite de vez en cuando (si no hay, repite la entrada)
var fps := 15.0
var t := 0.0
var modo := "e"
var espera := 10.0

func setup(id: String, r: Rect2) -> AnimTitan:
	position = r.position; size = r.size; mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE; stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var dir := "res://ui/anim/%s/" % id
	var j = JSON.parse_string(FileAccess.get_file_as_string(dir + "clip.json"))
	if j == null: return self
	fps = float(j.fps)
	for i in int(j.e): E.append(load(dir + "e_%03d.webp" % i))
	for i in int(j.r): R.append(load(dir + "r_%03d.webp" % i))
	for i in int(j.get("a", 0)): A.append(load(dir + "a_%03d.webp" % i))
	texture = E[0] if E.size() else null
	return self

func _process(dt: float) -> void:
	if E.is_empty() or R.is_empty(): return
	t += dt
	var i := int(t * fps)
	if modo == "e" or modo == "a":
		var C: Array = E if modo == "e" else A
		if i >= C.size(): modo = "r"; t = 0.0; espera = 8.0 + randf() * 7.0; texture = R[0]
		else: texture = C[i]
	else:
		var k := i % R.size()
		texture = R[k]
		espera -= dt
		if espera <= 0.0 and k == 0: modo = "a" if A.size() > 0 else "e"; t = 0.0
