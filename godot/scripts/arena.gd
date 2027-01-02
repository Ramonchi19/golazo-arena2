# Arena exportada de la web (tools/claude/godot/dump_arena.js + arena2glb.py) con su luz.
class_name Arena
extends Node3D

var data := {}
var sun: DirectionalLight3D
var env: Environment
var prof := {}
static var _sh := {}

# Lambert de three.js: color * (cielo/suelo + sol * N·L * sombra). El ambiente va como emisión (sin la luz de ambiente de Godot).
func lambert_shader(blend: int, scissor: bool, unlit: bool, dbl: bool, nodw: bool) -> Shader:
	var key := "%d%s%s%s%s" % [blend, scissor, unlit, dbl, nodw]
	if _sh.has(key): return _sh[key]
	var rm := ["cull_disabled" if dbl else "cull_back", "specular_disabled", "diffuse_lambert"]
	if unlit: rm.append("unshaded")
	if blend == 1: rm.append("blend_add")
	if blend == 0 or blend == 1: rm.append("depth_draw_never")
	var c := "shader_type spatial;\nrender_mode %s;\n" % ", ".join(rm)
	c += "uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;\nuniform vec4 col : source_color = vec4(1.0);\nuniform float use_tex = 0.0;\nuniform float use_vc = 0.0;\nuniform vec2 uvs = vec2(1.0);\nuniform vec2 uvo = vec2(0.0);\nuniform vec3 emi = vec3(0.0);\nuniform float cut = 0.5;\nuniform vec3 fill = vec3(0.0); uniform vec3 fill_low = vec3(0.0); uniform float oro_k = 0.0;\n"
	if not unlit: c += '#include "res://shaders/inc/una_pasada.gdshaderinc"\n'
	c += "uniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi; uniform vec3 sc : source_color; uniform float si;\n"
	c += "uniform vec4 pl_pos[8]; uniform vec4 pl_col[8]; uniform int pl_n = 0;\nvec3 pl_sum(vec3 p, vec3 n){ vec3 s = vec3(0.0); for (int i = 0; i < 8; i++){ if (i >= pl_n) break; vec3 d = pl_pos[i].xyz - p; float L = length(d); float f = pl_pos[i].w > 0.0 ? pow(clamp(1.0 - L / pl_pos[i].w, 0.0, 1.0), pl_col[i].w) : 1.0; s += pl_col[i].rgb * f * max(dot(n, d / max(L, 1e-4)), 0.0); } return s; }\nvarying vec3 wn; varying vec3 plv; varying vec4 vc; varying vec3 wpos;\nvoid vertex(){ wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wpos = wp; plv = pl_sum(wp, normalize(wn)); vc = COLOR; }\n"
	c += "void fragment(){ vec4 a = col; if (use_tex > 0.5) a *= texture(tex, UV * uvs + uvo); if (use_vc > 0.5) a.rgb *= vc.rgb;\n float am = clamp((a.r + a.g) * 0.5 - a.b, 0.0, 1.0); a.rgb = mix(a.rgb, mix(vec3(dot(a.rgb, vec3(0.3, 0.55, 0.15))), a.rgb, 0.55) * vec3(1.0, 0.96, 0.88), oro_k * smoothstep(0.12, 0.4, am) * step(a.r, a.g * 1.35));\n"
	if unlit: c += " ALBEDO = a.rgb;"
	else: c += " ALBEDO = a.rgb; vec3 n = normalize(wn); if (!FRONT_FACING) n = -n; EMISSION = a.rgb * (mix(hg, hs, 0.5 * n.y + 0.5) * hi + plv) + emi;\n float stz = max(smoothstep(16.5, 19.0, abs(wpos.z)), smoothstep(34.5, 37.0, abs(wpos.x))) * (1.0 - smoothstep(60.0, 110.0, length(wpos.xz)));\n EMISSION += a.rgb * (fill + fill_low * (1.0 - smoothstep(0.0, 4.0, wpos.y))) * stz; v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));"
	if scissor: c += " ALPHA = a.a; ALPHA_SCISSOR_THRESHOLD = cut;"
	elif blend >= 0 and blend != 3: c += " ALPHA = a.a;"
	c += " }\n"
	if not unlit:
		c += "void light(){ float nl = max(dot(NORMAL, LIGHT), 0.0); if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += up_sol(ALBEDO * sc * si * nl * ATTENUATION); }\n"
	var sh := Shader.new(); sh.code = c; _sh[key] = sh
	if not unlit:   # v400: su gemelo barato (luz en los vértices), ver shaders/inc/ligero
		var d := c.replace('"specular_disabled"', "").replace("specular_disabled, diffuse_lambert", "unshaded, fog_disabled, shadows_disabled").replace("inc/una_pasada", "inc/ligero").replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
		d = d.replace("vc = COLOR; }", "vc = COLOR; vec3 nn = normalize(wn); float stz = max(smoothstep(16.5, 19.0, abs(wp.z)), smoothstep(34.5, 37.0, abs(wp.x))) * (1.0 - smoothstep(60.0, 110.0, length(wp.xz)));\n l_amb = mix(hg, hs, 0.5 * nn.y + 0.5) * hi + plv + (fill + fill_low * (1.0 - smoothstep(0.0, 4.0, wp.y))) * stz; l_w = vec4(wp, nn.y); l_n = nn; l_vis = vis_px > 0.5 ? 1.0 : up_fija(wp, l_n); l_sol = lig_s(wp, nn, sc * si); l_nie = lig_n(length((VIEW_MATRIX * vec4(wp, 1.0)).xyz)); }")
		var i0 := d.find(" ALBEDO = a.rgb; vec3 n"); var i1 := d.find("v_som = up_fija("); i1 = d.find(";", i1) + 1; d = d.left(i0) + " ALBEDO = lig_sale(a.rgb, emi);" + d.substr(i1); var i2 := d.find("void light()"); d = d.left(i2)
		var i3 := d.find("{", d.find("void fragment()")) + 1; var i4 := d.rfind("}"); d = d.left(i3) + " if (lig_enfoto()) { ALBEDO = lig_nieb(texture(piso, lig_uv()).rgb, length(VERTEX)); } else {" + d.substr(i3, i4 - i3) + "} }"
		var s2 := Shader.new(); s2.code = d; sh.set_meta("lig", s2)
	return sh

func to_lambert(m: BaseMaterial3D) -> ShaderMaterial:
	var unlit := m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	var nm := String(m.resource_name)
	var blend := -1
	if "_add" in nm: blend = 1
	elif m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA: blend = 0
	var scissor := m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	if blend < 0 and not scissor: blend = 3
	var sm := ShaderMaterial.new()
	sm.shader = lambert_shader(blend, scissor, unlit, m.cull_mode == BaseMaterial3D.CULL_DISABLED, "_nodw" in nm)
	sm.set_shader_parameter("col", m.albedo_color)
	if m.albedo_texture: sm.set_shader_parameter("tex", m.albedo_texture); sm.set_shader_parameter("use_tex", 1.0)
	sm.set_shader_parameter("use_vc", 1.0 if m.vertex_color_use_as_albedo else 0.0)
	sm.set_shader_parameter("uvs", Vector2(m.uv1_scale.x, m.uv1_scale.y)); sm.set_shader_parameter("uvo", Vector2(m.uv1_offset.x, m.uv1_offset.y))
	if m.emission_enabled: sm.set_shader_parameter("emi", Vector3(m.emission.r, m.emission.g, m.emission.b) * m.emission_energy_multiplier)
	sm.set_shader_parameter("cut", m.alpha_scissor_threshold)
	_light_params(sm)
	if blend == 0 or blend == 1: sm.render_priority = 1
	return sm

var pl_pos := PackedVector4Array()
var pl_col := PackedVector4Array()

func _light_params(sm: ShaderMaterial) -> void:
	var P: Dictionary = prof
	sm.set_shader_parameter("oro_k", float(E.get("oro_k", 0.0)))
	sm.set_shader_parameter("pl_pos", pl_pos); sm.set_shader_parameter("pl_col", pl_col); sm.set_shader_parameter("pl_n", pl_pos.size())
	sm.set_shader_parameter("hs", _c(P.get("hs", 0xdcdcea))); sm.set_shader_parameter("hg", _c(P.get("hg", 0x8c9a4a))); sm.set_shader_parameter("hi", P.get("hem_i", 0.4))
	sm.set_shader_parameter("sc", _c(P.get("sc", 0xffffff))); sm.set_shader_parameter("si", P.get("sun_i", 0.95))

# Mediodía soleado estilo Strikers (el usuario lo pidió para Entrenamiento y Bosque; en la web tenían sol de atardecer)
const SOL := {"hs": 0xc9dcff, "hg": 0x9fb06a, "hem_i": 0.62, "sc": 0xfff3e0, "sun_i": 1.0, "sp": [22, 62, -18],
	"tint": [1.0, 1.0, 1.01], "sat": 1.08, "con": 0.1, "exp": 1.04, "bl": [0.25, 0.9], "vig": 0.35,
	"cielo": ["#6f8fdc", "#8fb3e4", "#e4e6ea"], "niebla": "#dfe7f0", "grass_tint": [1.0, 0.86, 1.0], "grass_pale": "#6b7a30", "grass_k": 0.62}
# Noche mágica (Bosque): cielo azul marino, luz fría de luna, faroles encendidos, niebla oscura y luciérnagas (ambient.gd)
const NOCHE := {"hs": 0x5a68b0, "hg": 0x2e3c36, "hem_i": 0.4, "sc": 0xdde4ff, "sun_i": 0.5, "sp": [-14, 70, -26],
	"tint": [0.96, 0.98, 1.07], "sat": 1.06, "con": 0.16, "exp": 1.0, "bl": [0.7, 0.72], "vig": 0.7,
	"cielo": ["#0a0d2a", "#24245a", "#5b4a7e"], "niebla": "#262c4c", "niebla_n": 35.0, "niebla_f": 260.0,
	"grass_tint": [0.95, 0.85, 0.7], "grass_pale": "#7d8646", "grass_k": 0.72, "grass_cal": 1.55, "faroles": true, "luna": true, "valla": "#3fe0c8",
	"pasto": {"c_line": "#ebeedd", "amb": "#7f93c8", "amb_k": 0.62, "sol_k": 0.5, "pintada": "res://arenas/cancha_bosque.png", "grosor": Vector2(0.0006, 0.0009), "brillo_col": "#9fd8ff", "brillo_k": 0.22}}
const SKY_SH := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 a : source_color; uniform vec3 b : source_color; uniform vec3 c : source_color; uniform float stars = 0.0;
uniform vec3 neb1 : source_color = vec3(0.0); uniform vec3 neb2 : source_color = vec3(0.0); uniform float neb_k = 0.0;
varying vec3 wp;
float h3(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p){ vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
float fbm(vec3 p){ float s = 0.0; float w = 0.5; for (int i = 0; i < 5; i++){ s += w * n3(p); p *= 2.03; w *= 0.5; } return s; }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD); float y = clamp(d.y, 0.0, 1.0);
	vec3 col = y < 0.18 ? mix(c, b, y / 0.18) : mix(b, a, clamp((y - 0.18) / 0.6, 0.0, 1.0));
	if (neb_k > 0.0) {   // nebulosa: nubes de color que se mueven despacio
		float n = fbm(d * 3.2 + vec3(TIME * 0.006, 0.0, TIME * 0.004)); float m = fbm(d * 6.5 - vec3(0.0, TIME * 0.005, 0.0));
		float k = smoothstep(0.38, 0.72, n) * smoothstep(0.03, 0.3, y);
		col = mix(col, mix(neb1, neb2, smoothstep(0.35, 0.75, m)), k * neb_k);
		col += neb2 * pow(smoothstep(0.55, 0.9, n * m * 1.6), 2.0) * neb_k * 0.5 * smoothstep(0.05, 0.3, y);
	}
	vec3 q = floor(d * 420.0); float h = h3(q);
	col += vec3(0.9, 0.92, 1.0) * stars * step(0.9975, h) * smoothstep(0.1, 0.4, y) * (0.6 + 0.4 * sin(TIME * 2.0 + h * 40.0));
	ALBEDO = col; }
"""

# Noches de Strikers con referencias del usuario (17 nov): Volcán = cielo morado con estrellas, fuego naranja, pasto verde olivo cálido;
# Mansión = cielo morado-azul con estrellas, luces blancas y lámparas verde agua, pasto verde menta claro
# v381: césped con el tono medido en sus capturas (verde oliva que se tuesta a la orilla: seco_k); el dibujo es el mismo de siempre
const VOLCAN_N := {"hs": 0xb070e0, "hg": 0x8a3a3a, "hem_i": 0.95, "sc": 0xffd8b0, "sun_i": 0.85, "sp": [-10, 70, -20],
	"tint": [1.03, 1.0, 0.95], "sat": 1.04, "con": 0.28, "exp": 1.0, "bl": [0.8, 0.8], "vig": 0.6,
	"cielo": ["#7a3fe0", "#935ef2", "#8c5bbe"], "niebla": "#5a2a50", "niebla_n": 110.0, "niebla_f": 320.0,
	"grass_tint": [0.95, 1.18, 1.45], "grass_pale": "#738040", "grass_k": 0.72, "grass_cal": 0.72, "faroles": true, "estrellas": true, "sin_sol": true, "valla": "#ff7a2a", "fondo": [0.42, 0.24, 0.55],
	"gradas_luz": "#c04cc0", "gradas_k": 0.45, "luz_baja": "#ff6a1a", "baja_k": 1.4, "reflectores": true, "humo": [150.0, 60.0, 118.0],
	"nebulosa": ["#e48af0", "#3a4ee0", 1.0], "pantallas": "#c8301e", "patron": 1, "suelo": "#3a2a30", "bordo": "#c9c2c8", "rocas": "#b4a8bc", "gente_k": 0.72, "porteria": {"color": "#625670", "canto": "#b2a4ba", "brillo": "#ff7a30"},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#8d9d4f", "pasto_b": "#667238", "fibra_k": 0.46, "fibra_m": 4.0, "tono_k": 0.45, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.55, "filo_k": 0.0, "c_line": "#e6dcd6", "amb": "#ffe4cc", "amb_k": 0.42, "sol": "#fff2e2", "sol_k": 0.60, "emblema": "res://arenas/patron_volcan_seco.png", "seco_k": 0.90, "nieve_col": "#be9e50", "borde_k": 0.10, "esquina_k": 0.10, "centro_k": 0.0, "lava_k": 0.40, "lava_col": "#ff6a1e", "brillo_col": "#ffe0b0", "brillo_k": 0.03, "poda_k": 0.0, "grava_k": 0.0, "pozo_k": 0.0, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# v382: césped con el tono medido en sus capturas (azul verdoso que se aclara a menta: seco_k); los murciélagos son los mismos
const MANSION_N := {"hs": 0x7a6ae0, "hg": 0x3a4a6a, "hem_i": 0.85, "sc": 0xeaf0ff, "sun_i": 0.8, "sp": [12, 72, -18],
	"tint": [0.98, 1.0, 1.06], "sat": 1.1, "con": 0.14, "exp": 1.02, "bl": [0.65, 0.8], "vig": 0.55,
	"cielo": ["#6f42ae", "#2f4da3", "#6866a9"], "niebla": "#4a3a8a", "niebla_n": 30.0, "niebla_f": 170.0,
	"grass_tint": [1.35, 1.08, 0.92], "grass_pale": "#7b9685", "grass_k": 0.75, "grass_cal": 0.8, "faroles": true, "estrellas": true, "sin_sol": true, "valla": "#d84bff", "fondo": [0.3, 0.24, 0.55],
	"gradas_luz": "#3fe0c8", "gradas_k": 0.95, "luz_baja": "#c040ff", "baja_k": 0.5, "reflectores": true,
	"nebulosa": ["#c070f0", "#2e6cf0", 0.9], "patron": 3, "suelo": "#2a2238", "gente_k": 0.75, "estadio2": {"grada": "res://arenas/extra/grada_mansion.glb", "s": 13.0, "zf": 17.4, "dir": "res://arenas/extra/mansion/", "luz": 0.22, "tinte": {"luz": 0.3, "cla": "#a493cc", "osc": "#30263f", "glow_l0": 0.32, "glow_l1": 0.6, "glow_k": 2.0}}, "casa_tinte": {"keep_sat": 0.0, "mezcla": 0.8, "sat_gate": 0.0, "cla": "#a898cc", "osc": "#2e2540", "glow_l0": 0.6, "glow_l1": 0.8, "glow_k": 1.6, "luz": 0.28, "techo_k": 0.0}, "bordo": "#4a3c58",
	"porteria": {"antorchas": false},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#6c898d", "pasto_b": "#4a5f62", "fibra_k": 0.46, "fibra_m": 4.0, "tono_k": 0.45, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.55, "filo_k": 0.0, "c_line": "#f2f2f8", "amb": "#dce4f4", "amb_k": 0.42, "sol": "#f4f6ff", "sol_k": 0.60, "emblema": "res://arenas/patron_mansion_menta.png", "seco_k": 0.90, "nieve_col": "#9bb99c", "borde_k": 0.10, "esquina_k": 0.10, "centro_k": 0.0, "lava_k": 0.22, "lava_col": "#d860ff", "brillo_col": "#d0f0e8", "brillo_k": 0.03, "poda_k": 0.0, "grava_k": 0.0, "pozo_k": 0.0, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# Playa pirata con la referencia de Strikers que mandó el usuario (18 nov, estadio de la jungla de día):
# cielo azul limpio con nubes, sol fuerte de mediodía, mucha luz de ambiente (sombras suaves), colores muy saturados, pasto lima claro
const PLAYA_SOL := {"hs": 0xd6ecff, "hg": 0xb8c88a, "hem_i": 0.7, "sc": 0xfff4dc, "sun_i": 1.1, "sp": [18, 70, -14],
	"tint": [1.0, 1.0, 1.0], "sat": 1.16, "con": 0.09, "exp": 1.05, "bl": [0.3, 0.88], "vig": 0.25,
	"cielo": ["#3d8ee8", "#6fb6f4", "#d4ecf8"], "niebla": "#cfe6f6", "grass_tint": [0.96, 1.06, 0.8], "grass_pale": "#93c44a", "grass_k": 0.58}
# Día estilo Strikers (21 nov, referencias del usuario: estadios de día de Strikers): sol alto (sombras cortas), mucha luz de ambiente azulada
# (sombras claras), colores vivos y poco contraste; pasto de dos verdes limpios con líneas blancas gruesas (shaders/grass2.gdshader)
const DIA := {"hs": 0xd2e6ff, "hg": 0xb4c886, "hem_i": 0.68, "sc": 0xfff3e0, "sun_i": 0.95, "sp": [16, 58, -24],
	"tint": [1.0, 1.0, 1.0], "sat": 1.0, "con": 0.08, "exp": 1.0, "bl": [0.45, 0.82], "vig": 0.2, "rimLin": [1.0, 0.97, 0.9], "rim_i": 0.42,
	"cielo": ["#3f8ef0", "#7cbcf6", "#dcefff"], "niebla": "#d6eaf8",
	"pasto": {"c_base": "#8fa248", "c_onda": "#73873a", "c_line": "#ebeedd", "amb": "#9aa6bc", "amb_k": 0.42, "sol_k": 0.68, "grano": 0.6, "diseno": 0.05, "pintada": "res://arenas/cancha_dia.png", "grosor": Vector2(0.0006, 0.0009)}}
# Entrenamiento y Bosque (24 nov, referencia del usuario): mismo pasto verde medio con franjas a lo largo, marcos podados alrededor de las áreas,
# bloques en las orillas, grava gris junto a la valla blanca-menta de ladrillos; Entrenamiento de día con un balón podado, Bosque de noche con una luna
# v368: Entrenamiento = bloques de tierra y pasto y gradas de Tripo del usuario (scripts/colinas.gd), de día, tono de la jungla de día
const CAMPO_D := {"hs": 0xd8e6ff, "hg": 0xd2b48c, "hem_i": 0.62, "sc": 0xfff0d8, "sun_i": 0.86, "sp": [-20, 58, -20],
	"tint": [1.0, 1.0, 1.0], "sat": 1.0, "con": 0.12, "exp": 0.96, "bl": [0.2, 0.96], "vig": 0.28, "rimLin": [1.0, 0.96, 0.86], "rim_i": 0.40,
	"cielo": ["#3f86dc", "#7ab4ee", "#d2e6f4"], "niebla": "#bcd6e8", "niebla_n": 130.0, "niebla_f": 520.0, "sin_sol": true,
	"tierra_col": "#7a5230", "valla": "#dcecff", "patron": 0, "gente_k": 0.80, "gente_sat": 0.92, "gente_tono": "#fff6e6", "porteria": {"antorchas": false, "madera": true},
	"colinas": {"tierra": "#b08a62", "verde": "#748c40", "sat_tierra": 0.74, "sat_madera": 0.70, "luz_t": 1.22, "copa": "#54863a", "copa2": "#6c9240"},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#a4b858", "pasto_b": "#6e8a3c", "fibra_k": 0.40, "fibra_m": 4.0, "tono_k": 0.45, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.6, "filo_k": 0.0, "c_line": "#e2dac4", "amb": "#e6ecff", "amb_k": 0.34, "sol": "#fff4dc", "sol_k": 0.62, "emblema": "res://arenas/patron_colinas.png", "borde_k": 0.06, "esquina_k": 0.0, "centro_k": 0.0, "lava_k": 0.04, "lava_col": "#c8e4ff", "brillo_col": "#fff0c0", "brillo_k": 0.02, "poda_k": 0.0, "grava_k": 0.0, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# v374: Bosque encantado de noche (scripts/claro.gd): luz de luna verde azulada y frutos dorados encendidos
const BOSQUE_N := {"hs": 0x7a92e0, "hg": 0x46604e, "hem_i": 0.60, "sc": 0xe8f2ff, "sun_i": 0.90, "sp": [-14, 60, -22],
	"tint": [1.0, 1.0, 1.0], "sat": 1.05, "con": 0.16, "exp": 1.0, "bl": [0.55, 0.86], "vig": 0.44, "rimLin": [0.82, 0.94, 1.0], "rim_i": 0.42,
	"cielo": ["#0c1440", "#1f3a78", "#3f6a8e"], "niebla": "#1c3a56", "niebla_n": 60.0, "niebla_f": 230.0, "luna": true, "sin_sol": true, "nebulosa": ["#4a9ad0", "#3a4ed0", 0.5],
	"valla": "#a8ffe0", "patron": 2, "gente_k": 0.95, "gente_sat": 1.0, "gente_tono": "#ffffff",
	"claro": {"tierra": "#6a5548", "musgo": "#4a7434", "copa": "#2c6a40", "copa2": "#2f7260", "tinta_piedra": "#c4c8dc", "luz_piedra": 1.0, "sat_tronco": 0.42, "sol_k": 0.72, "rebote": "#fff0d0", "rebote_k": 0.5, "acento": "#8affc8", "roca": "#8d9088", "hoja": "#3f8a4c", "hoja2": "#2f7a62", "flor": "#ffd25a"},
	"porteria": {"madera": true, "viga": "res://arenas/tronco.png", "sat": 0.40, "luz": 1.0, "tinta": "#eadfce", "grueso": 0.66, "antorchas": false},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#9cc070", "pasto_b": "#5f8a4a", "fibra_k": 0.46, "fibra_m": 4.0, "tono_k": 0.45, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.6, "filo_k": 0.0, "c_line": "#e4e6dc", "amb": "#c0d4ee", "amb_k": 0.36, "sol": "#f8fff4", "sol_k": 0.76, "emblema": "res://arenas/patron_claro.png", "borde_k": 0.10, "esquina_k": 0.0, "centro_k": 0.0, "lava_k": 0.12, "lava_col": "#8affc8", "brillo_col": "#d0f0e8", "brillo_k": 0.03, "poda_k": 0.0, "grava_k": 0.0, "pozo_k": 0.42, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# Leyendas (24 nov, referencias del usuario: castillo de Strikers de día): templo de mármol blanco y oro, en tierra firme
# (colinas, cipreses y montañas con neblina cálida; sin nubes ni islas flotantes), pasto lima con franjas anchas, estrellas y espirales podadas
const CASTILLO := {"hs": 0xd6e8ff, "hg": 0xc8c48e, "hem_i": 0.56, "sc": 0xfff0d6, "sun_i": 0.8, "sp": [18, 62, -26],
	"tint": [1.0, 0.99, 0.97], "sat": 1.04, "con": 0.10, "exp": 0.97, "bl": [0.5, 0.88], "vig": 0.24, "rimLin": [1.0, 0.95, 0.85], "rim_i": 0.42,
	"cielo": ["#3f86ea", "#86c0f6", "#eef2f4"], "niebla": "#e6ecf0", "niebla_n": 150.0, "niebla_f": 720.0, "valla": "#ffe7a8", "patron": 3, "gente_k": 1.0, "gente_sat": 1.0, "gente_tono": "#ffffff",
	"coliseo": {"oro": "#b98a3a", "orilla": "#e2c8a2", "piso": "#ecd4ae", "agua1": "#1a95a6", "agua2": "#3cc4c4"},
	"porteria": {"madera": true, "viga": "res://arenas/piedra.png", "sat": 0.30, "luz": 1.08, "tinta": "#d9b66c", "grueso": 0.74, "antorchas": false},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#a4b858", "pasto_b": "#6e8a3c", "fibra_k": 0.40, "fibra_m": 4.0, "tono_k": 0.45, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.6, "filo_k": 0.0, "c_line": "#e2dac4", "amb": "#e6ecff", "amb_k": 0.34, "sol": "#fff4dc", "sol_k": 0.62, "emblema": "res://arenas/patron_campeones.png", "borde_k": 0.06, "esquina_k": 0.0, "centro_k": 0.0, "lava_k": 0.04, "lava_col": "#c8e4ff", "brillo_col": "#fff0c0", "brillo_k": 0.02, "poda_k": 0.0, "grava_k": 0.0, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# Playa pirata (24 nov, referencias del usuario: estadio de la selva de día): pasto lima con franjas, una ola podada que cruza la cancha,
# un ancla en cada mitad y hojas de palma en las orillas; bordo de arena, valla dorada de escamas, portería de troncos con antorchas y mar alrededor
# v364: Playa de NOCHE (referencia del usuario, 27 dic): caleta de selva alrededor de la cancha (scripts/costa.gd), luz fuerte sobre las porterías que baja
# hacia el centro, todo lo de afuera oscuro y morado, sombras azuladas, río azul profundo, barco detrás de la portería rival
const PLAYA_P := {"hs": 0x7a74d8, "hg": 0x4a4468, "hem_i": 0.62, "sc": 0xf2f2ff, "sun_i": 0.95, "sp": [20, 60, -13],
	"tint": [1.0, 1.0, 1.02], "sat": 1.06, "con": 0.16, "exp": 1.0, "bl": [0.55, 0.86], "vig": 0.42, "rimLin": [0.86, 0.90, 1.0], "rim_i": 0.42,
	"cielo": ["#141047", "#2c2a7c", "#5a3f98"], "niebla": "#1c1a44", "niebla_n": 95.0, "niebla_f": 330.0, "estrellas": true, "sin_sol": true, "nebulosa": ["#8a5ae0", "#2a50c8", 0.6],
	"tierra_col": "#7a5568", "valla": "#d4da5a", "patron": 0, "gente_k": 0.95, "gente_sat": 1.0, "gente_tono": "#ffffff", "gorro_extra": "res://arenas/gente/hongo_playa_rosa.jpg", "porteria": {"troncos": true, "antorchas": false},
	"costa": {"tierra": "#765264", "tierra2": "#5c4660", "selva": "#2a3440", "roca": "#8d9088", "musgo": "#6d8442", "tabla": "#8a6552", "tronco": "#735246", "hoja": "#3f8a4c", "hoja2": "#2f7a62", "paja": "#8a8250", "flor": "#ff6aa8", "verde": "#74a83a",
		"luz": 0.62, "rebote": "#fff6e4", "rebote_k": 0.62, "acento": "#d8de52", "acento_k": 0.24, "barco": [5.6, 15.2, 23.0, 0.85, 0.10], "barco_y": [3.0, 8.5]},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#a2c67a", "pasto_b": "#658f55", "fibra_k": 0.46, "fibra_m": 4.0, "tono_k": 0.45, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.6, "filo_k": 0.0, "c_line": "#e6e2ea", "amb": "#c8ccee", "amb_k": 0.36, "sol": "#fbfaff", "sol_k": 0.80, "emblema": "res://arenas/patron_caleta.png", "borde_k": 0.10, "esquina_k": 0.0, "centro_k": 0.0, "lava_k": 0.16, "lava_col": "#d8de52", "brillo_col": "#d8e8ff", "brillo_k": 0.03, "poda_k": 0.0, "grava_k": 0.0, "pozo_k": 0.46, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# v372: Desierto de noche con las piezas de Tripo del usuario (scripts/templo.gd): arena dorada, cielo morado, fogatas
const DESIERTO := {"hs": 0x7c62d8, "hg": 0x8a5638, "hem_i": 0.56, "sc": 0xfff0d8, "sun_i": 0.92, "sp": [-18, 60, -20],
	"tint": [1.0, 1.0, 1.0], "sat": 1.04, "con": 0.16, "exp": 1.0, "bl": [0.5, 0.88], "vig": 0.42, "rimLin": [1.0, 0.88, 0.74], "rim_i": 0.42,
	"cielo": ["#24106a", "#4a2a9e", "#8e4aa8"], "niebla": "#6a3a86", "niebla_n": 58.0, "niebla_f": 185.0, "estrellas": true, "sin_sol": true, "nebulosa": ["#b06ae0", "#4a3ed0", 0.55],
	"tierra_col": "#a87440", "valla": "#ff8a3a", "patron": 2, "gente_k": 1.0, "gente_sat": 1.0, "gente_tono": "#ffffff",
	"templo": {"grada_k": 0.62, "orilla": "#b8905e", "arena": "#a07a56", "palma": "#5c8a3a", "tinta": "#e8d6c0", "sat": 0.50, "luz_t": 0.94, "sol_k": 0.66, "rebote": "#ffe2b0", "rebote_k": 0.42, "acento": "#ff8a3a"},
	"porteria": {"madera": true, "viga": "res://arenas/piedra.png", "sat": 0.6, "luz": 0.95, "tinta": "#d8bca8", "grueso": 0.74, "fuego": true, "antorchas": true},
	"pasto": {"fino": true, "fibra": "res://arenas/arena_fina.png", "pasto_a": "#ecc27c", "pasto_b": "#b98a4c", "fibra_k": 0.30, "fibra_m": 4.0, "tono_k": 0.25, "capa2": 0.35, "linea_p": 1.6, "emb_p": 0.5, "filo_k": 0.0, "c_line": "#eadcc6", "amb": "#e0d0f0", "amb_k": 0.34, "sol": "#fff4e0", "sol_k": 0.70, "emblema": "res://arenas/patron_templo.png", "borde_k": 0.10, "esquina_k": 0.0, "centro_k": 0.0, "lava_k": 0.14, "lava_col": "#ff8a3a", "brillo_col": "#ffe0a0", "brillo_k": 0.02, "poda_k": 0.0, "grava_k": 0.0, "pozo_k": 0.30, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# v379: Tundra de noche (scripts/fortaleza.gd): estadio cerrado de hielo, pasto verde pino con nieve, canal congelado, fogatas y aurora
const TUNDRA := {"hs": 0x6a86d8, "hg": 0x46587a, "hem_i": 0.68, "sc": 0xe4f0ff, "sun_i": 0.72, "sp": [-14, 66, -22],
	"tint": [0.98, 1.0, 1.03], "sat": 1.06, "con": 0.16, "exp": 1.0, "bl": [0.5, 0.86], "vig": 0.42,
	"cielo": ["#06122e", "#123a62", "#2e6a8a"], "niebla": "#1e3450", "niebla_n": 90.0, "niebla_f": 420.0, "estrellas": true, "sin_sol": true,
	"nebulosa": ["#3dffb0", "#9a5cf0", 0.85], "valla": "#7ae4ff", "patron": 3, "gente_k": 1.0, "gente_sat": 1.0, "gente_tono": "#ffffff",
	"fortaleza": {"hielo": "#cfe0f6", "orilla": "#a8c8ea", "nieve": "#d4e2f4"},
	"porteria": {"madera": true, "viga": "res://arenas/madera.png", "sat": 0.62, "luz": 0.86, "tinta": "#c8b0a0", "grueso": 0.74, "antorchas": true},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#7fae7c", "pasto_b": "#4f8468", "fibra_k": 0.42, "fibra_m": 4.0, "tono_k": 0.35, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.55, "filo_k": 0.0, "c_line": "#f2f6fa", "amb": "#b4ccf4", "amb_k": 0.38, "sol": "#eef6ff", "sol_k": 0.70, "emblema": "res://arenas/patron_fortaleza.png", "nieve_k": 1.0, "nieve_col": "#dce9f8", "borde_k": 0.0, "esquina_k": 0.0, "centro_k": 0.0, "lava_k": 0.08, "lava_col": "#7ae4ff", "brillo_col": "#d0ecff", "brillo_k": 0.03, "poda_k": 0.0, "grava_k": 0.0, "pozo_k": 0.34, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
# v376: Pueblo de día (scripts/plaza.gd): sol cálido, cantera clara, canal de agua, césped de dos verdes con estandartes y papel picado
const PUEBLO := {"hs": 0xdce8ff, "hg": 0xd8b898, "hem_i": 0.66, "sc": 0xffecd0, "sun_i": 0.90, "sp": [-22, 56, -20],
	"tint": [1.0, 1.0, 1.0], "sat": 1.03, "con": 0.13, "exp": 0.96, "bl": [0.22, 0.96], "vig": 0.26, "rimLin": [1.0, 0.95, 0.86], "rim_i": 0.42,
	"cielo": ["#3f86dc", "#7ab6f0", "#dcebf6"], "niebla": "#cfdfee", "niebla_n": 130.0, "niebla_f": 520.0, "sin_sol": true,
	"valla": "#fff0c8", "patron": 2, "gente_k": 0.86, "gente_sat": 1.0, "gente_tono": "#fffaf0",
	"plaza": {"cantera": "#f4dcd0", "piso": "#f2e6d2", "pasto": "#5f8436", "agua1": "#1878a4", "agua2": "#36aace", "agua3": "#b4ecf8"},
	"porteria": {"madera": true, "sat": 0.62, "luz": 0.95, "antorchas": false},
	"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "#b9cb52", "pasto_b": "#6f973a", "fibra_k": 0.34, "fibra_m": 4.0, "tono_k": 0.35, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.5, "filo_k": 0.0, "c_line": "#ece2cc", "amb": "#e8eeff", "amb_k": 0.36, "sol": "#fff2d6", "sol_k": 0.62, "emblema": "res://arenas/patron_plaza.png", "borde_k": 0.05, "esquina_k": 0.0, "centro_k": 0.0, "lava_k": 0.03, "lava_col": "#fff0c8", "brillo_col": "#fff0c0", "brillo_k": 0.02, "poda_k": 0.0, "grava_k": 0.0, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}
const ESTILO := {"campo": CAMPO_D, "pueblo": PUEBLO, "playa": PLAYA_P, "bosque": BOSQUE_N, "volcan": VOLCAN_N, "mansion": MANSION_N, "leyendas": CASTILLO, "desierto": DESIERTO, "tundra": TUNDRA}
# brillo del pasto medido contra la web (16 nov) en cada arena con pasto (Entrenamiento usa los valores del shader)
const GRASS_CAL := {"pueblo": Vector3(.73, .65, 1.0), "playa": Vector3(.91, .82, 1.0), "volcan": Vector3(.67, .56, 1.0), "mansion": Vector3(.56, .5, 1.0), "leyendas": Vector3(.56, .52, 1.0)}
var arena_name := ""
var modelo: Node3D   # el modelo de la arena (Costa saca de ahí sus piezas)
var sunny := false   # hay estilo nuevo (soleado o noche)
var E := {}
var pasto_mat: ShaderMaterial

func setup(name: String, soleado := false) -> void:
	arena_name = name
	data = JSON.parse_string(FileAccess.get_file_as_string("res://arenas/%s.json" % name))
	prof = data.get("luz", {}) if data.get("luz") != null else {}
	E = ESTILO.get(name, {}) if soleado else {}
	sunny = not E.is_empty()
	if sunny:
		prof = prof.duplicate(true); prof.merge(E, true)
		if not E.get("faroles", false): prof.erase("lamps")
	for L in data.get("lights", []):
		if pl_pos.size() >= 8 or (sunny and not E.get("faroles", false)): break
		pl_pos.append(Vector4(L["p"][0], L["p"][1], L["p"][2], L["d"]))
		pl_col.append(Vector4(L["c"][0] * L["i"], L["c"][1] * L["i"], L["c"][2] * L["i"], L["k"]))
	var sc: Node3D = load("res://arenas/%s.glb" % name).instantiate()
	add_child(sc); modelo = sc
	# materiales como los de la web: difuso Lambert, sin brillo especular; los que suman luz, en modo suma
	var conv := {}
	var crece := {}   # v373: duendes y esqueletos pegados en el modelo, un poco más grandes (desde los pies)
	if sunny and Gente.COPIA.has(name): crece = {"%s_%d.png" % [name, Gente.COPIA[name] + 2]: 1.25, "%s_%d.png" % [name, Gente.COPIA[name] + 3]: 1.24}
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		if not crece.is_empty() and mi.mesh.get_surface_count() == 1 and mi.mesh.surface_get_material(0) is BaseMaterial3D and mi.mesh.surface_get_material(0).albedo_texture:
			var ck: float = crece.get(mi.mesh.surface_get_material(0).albedo_texture.resource_path.get_file(), 1.0)
			if ck != 1.0: var ab: AABB = mi.mesh.get_aabb(); var pie := ab.get_center(); pie.y = ab.position.y; mi.transform = mi.transform * Transform3D(Basis.from_scale(Vector3.ONE * ck), pie * (1.0 - ck))
		# día estilo Strikers: el estadio no tira sombra sobre la cancha (solo los titanes y el balón)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if E.has("pasto") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var gb: AABB = mi.global_transform * mi.get_aabb()
		var es_casa := false
		if E.has("estadio2") or E.has("club"):
			if E.has("club") and gb.size.length() < 0.01: mi.visible = false; continue   # restos sin tamaño del público viejo
			var c2 := gb.get_center(); var q := Vector2(absf(c2.x), absf(c2.z)) - Vector2(Sim.L - Sim.CR, Sim.HW - Sim.CR)
			var sdr := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - Sim.CR
			var casa := E.has("estadio2") and c2.x > Sim.L + 2.0 and absf(c2.z) < 13.0 and gb.size.z < 30.0
			var porteria := absf(c2.x) > Sim.L - 0.8 and absf(c2.x) < Sim.L + 4.0 and absf(c2.z) < Sim.GW + 1.3 and gb.size.x < 6 and gb.size.z < 13
			var rr := Vector2(c2.x, c2.z).length(); var montana := rr > 75.0 and gb.size.y > 8.0
			if OS.get_environment("SIN_E2") == "" and sdr > 0.6 and rr < 110.0 and not casa and not porteria and not montana and gb.size.x < 200: mi.visible = false; continue   # gradas viejas, casitas de afuera y fantasmas
			es_casa = casa and not porteria
		if E.has("costa") or E.has("colinas") or E.has("templo") or E.has("claro") or E.has("plaza") or E.has("fortaleza") or E.has("coliseo"):   # v364: todo se arma de nuevo; del modelo quedan la cancha y el cielo (Costa toma las piezas que usa)
			var c3 := gb.get_center(); var es_c := gb.size.x > 60 and gb.size.x < 80 and gb.size.y < 0.6 and c3.length() < 6 and absf(gb.size.x - 64.38) > 0.6
			var red := not E.has("templo") and not E.has("claro") and not E.has("plaza") and not E.has("fortaleza") and not E.has("coliseo") and absf(c3.x) > Sim.L - 0.8 and absf(c3.x) < Sim.L + 4.0 and absf(c3.z) < Sim.GW + 1.3 and gb.position.y < Sim.GH + 2.0 and gb.size.x < 6 and gb.size.z < 13
			if not (es_c or red or (gb.size.x > 300 and gb.size.y > 100) or (E.has("colinas") and Vector2(c3.x, c3.z).length() > 140 and c3.y > 50)): mi.visible = false; continue
		if E.has("rehacer"):   # estadio rehecho: del modelo viejo solo quedan la cancha, la portería, el piso grande y lo lejano (montañas)
			var cc := gb.get_center()
			var es_cancha := gb.size.x > 60 and gb.size.x < 80 and gb.size.y < 0.6 and cc.length() < 6
			var es_porteria := absf(cc.x) > Sim.L - 0.8 and absf(cc.x) < Sim.L + 4.0 and absf(cc.z) < Sim.GW + 1.3 and gb.position.y < Sim.GH + 2.0 and gb.size.x < 6 and gb.size.z < 13
			if not (es_cancha or es_porteria or gb.size.x > 300 or Vector2(cc.x, cc.z).length() > 95): mi.visible = false; continue
		if E.has("grada_nueva") and absf(gb.get_center().z) > 17.0 and absf(gb.get_center().z) < 40.0 and absf(gb.get_center().x) < 33.0 and gb.size.x < 40.0:
			mi.visible = false; continue   # gradas viejas de los costados: van las nuevas
		if E.has("gradas_dz") and gb.size.x < 60 and absf(gb.get_center().z) > 17.5 and absf(gb.get_center().z) < 46 and absf(gb.get_center().x) < 34.5:   # gradas de los costados más cerca de la cancha
			mi.global_position.z -= signf(gb.get_center().z) * float(E.gradas_dz); gb = mi.global_transform * mi.get_aabb()
		if absf(gb.size.x - 64.38) < 0.6 and absf(gb.size.z - 10.72) < 0.6 and gb.size.y < 2.5: mi.visible = false; continue
		if E.has("ocultar") and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) is BaseMaterial3D:   # cielo flotante fuera: nubes, islas y lo lejano
			var m0: BaseMaterial3D = mi.mesh.surface_get_material(0); var ch := m0.albedo_color.to_html(false); var rr0 := Vector2(gb.get_center().x, gb.get_center().z).length(); var fuera := false
			if m0.albedo_texture == null:
				for o in E.ocultar:
					if ch == String(o[0]) and rr0 > float(o[1]): fuera = true
			if fuera: mi.visible = false; continue   # borde viejo: ahora va la reja sobre la línea
		if E.has("pasto") and absf(gb.get_center().x) > Sim.L - 1.5 and absf(gb.get_center().x) < Sim.L + 3.5 and absf(gb.get_center().z) < Sim.GW + 1.5 and gb.size.y > 0.5 and gb.size.y < 6.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON   # la portería sí tira sombra sobre el pasto
		if E.get("mar", false) and gb.size.x > 300 and gb.size.y < 0.5: mi.visible = false; continue   # el piso de afuera se vuelve mar
		if (E.has("suelo") or E.has("suelo_tex")) and gb.size.x > 300 and gb.size.y < 0.5:   # piso grande de afuera: roca oscura o baldosas
			var sm := StandardMaterial3D.new(); sm.albedo_color = Color(E.get("suelo", "#ffffff")); sm.roughness = 1.0; sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			if E.has("suelo_tex"): sm.albedo_texture = load(E.suelo_tex); sm.uv1_scale = Vector3(gb.size.x / 3.0, gb.size.z / 3.0, 1); sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			for si in mi.mesh.get_surface_count(): mi.set_surface_override_material(si, sm)
			continue
		for si in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(si)
			if not (m is BaseMaterial3D): continue
			var at: Texture2D = m.albedo_texture
			if at and at.get_width() == 1728 and at.get_height() == 1152 and (prof.get("grass") is Dictionary or E.has("pasto")) and (mi.global_transform * mi.get_aabb()).size.x < 100:   # solo la cancha (el piso grande de afuera no lleva líneas)
				if E.has("pasto"):   # pasto estilo Strikers
					var pz: Dictionary = E.pasto; var g2 := ShaderMaterial.new(); g2.shader = load("res://shaders/grass2.gdshader"); pasto_mat = g2
					g2.set_shader_parameter("g1", at); g2.set_shader_parameter("hojas", load("res://arenas/pasto_hojas.png"))
					for k in pz:
						if not (k in ["pintada", "lineas", "tile", "emblema", "fibra"]): g2.set_shader_parameter(k, Color(pz[k]) if pz[k] is String else pz[k])
					if OS.get_environment("PASTO_R") != "":   # pruebas v309b: PASTO_R="desat,verde,luz"
						var pr := OS.get_environment("PASTO_R").split(",")
						g2.set_shader_parameter("desat_k", float(pr[0])); g2.set_shader_parameter("verde_g", float(pr[1])); g2.set_shader_parameter("luz_m", float(pr[2]))
					if OS.get_environment("PASTO_V") != "":   # pruebas v309: variantes de color, PASTO_V="claro,oscuro,osc_k"
						var pv := OS.get_environment("PASTO_V").split(",")
						g2.set_shader_parameter("pinta_k", 1.0); g2.set_shader_parameter("col_claro", Color(pv[0])); g2.set_shader_parameter("col_oscuro", Color(pv[1])); g2.set_shader_parameter("osc_k", float(pv[2]))
					if OS.get_environment("PASTO_VIEJO") != "":   # pruebas: comparar contra el pasto de antes (v308)
						for k in ["vin_k", "franja_k", "amarillo_k", "grano_f", "sombra_k"]: g2.set_shader_parameter(k, 0.0)
						g2.set_shader_parameter("emb_suave", 1.0)
					if pz.has("lineas"): g2.set_shader_parameter("g1", load(pz.lineas))
					if pz.has("tile"):
						g2.set_shader_parameter("usa_tile", true); g2.set_shader_parameter("tile", load(pz.tile)); g2.set_shader_parameter("usa_pintada", false)
						if pz.has("emblema"): g2.set_shader_parameter("emblema", load(pz.emblema))
					if pz.has("fibra"): g2.set_shader_parameter("fibra", load(pz.fibra)); g2.set_shader_parameter("emblema", load(pz.emblema))
					if pz.has("pintada"): g2.set_shader_parameter("pintada", load(pz.pintada)); g2.set_shader_parameter("usa_pintada", true); g2.set_shader_parameter("pelusa", load("res://arenas/pasto_pelusa.png"))
					mi.set_surface_override_material(si, g2); continue
				var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/grass.gdshader")
				gm.set_shader_parameter("g1", at); gm.set_shader_parameter("tcol", load("res://arenas/pasto_color.png"))
				var gt: Array = prof["grass"]["tint"]; gm.set_shader_parameter("tint", Vector3(gt[0], gt[1], gt[2]))
				if GRASS_CAL.has(name): var gcl: Vector3 = GRASS_CAL[name]; gm.set_shader_parameter("cal_h", gcl); gm.set_shader_parameter("cal_s", gcl)
				if sunny:
					var st: Array = E.grass_tint; gm.set_shader_parameter("tint", Vector3(st[0], st[1], st[2]))
					var gc: float = E.get("grass_cal", 1.0)   # de noche la cancha va más iluminada que lo de alrededor (reflectores)
					gm.set_shader_parameter("cal_h", Vector3.ONE * gc); gm.set_shader_parameter("cal_s", Vector3.ONE * gc)
					gm.set_shader_parameter("pale", Color(E.grass_pale)); gm.set_shader_parameter("pale_k", E.grass_k)
				_light_params(gm)
				mi.set_surface_override_material(si, gm); continue
			if OS.get_environment("NOCONV") != "": continue
			if es_casa and E.has("casa_tinte") and m.albedo_texture and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not ("_add" in String(m.resource_name)):
				mi.set_surface_override_material(si, _tinte(m, E.casa_tinte)); continue
			if not conv.has(m):
				var mr: BaseMaterial3D = m
				if E.get("vc_fondo", false) and m.albedo_texture == null and m.albedo_color.to_html(false) == "ffffff" and mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_COLOR] != null: mr = m.duplicate(); mr.vertex_color_use_as_albedo = true; mr.albedo_color = Color(E.vc_fondo) if E.vc_fondo is String else Color.WHITE
				if E.has("recolor"):
					var kk: String = m.albedo_texture.resource_path.get_file() if m.albedo_texture else m.albedo_color.to_html(false)
					if E.recolor.has(kk): mr = m.duplicate(); mr.albedo_color = Color(E.recolor[kk])
				conv[m] = to_lambert(mr)
			mi.set_surface_override_material(si, conv[m])
			if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or "_add" in String(m.resource_name): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if sunny: _sunny_fix(sc)
	if E.has("bordo"): _bordo(Color(E.bordo).darkened(.45))   # bordo grueso y bajo pegado a la línea (como la referencia del volcán)
	_glow_fence()   # muro de energía justo desde la línea
	if E.get("tierra", false): _tierra()
	if E.get("mar", false): _mar()
	if E.has("rocas"): _rocas(Color(E.rocas))
	if E.has("grada_nueva"): _grada_nueva(E.grada_nueva)
	if E.has("rehacer"): _rehacer(E.rehacer)
	if E.has("estadio2") and OS.get_environment("SIN_E2") == "": _estadio2(E.estadio2)
	if E.has("club"): Club.armar(self, E.club)
	if E.has("costa"): Costa.armar(self, E.costa)
	if E.has("colinas"): Colinas.armar(self, E.colinas)
	if E.has("templo"): Templo.armar(self, E.templo)
	if E.has("claro"): Claro.armar(self, E.claro)
	if E.has("plaza"): Plaza.armar(self, E.plaza)
	if E.has("fortaleza"): Fortaleza.armar(self, E.fortaleza)
	if E.has("coliseo"): Coliseo.armar(self, E.coliseo)
	if E.has("franja"): _franja(E.franja)
	_sprites()
	_lights()

func _c(n) -> Color:
	var i := int(n); return Color8((i >> 16) & 255, (i >> 8) & 255, i & 255)

func _sprites() -> void:
	var cache := {}
	for s in data.get("spr", []):
		var m: Dictionary = s["m"]
		if m == null: continue
		var sp := Sprite3D.new()
		if m.has("png"):
			if not cache.has(m["map"]):
				var img := Image.new(); img.load_png_from_buffer(Marshalls.base64_to_raw(String(m["png"]).split(",")[1]))
				cache[m["map"]] = ImageTexture.create_from_image(img)
			sp.texture = cache[m["map"]]
		if sp.texture == null: continue
		if (E.has("estadio2") or E.has("club") or E.has("costa") or E.has("colinas") or E.has("templo") or E.has("claro") or E.has("plaza") or E.has("fortaleza") or E.has("coliseo")) and not m["add"] and s["s"][0] < 20: continue
		if E.get("sin_centro", false) and absf(float(s["p"][0])) < 2.0 and absf(float(s["p"][2])) < 2.0 and float(s["p"][1]) < 1.5: continue   # resplandor del centro de la cancha   # sin fantasmitas
		if sunny and not E.get("faroles", false) and m["add"] and s["s"][0] < 10: continue   # de día los faroles van apagados
		if sunny and s["s"][0] > 50 and E.get("sin_sol"): continue
		if sunny and s["s"][0] > 50:   # el sprite del sol va a la dirección nueva del sol (de noche es la luna: azul pálida y más chica)
			var spd: Array = E.sp; s = s.duplicate(true); var dv := Vector3(spd[0], spd[1], spd[2]).normalized() * 270.0
			s["p"] = [dv.x, dv.y, dv.z]; m = m.duplicate(true); m["color"] = [.75, .82, 1.0] if E.get("luna") else [1.0, .97, .9]
			if E.get("luna"): s["s"] = [s["s"][0] * .45, s["s"][1] * .45]
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.pixel_size = 1.0 / sp.texture.get_width()
		sp.scale = Vector3(s["s"][0], s["s"][1], 1)
		sp.position = Vector3(s["p"][0], s["p"][1], s["p"][2])
		var c: Array = m["color"]
		sp.modulate = Color(c[0], c[1], c[2], m["op"])
		sp.shaded = false
		if m["add"]: sp.material_override = _add_mat(sp.texture, sp.modulate)
		add_child(sp)
		# resplandor del farol: en la web el bloom (UnrealBloom, radio .65) abre un halo cálido grande alrededor;
		# aquí se imita con una copia grande y tenue del mismo brillo (igual en cualquier renderer del celular)
		if m["add"] and s["s"][0] < 10 and arena_name in ["campo", "bosque"]:   # (ajuste hecho a ojo para estas dos; las demás van como en la web)
			for hk in [[3.0, .6], [7.0, .25]]:
				var h := Sprite3D.new(); h.texture = sp.texture; h.billboard = BaseMaterial3D.BILLBOARD_ENABLED; h.pixel_size = sp.pixel_size
				h.scale = sp.scale * hk[0]; h.position = sp.position; h.shaded = false
				h.material_override = _add_mat(sp.texture, Color(1.0, .78, .5, hk[1])); add_child(h)
			_lamp_pool(sp.position.x, signf(sp.position.z) * 17.6)

# charco de luz del farol en el pasto (luz.js lamps(): disco aditivo de radio 6.5 con degradado naranja)
var _pool_tex: Texture2D
func _lamp_pool(x: float, z: float) -> void:
	if _pool_tex == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for j in 128:
			for i in 128:
				var r := Vector2(i + .5 - 64, j + .5 - 64).length() / 64.0; var c: Color
				if r < .45: c = Color8(255, 160, 80, 56).lerp(Color8(255, 140, 60, 26), r / .45)
				elif r < 1.0: c = Color8(255, 140, 60, 26).lerp(Color8(255, 100, 20, 0), (r - .45) / .55)
				else: c = Color(0, 0, 0, 0)
				img.set_pixel(i, j, c)
		_pool_tex = ImageTexture.create_from_image(img)
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(13, 13); mi.mesh = pm
	var m := StandardMaterial3D.new(); m.albedo_texture = _pool_tex; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; m.disable_fog = true; m.render_priority = 1
	mi.material_override = m; mi.position = Vector3(x, .06, z); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _sunny_fix(sc: Node) -> void:
	var cs: Array = E.cielo
	if E.has("gradas_luz"):   # gradas iluminadas de color (como las de Strikers) y brillo de lava/luces abajo
		var gl: Color = Color(E.gradas_luz); var lo: Color = Color(E.get("luz_baja", "#000000")); var k: float = E.get("gradas_k", 0.6); var kl: float = E.get("baja_k", 0.0)
		var seen := {}
		for mi2 in sc.find_children("*", "MeshInstance3D", true, false):
			for si in mi2.mesh.get_surface_count():
				var mt = mi2.get_active_material(si)
				if mt is ShaderMaterial and not seen.has(mt) and mt.shader in _sh.values():
					seen[mt] = 1; mt.set_shader_parameter("fill", Vector3(gl.r, gl.g, gl.b) * k); mt.set_shader_parameter("fill_low", Vector3(lo.r, lo.g, lo.b) * kl)
	if E.has("asientos_k"):   # gradas de los costados más oscuras (los asientos rojos vienen en la textura) para que resalte el público
		var k: float = E.asientos_k; var vistos := {}
		for mi2 in sc.find_children("*", "MeshInstance3D", true, false):
			var g2: AABB = mi2.global_transform * mi2.get_aabb(); var c2 := g2.get_center()
			if not (absf(c2.z) > 15.0 and absf(c2.z) < 46.0 and absf(c2.x) < 34.5 and g2.size.x < 14.0 and c2.y < 12.0): continue
			for si in mi2.mesh.get_surface_count():
				var mt = mi2.get_active_material(si)
				if mt is ShaderMaterial and mt.get_shader_parameter("col") is Color:
					if not vistos.has(mt):
						var m2: ShaderMaterial = mt.duplicate(); var c0: Color = mt.get_shader_parameter("col")
						m2.set_shader_parameter("col", Color(c0.r * k, c0.g * k * 1.1, c0.b * k * 1.25, c0.a)); vistos[mt] = m2
					mi2.set_surface_override_material(si, vistos[mt])
	if E.has("reflectores"): _floodlights()
	if E.has("humo"): _smoke(E.humo)
	if E.has("pantallas"): _screens(Color(E.pantallas))
	if E.has("pantallas_fijas"): _pantallas_fijas(E.pantallas_fijas, sc)
	if E.has("pantallas_modelo"): _pantallas_modelo(E.pantallas_modelo)
	if E.has("pantallas_marco"): _pantallas_marco(E.pantallas_marco)
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.get_aabb()
		var gab: AABB = mi.global_transform * ab
		var cen := gab.get_center()
		if E.has("fondo") and gab.size.x < 300 and ((Vector2(cen.x, cen.z).length() > 75 and gab.size.y > 8) or (gab.size.x > 150 and gab.size.y > 40)):   # montañas del fondo: siluetas oscuras moradas (de noche)
			var f: Array = E.fondo
			for si in mi.mesh.get_surface_count():
				var mt = mi.get_active_material(si)
				if mt is ShaderMaterial and mt.get_shader_parameter("col") != null:
					var m2: ShaderMaterial = mt.duplicate(); var c0: Color = m2.get_shader_parameter("col")
					m2.set_shader_parameter("col", Color(c0.r * f[0], c0.g * f[1], c0.b * f[2], c0.a)); mi.set_surface_override_material(si, m2)
			continue
		if not E.get("faroles", false) and gab.size.y < .01 and absf(gab.size.x - 13.0) < .5 and absf(gab.size.z - 13.0) < .5 and gab.position.y < .2:   # charco de luz del farol: de día no
			mi.visible = false; continue
		if gab.size.x > 300 and gab.size.y > 100:   # domo del cielo: degradado azul de mediodía
			var m := ShaderMaterial.new(); var sh := Shader.new()
			sh.code = SKY_SH
			m.shader = sh; m.set_shader_parameter("a", Color(cs[0])); m.set_shader_parameter("b", Color(cs[1])); m.set_shader_parameter("c", Color(cs[2])); m.set_shader_parameter("stars", 1.0 if (E.get("luna") or E.get("estrellas")) else 0.0)
			if E.has("nebulosa"): var nb: Array = E.nebulosa; m.set_shader_parameter("neb1", Color(nb[0])); m.set_shader_parameter("neb2", Color(nb[1])); m.set_shader_parameter("neb_k", nb[2])
			for si in mi.mesh.get_surface_count(): mi.set_surface_override_material(si, m)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# muro de energía alrededor de la cancha (v339, aprobado): cristal recto desde la línea, misma curva en las esquinas (donde rebota el balón),
# con hueco en las porterías. Cada arena su color y su forma (ver shaders/muro.gdshader). No hace sombra ni lleva borde arriba.
const MURO := {"campo": ["#9fd0f4", 0], "bosque": ["#16f08c", 1], "volcan": ["#ff3a10", 2], "mansion": ["#b02cff", 3], "tundra": ["#38c4ff", 4],
	"playa": ["#d6dc4a", 9], "desierto": ["#ff8a34", 4], "pueblo": ["#ff8f62", 7], "leyendas": ["#e8c27a", 8]}
var chorros_mat: ShaderMaterial   # v380: fuentes de Leyendas (suben con el gol, ver ambient.gd)
var muro_mat: ShaderMaterial; var muro_g := PackedVector4Array(); var muro_i := 0
func muro_golpe(p: Vector3) -> void:   # el balón (o un titán) pegó ahí: onda de luz
	if muro_mat == null: return
	muro_g[muro_i] = Vector4(p.x, p.y, p.z, 0.0); muro_i = (muro_i + 1) % 6
func _muro_tick(dt: float) -> void:
	if muro_mat == null: return
	var hay := false
	for i in 6:
		if muro_g[i].w < 0: continue
		hay = true; muro_g[i].w += dt
		if muro_g[i].w > .9: muro_g[i].w = -1.0
	if hay: muro_mat.set_shader_parameter("golpes", muro_g)
func _muro_adentro(P: Vector3, hx: float, hz: float, R: float) -> Vector3:   # dirección hacia la cancha desde ese punto del muro
	var dx := absf(P.x) - (hx - R); var dz := absf(P.z) - (hz - R)
	if dx > 0 and dz > 0: return -Vector3(dx * signf(P.x), 0, dz * signf(P.z)).normalized()
	return Vector3(-signf(P.x), 0, 0) if dx > dz else Vector3(0, 0, -signf(P.z))
func _glow_fence() -> void:
	var H := 2.6; var hx := Sim.L + 0.02; var hz := Sim.HW + 0.02; var R := Sim.CR + 0.02; var mu: Array = MURO.get(arena_name, MURO.campo)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/muro.gdshader"); m.set_shader_parameter("col", Color(mu[0])); m.set_shader_parameter("forma", mu[1]); m.set_shader_parameter("alto", H)
	muro_g.resize(6); muro_g.fill(Vector4(0, 0, 0, -1)); m.set_shader_parameter("golpes", muro_g); m.render_priority = 1; muro_mat = m
	if E.has("coliseo"): m.set_shader_parameter("velo", .62)   # v380: más suave, para que se vea el agua
	var pts: Array[Vector3] = []   # contorno: rectángulo redondeado
	var cs := [Vector2(hx - R, hz - R), Vector2(-(hx - R), hz - R), Vector2(-(hx - R), -(hz - R)), Vector2(hx - R, -(hz - R))]
	for ci in 4:
		for k in 13:
			var ang := ci * PI / 2.0 + PI / 2.0 * k / 12.0
			pts.append(Vector3(cs[ci].x + cos(ang) * R, 0, cs[ci].y + sin(ang) * R))
	pts.append(pts[0])
	var tramos: Array = []; var cur: Array[Vector3] = []; var gap := Sim.GW + 0.05; var pasito := 0.3; var po: Dictionary = E.get("porteria", {})
	if not (arena_name in ["volcan", "mansion"]): gap = Sim.GW + (0.92 if po.get("troncos", false) else 0.80); pasito = 0.1   # v370: la barrera termina antes del poste (Volcán y Mansión no se tocan)
	for i in pts.size() - 1:
		var A: Vector3 = pts[i]; var B: Vector3 = pts[i + 1]; var n := maxi(1, int(A.distance_to(B) / pasito))
		for k in n:
			var P := A.lerp(B, float(k) / n)
			if absf(P.x) > hx - 0.05 and absf(P.z) < gap:
				if cur.size() > 1: tramos.append(cur)
				cur = []
			else: cur.append(P)
	cur.append(pts[0]); tramos.append(cur)
	var mp := ShaderMaterial.new(); mp.shader = load("res://shaders/muro_piso.gdshader"); mp.set_shader_parameter("col", Color(mu[0]))
	for tr in tramos:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var dist := 0.0; var up := Vector3(0, H, 0)
		var sp := SurfaceTool.new(); sp.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in tr.size() - 1:
			var A: Vector3 = tr[i]; var B: Vector3 = tr[i + 1]; var d1 := dist + A.distance_to(B)
			var v := [A, B, B + up, A + up]; var u := [Vector2(dist, 0), Vector2(d1, 0), Vector2(d1, 1), Vector2(dist, 1)]
			for idx in [0, 1, 2, 0, 2, 3]: st.set_uv(u[idx]); st.add_vertex(v[idx])
			var y0 := Vector3(0, .045, 0); var ia := _muro_adentro(A, hx, hz, R); var ib := _muro_adentro(B, hx, hz, R)   # luz en el pasto
			var vp := [A + y0, B + y0, B + ib * 1.5 + y0, A + ia * 1.5 + y0]
			for idx in [0, 1, 2, 0, 2, 3]: sp.set_uv(u[idx]); sp.add_vertex(vp[idx])
			dist = d1
		var pi_ := MeshInstance3D.new(); pi_.mesh = sp.commit(); pi_.material_override = mp; pi_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(pi_)
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

# bordo de la cancha (22 nov, referencia del volcán desde atrás de la portería): bordo bajo y grueso de piedra clara pegado a la línea,
# con las esquinas curvas (donde rebota el balón) y hueco en las porterías
func _bordo(col: Color) -> void:
	var hx := Sim.L + 0.05; var hz := Sim.HW + 0.05; var R := Sim.CR + 0.05; var Hh := 0.55; var Wd := 0.9
	var pts: Array[Vector3] = []
	var cs := [Vector2(hx - R, hz - R), Vector2(-(hx - R), hz - R), Vector2(-(hx - R), -(hz - R)), Vector2(hx - R, -(hz - R))]
	for ci in 4:
		for k in 13:
			var ang := ci * PI / 2.0 + PI / 2.0 * k / 12.0
			pts.append(Vector3(cs[ci].x + cos(ang) * R, 0, cs[ci].y + sin(ang) * R))
	pts.append(pts[0])
	var tramos: Array = []; var cur: Array[Vector3] = []; var gap := Sim.GW + 0.05
	for i in pts.size() - 1:
		var A: Vector3 = pts[i]; var B: Vector3 = pts[i + 1]; var n := maxi(1, int(A.distance_to(B) / 0.3))
		for k in n:
			var P := A.lerp(B, float(k) / n)
			if absf(P.x) > hx - 0.05 and absf(P.z) < gap:
				if cur.size() > 1: tramos.append(cur)
				cur = []
			else: cur.append(P)
	if cur.size() > 1: tramos.append(cur)
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.albedo_color = col; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for tr in tramos:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in tr.size() - 1:
			var A: Vector3 = tr[i]; var B: Vector3 = tr[i + 1]
			var o1 := Vector3(A.x, 0, A.z).normalized(); var oa := Vector3(B.z - A.z, 0, -(B.x - A.x)).normalized()
			if oa.dot(o1) < 0: oa = -oa
			var up := Vector3(0, Hh, 0); var r := 0.12
			# cara de adentro (más oscura abajo), canto redondeado, tapa, cara de afuera
			var caras := [
				[A, B, B + up - Vector3(0, r, 0), A + up - Vector3(0, r, 0), -oa, 0.62, 0.9],
				[A + up - Vector3(0, r, 0), B + up - Vector3(0, r, 0), B + up + oa * r, A + up + oa * r, (Vector3.UP - oa).normalized(), 0.95, 1.0],
				[A + up + oa * r, B + up + oa * r, B + up + oa * Wd, A + up + oa * Wd, Vector3.UP, 1.0, 1.0],
				[A + up + oa * Wd, B + up + oa * Wd, B + oa * Wd, A + oa * Wd, oa, 0.7, 0.45]]
			var luz := [Color(0.62, 0.52, 0.6), Color(1.08, 0.92, 0.86), Color(1.12, 0.94, 0.86), Color(1.25, 0.62, 0.38)]   # adentro (sombra), canto, tapa, afuera (lava)
			if E.get("bordo_dia", false):   # de día: luz pareja y losas (cada ~1.5 m una junta más oscura)
				var lo := 0.9 if (i % 5) == 0 else (1.0 if (i / 5) % 2 == 0 else 0.96)
				luz = [Color(0.8, 0.78, 0.76) * lo, Color(1.02, 1.0, 0.98) * lo, Color(1.05, 1.03, 1.0) * lo, Color(0.85, 0.83, 0.8)]
			for fi in caras.size():
				var f: Array = caras[fi]
				var v := [f[0], f[1], f[2], f[3]]; var k := [f[5], f[5], f[6], f[6]]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.set_normal(f[4]); st.set_color(luz[fi] * k[idx]); st.add_vertex(v[idx])
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(mi)

# rocas redondeadas gris lila detrás de las porterías y en los costados, con brillo de lava junto al bordo (volcán)
func _rocas(col: Color) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 1.0; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.emission_enabled = true; m.emission = Color(1.0, 0.42, 0.2); m.emission_energy_multiplier = 0.22
	var sm := SphereMesh.new(); sm.radial_segments = 10; sm.rings = 6; sm.radius = 1.0; sm.height = 2.0
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = sm
	var xs: Array[Transform3D] = []
	for s in [-1, 1]:   # detrás de las porterías
		for i in 70:
			var z: float = rng.randf_range(-Sim.HW - 1.0, Sim.HW + 1.0); var x: float = s * (Sim.L + 1.2 + rng.randf_range(0.0, 3.6))
			if absf(z) < Sim.GW + 0.4 and absf(x) < Sim.L + 2.2: x = s * (Sim.L + 2.2 + rng.randf_range(0.0, 2.4))
			var sc := rng.randf_range(0.55, 1.25)
			xs.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3(sc * rng.randf_range(1.0, 1.4), sc * rng.randf_range(0.55, 0.8), sc * rng.randf_range(1.0, 1.4))), Vector3(x, -0.1, z)))
	for s in [-1, 1]:   # costados, afuera del bordo
		for i in 90:
			var x: float = rng.randf_range(-Sim.L + 4, Sim.L - 4); var z: float = s * (Sim.HW + 1.35 + rng.randf_range(0.0, 0.7))
			var sc := rng.randf_range(0.35, 0.7)
			xs.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(sc * 1.3, sc * 0.6, sc)), Vector3(x, -0.05, z)))
	mm.instance_count = xs.size()
	for i in xs.size(): mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; add_child(mi)
	# brillo de lava pegado al bordo por fuera
	var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.albedo_color = Color(1.0, 0.45, 0.12, 0.55)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; gm.disable_fog = true
	for s in [-1, 1]:
		var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2 * Sim.L - 8, 1.6); q.mesh = pm; q.material_override = gm
		q.position = Vector3(0, 0.08, s * (Sim.HW + 1.75)); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q)

# escalón nuevo al frente de las gradas de los costados (mansión): una fila más de público pegada a la cancha
func _escalon(D: Dictionary) -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(D.color); m.roughness = 1.0; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var t := StandardMaterial3D.new(); t.albedo_color = Color(D.color).lightened(0.25); t.roughness = 1.0; t.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var L := 2 * Sim.L - 6.0; var z0: float = D.z0; var z1: float = D.z1; var y: float = D.y
	for s in [-1, 1]:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(L, y, z1 - z0); b.mesh = bm; b.material_override = m
		b.position = Vector3(0, y * 0.5, s * (z0 + z1) * 0.5); add_child(b)
		var c := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(L, 0.08, 0.18); c.mesh = cm; c.material_override = t
		c.position = Vector3(0, y + 0.04, s * (z0 + 0.09)); add_child(c)

# grada nueva hecha en Tripo (mansión), repetida a lo largo de las dos bandas; guarda los lugares del público
var lugares_extra: Array = []
const GRADA_FILAS := [[0.125, 0.075], [0.085, 0.105], [0.045, 0.134], [0.0, 0.16], [-0.045, 0.187], [-0.09, 0.214], [-0.13, 0.225]]
const GRADA_BLOQUES := [[-0.43, -0.23], [-0.13, 0.14], [0.24, 0.43]]
func _grada_nueva(D: Dictionary) -> void:
	var S: float = D.s; var zc: float = float(D.zf) + 0.2025 * S
	var n := int(ceil((2 * Sim.L) / S)); var x0 := -(n * S) * 0.5 + S * 0.5
	var ps: PackedScene = load(D.glb)
	for side in [-1, 1]:
		for i in n:
			var x := x0 + i * S
			var g: Node3D = ps.instantiate(); add_child(g); g.scale = Vector3.ONE * S
			g.position = Vector3(x, 0, side * zc); g.rotation.y = 0.0 if side < 0 else PI
			for f in GRADA_FILAS:
				for bl in GRADA_BLOQUES:
					var a: float = bl[0] * S + 0.3; var b: float = bl[1] * S - 0.3; var xx := a
					while xx <= b:
						var lx := xx if side < 0 else -xx
						lugares_extra.append([x + lx, float(f[1]) * S + 0.05, side * (zc - float(f[0]) * S), 0.0 if side < 0 else PI, 1])
						xx += 0.56

# franja de baldosas entre la reja y las gradas (mansión, como la referencia)
func _franja(D: Dictionary) -> void:
	var m := StandardMaterial3D.new(); m.albedo_texture = load(D.tex); m.roughness = 1.0; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.albedo_color = Color(D.get("color", "#ffffff"))
	var z0: float = D.z0; var z1: float = D.z1; var L := 2 * Sim.L - 2 * Sim.CR
	m.uv1_scale = Vector3(L / 2.2, (z1 - z0) / 2.2, 1)
	for s in [-1, 1]:
		var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(L, z1 - z0); q.mesh = pm; q.material_override = m
		q.position = Vector3(0, 0.03, s * (z0 + z1) * 0.5); add_child(q)

# pantallas con transmisión en las estructuras que ya traía el modelo (colgadas de sus postes)
func _pantallas_modelo(lista: Array) -> void:
	if screen_vp == null: return
	var sm := StandardMaterial3D.new(); sm.albedo_texture = screen_vp.get_texture(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.disable_fog = true; sm.albedo_color = Color(1.15, 1.15, 1.15)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("#2a1a2e")
	for it in lista:
		var a := Vector3(it[0], 0, it[1]); var b := Vector3(it[2], 0, it[3]); var mid := (a + b) * 0.5; var w := a.distance_to(b) - 1.2
		var g := Node3D.new(); add_child(g); g.position = Vector3(mid.x, float(it[4]), mid.z)
		g.look_at(Vector3(0, float(it[4]) - 4.0, 0), Vector3.UP); g.rotate_object_local(Vector3.UP, PI)
		var fr := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(w + 0.6, w * 0.5625 + 0.6, 0.4); fr.mesh = bx; fr.material_override = fm; g.add_child(fr)
		var sc := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(w, w * 0.5625); sc.mesh = qm; sc.material_override = sm; sc.position = Vector3(0, 0, 0.22)
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(sc)

# estadio rehecho con piezas de Tripo (mansión): grada en los costados, la misma grada curveada en las esquinas,
# mansión detrás de la portería rival, portón con paneles y detalles detrás de la nuestra, torres en las esquinas con pantallas colgando
func _pieza(D: Dictionary, n: int) -> Node3D:
	var g: Node3D = (load(D.dir + "pieza_%d.glb" % n) as PackedScene).instantiate(); add_child(g)
	for mi in g.find_children("*", "MeshInstance3D", true, false):   # que se vean de noche: un poco de luz propia con su misma textura
		for si in mi.mesh.get_surface_count():
			var m0 = mi.mesh.surface_get_material(si)
			if m0 is BaseMaterial3D:
				if D.has("tinte"): mi.set_surface_override_material(si, _tinte(m0, D.tinte)); continue
				var m: BaseMaterial3D = m0.duplicate(); m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission = Color(0.72, 0.68, 0.9); m.emission_energy_multiplier = float(D.get("luz", 0.55))
				m.metallic = 0.0; m.roughness = 1.0; mi.set_surface_override_material(si, m)
	return g

var _tinte_cache := {}
func _tinte(m0: BaseMaterial3D, T: Dictionary) -> ShaderMaterial:
	var key := [m0, T.hash()]
	if _tinte_cache.has(key): return _tinte_cache[key]
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/tinte.gdshader")
	sm.set_shader_parameter("tex", m0.albedo_texture); sm.set_shader_parameter("colm", m0.albedo_color); sm.set_shader_parameter("use_vc", 1.0 if m0.vertex_color_use_as_albedo else 0.0)
	for k in T: sm.set_shader_parameter(k, Color(T[k]) if T[k] is String else T[k])
	_tinte_cache[key] = sm; return sm

func _rehacer(D: Dictionary) -> void:
	if screen_vp == null: _screen_vp_solo()
	var S: float = D.s; var zf: float = D.zf; var dep := 0.405 * S
	var ps: PackedScene = load(D.grada)
	var src: MeshInstance3D = ps.instantiate().find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = src.mesh
	# costados: 4 tramos entre las esquinas (x de -(L-CR) a L-CR)
	var span := 2.0 * (Sim.L - Sim.CR); var n := 4; var w := span / n; var sx := w / S
	var zc := zf + 0.2025 * S
	for side in [-1, 1]:
		for i in n:
			var x := -span * 0.5 + w * (i + 0.5)
			var mi := MeshInstance3D.new(); mi.mesh = mesh; add_child(mi)
			mi.scale = Vector3(sx * S, S, S); mi.position = Vector3(x, 0, side * zc); mi.rotation.y = 0.0 if side < 0 else PI
			for f in GRADA_FILAS:
				for bl in GRADA_BLOQUES:
					var xx: float = bl[0] * w + 0.3
					while xx <= float(bl[1]) * w - 0.3:
						lugares_extra.append([x + (xx if side < 0 else -xx), float(f[1]) * S + 0.05, side * (zc - float(f[0]) * S), 0.0 if side < 0 else PI, 1]); xx += 0.56
	# esquinas: la misma grada doblada en un cuarto de círculo
	var Rf := Sim.CR + (zf - Sim.HW)
	var corners := [[1, 1, 0.0], [-1, 1, PI * 0.5], [-1, -1, PI], [1, -1, PI * 1.5]]
	var bent := _doblar(mesh, S, Rf)
	for co in corners:
		var C := Vector3(co[0] * (Sim.L - Sim.CR), 0, co[1] * (Sim.HW - Sim.CR))
		var mi := MeshInstance3D.new(); mi.mesh = bent; mi.position = C; mi.rotation.y = -float(co[2]); add_child(mi)
		for f in GRADA_FILAS:
			var r := Rf + (0.2 - float(f[0])) * S; var paso := 0.56 / r; var ph := 0.12
			while ph < PI * 0.5 - 0.12:
				var phi: float = float(co[2]) + ph
				var pos := C + Vector3(cos(phi), 0, sin(phi)) * r
				var inward := -Vector3(cos(phi), 0, sin(phi))
				lugares_extra.append([pos.x, float(f[1]) * S + 0.05, pos.z, atan2(inward.x, inward.z), 1]); ph += paso
		# torre en la esquina, por fuera, con una pantalla colgando hacia la cancha
		var dg := Vector3(cos(float(co[2]) + PI * 0.25), 0, sin(float(co[2]) + PI * 0.25))
		var tp := C + dg * (Rf + dep + 2.5)
		var t := _pieza(D, 5); t.scale = Vector3.ONE * 20.0; t.position = tp; t.look_at(Vector3(0, 0, 0) + Vector3(0.001, 0, 0), Vector3.UP); t.rotate_y(PI)
		if screen_vp: _pantalla_colgante(tp - dg * 3.2 + Vector3(0, 13.0, 0), 8.0)
	# detrás de la portería rival: la mansión grande
	var m4 := _pieza(D, 4); m4.scale = Vector3.ONE * 30.0; m4.position = Vector3(Sim.L + 15.0, 0, 0); m4.rotation.y = PI * 0.5
	# detrás de nuestra portería: portón con paneles a los lados y detalles
	var g6 := _pieza(D, 6); g6.scale = Vector3.ONE * 12.0; g6.position = Vector3(-(Sim.L + 3.2), 0, 0); g6.rotation.y = PI * 0.5
	for sz in [-1, 1]:
		var p3 := _pieza(D, 3); p3.scale = Vector3.ONE * 6.0; p3.position = Vector3(-(Sim.L + 2.6), 0, sz * 8.8); p3.rotation.y = PI * 0.5
		var p2 := _pieza(D, 2); p2.scale = Vector3.ONE * 4.2; p2.position = Vector3(-(Sim.L + 1.9), 0, sz * 5.4); p2.rotation.y = PI * 0.5 + sz * 0.3
		var p1 := _pieza(D, 1); p1.scale = Vector3.ONE * 9.0; p1.position = Vector3(-(Sim.L + 6.5), 0, sz * 12.5)
		var a1 := _pieza(D, 1); a1.scale = Vector3.ONE * 8.0; a1.position = Vector3(Sim.L + 4.0, 0, sz * 12.8); a1.rotation.y = 1.3 * sz

# ===== Estadio de la Mansión (plano v3, 23 nov) =====
# Piso de abajo corrido (frente a 3 m de la línea, deja una orilla para faroles y adornos), piso de arriba con casas en las uniones,
# las dos gradas siguen la curva de las esquinas y llegan hasta la casa grande, muro exterior de piedra que cierra todo,
# torres en las esquinas, portón con túnel en el centro de cada costado. Todo simétrico. Medidas en metros.
const E2_OF := 3.0      # frente del piso de abajo (desde la línea)
const E2_S := 13.0      # escala de la grada de abajo
const E2_S2 := 11.0     # escala de la grada de arriba
const E2_Y2 := 5.4      # altura donde empieza el piso de arriba
const E2_OF2 := 8.0     # frente del piso de arriba
const E2_MURO := 13.0   # cara interior del muro exterior
const E2_MH := 13.0     # altura del muro
const E2_CASA_X := 34.0 # frente de la casa grande
const E2_CASA_Z := 13.3 # medio ancho de la casa grande
const E2_T0 := 0.42     # ángulo (rad) donde las esquinas del lado de la casa terminan (pegadas a ella)
const E2_PORTON := 3.6  # medio ancho del portón

func _e2_esquina(sx: int, sz: int) -> Vector3: return Vector3(sx * (Sim.L - Sim.CR), 0, sz * (Sim.HW - Sim.CR))
func _e2_dir(sx: int, sz: int, t: float) -> Vector3: return Vector3(sx * cos(t), 0, sz * sin(t))

# grada recta: pieza + lugares del público
func _e2_recta(mesh: Mesh, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.transform = xf; add_child(mi)
	var fw: Vector3 = (xf.basis * Vector3(0, 0, 1)); fw.y = 0; fw = fw.normalized(); var yaw := atan2(fw.x, fw.z)
	var w := xf.basis.x.length()
	for f in GRADA_FILAS:
		for bl in GRADA_BLOQUES:
			var x: float = float(bl[0]) + 0.3 / w
			while x <= float(bl[1]) - 0.3 / w:
				var p := xf * Vector3(x, float(f[1]) + 0.004, float(f[0]))
				lugares_extra.append([p.x, p.y, p.z, yaw, 1]); x += 0.56 / w

# grada doblada en la esquina (sx, sz) entre los ángulos t0..t1 (0 = hacia la portería, PI/2 = hacia el costado)
func _e2_arco(mesh: Mesh, S: float, Rf: float, sx: int, sz: int, t0: float, t1: float, y0: float) -> void:
	var C := _e2_esquina(sx, sz); var rev := sx * sz < 0
	var am := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for k in V.size():
			var v := V[k]; var u := v.x + 0.5; var t := t0 + ((1.0 - u) if rev else u) * (t1 - t0)
			var d := _e2_dir(sx, sz, t); var r := Rf + (0.2025 - v.z) * S
			V[k] = C + d * r + Vector3(0, v.y * S + y0, 0)
			if N.size() > k:
				var tx := Vector3(-sx * sin(t), 0, sz * cos(t)) * (-1.0 if rev else 1.0)
				var nn := N[k]; N[k] = (tx * nn.x + Vector3.UP * nn.y - d * nn.z).normalized()
		arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TANGENT] = null
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(si))
	var mi := MeshInstance3D.new(); mi.mesh = am; add_child(mi)
	for f in GRADA_FILAS:
		var r := Rf + (0.2025 - float(f[0])) * S; var du := 0.56 / (r * absf(t1 - t0)); var m0 := 0.3 / (r * absf(t1 - t0))
		for bl in GRADA_BLOQUES:
			var x: float = float(bl[0]) + m0
			while x <= float(bl[1]) - m0:
				var u := x + 0.5; var t := t0 + ((1.0 - u) if rev else u) * (t1 - t0); var d := _e2_dir(sx, sz, t)
				var p := C + d * r + Vector3(0, float(f[1]) * S + y0 + 0.05, 0)
				lugares_extra.append([p.x, p.y, p.z, atan2(-d.x, -d.z), 1]); x += du

func _e2_mat_piedra() -> StandardMaterial3D:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8); var rng := RandomNumberGenerator.new(); rng.seed = 11
	for by in 8:
		for bx in 4:
			var c := Color("#3d3150").lerp(Color("#55456e"), rng.randf()); var off := (bx * 64 + (32 if by % 2 else 0)) % 256
			for y in range(by * 32 + 2, by * 32 + 31):
				for x in range(2, 62):
					var n := rng.randf() * 0.06
					img.set_pixel((off + x) % 256, y, Color(c.r + n, c.g + n, c.b + n))
	for y in 256:
		for x in 256:
			if y % 32 < 2: img.set_pixel(x, y, Color("#241c30"))
	for by in 8:
		for bx in 4:
			var off := (bx * 64 + (32 if by % 2 else 0)) % 256
			for y in range(by * 32, by * 32 + 32):
				img.set_pixel(off % 256, y, Color("#241c30")); img.set_pixel((off + 1) % 256, y, Color("#241c30"))
	var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(img); m.uv1_triplanar = true; m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.28, 0.28, 0.28); m.roughness = 1.0; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.emission_enabled = true; m.emission = Color("#2a2040"); m.emission_energy_multiplier = 0.35
	return m

func _e2_ventana_tex() -> ImageTexture:
	var img := Image.create(32, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 32:
			var cx := absf(x + 0.5 - 16.0) / 16.0; var ok := false
			if y >= 18: ok = cx < 0.92
			else: var t := (18.0 - y) / 18.0; ok = cx < 0.92 * (1.0 - t * t) and cx < 0.92 * sqrt(maxf(0.0, 1.0 - t))
			var marco := ok and (cx > 0.74 or y > 60)
			img.set_pixel(x, y, Color(0.18, 0.12, 0.22, 1.0) if marco else (Color(1.0, 0.62, 0.86, 1.0) if ok else Color(0, 0, 0, 0)))
	return ImageTexture.create_from_image(img)

# camino del muro: rectángulo redondeado a la distancia o de la línea, sin entrar en la casa grande
func _e2_camino(o: float, paso: float) -> Array:
	var pts: Array = []
	var R := Sim.CR + o
	var segs := [[Vector3(Sim.L - Sim.CR, 0, Sim.HW + o), Vector3(-(Sim.L - Sim.CR), 0, Sim.HW + o)]]
	# recorrido completo en sentido antihorario
	var path: Array = []
	for i in 4:
		var c: Array = [[1, 1], [-1, 1], [-1, -1], [1, -1]][i]
		var C := _e2_esquina(c[0], c[1]); var a0: float = [0.0, PI * 0.5, PI, PI * 1.5][i]
		var n := int(R * PI * 0.5 / paso)
		for k in n + 1:
			var a: float = a0 + PI * 0.5 * k / n
			path.append(C + Vector3(cos(a), 0, sin(a)) * R)
	path.append(path[0])
	var out: Array = []
	for i in path.size() - 1:
		var A: Vector3 = path[i]; var B: Vector3 = path[i + 1]; var n := maxi(1, int(A.distance_to(B) / paso))
		for k in n: out.append(A.lerp(B, float(k) / n))
	return out

func _e2_dentro_casa(p: Vector3) -> bool: return p.x > E2_CASA_X - 0.5 and absf(p.z) < E2_CASA_Z + 0.4

func _e2_muro() -> void:
	var piedra := _e2_mat_piedra()
	var pts := _e2_camino(E2_MURO + 0.4, 1.0)
	var box := BoxMesh.new(); box.size = Vector3.ONE; box.material = piedra
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = box
	var xs: Array[Transform3D] = []; var cor: Array[Transform3D] = []; var ven: Array[Transform3D] = []; var lam: Array[Transform3D] = []
	var con: Array[Transform3D] = []; var agu: Array[Transform3D] = []; var pic: Array[Transform3D] = []
	var acum := 0.0
	for i in pts.size():
		var A: Vector3 = pts[i]; var B: Vector3 = pts[(i + 1) % pts.size()]
		if _e2_dentro_casa(A) or _e2_dentro_casa(B): continue
		var d := B - A; var L := d.length(); var ang := atan2(d.x, d.z); var M := (A + B) * 0.5
		var out := Vector3(d.z, 0, -d.x).normalized()
		if out.dot(M) < 0: out = -out
		var bs := Basis(Vector3.UP, ang)
		xs.append(Transform3D(bs* Basis.from_scale(Vector3(0.8, E2_MH, L + 0.05)), M + Vector3(0, E2_MH * 0.5, 0)))
		cor.append(Transform3D(bs* Basis.from_scale(Vector3(1.5, 0.45, L + 0.05)), M + Vector3(0, E2_MH + 0.22, 0)))
		cor.append(Transform3D(bs* Basis.from_scale(Vector3(1.2, 0.35, L + 0.05)), M + Vector3(0, 0.18, 0) + out * 0.25))
		pic.append(Transform3D(Basis(), M + Vector3(0, E2_MH + 0.75, 0) - out * 0.3))
		acum += L
		var fase := fposmod(acum, 9.0)
		if fase < 1.0:   # contrafuerte con aguja
			con.append(Transform3D(bs* Basis.from_scale(Vector3(1.8, E2_MH + 0.6, 1.4)), M + out * 0.9 + Vector3(0, (E2_MH + 0.6) * 0.5, 0)))
			agu.append(Transform3D(Basis(), M + out * 0.9 + Vector3(0, E2_MH + 0.6 + 1.5, 0)))
		elif absf(fase - 4.5) < 0.5:   # ventana gótica (afuera y adentro) y lámparas
			for s in [1.0, -1.0]:
				var b2 := Basis.looking_at(out * s, Vector3.UP) * Basis(Vector3.UP, PI)
				ven.append(Transform3D(b2* Basis.from_scale(Vector3(1.7, 3.6, 1)), M + out * s * 0.42 + Vector3(0, 9.2 if s > 0 else 11.4, 0)))
			lam.append(Transform3D(Basis(), M + out * 0.6 + Vector3(0, 6.0, 0)))
	var pm := StandardMaterial3D.new(); pm.albedo_color = Color("#15111c"); pm.roughness = 0.6
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#46557d"); sm.roughness = 1.0; sm.emission_enabled = true; sm.emission = Color("#2a3450"); sm.emission_energy_multiplier = 0.4
	var vm := StandardMaterial3D.new(); vm.albedo_texture = _e2_ventana_tex(); vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; vm.disable_fog = true
	var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.albedo_color = Color(0.5, 1.6, 1.4)
	var cn := CylinderMesh.new(); cn.top_radius = 0.0; cn.bottom_radius = 0.9; cn.height = 3.0; cn.radial_segments = 6; cn.material = sm
	var sp := CylinderMesh.new(); sp.top_radius = 0.0; sp.bottom_radius = 0.07; sp.height = 0.6; sp.radial_segments = 4; sp.material = pm
	var qd := QuadMesh.new(); qd.material = vm
	var bl := SphereMesh.new(); bl.radius = 0.28; bl.height = 0.56; bl.radial_segments = 8; bl.rings = 4; bl.material = lm
	var bx2 := BoxMesh.new(); bx2.size = Vector3.ONE; bx2.material = piedra
	var bx3 := BoxMesh.new(); bx3.size = Vector3.ONE; bx3.material = pm
	for pair in [[box, xs], [bx2, cor], [bx2, con], [cn, agu], [qd, ven], [bl, lam], [sp, pic]]:
		var m2 := MultiMesh.new(); m2.transform_format = MultiMesh.TRANSFORM_3D; m2.mesh = pair[0]; var L2: Array = pair[1]; m2.instance_count = L2.size()
		for k in L2.size(): m2.set_instance_transform(k, L2[k])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = m2; add_child(mi)
	# barandal de fierro arriba del muro
	var bar := _e2_camino(E2_MURO + 0.1, 1.0)
	var mb := MultiMesh.new(); mb.transform_format = MultiMesh.TRANSFORM_3D; mb.mesh = bx3; var bt: Array[Transform3D] = []
	for i in bar.size():
		var A: Vector3 = bar[i]; var B: Vector3 = bar[(i + 1) % bar.size()]
		if _e2_dentro_casa(A) or _e2_dentro_casa(B): continue
		var d := B - A; bt.append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z))* Basis.from_scale(Vector3(0.08, 0.08, d.length() + 0.05)), (A + B) * 0.5 + Vector3(0, E2_MH + 1.0, 0)))
	mb.instance_count = bt.size()
	for k in bt.size(): mb.set_instance_transform(k, bt[k])
	var mbi := MultiMeshInstance3D.new(); mbi.multimesh = mb; add_child(mbi)
	# cierre contra la casa grande (las gradas y el muro llegan hasta ella)
	for sz in [-1, 1]:
		var C := _e2_esquina(1, sz); var d := _e2_dir(1, sz, E2_T0)
		var A := C + d * (Sim.CR + E2_OF); var B := C + d * (Sim.CR + E2_MURO + 0.8)
		var D := Vector3(E2_CASA_X, 0, sz * (E2_CASA_Z)); var Cc := Vector3(B.x, 0, sz * E2_CASA_Z)
		_e2_prisma([A, B, Cc, D], E2_MH, piedra)

func _e2_prisma(poly: Array, h: float, m: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	for i in n:
		var a: Vector3 = poly[i]; var b: Vector3 = poly[(i + 1) % n]
		for v in [a, b, b + Vector3(0, h, 0), a, b + Vector3(0, h, 0), a + Vector3(0, h, 0)]: st.add_vertex(v)
	for i in range(1, n - 1):
		for v in [poly[0], poly[i], poly[i + 1]]: st.add_vertex(v + Vector3(0, h, 0))
	st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; add_child(mi)
	var m2: BaseMaterial3D = m.duplicate(); m2.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = m2

# objetos sueltos de la plataforma (sin el piso de madera)
static var _e2_obj := {}
func _e2_objetos(D: Dictionary) -> Dictionary:
	if not _e2_obj.is_empty(): return _e2_obj
	var g: Node3D = (load(D.dir + "pieza_2.glb") as PackedScene).instantiate()
	var src: Mesh = g.find_children("*", "MeshInstance3D", true, false)[0].mesh
	var arr := src.surface_get_arrays(0); var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var anc := {"calabaza": Vector2(0.01, 0.013), "candelabro": Vector2(-0.268, -0.152), "caldero": Vector2(-0.335, 0.185), "ataud": Vector2(0.376, 0.11), "lapida": Vector2(-0.006, -0.21), "farol": Vector2(0.338, -0.206)}
	var st := {}
	for k in anc: st[k] = SurfaceTool.new(); st[k].begin(Mesh.PRIMITIVE_TRIANGLES)
	var UV: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for t in range(0, I.size(), 3):
		var a := V[I[t]]; var b := V[I[t + 1]]; var c := V[I[t + 2]]
		if maxf(a.y, maxf(b.y, c.y)) < 0.0215: continue   # piso de madera
		var cen := (a + b + c) / 3.0; var best := ""; var bd := 99.0
		for k in anc:
			var dd: float = Vector2(cen.x, cen.z).distance_to(anc[k])
			if dd < bd: bd = dd; best = k
		var ak: Vector2 = anc[best]
		for j in 3:
			var vi := I[t + j]; st[best].set_normal(N[vi]); st[best].set_uv(UV[vi]); st[best].add_vertex(V[vi] - Vector3(ak.x, 0.021, ak.y))
	var m0 = src.surface_get_material(0); var mat: Material = m0
	if m0 is BaseMaterial3D and D.has("tinte"): mat = _tinte(m0, D.tinte)
	elif m0 is BaseMaterial3D:   # misma luz propia que las demás piezas
		var m: BaseMaterial3D = m0.duplicate(); m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission = Color(0.72, 0.68, 0.9); m.emission_energy_multiplier = float(D.get("luz", 0.55)) * 1.4
		m.metallic = 0.0; m.roughness = 1.0; mat = m
	for k in st:
		st[k].set_material(mat); _e2_obj[k] = st[k].commit()
	return _e2_obj

func _e2_poner(mesh: Mesh, p: Vector3, yaw: float, s: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.position = p; mi.rotation.y = yaw; mi.scale = Vector3.ONE * s; add_child(mi); return mi

func _estadio2(D: Dictionary) -> void:
	var ps: PackedScene = load(D.grada)
	var mesh: Mesh = ps.instantiate().find_children("*", "MeshInstance3D", true, false)[0].mesh
	var piedra := _e2_mat_piedra()
	var S := E2_S; var S2 := E2_S2; var zc := E2_OF + 0.2025 * S; var zc2 := E2_OF2 + 0.2025 * S2
	var Xc := Sim.L - Sim.CR   # 25: donde empiezan las esquinas
	# ---------- piso de abajo
	for side in [-1, 1]:
		var yaw := 0.0 if side < 0 else PI
		for seg in [[-Xc, -E2_PORTON], [E2_PORTON, Xc]]:
			var a: float = seg[0]; var b: float = seg[1]; var n := 2; var w := (b - a) / n
			for i in n:
				var x := a + w * (i + 0.5)
				_e2_recta(mesh, Transform3D(Basis(Vector3.UP, yaw)* Basis.from_scale(Vector3(w, S, S)), Vector3(x, 0, side * (Sim.HW + zc))))
	for i in 2:   # detrás de nuestra portería
		var w := (Sim.HW - Sim.CR); var z := -w + w * (i + 0.5) * 1.0
		_e2_recta(mesh, Transform3D(Basis(Vector3.UP, PI * 0.5)* Basis.from_scale(Vector3(w, S, S)), Vector3(-(Sim.L + zc), 0, z)))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_e2_arco(mesh, S, Sim.CR + E2_OF, sx, sz, E2_T0 if sx > 0 else 0.0, PI * 0.5, 0.0)
	# ---------- piso de arriba: casas en las uniones y al centro de los costados, grada entre ellas
	var casa_w := 5.2; var casas: Array = []
	for side in [-1, 1]:
		for x in [-Xc, 0.0, Xc]: casas.append([Vector3(x, 0, side * (Sim.HW + 10.6)), 0.0 if side < 0 else PI])
		var yaw := 0.0 if side < 0 else PI
		for seg in [[-Xc + casa_w * 0.5, -casa_w * 0.5], [casa_w * 0.5, Xc - casa_w * 0.5]]:
			var a: float = seg[0]; var b: float = seg[1]; var n := 2; var w := (b - a) / n
			for i in n:
				var x := a + w * (i + 0.5)
				_e2_recta(mesh, Transform3D(Basis(Vector3.UP, yaw)* Basis.from_scale(Vector3(w, S2, S2)), Vector3(x, E2_Y2, side * (Sim.HW + zc2))))
	for sz in [-1, 1]: casas.append([Vector3(-(Sim.L + 10.6), 0, sz * (Sim.HW - Sim.CR)), PI * 0.5])
	var we := 2.0 * (Sim.HW - Sim.CR) - casa_w
	_e2_recta(mesh, Transform3D(Basis(Vector3.UP, PI * 0.5)* Basis.from_scale(Vector3(we, S2, S2)), Vector3(-(Sim.L + zc2), E2_Y2, 0)))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_e2_arco(mesh, S2, Sim.CR + E2_OF2, sx, sz, E2_T0 if sx > 0 else 0.0, PI * 0.5, E2_Y2)
	for c in casas:
		var p: Vector3 = c[0]
		var base := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(5.6, E2_Y2, 6.2); base.mesh = bm; base.material_override = piedra
		base.position = p + Vector3(0, E2_Y2 * 0.5, 0); base.rotation.y = c[1]; add_child(base)
		var h := _pieza(D, 7); h.scale = Vector3.ONE * 10.0; h.position = p + Vector3(0, E2_Y2 - 0.05, 0); h.rotation.y = c[1]
	# ---------- muro exterior que cierra el estadio
	_e2_muro()
	# ---------- torres en las 4 esquinas (sobre el muro)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var d := _e2_dir(sx, sz, PI * 0.25); var p := _e2_esquina(sx, sz) + d * (Sim.CR + E2_MURO + 0.4)
			var t := _pieza(D, 5); t.scale = Vector3.ONE * 21.0; t.position = p; t.rotation.y = atan2(-d.x, -d.z)
	# ---------- portón y túnel en el centro de cada costado
	var lamp := StandardMaterial3D.new(); lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lamp.albedo_color = Color(0.5, 1.6, 1.4)
	var luz := StandardMaterial3D.new(); luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; luz.albedo_color = Color(1.4, 0.95, 0.6)
	var oscuro := StandardMaterial3D.new(); oscuro.albedo_color = Color("#0e0a14")
	for side in [-1, 1]:
		var yaw := 0.0 if side < 0 else PI; var zf: float = side * (Sim.HW + E2_OF); var zb: float = side * (Sim.HW + E2_MURO)
		for sx in [-1, 1]:   # muros de remate (donde terminan las gradas) y pilares con lámpara
			var w := MeshInstance3D.new(); var wm := BoxMesh.new(); wm.size = Vector3(0.6, E2_Y2 + 0.2, absf(zb - zf)); w.mesh = wm; w.material_override = piedra
			w.position = Vector3(sx * (E2_PORTON - 0.05), (E2_Y2 + 0.2) * 0.5, (zf + zb) * 0.5); add_child(w)
			var pl := MeshInstance3D.new(); var plm := BoxMesh.new(); plm.size = Vector3(1.0, E2_Y2 + 1.4, 1.0); pl.mesh = plm; pl.material_override = piedra
			pl.position = Vector3(sx * (E2_PORTON + 0.3), (E2_Y2 + 1.4) * 0.5, zf); add_child(pl)
			var ag := MeshInstance3D.new(); var agm := CylinderMesh.new(); agm.top_radius = 0.0; agm.bottom_radius = 0.6; agm.height = 1.6; agm.radial_segments = 6; ag.mesh = agm
			var sm2 := StandardMaterial3D.new(); sm2.albedo_color = Color("#46557d"); ag.material_override = sm2; ag.position = pl.position + Vector3(0, (E2_Y2 + 1.4) * 0.5 + 0.8, 0); add_child(ag)
			var lb := MeshInstance3D.new(); var lbm := SphereMesh.new(); lbm.radius = 0.3; lbm.height = 0.6; lb.mesh = lbm; lb.material_override = lamp
			lb.position = Vector3(sx * (E2_PORTON + 0.3), 4.2, zf - side * 0.6); add_child(lb)
		var techo := MeshInstance3D.new(); var tm := BoxMesh.new(); tm.size = Vector3(2 * E2_PORTON, 0.4, absf(zb - zf)); techo.mesh = tm; techo.material_override = piedra
		techo.position = Vector3(0, E2_Y2 - 0.2, (zf + zb) * 0.5); add_child(techo)
		var fondo := MeshInstance3D.new(); var fq := QuadMesh.new(); fq.size = Vector2(2 * E2_PORTON - 0.6, E2_Y2 - 0.6); fondo.mesh = fq; fondo.material_override = luz
		fondo.position = Vector3(0, (E2_Y2 - 0.6) * 0.5, zb - side * 0.05); fondo.rotation.y = yaw; add_child(fondo)
		var piso := MeshInstance3D.new(); var pq := PlaneMesh.new(); pq.size = Vector2(2 * E2_PORTON - 0.6, absf(zb) - Sim.HW - 0.9); piso.mesh = pq; piso.material_override = piedra
		piso.position = Vector3(0, 0.03, side * (Sim.HW + 0.95 + (absf(zb) - Sim.HW - 0.9) * 0.5)); add_child(piso)
		var g6 := _pieza(D, 6); g6.scale = Vector3.ONE * 6.6; g6.position = Vector3(0, 0, zf + side * 0.5); g6.rotation.y = yaw
	# ---------- orilla: árboles en las esquinas, faroles y adornos sueltos (simétricos)
	var ob := _e2_objetos(D)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var C := _e2_esquina(sx, sz); var d := _e2_dir(sx, sz, PI * 0.25); var p := C + d * (Sim.CR + 2.0)
			for k in [[0.55, "lapida"], [1.0, "calabaza"]]:
				var dk := _e2_dir(sx, sz, PI * 0.25 + (-0.32 if k[0] < 0.8 else 0.32)); var pk := C + dk * (Sim.CR + 1.95)
				_e2_poner(ob[k[1]], pk, atan2(-dk.x, -dk.z), 4.2)
	var orilla_z := Sim.HW + 1.95
	for side in [-1, 1]:
		var yaw := 0.0 if side < 0 else PI
		for x in [-17.0, -9.0, 9.0, 17.0]: _e2_poner(ob["farol"], Vector3(x, 0, side * orilla_z), yaw, 4.6)
		for sx in [-1, 1]: _e2_poner(ob["calabaza"], Vector3(sx * (E2_PORTON + 1.6), 0, side * orilla_z), yaw, 4.0)
	for sz in [-1, 1]:
		_e2_poner(ob["farol"], Vector3(-(Sim.L + 1.95), 0, sz * 5.5), PI * 0.5, 4.6)
		_e2_poner(ob["caldero"], Vector3(-(Sim.L + 1.95), 0, sz * 8.5), PI * 0.5, 4.4)
		_e2_poner(ob["ataud"], Vector3(-(Sim.L + 2.0), 0, sz * 2.6), PI * 0.5, 4.0)
		_e2_poner(ob["farol"], Vector3(Sim.L + 1.5, 0, sz * 5.5), -PI * 0.5, 4.6)
		_e2_poner(ob["candelabro"], Vector3(Sim.L + 1.5, 0, sz * 8.0), -PI * 0.5, 4.2)
		_e2_poner(ob["caldero"], Vector3(Sim.L + 1.5, 0, sz * 10.8), -PI * 0.5, 4.0)

# dobla la grada en un cuarto de círculo: x local -> ángulo, z local -> radio (el frente adentro)
func _doblar(mesh: Mesh, S: float, Rf: float) -> ArrayMesh:
	var am := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for k in V.size():
			var v := V[k]; var phi := (v.x + 0.5) * PI * 0.5; var r := Rf + (0.2025 - v.z) * S
			V[k] = Vector3(cos(phi) * r, v.y * S, sin(phi) * r)
			if N.size() > k:
				var nn := N[k]; var tx := Vector3(-sin(phi), 0, cos(phi)); var fz := -Vector3(cos(phi), 0, sin(phi))
				N[k] = (tx * nn.x + Vector3.UP * nn.y + fz * nn.z).normalized()
		arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TANGENT] = null
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(si))
	return am

func _pantalla_colgante(pos: Vector3, w: float) -> void:
	var sm := StandardMaterial3D.new(); sm.albedo_texture = screen_vp.get_texture(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.disable_fog = true; sm.albedo_color = Color(1.15, 1.15, 1.15)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("#2a1a2e")
	var g := Node3D.new(); add_child(g); g.position = pos; g.look_at(Vector3(0, 0, 0), Vector3.UP); g.rotate_object_local(Vector3.UP, PI)
	var fr := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(w + 0.5, w * 0.5625 + 0.5, 0.35); fr.mesh = bx; fr.material_override = fm; g.add_child(fr)
	var sc := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(w, w * 0.5625); sc.mesh = qm; sc.material_override = sm; sc.position = Vector3(0, 0, 0.2); sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(sc)
	for sx in [-1, 1]:   # cadenas
		var c := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(0.12, 3.0, 0.12); c.mesh = cm; c.material_override = fm; g.add_child(c); c.position = Vector3(sx * w * 0.4, w * 0.28 + 1.5, 0)

# pantallas en los marcos colgantes que ya trae el modelo (a los lados de la casa grande)
func _pantallas_marco(lista: Array) -> void:
	if screen_vp == null: return
	var sm := StandardMaterial3D.new(); sm.albedo_texture = screen_vp.get_texture(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.disable_fog = true; sm.albedo_color = Color(1.15, 1.15, 1.15)
	for it in lista:
		var c := Vector3(it[0], it[1], it[2]); var to := (Vector3(0, c.y - 6.0, 0) - c); to.y = 0; to = to.normalized()
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(5.2, 3.6); q.mesh = qm; q.material_override = sm; add_child(q)
		q.look_at_from_position(c + to * 1.4, c + to * 3.0, Vector3.UP); q.rotate_object_local(Vector3.UP, PI); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# fila de reflectores blancos arriba de cada portería (Strikers)
func _soft_tex() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for j in 64:
		for i in 64:
			var r := Vector2(i + .5 - 32, j + .5 - 32).length() / 32.0; var a := clampf(1.0 - r, 0, 1)
			img.set_pixel(i, j, Color(1, 1, 1, clampf(a * a * 1.2, 0, 1)))
	return ImageTexture.create_from_image(img)
func _floodlights() -> void:
	var tx := _soft_tex()
	for sx in [-1, 1]:
		for i in 7:
			var z := (i - 3) * 1.6; var p := Vector3(sx * (Sim.L + 13), 15.0, z)
			var bulb := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .55; sm.height = 1.1; bulb.mesh = sm
			var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(1.6, 1.6, 1.7); bm.disable_fog = true
			bulb.material_override = bm; bulb.position = p; bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bulb)
			for hk in [[4.0, .55], [11.0, .18]]:
				var h := Sprite3D.new(); h.texture = tx; h.billboard = BaseMaterial3D.BILLBOARD_ENABLED; h.pixel_size = hk[0] / 64.0; h.position = p; h.shaded = false
				h.material_override = _add_mat(tx, Color(.92, .94, 1.0, hk[1])); add_child(h)
		var bar := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(.6, 1.2, 12.0); bar.mesh = bx; bar.position = Vector3(sx * (Sim.L + 13.6), 15.0, 0)
		var m := StandardMaterial3D.new(); m.albedo_color = Color("#2a2030"); bar.material_override = m; add_child(bar)

# pantallas gigantes con la transmisión del partido (una cámara aparte, imagen chica y pocas veces por segundo para no pesar)
var screen_vp: SubViewport; var screen_cam: Camera3D; var screen_n := 0
func _screens(frame_col: Color) -> void:
	screen_vp = SubViewport.new(); screen_vp.size = Vector2i(320, 180); screen_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen_cam = Camera3D.new(); screen_cam.fov = 40; screen_cam.far = 400; screen_vp.add_child(screen_cam); add_child(screen_vp)
	screen_cam.position = Vector3(-10, 14, 26); screen_cam.look_at(Vector3(0, 0, 0), Vector3.UP)
	var sm := StandardMaterial3D.new(); sm.albedo_texture = screen_vp.get_texture(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.disable_fog = true
	sm.albedo_color = Color(1.15, 1.15, 1.15)
	var fm := StandardMaterial3D.new(); fm.albedo_color = frame_col; fm.emission_enabled = true; fm.emission = frame_col * .35
	for p in [[Vector3(-14, 18, -28), 0.0], [Vector3(14, 18, -28), 0.0], [Vector3(-14, 18, 28), PI], [Vector3(14, 18, 28), PI]]:
		var g := Node3D.new(); g.position = p[0]; g.rotation = Vector3(-0.25, p[1], 0); add_child(g)
		var fr := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(11.6, 6.8, .5); fr.mesh = bx; fr.material_override = fm; g.add_child(fr)
		var sc := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(10.4, 5.85); sc.mesh = qm; sc.material_override = sm; sc.position = Vector3(0, 0, .27)
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(sc)
		if p[1] != 0.0: sc.rotation.y = 0.0
func _screen_vp_solo() -> void:
	screen_vp = SubViewport.new(); screen_vp.size = Vector2i(320, 180); screen_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen_cam = Camera3D.new(); screen_cam.fov = 40; screen_cam.far = 400; screen_vp.add_child(screen_cam); add_child(screen_vp)
	screen_cam.position = Vector3(-10, 14, 26); screen_cam.look_at(Vector3(0, 0, 0), Vector3.UP)
func screens_follow(target: Vector3) -> void:
	if screen_vp == null: return
	screen_n += 1
	var want := target + Vector3(-9, 9, 13)
	screen_cam.position = screen_cam.position.lerp(want, .08); screen_cam.look_at(target + Vector3(0, 1, 0), Vector3.UP)
	if screen_n % 6 == 0: screen_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

# humo del volcán: bolas suaves que suben, crecen y se desvanecen
var smoke: Array = []; var smoke_mm: MultiMesh; var smoke_o := Vector3.ZERO
func _smoke(o: Array) -> void:
	smoke_o = Vector3(o[0], o[1], o[2])
	var m := StandardMaterial3D.new(); m.albedo_texture = _soft_tex(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; m.disable_fog = true
	smoke_mm = MultiMesh.new(); smoke_mm.transform_format = MultiMesh.TRANSFORM_3D; smoke_mm.use_colors = true; var qm := QuadMesh.new(); qm.size = Vector2(1, 1); smoke_mm.mesh = qm; smoke_mm.instance_count = 40
	for i in 40: smoke.append({"t": float(i) / 40.0 * 14.0, "dx": randf_range(-1, 1), "dz": randf_range(-1, 1)})
	var mi := MultiMeshInstance3D.new(); mi.multimesh = smoke_mm; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-300, -10, -300), Vector3(600, 300, 600)); add_child(mi)
	set_process(true)
func _process(dt: float) -> void:
	_muro_tick(dt)
	if smoke_mm == null: return
	for i in smoke.size():
		var s: Dictionary = smoke[i]; s.t += dt
		if s.t > 14.0: s.t -= 14.0; s.dx = randf_range(-1, 1); s.dz = randf_range(-1, 1)
		var k: float = s.t / 14.0; var p := smoke_o + Vector3(s.dx * 4 * k - 18 * k * k, 70.0 * k, s.dz * 4 * k)
		var sz: float = 16.0 + 55.0 * k; var c := Color(.3, .2, .26).lerp(Color(.45, .34, .52), k)
		if k < .08: c = Color(1.0, .55, .2)
		c.a = minf(1.0, k * 8.0) * (1.0 - k) * .85
		smoke_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sz), p)); smoke_mm.set_instance_color(i, c)

func _add_mat(t: Texture2D, col: Color) -> StandardMaterial3D:
	var mm := StandardMaterial3D.new(); mm.albedo_texture = t; mm.albedo_color = col
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; mm.disable_fog = true
	return mm

func _lights() -> void:
	var P: Dictionary = prof
	env = Environment.new()
	var sky_col := Color(0.6, 0.75, 0.9)
	if data.get("sky") != null:
		var s: Array = data["sky"]; sky_col = Color(s[0], s[1], s[2]).linear_to_srgb()
	if sunny: sky_col = Color(E.cielo[1])
	env.background_mode = Environment.BG_COLOR; env.background_color = sky_col
	# luz de ambiente cielo/suelo (HemisphereLight de three) con un cielo de dos colores
	var hs := _c(P.get("hs", 0xdcdcea)); var hg := _c(P.get("hg", 0x8c9a4a)); var hi: float = P.get("hem_i", 0.4)
	var sky := Sky.new(); var sm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type sky;\nuniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi;\nvoid sky(){ float y = EYEDIR.y; vec3 a = (hs + hg) * 0.5; vec3 b = (hs - hg) * 0.5 * 1.5; COLOR = (a + b * y) * hi; }"
	sm.shader = sh; sm.set_shader_parameter("hs", hs); sm.set_shader_parameter("hg", hg); sm.set_shader_parameter("hi", hi)
	sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_32; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0, 0, 0); env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; env.tonemap_exposure = P.get("exp", 1.0)
	if data.get("fog") != null:
		var f: Dictionary = data["fog"]
		env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = Color(E.niebla) if sunny else Color(f["c"][0], f["c"][1], f["c"][2]).linear_to_srgb()
		env.fog_depth_begin = f["n"]; env.fog_depth_end = f["f"]; env.fog_depth_curve = 1.0; env.fog_density = 1.0
		if sunny and E.has("niebla_n"): env.fog_depth_begin = E.niebla_n; env.fog_depth_end = E.niebla_f
		env.fog_sky_affect = 0.0
	if P.has("bl"):
		env.glow_enabled = true; env.glow_intensity = P["bl"][0]; env.glow_hdr_threshold = P["bl"][1]
		env.glow_bloom = 0.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun = DirectionalLight3D.new()
	var sp: Array = P.get("sp", [-16, 42, 22])
	add_child(sun)
	sun.look_at_from_position(Vector3(sp[0], sp[1], sp[2]), Vector3.ZERO)
	sun.light_color = _c(P.get("sc", 0xffffff)); sun.light_energy = P.get("sun_i", 0.95)
	sun.light_specular = 0.0
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 110.0; sun.shadow_bias = 0.03; sun.shadow_normal_bias = 1.0; sun.shadow_opacity = 1.0
	if E.has("pasto"): sun.directional_shadow_max_distance = 72.0; sun.shadow_blur = 0.4   # sombras de los titanes más nítidas
	# luces de punto (faroles, fuego): se calculan en los materiales con la caída de three.js (lineal hasta 'distance', a la 'decay')

# valores para el material de los titanes
func titan_light(m: ShaderMaterial) -> void:
	var P: Dictionary = prof
	m.set_shader_parameter("hemi_sky", _c(P.get("hs", 0xdcdcea))); m.set_shader_parameter("hemi_ground", _c(P.get("hg", 0x8c9a4a)))
	m.set_shader_parameter("hemi_i", P.get("hem_i", 0.4))
	m.set_shader_parameter("sun_col", _c(P.get("sc", 0xffffff))); m.set_shader_parameter("sun_i", P.get("sun_i", 0.95))
	var sp: Array = P.get("sp", [-16, 42, 22]); m.set_shader_parameter("sun_dir", Vector3(sp[0], sp[1], sp[2]).normalized())
	m.set_shader_parameter("pl_pos", pl_pos); m.set_shader_parameter("pl_col", pl_col); m.set_shader_parameter("pl_n", pl_pos.size())
	if P.has("rimLin"): m.set_shader_parameter("rim_col", Vector3(P["rimLin"][0], P["rimLin"][1], P["rimLin"][2]))
	m.set_shader_parameter("rim", P.get("rim_i", 0.2))

func grade_layer() -> CanvasLayer:
	var P: Dictionary = prof
	var cl := CanvasLayer.new(); cl.layer = -1
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/grade.gdshader")
	if P.has("tint"): m.set_shader_parameter("tint", Vector3(P["tint"][0], P["tint"][1], P["tint"][2]))
	m.set_shader_parameter("con", P.get("con", 0.0)); m.set_shader_parameter("sat", P.get("sat", 1.0)); m.set_shader_parameter("vig", P.get("vig", 0.0))
	r.material = m; cl.add_child(r)
	return cl


# tierra firme alrededor del estadio (Leyendas): piso de pasto, cipreses y árboles redondos, colinas y montañas con neblina
func _tierra() -> void:
	var piso := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1800, 1800); piso.mesh = pm; piso.position.y = -0.35
	var gm := StandardMaterial3D.new(); gm.albedo_texture = load("res://arenas/pasto_tile.png"); gm.albedo_color = Color("#6f9640"); gm.uv1_triplanar = true; gm.uv1_world_triplanar = true
	gm.uv1_scale = Vector3.ONE / 7.0; gm.roughness = 1.0; gm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; piso.material_override = gm; add_child(piso)
	# colinas: anillo con alturas de ruido, más altas hacia afuera
	var nz := FastNoiseLite.new(); nz.seed = 7; nz.frequency = 0.9
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NA := 160; var NR := 26; var r0 := 230.0; var r1 := 820.0
	var hf := func(i: int, j: int) -> Vector3:
		var t := TAU * i / NA; var u := float(j) / NR; var r := lerpf(r0, r1, u)
		var h := smoothstep(0.0, 0.25, u) * (18.0 + 40.0 * (nz.get_noise_2d(cos(t) * 2.0, sin(t) * 2.0) * 0.5 + 0.5)) * (1.0 + 1.6 * smoothstep(0.45, 1.0, u) * (nz.get_noise_2d(cos(t) * 5.0 + 9.0, sin(t) * 5.0) * 0.5 + 0.7))
		return Vector3(cos(t) * r, h - 0.4, sin(t) * r)
	for i in NA:
		for j in NR:
			var A: Vector3 = hf.call(i, j); var B: Vector3 = hf.call(i + 1, j); var C: Vector3 = hf.call(i + 1, j + 1); var D: Vector3 = hf.call(i, j + 1)
			for q in [[A, B, C], [A, C, D]]:
				var n: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
				if n.y < 0: n = -n
				for v in q:
					var u: float = (Vector2(v.x, v.z).length() - r0) / (r1 - r0)
					st.set_color(Color("#7aa548").lerp(Color("#5f8a52"), smoothstep(0.1, 0.5, u)).lerp(Color("#8f9fa8"), smoothstep(0.55, 1.0, u) * smoothstep(40.0, 110.0, v.y)))
					st.set_normal(n); st.add_vertex(v)
	var cm := StandardMaterial3D.new(); cm.vertex_color_use_as_albedo = true; cm.roughness = 1.0; cm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var col := MeshInstance3D.new(); col.mesh = st.commit(); col.material_override = cm; col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(col)
	# árboles: cipreses y árboles redondos, fuera del estadio
	var rng := RandomNumberGenerator.new(); rng.seed = 21
	var cip := CylinderMesh.new(); cip.top_radius = 0.0; cip.bottom_radius = 1.0; cip.height = 1.0; cip.radial_segments = 7; cip.rings = 1
	var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color("#3c6a2e"); cmat.roughness = 1.0; cip.material = cmat
	var bol := SphereMesh.new(); bol.radius = 0.5; bol.height = 1.0; bol.radial_segments = 8; bol.rings = 5
	var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color("#5b9a38"); bmat.roughness = 1.0; bol.material = bmat
	var tro := CylinderMesh.new(); tro.top_radius = 0.5; tro.bottom_radius = 0.6; tro.height = 1.0; tro.radial_segments = 5; tro.rings = 1
	var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color("#6e4f34"); tro.material = tmat
	var tc: Array[Transform3D] = []; var tb: Array[Transform3D] = []; var tt: Array[Transform3D] = []
	var k := 0
	while k < 2400 and tc.size() + tb.size() < 420:
		k += 1
		var a := rng.randf() * TAU; var r := sqrt(rng.randf_range(90.0 * 90.0, 330.0 * 330.0)); var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if pow(p.x / 84.0, 2) + pow(p.z / 70.0, 2) < 1.0: continue
		var y := -0.35
		if r > r0: continue
		if rng.randf() < 0.45:
			var h := rng.randf_range(9.0, 15.0); var w := h * rng.randf_range(0.17, 0.22)
			tc.append(Transform3D(Basis.from_scale(Vector3(w, h, w)), p + Vector3(0, y + h * 0.5 + 0.6, 0)))
		else:
			var d := rng.randf_range(5.0, 8.5)
			tb.append(Transform3D(Basis.from_scale(Vector3(d, d * 0.9, d)), p + Vector3(0, y + d * 0.42 + 2.2, 0)))
			tt.append(Transform3D(Basis.from_scale(Vector3(0.7, 2.8, 0.7)), p + Vector3(0, y + 1.3, 0)))
	for pair in [[cip, tc], [bol, tb], [tro, tt]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = pair[0]; var L: Array = pair[1]; mm.instance_count = L.size()
		for i in L.size(): mm.set_instance_transform(i, L[i])
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; add_child(mmi)


# mar alrededor de la isla (Playa): agua turquesa cerca y azul profundo lejos, con olitas que se mueven
func _mar() -> void:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(3000, 3000); pm.subdivide_width = 0; mi.mesh = pm; mi.position.y = -1.2
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/mar.gdshader"); mi.material_override = sm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)


# pantallas que ya traía el modelo: copia de su malla encima con la transmisión del partido solo en la zona negra de su textura
# (it = [x, y, z del centro de la zona negra, ancho, alto, umbral de negro])
func _pantallas_fijas(lista: Array, sc: Node) -> void:
	if screen_vp == null: _screen_vp_solo()
	var sh: Shader = load("res://shaders/pantalla_tripo.gdshader")
	for it in lista:
		var c := Vector3(it[0], it[1], it[2]); var tp := Vector3(-c.x, 0, -c.z).normalized()
		var best: MeshInstance3D = null; var bd := 1e9
		for mi in sc.find_children("tripo_node_*", "MeshInstance3D", true, false):
			var gb: AABB = mi.global_transform * mi.get_aabb(); var dd := Vector2(gb.get_center().x - c.x, gb.get_center().z - c.z).length()
			if dd < bd: bd = dd; best = mi
		if best == null or bd > 6.0: continue
		var m0 = best.mesh.surface_get_material(0)
		var sm := ShaderMaterial.new(); sm.shader = sh
		sm.set_shader_parameter("tex", m0.albedo_texture); sm.set_shader_parameter("vp", screen_vp.get_texture())
		sm.set_shader_parameter("centro", c); sm.set_shader_parameter("der", (-tp).cross(Vector3.UP).normalized()); sm.set_shader_parameter("arriba", Vector3.UP); sm.set_shader_parameter("frente", tp)
		sm.set_shader_parameter("w", float(it[3])); sm.set_shader_parameter("h", float(it[4])); sm.set_shader_parameter("umbral", float(it[5]))
		var cp := MeshInstance3D.new(); cp.mesh = best.mesh; cp.material_override = sm; cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cp); cp.global_transform = Transform3D(best.global_transform.basis, best.global_transform.origin + tp * 0.03)
