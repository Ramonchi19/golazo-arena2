// Balón de la web: Lambert (cielo/suelo + sol) + brillo del núcleo (emissiveMap * .75)
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear_mipmap;
uniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi; uniform vec3 sc : source_color; uniform float si;
uniform vec4 pl_pos[8]; uniform vec4 pl_col[8]; uniform int pl_n = 0;
varying vec3 wn;
void vertex() { wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec3 a = texture(tex, UV).rgb; ALBEDO = a;
	vec3 n = normalize(wn);
	EMISSION = a * mix(hg, hs, 0.5 * n.y + 0.5) * hi + texture(glow, UV).rgb * .75;
	v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = 1.0;
}
void light() { if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += up_sol(ALBEDO * sc * si * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION); }
