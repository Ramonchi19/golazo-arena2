shader_type spatial;
// contorno.js de la web: casco invertido (caras de atrás) empujado en pantalla; grosor = fracción del alto de la pantalla
render_mode unshaded, cull_front, depth_draw_opaque;
uniform float grosor = 0.0022;
uniform vec3 color : source_color = vec3(0.039, 0.051, 0.11);
void vertex() {
	vec4 p = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec4 cn = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(NORMAL, 0.0));
	vec2 d = cn.xy; float l = length(d);
	if (l > 1e-5) { d /= l; float asp = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; d.x /= asp; p.xy += d * grosor * 2.0 * p.w; }
	POSITION = p;
}
void fragment() { ALBEDO = color; }
