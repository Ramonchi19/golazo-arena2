shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// v379: copos que caen sin fin dentro de una caja (todo en la tarjeta, sin costo de programa). Se apagan cerca de la cámara para no estorbar.
uniform vec3 caja = vec3(92.0, 24.0, 64.0); uniform float cae = 1.5; uniform vec4 col : source_color = vec4(.93, .97, 1.0, 1.0);
varying float vis;
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz; float e = length(MODEL_MATRIX[0].xyz); float f = fract(p.x * 7.31 + p.z * 3.17);
	p.y = mod(p.y - TIME * cae * (.7 + .6 * f), caja.y); p.x += sin(TIME * (.5 + f * .5) + f * 40.0) * .9; p.z += cos(TIME * (.4 + f * .4) + f * 23.0) * .6;
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz; vis = smoothstep(7.0, 13.0, -v.z) * smoothstep(0.0, 1.2, p.y) * smoothstep(caja.y, caja.y - 3.0, p.y);
	VERTEX = v + vec3(VERTEX.xy * e, 0.0); POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() { float d = length(UV - .5) * 2.0; ALBEDO = col.rgb; ALPHA = smoothstep(1.0, .35, d) * vis * .85; }
