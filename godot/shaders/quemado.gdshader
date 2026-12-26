// pasto quemado (v345): mancha irregular que se borra de la orilla al centro, con brasas que se enfrían.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D map : filter_linear_mipmap, repeat_disable;
uniform float cual = 0.0;
uniform float vida = 1.0;      // 1 entero .. 0 borrado
uniform float calor = 1.0;     // brasas
uniform vec3 brasa : source_color = vec3(1.0, 0.32, 0.05);
uniform vec3 carbon : source_color = vec3(0.150, 0.108, 0.080);
uniform vec2 tapa = vec2(9.0); // media cancha: no se sale de la línea
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 m = texture(map, UV); float d = cual < 0.5 ? m.r : m.b;
	float q = clamp((d - (1.0 - vida) * 0.9) * 2.4, 0.0, 1.0);
	float r = length(UV - 0.5) * 2.0;
	float a = q * (0.70 + 0.27 * smoothstep(0.3, 0.8, d));
	float g = calor * m.g * q * smoothstep(0.0, 0.5, calor * 1.3 - r) * (0.75 + 0.25 * sin(TIME * 7.0 + r * 20.0 + m.a * 12.0));
	float orilla = calor * smoothstep(0.02, 0.2, d) * (1.0 - smoothstep(0.2, 0.4, d)) * smoothstep(0.5, 1.0, calor);
	if (abs(wp.x) > tapa.x || abs(wp.z) > tapa.y) discard;
	ALBEDO = mix(carbon * (0.7 + 0.6 * m.a), brasa * 1.7, clamp(g + orilla * 0.8, 0.0, 1.0)); ALPHA = a;
}
