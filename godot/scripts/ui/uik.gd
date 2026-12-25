# Estilo de los menús: letra gorda con contorno negro, botones con canto y colores de rareza.
class_name UIK
const FONT := preload("res://ui/LilitaOne.ttf")
const RAR := {"comun": Color("8fb6d6"), "rara": Color("3fd650"), "epica": Color("b94ef5"), "legendaria": Color("ffc72a")}
const RARN := {"comun": "COMÚN", "rara": "RARO", "epica": "ÉPICO", "legendaria": "LEGENDARIO"}
const POSN := {"POR": "PORTERO", "DEF": "DEFENSA", "MED": "MEDIO", "DEL": "DELANTERO"}
const POSC := {"POR": Color("ff9d2e"), "DEF": Color("3d8bff"), "MED": Color("33c46a"), "DEL": Color("ff4a4a")}
const AMARILLO := Color("ffd02a")
const AZUL := Color("2f8cff")
const VERDE := Color("41d65a")

static func ls(size: int, col := Color.WHITE, outline := -1, shadow := true) -> LabelSettings:
	var s := LabelSettings.new(); s.font = FONT; s.font_size = size; s.font_color = col
	s.outline_size = outline if outline >= 0 else max(2, int(size * 0.22)); s.outline_color = Color(0, 0, 0)
	if shadow:
		s.shadow_size = 1; s.shadow_color = Color(0, 0, 0, 0.9); s.shadow_offset = Vector2(0, max(2, size * 0.09))
	return s

static func lab(text: String, size: int, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, outline := -1) -> Label:
	var l := Label.new(); l.text = text; l.label_settings = ls(size, col, outline); l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func box(bg: Color, radius := 14, bw := 3, sh := 5, skew := 0.0, border := Color(0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.set_corner_radius_all(radius)
	s.set_border_width_all(bw); s.border_color = border
	if sh > 0:
		s.shadow_size = 1; s.shadow_offset = Vector2(0, sh); s.shadow_color = Color(0, 0, 0, 0.55)
	s.skew = Vector2(skew, 0); s.anti_aliasing = true
	return s

static func btn(text: String, bg: Color, size := 28, minw := 0, minh := 0, skew := 0.0, txt := Color.WHITE) -> Button:
	var b := Button.new(); b.text = text; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FONT); b.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, txt)
	b.add_theme_color_override("font_disabled_color", Color(0.85, 0.85, 0.85))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0)); b.add_theme_constant_override("outline_size", max(4, int(size * 0.22)))
	var n := box(bg, 14, 3, 6, skew); var h := box(bg.lightened(0.12), 14, 3, 6, skew)
	var p := box(bg.darkened(0.1), 14, 3, 1, skew); p.content_margin_top = 4
	var d := box(Color(0.45, 0.48, 0.55), 14, 3, 6, skew)
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p); b.add_theme_stylebox_override("disabled", d)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(minw, minh)
	return b

static func img(path: String, sz: Vector2, keep := true) -> TextureRect:
	var t := TextureRect.new(); t.texture = load(path); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE
	t.custom_minimum_size = sz; t.size = sz; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func panel(bg: Color, radius := 16, bw := 3, sh := 6) -> Panel:
	var p := Panel.new(); p.add_theme_stylebox_override("panel", box(bg, radius, bw, sh)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func fondo() -> ColorRect:
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/fondo_menu.gdshader"); r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# píldora de moneda/gema arriba a la derecha
static func pildora(icon: String, valor: String) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(150, 44)
	var p := panel(Color(0, 0, 0, 0.55), 22, 3, 0); p.position = Vector2(18, 6); p.size = Vector2(130, 34); c.add_child(p)
	var i := img(icon, Vector2(46, 46)); i.position = Vector2(0, -2); c.add_child(i)
	var l := lab(valor, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT); l.position = Vector2(44, 6); l.size = Vector2(94, 34); c.add_child(l)
	return c

static var pila: Array = []
static func cambiar(path: String) -> void:
	if path == "res://lobby.tscn": pila.clear()
	pila.append(path)
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(path)

# atrás (como data-go="back" de la web): regresa a la pantalla anterior
static func atras() -> void:
	if pila.size() > 0: pila.pop_back()
	var dest: String = pila.pop_back() if pila.size() > 0 else "res://lobby.tscn"
	cambiar(dest)
