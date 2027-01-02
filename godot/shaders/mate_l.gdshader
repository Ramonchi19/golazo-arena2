// v398: igual que el material normal de Godot (color, textura, triplanar y brillo propio) pero con la luz en una sola pasada
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shaders/inc/ligero.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 emi = vec3(0.0);
uniform vec3 uvs = vec3(1.0); uniform vec3 uvo = vec3(0.0);
uniform vec3 sol = vec3(1.0);
uniform float tri = 0.0; uniform float vc = 0.0; uniform float cara = 1.0;   // cara: 1 = no dibuja la de atrás, 0 = las dos, -1 = no dibuja la de enfrente
varying vec3 tp; varying vec3 tw;
void vertex(){
	if (tri > 0.5) {
		vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); tp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * uvs + uvo; tp *= vec3(1.0, -1.0, 1.0);
		tw = abs(n); tw /= dot(tw, vec3(1.0));
	}
	UV = UV * uvs.xy + uvo.xy;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; l_amb = vec3(0.0); l_w = vec4(w, (normalize(mat3(MODEL_MATRIX) * NORMAL)).y); l_n = normalize(mat3(MODEL_MATRIX) * NORMAL); l_vis = vis_px > 0.5 ? 1.0 : up_fija(w, l_n); l_sol = lig_s(w, normalize(mat3(MODEL_MATRIX) * NORMAL), sol); l_nie = lig_n(length((VIEW_MATRIX * vec4(w, 1.0)).xyz));
}
void fragment(){ if (lig_enfoto()) { ALBEDO = lig_nieb(texture(piso, lig_uv()).rgb, length(VERTEX)); } else {
	if (cara > 0.5 && !FRONT_FACING || cara < -0.5 && FRONT_FACING) discard;
	vec4 t = tri > 0.5 ? texture(tex, tp.xy) * tw.z + texture(tex, tp.xz) * tw.y + texture(tex, tp.zy * vec2(-1.0, 1.0)) * tw.x : texture(tex, UV);
	ALBEDO = lig_sale(t.rgb * col.rgb * mix(vec3(1.0), COLOR.rgb, vc), emi);
} }
