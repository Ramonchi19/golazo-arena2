// red de cuerda blanca de cuadros (22 nov, como la de Strikers). UV en unidades de 1.6 m
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(0.96, 0.96, 0.93);
uniform float celdas = 7.0;
uniform int patron = 0;   // 0 cuadros, 1 ladrillos
void fragment() {
	vec2 g = UV * celdas;
	if (patron == 1) { g = UV * celdas * vec2(0.75, 1.4); g.x += mod(floor(g.y), 2.0) * 0.5; }
	vec2 f = abs(fract(g) - 0.5);
	float lin = smoothstep(0.43, 0.47, max(f.x, f.y));
	ALBEDO = col * (0.9 + 0.1 * lin);
	ALPHA = lin;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
}
