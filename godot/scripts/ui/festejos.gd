# FESTEJOS = PANT.festejos de la web (p_varios.js): reacciones (balones con cara)
extends Control
const SET := ["feliz", "triste", "enojado", "risa", "gol", "guino", "lentes", "wow"]
var st: Control
var burb: TextureRect
var sels := []

func _ready() -> void:
	var D := Partida.datos()
	st = MW.pantalla(self, "FESTEJOS", [Color("2a7bff"), Color("1846d8")], 160.0)
	var cap := String(Partida.titan(String(D.get("heroe", "leon"))).get("n", "KRAGOR")).to_upper()
	var mid := W.t(st, cap, Rect2(396, 22, 300, 60), 28, "s", Color("7fe3ff")); W.entra(mid, "d")
	var lb := W.t(st, "EQUIPADOS · TOCA PARA PROBAR", Rect2(50, 150, 700, 30), 28, "s"); W.entra(lb, "l")
	for i in 8:
		var x: float = 50 + (i % 4) * 180.0; var y: float = 194 + (i / 4) * 170.0
		var ra := W.plano(st, Rect2(x, y, 160, 150), Color(1, 1, 1, 0.12), {"rad": 18.0, "bw": 4.0, "ink": Color(1, 1, 1, 0.18)})
		ra.mouse_filter = Control.MOUSE_FILTER_STOP
		var f := MW.cara(ra, SET[i], "b", Rect2(20, 15, 120, 120)); f.pivot_offset = Vector2(60, 60)
		sels.append(ra)
		var k := i
		ra.gui_input.connect(func(e):
			if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): _probar(k, f))
		W.entra(ra, "u", i)
	_marca(0)
	# vista previa
	var pre := W.pan(st, Rect2(50, 660, 700, 200)); W.entra(pre, "u", 9)
	MW.titan3d(st, String(D.get("heroe", "leon")), Rect2(64, 560, 190, 300), 0.92, false, true)
	var bb := W.plano(pre, Rect2(214, 30, 140, 140), Color.WHITE, {"rad": 20.0, "bw": 3.5})
	burb = MW.cara(bb, "feliz", "b", Rect2(15, 15, 110, 110)); burb.pivot_offset = Vector2(55, 55)
	var tw := bb.create_tween().set_loops(); bb.pivot_offset = Vector2(70, 70)
	tw.tween_property(bb, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE); tw.tween_property(bb, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	W.t(pre, "ASÍ LO VEN\nTUS RIVALES", Rect2(384, 40, 300, 120), 26, "s")
	# colección
	var der := W.pan(st, Rect2(800, 140, 750, 730), true); W.entra(der, "r")
	var cats := W.plano(der, Rect2(18, 18, 714, 90), W.INK, {"rad": 14.0, "bw": 0.0})
	var cc := [["feliz", "b"], ["triste", "c"], ["enojado", "p"], ["gol", "b"]]
	for i in 4:
		if i == 0: W.grad(cats, Rect2(10, 10, 80, 70), Color("3d8bff"), Color("1f5bff"), {"rad": 12.0, "bw": 0.0})
		MW.cara(cats, cc[i][0], cc[i][1], Rect2(10 + i * 90 + 13, 18, 54, 54))
	var grupos := [["ALEGRÍA", ["feliz", "risa", "gol", "guino", "lentes"], "y", 3], ["TRISTEZA", ["triste", "wow", "triste", "wow", "triste"], "a", 2], ["ENOJO", ["enojado", "enojado", "wow"], "r", 1]]
	var y := 126.0
	for g in grupos:
		var h := W.plano(der, Rect2(18, y + 14, 714, 50), Color(5 / 255.0, 10 / 255.0, 40 / 255.0, 0.4), {"rad": 10.0, "bw": 0.0})
		W.t(h, g[0], Rect2(16, 0, 600, 50), 28, "s")
		y += 14 + 50 + 14
		for i in g[1].size():
			var x: float = 18 + i * (130 + 16.0)
			var f := MW.cara(der, g[1][i], g[2], Rect2(x + 15, y, 100, 100))
			if i >= g[3]:
				f.material = _gris()
				W.candado(der, Rect2(x + 15 + 64, y + 60, 40, 40))
		y += 100
	
func _marca(k: int) -> void:
	for i in sels.size():
		var r: WBox = sels[i]
		r.mat.set_shader_parameter("c1", Color(5 / 255.0, 10 / 255.0, 40 / 255.0, 0.45) if i == k else Color(1, 1, 1, 0.12))
		r.mat.set_shader_parameter("ink", Color.WHITE if i == k else Color(1, 1, 1, 0.18))
		r.mat.set_shader_parameter("bw", 5.0 if i == k else 4.0)

func _probar(k: int, f: TextureRect) -> void:
	_marca(k)
	var tw := f.create_tween(); tw.tween_property(f, "scale", Vector2(1.2, 1.2), 0.1); tw.parallel().tween_property(f, "rotation", deg_to_rad(-8), 0.1)
	tw.tween_property(f, "scale", Vector2.ONE, 0.15); tw.parallel().tween_property(f, "rotation", 0.0, 0.15)
	burb.texture = load("res://ui/caras/cara_%s_b.png" % SET[k])
	burb.scale = Vector2(0.6, 0.6); var t2 := burb.create_tween(); t2.tween_property(burb, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static var _g: ShaderMaterial
static func _gris() -> ShaderMaterial:
	if _g == null:
		_g = ShaderMaterial.new(); var sh := Shader.new()
		sh.code = "shader_type canvas_item; void fragment(){ vec4 c = texture(TEXTURE, UV); float g = dot(c.rgb, vec3(0.3, 0.59, 0.11)) * 0.6; COLOR = vec4(vec3(g), c.a) * COLOR; }"
		_g.shader = sh
	return _g
