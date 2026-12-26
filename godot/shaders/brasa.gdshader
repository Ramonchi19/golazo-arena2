// centro del cráter al rojo vivo: se enfría, se le abren grietas negras y se apaga.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D map : filter_linear_mipmap, repeat_enable;
uniform float calor = 1.0;
uniform float sale = 1.0;
void fragment() {
	float r = length(UV - 0.5) * 2.0; vec4 m = texture(map, UV * 0.55 + 0.22); float n = m.a;
	float grieta = m.g; float t = clamp(calor * 1.55 - r * 0.62 - n * 0.32 + grieta * 0.35 * calor, 0.0, 1.3);
	vec3 c = mix(vec3(0.075, 0.060, 0.054) * (0.6 + n), vec3(0.62, 0.035, 0.004), smoothstep(0.05, 0.35, t));
	c = mix(c, vec3(1.0, 0.24, 0.02), smoothstep(0.32, 0.68, t)); c = mix(c, vec3(1.0, 0.72, 0.26), smoothstep(0.72, 1.15, t));
	ALBEDO = c * (0.94 + 0.06 * sin(TIME * 6.0 + n * 9.0)); ALPHA = (1.0 - smoothstep(0.86, 1.0, r)) * sale;
}
