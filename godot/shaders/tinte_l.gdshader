// Recolor de las piezas a la paleta de la arena: lo gris pasa a piedra (morado) y lo que mira hacia arriba a techo (azul pizarra);
// los acentos de color se quedan y los claros saturados (ventanas, lámparas) brillan.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shaders/inc/ligero.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 colm : source_color = vec4(1.0);
uniform vec3 osc : source_color = vec3(0.16, 0.12, 0.22);
uniform vec3 cla : source_color = vec3(0.54, 0.47, 0.69);
uniform vec3 t_osc : source_color = vec3(0.16, 0.2, 0.31);
uniform vec3 t_cla : source_color = vec3(0.36, 0.43, 0.6);
uniform float techo_k = 1.0;
uniform float keep_sat = 1.0;   // 1: los acentos de color se quedan, 0: todo pasa a la paleta
uniform float glow_l0 = 0.45;
uniform float glow_l1 = 0.7;
uniform float glow_k = 1.3;
uniform float azul = 0.0;       // 1: solo brilla lo azul claro (ventanas de la casa grande)
uniform float luz = 0.12;
uniform float use_vc = 0.0;
uniform float sat_gate = 1.0;  // 0: brilla todo lo claro (ventanas blancas)
uniform float mezcla = 0.0;    // cuánto del color original se conserva en todo
uniform vec3 sol = vec3(1.0);
varying vec3 wn;
void vertex() { wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; l_amb = vec3(0.0); l_w = vec4(w, (normalize(wn)).y); l_n = normalize(wn); l_vis = vis_px > 0.5 ? 1.0 : up_fija(w, l_n); l_sol = lig_s(w, normalize(wn), sol); l_nie = lig_n(length((VIEW_MATRIX * vec4(w, 1.0)).xyz)); }
void fragment() { if (lig_enfoto()) { ALBEDO = lig_nieb(texture(piso, lig_uv()).rgb, length(VERTEX)); } else {
	vec4 t = texture(tex, UV) * colm * mix(vec4(1.0), COLOR, use_vc);
	float l = dot(t.rgb, vec3(0.299, 0.587, 0.114));
	float mx = max(max(t.r, t.g), t.b), mn = min(min(t.r, t.g), t.b);
	float s = (mx - mn) / max(mx, 0.001);
	float ll = clamp((l - 0.08) / 0.62, 0.0, 1.0);
	float up = smoothstep(0.45, 0.8, normalize(wn).y) * techo_k;
	vec3 pal = mix(mix(osc, cla, ll), mix(t_osc, t_cla, ll), up);
	float acento = smoothstep(0.28, 0.5, s) * keep_sat;
	vec3 base = mix(pal, t.rgb * 0.85, max(acento, mezcla));
	float g = smoothstep(glow_l0, glow_l1, l);
	g *= mix(mix(1.0, smoothstep(0.3, 0.5, s), sat_gate), smoothstep(0.05, 0.2, t.b - t.r), azul);
	ALBEDO = lig_sale(base, t.rgb * g * glow_k + base * luz);
} }
