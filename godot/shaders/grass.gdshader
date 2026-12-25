// Pasto de la luz nueva (luz.js grass()): r = brillo del pasto original, g = líneas; color de la imagen de pasto repetida.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec4 pl_pos[8]; uniform vec4 pl_col[8]; uniform int pl_n = 0;
vec3 pl_sum(vec3 p, vec3 n){ vec3 s = vec3(0.0); for (int i = 0; i < 8; i++){ if (i >= pl_n) break; vec3 d = pl_pos[i].xyz - p; float L = length(d); float f = pl_pos[i].w > 0.0 ? pow(clamp(1.0 - L / pl_pos[i].w, 0.0, 1.0), pl_col[i].w) : 1.0; s += pl_col[i].rgb * f * max(dot(n, d / max(L, 1e-4)), 0.0); } return s; }
#include "res://shaders/inc/media_luna.gdshaderinc"
varying vec3 plv;
varying vec3 wpos;
void vertex(){ wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; plv = pl_sum((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 1.0, 0.0)); }   // por vértice, como el Lambert de three
uniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi; uniform vec3 sc : source_color; uniform float si;
uniform sampler2D g1 : filter_linear_mipmap_anisotropic;
uniform sampler2D tcol : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// ajuste fino por canal, medido contra la web (16 nov, misma cancha): en Godot el pasto salía verde limón y muy brillante al sol
uniform vec3 cal_h = vec3(1.25, 1.15, 1.5);
uniform vec3 cal_s = vec3(0.62, 0.38, 0.7);
uniform vec2 rep = vec2(45.0, 30.0);
uniform vec3 tint = vec3(1.3, 1.22, 0.7);
// estilo soleado (Strikers): el color del pasto se acerca a un verde amarillo claro, conservando la textura
uniform vec3 pale : source_color = vec3(0.6, 0.7, 0.3);
uniform float pale_k = 0.0;
void fragment() {
	vec4 g = texture(g1, UV);
	vec3 tc = texture(tcol, UV * rep).rgb * tint;
	float ln = max(smoothstep(0.3, 0.7, g.g), media_luna(wpos.xz));
	vec3 gc = tc * g.r * 2.0; gc = mix(gc, pale * (0.55 + 0.45 * g.r * 2.0) * (0.85 + 0.3 * (tc.g / max(tint.g, 0.01)) / 0.64), pale_k);
	ALBEDO = mix(gc, vec3(0.86), ln);
	EMISSION = ALBEDO * hs * hi * mix(cal_h, vec3(1.0), ln);   // las líneas no se calibran   // en la web los faroles no alumbran el pasto (medido)   // piso: normal hacia arriba
}
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float k = clamp((ALBEDO.g - ALBEDO.b) * 3.0, 0.0, 1.0);   // pasto sí, líneas blancas no
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += sc * si * nl * ATTENUATION * mix(vec3(1.0), cal_s, k);
}
