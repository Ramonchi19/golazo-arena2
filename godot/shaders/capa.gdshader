shader_type spatial;
// Capa de tela: degradado arriba-abajo, orilla de otro color, forro distinto por dentro y ondeo suave.
render_mode cull_disabled;
uniform vec4 c1 : source_color = vec4(0.8, 0.1, 0.15, 1.0);
uniform vec4 c2 : source_color = vec4(0.45, 0.05, 0.08, 1.0);
uniform vec4 borde : source_color = vec4(1.0, 0.82, 0.23, 1.0);
uniform vec4 forro : source_color = vec4(0.25, 0.03, 0.05, 1.0);
uniform float amp = 0.07;
void vertex() {
	float v = UV.y;
	VERTEX.z += sin(TIME * 1.6 + UV.x * 3.0 + v * 2.5) * amp * v * v;
	VERTEX.x += sin(TIME * 1.1 + v * 3.0) * amp * 0.4 * v * v;
}
void fragment() {
	vec3 c = mix(c1.rgb, c2.rgb, smoothstep(0.0, 1.0, UV.y) * 0.7);
	// pliegues verticales
	c *= 0.86 + 0.14 * sin(UV.x * 28.0 + sin(UV.y * 3.0) * 1.5);
	float b = max(max(1.0 - smoothstep(0.0, 0.045, UV.x), smoothstep(0.955, 1.0, UV.x)), smoothstep(0.94, 0.97, UV.y));
	if (!FRONT_FACING) c = mix(forro.rgb, forro.rgb * 0.8, UV.y);
	c = mix(c, borde.rgb, b);
	ALBEDO = c;
	ROUGHNESS = b > 0.5 ? 0.3 : 0.85;
	SPECULAR = b > 0.5 ? 0.9 : 0.25;
}
