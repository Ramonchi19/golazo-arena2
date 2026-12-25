# Caja/botón con el aspecto exacto de la web (shaders/wbox.gdshader). Coordenadas del diseño 1600x900.
class_name WBox
extends Control
signal pressed
const PAD := 30.0
const SH := preload("res://shaders/wbox.gdshader")
var mat: ShaderMaterial
var bg: ColorRect
var es_btn := false
var _pr := false
var _y0 := 0.0
var _o := {}

func setup(r: Rect2, modo: int, cols: Array, o := {}) -> WBox:
	position = r.position; size = r.size; pivot_offset = r.size * 0.5; _y0 = r.position.y; _o = o
	bg = ColorRect.new(); bg.position = Vector2(-PAD, -PAD); bg.size = r.size + Vector2(PAD, PAD) * 2; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new(); mat.shader = SH; bg.material = mat; add_child(bg)
	mat.set_shader_parameter("sz", r.size); mat.set_shader_parameter("pad", PAD); mat.set_shader_parameter("modo", modo)
	for i in cols.size(): mat.set_shader_parameter("c%d" % (i + 1), cols[i])
	for k in o: mat.set_shader_parameter(k, o[k])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self

func boton() -> WBox:
	es_btn = true; mouse_filter = Control.MOUSE_FILTER_STOP; return self

func _gui_input(e: InputEvent) -> void:
	if not es_btn: return
	var down := -1
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: down = 1 if e.pressed else 0
	elif e is InputEventScreenTouch: down = 1 if e.pressed else 0
	if down == 1:
		_pr = true; position.y = _y0 + 4; scale = Vector2(0.97, 0.97)
		mat.set_shader_parameter("drop", 1.0); mat.set_shader_parameter("inset_b", 3.0); mat.set_shader_parameter("soft", Vector3(3, 8, 0.35)); mat.set_shader_parameter("it_a", 0.6)
	elif down == 0 and _pr:
		_pr = false; position.y = _y0; scale = Vector2.ONE
		mat.set_shader_parameter("drop", _o.get("drop", 5.0)); mat.set_shader_parameter("inset_b", _o.get("inset_b", 6.0)); mat.set_shader_parameter("soft", _o.get("soft", Vector3(8, 12, 0.3))); mat.set_shader_parameter("it_a", _o.get("it_a", 0.75))
		if Rect2(Vector2.ZERO, size).has_point(e.position): pressed.emit()
