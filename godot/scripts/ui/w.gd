# Piezas de los menús copiadas de la web (assets/menu/estilo.css). Todo en el lienzo de 1600x900 de la web.
class_name W
const FONT := preload("res://ui/LilitaOne.ttf")
const INK := Color("070a1f")
const ORO := Color("ffe95a")
const BTN := {"oro": ["ffe95a", "ffb80f", "cf7400"], "azul": ["5cb8ff", "2a6dff", "1236b8"], "verde": ["aaff52", "46dc22", "16900e"],
	"rojo": ["ff8566", "ff3b2b", "a6120f"], "gris": ["7487d0", "4a5aa6", "26316b"], "morado": ["c896ff", "8a45ff", "4a14c2"], "back": ["55669f", "3c4a83", "202a58"]}
# contorno y sombra del texto (.t, .t.s, .t.xs, .t.xl del acabado final); Godot dibuja ~0.35 px hacia afuera por unidad de outline
const STROKE := {"": [4.5, 3], "s": [3.5, 2.5], "xs": [2.6, 2], "xl": [6.5, 4.5], "0": [0, 0]}
const OL := 1.43
static var _fv := {}

# lienzo de 1600x900 escalado a la ventana (1280x720 = 0.8 exacto)
static func lienzo(parent: Control) -> Control:
	var st := Control.new(); st.size = Vector2(1600, 900); st.scale = Vector2(0.8, 0.8); st.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(st); return st

static func font(slant := 0.0) -> Font:
	if slant == 0.0: return FONT
	if not _fv.has(slant):
		var f := FontVariation.new(); f.base_font = FONT; f.variation_transform = Transform2D(Vector2(1, 0), Vector2(slant, 1), Vector2.ZERO); _fv[slant] = f
	return _fv[slant]

# texto .t (relleno blanco, contorno de tinta y sombra dura)
static func t(p: Node, txt: String, r: Rect2, fs: int, v := "", col := Color.WHITE, al := HORIZONTAL_ALIGNMENT_LEFT, slant := 0.0) -> Label:
	var l := Label.new(); l.text = txt; l.position = r.position; l.size = r.size
	var s := LabelSettings.new(); s.font = font(slant); s.font_size = fs; s.font_color = col
	var k: Array = STROKE[v]
	s.outline_size = int(round(k[0] * OL)); s.outline_color = INK
	if k[1] > 0:
		s.shadow_size = s.outline_size; s.shadow_color = INK; s.shadow_offset = Vector2(0, k[1])
	l.label_settings = s; l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(l); l.position = r.position; l.size = r.size; return l

# texto .sub (sin contorno, sombra suave)
static func sub(p: Node, txt: String, r: Rect2, fs := 15, col := Color("b9c6ff"), al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new(); l.text = txt; l.position = r.position; l.size = r.size
	var s := LabelSettings.new(); s.font = FONT; s.font_size = fs; s.font_color = col
	s.shadow_size = 0; s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_offset = Vector2(0, 2)
	l.label_settings = s; l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(l); l.position = r.position; l.size = r.size; return l

static func btn(p: Node, r: Rect2, kind := "oro", o := {}) -> WBox:
	var c: Array = BTN[kind]
	var b := WBox.new(); p.add_child(b); b.setup(r, 0, [Color(c[0]), Color(c[1]), Color(c[2])], o); return b.boton()

static func pan(p: Node, r: Rect2, osc := false, o := {}) -> WBox:
	var cs := [Color("2c3a78"), Color("24306a"), Color("1d2759")] if osc else [Color("4a62c4"), Color("3446a0"), Color("2b3a8a")]
	var oo := {"drop": 6.0, "dropc": Color(0, 0, 15 / 255.0, 0.55), "soft": Vector3(10, 20, 0.3), "inset_b": 6.0, "ib": Color(0, 0, 30 / 255.0, 0.28),
		"inset_t": 2.0, "it_a": 0.35, "ring": Color(140 / 255.0, 180 / 255.0, 1.0, 0.25), "ov": 0.08 if osc else 0.14, "ov_end": 0.4 if osc else 0.35}
	oo.merge(o, true)
	var b := WBox.new(); p.add_child(b); b.setup(r, 1, cs, oo); return b

# caja de un color (rgba) con contorno
static func plano(p: Node, r: Rect2, col: Color, o := {}) -> WBox:
	var oo := {"drop": 0.0, "inset_b": 0.0, "inset_t": 0.0, "soft": Vector3.ZERO, "ring_w": 0.0}; oo.merge(o, true)
	var b := WBox.new(); p.add_child(b); b.setup(r, 2, [col], oo); return b

# caja con degradado vertical
static func grad(p: Node, r: Rect2, a: Color, b2: Color, o := {}) -> WBox:
	var oo := {"drop": 0.0, "inset_b": 0.0, "inset_t": 0.0, "soft": Vector3.ZERO, "ring_w": 0.0}; oo.merge(o, true)
	var b := WBox.new(); p.add_child(b); b.setup(r, 4, [a, b2, oo.get("c3", b2)], oo); return b

static func img(p: Node, path: String, r: Rect2, cover := false) -> TextureRect:
	var t := TextureRect.new(); t.texture = load(path); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position; t.size = r.size; t.pivot_offset = r.size * 0.5; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t); return t

# sombra dura de los íconos (filter:drop-shadow(0 Npx 0 rgba(0,0,0,a)))
static func img_sombra(p: Node, path: String, r: Rect2, dy := 5.0, a := 0.45) -> TextureRect:
	var s := img(p, path, Rect2(r.position + Vector2(0, dy), r.size)); s.modulate = Color(0, 0, 0, a)
	s.material = _silueta()
	return img(p, path, r)

static var _sil: CanvasItemMaterial
static func _silueta() -> Material:
	var m := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type canvas_item; void fragment(){ COLOR = vec4(0.0, 0.0, 0.0, texture(TEXTURE, UV).a) * COLOR; }"
	m.shader = sh; return m

# .cur: píldora de moneda/gema
static func cur(p: Node, r: Rect2, icon: String, valor: String, mas := false) -> Control:
	var c := plano(p, r, Color(6 / 255.0, 10 / 255.0, 36 / 255.0, 0.78), {"rad": 12.0, "sk": -0.1405})
	img_sombra(c, icon, Rect2(-18, -12, 70, 70), 4, 0.6)
	t(c, valor, Rect2(54, 0, r.size.x - 72, r.size.y), 30, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	if mas:
		var m := grad(c, Rect2(r.size.x - 18, 8, 34, 34), Color("8cf55a"), Color("35c21c"), {"rad": 9.0, "inset_b": 4.0, "c3": Color("127a10")})
		t(m, "+", Rect2(0, -3, 34, 34), 28, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	return c

# .badge (globito rojo que late)
static func badge(p: Control, txt: String, right := -14.0, top := -14.0) -> WBox:
	var w := maxf(38.0, 18.0 + txt.length() * 12.0)
	var b := WBox.new(); p.add_child(b)
	b.setup(Rect2(p.size.x - w - right, top, w, 38), 3, [Color("ff8a7a"), Color("ef2b20"), Color("ef2b20")], {"rad": 19.0, "drop": 4.0, "inset_b": 0.0, "inset_t": 0.0, "soft": Vector3.ZERO, "ring_w": 0.0, "rctr": Vector2(0.4, 0.3), "rr": 1.09})
	t(b, txt, Rect2(0, -1, w, 38), 21, "xs", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var tw := b.create_tween().set_loops(); tw.tween_property(b, "scale", Vector2(1.12, 1.12), 0.7).set_trans(Tween.TRANS_SINE); tw.tween_property(b, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	return b

# .tag (etiqueta inclinada que rebota)
static func tag(p: Control, txt: String, r: Rect2, kind := "verde") -> WBox:
	var C := {"verde": ["8cf55a", "35c21c", "127a10"], "rojo": ["ff6a50", "e5251c", "9c1410"], "oro": ["ffe46a", "ffb300", "b86f00"]}
	var c: Array = C[kind]
	var b := WBox.new(); p.add_child(b); b.setup(r, 4, [Color(c[0]), Color(c[1]), Color(c[2])], {"rad": 8.0, "drop": 4.0, "inset_b": 4.0, "ib": Color(c[2]), "inset_t": 0.0, "soft": Vector3.ZERO, "ring_w": 0.0})
	b.rotation = deg_to_rad(-6)
	t(b, txt, Rect2(0, -1, r.size.x, r.size.y), 17, "xs", Color("3b2400") if kind == "oro" else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var y0 := r.position.y
	var tw := b.create_tween().set_loops(); tw.tween_property(b, "position:y", y0 - 5, 0.8).set_trans(Tween.TRANS_SINE); tw.tween_property(b, "position:y", y0, 0.8).set_trans(Tween.TRANS_SINE)
	return b

# íconos de trazo (ICO de nucleo.js): atras, casa, menu, palomita
static func ico(p: Node, nombre: String, r: Rect2) -> Control:
	var c := Control.new(); c.position = r.position; c.size = r.size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(c)
	var k := r.size.x / 60.0
	c.draw.connect(func():
		var L := {"atras": [[[36, 12], [18, 30], [36, 48]]], "casa": [[[10, 30], [30, 12], [50, 30]], [[16, 25], [16, 48], [44, 48], [44, 25]]],
			"menu": [[[12, 17], [48, 17]], [[12, 30], [48, 30]], [[12, 43], [48, 43]]], "palomita": [[[12, 31], [24, 43], [48, 17]]]}
		var capas := [[INK, 15], [Color("8dff5c"), 7]] if nombre == "palomita" else [[Color.WHITE, 9 if nombre == "atras" else 8]]
		for cp in capas:
			for ln in L[nombre]:
				var pts := PackedVector2Array()
				for q in ln: pts.append(Vector2(q[0], q[1]) * k)
				c.draw_polyline(pts, cp[0], cp[1] * k, true)
				for q in pts: c.draw_circle(q, cp[1] * k * 0.5, cp[0]))
	return c

static func toast(p: Control, txt: String) -> void:
	var b := plano(p, Rect2(800 - 220, 900 - 60 - 64, 440, 64), Color(0.04, 0.05, 0.11, 0.9), {"rad": 14.0})
	t(b, txt, Rect2(0, 0, 440, 64), 28, "s", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var tw := b.create_tween(); tw.tween_interval(1.4); tw.tween_property(b, "modulate:a", 0.0, 0.25); tw.tween_callback(b.queue_free)

# entrada en cascada (data-in): l, r, d, u
static func entra(n: CanvasItem, dir := "u", d := 0) -> void:
	var c := n as Control
	if c == null: return
	var p0 := c.position
	var off: Vector2 = {"l": Vector2(-120, 0), "r": Vector2(120, 0), "d": Vector2(0, -60), "u": Vector2(0, 60)}.get(dir, Vector2.ZERO)
	c.modulate.a = 0.0; c.position = p0 + off
	var tw := c.create_tween(); tw.tween_interval(0.12 + d * 0.055)
	tw.tween_property(c, "position", p0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "modulate:a", 1.0, 0.25)

# .fondo con degradado (colores, ángulo CSS) y balones
static func fondo(p: Node, cols: Array, ang := 160.0, s1 := 0.45, motivo := true) -> ColorRect:
	var r := ColorRect.new(); r.size = Vector2(1600, 900); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/web_fondo.gdshader"); r.material = m
	for i in cols.size(): m.set_shader_parameter("c%d" % i, cols[i])
	m.set_shader_parameter("n", cols.size()); m.set_shader_parameter("ang", ang); m.set_shader_parameter("s1", s1)
	m.set_shader_parameter("motivo", load("res://ui/balon.png")); m.set_shader_parameter("motivo_a", 0.07 if motivo else 0.0)
	p.add_child(r); return r

# barra superior común (header de nucleo.js): atrás, título, extra, dinero, casa
static func header(p: Control, titulo: String, D: Dictionary, atras: Callable, casa: Callable) -> Dictionary:
	var bk := btn(p, Rect2(0, 1, 104, 84), "back", {"rads": Vector4(0, 0, 18, 0)}); ico(bk, "atras", Rect2(26, 22, 52, 52)); bk.pressed.connect(atras); entra(bk, "l")
	var tl: Label = null
	if titulo != "":
		tl = t(p, titulo, Rect2(122, 14, 600, 70), 58, "xl", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.105); entra(tl, "l", 1)
	var c1 := cur(p, Rect2(1122, 30, 170, 52), "res://ui/i/moneda.webp", str(int(D.monedas)))
	var c2 := cur(p, Rect2(1308, 30, 170, 52), "res://ui/i/gema.webp", str(int(D.gemas)), true)
	entra(c1, "d"); entra(c2, "d")
	var hm := btn(p, Rect2(1496, 1, 104, 84), "back", {"rads": Vector4(0, 0, 0, 18)}); ico(hm, "casa", Rect2(26, 22, 52, 52)); hm.pressed.connect(casa); entra(hm, "r")
	return {"titulo": tl}

# candado (ICO.candado)
static func candado(p: Node, r: Rect2, cuerpo := Color("ffd23a"), arco := Color("e8eefc"), ojo := true) -> Control:
	var c := Control.new(); c.position = r.position; c.size = r.size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(c)
	var k := r.size.x / 60.0
	c.draw.connect(func():
		for cp in [[INK, 13], [arco, 6]]:
			var pts := PackedVector2Array([Vector2(18, 27) * k, Vector2(18, 19) * k])
			for i in 17: var a := PI + i * PI / 16; pts.append((Vector2(30, 19) + Vector2(cos(a), sin(a)) * 12) * k)
			pts.append(Vector2(42, 27) * k); c.draw_polyline(pts, cp[0], cp[1] * k, true)
		var sb := StyleBoxFlat.new(); sb.bg_color = cuerpo; sb.set_corner_radius_all(int(7 * k)); sb.set_border_width_all(int(round(5 * k * 0.5))); sb.border_color = INK; sb.anti_aliasing = true
		c.draw_style_box(sb, Rect2(Vector2(11, 25) * k - Vector2(1.25, 1.25) * k, Vector2(38, 29) * k + Vector2(2.5, 2.5) * k))
		if ojo: c.draw_circle(Vector2(30, 38) * k, 4 * k, INK))
	return c

static func radial(p: Node, r: Rect2, ctr: Vector2, cols: Array, radios: Array, o := {}) -> ColorRect:
	var cr := ColorRect.new(); cr.position = r.position; cr.size = r.size; cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/radial.gdshader"); cr.material = m
	m.set_shader_parameter("sz", r.size); m.set_shader_parameter("ctr", ctr)
	for i in cols.size(): m.set_shader_parameter("c%d" % i, cols[i])
	if cols.size() == 2: m.set_shader_parameter("c2", cols[1])
	m.set_shader_parameter("r1", radios[0]); m.set_shader_parameter("r2", radios[1] if radios.size() > 1 else radios[0] + 1)
	for k in o: m.set_shader_parameter(k, o[k])
	p.add_child(cr); return cr

# máscara redondeada: los hijos se recortan a la forma (overflow:hidden con border-radius)
static func recorte(p: Node, r: Rect2, rad: float, bg := Color(1, 1, 1, 1)) -> Panel:
	var pn := Panel.new(); pn.position = r.position; pn.size = r.size; pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new(); sb.bg_color = bg; sb.set_corner_radius_all(int(rad)); sb.anti_aliasing = true
	pn.add_theme_stylebox_override("panel", sb); pn.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.add_child(pn); return pn

static func vgrad(p: Node, r: Rect2, stops: Array) -> TextureRect:
	var g := Gradient.new(); g.offsets = PackedFloat32Array(stops.map(func(s): return s[0])); g.colors = PackedColorArray(stops.map(func(s): return s[1]))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 64
	var t := TextureRect.new(); t.texture = gt; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = r.position; t.size = r.size; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(t); return t
