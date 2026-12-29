// remolino en el piso bajo el tornado: polvo oscuro girando y arcos de luz
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D viento : filter_linear_mipmap, repeat_enable;
uniform float t = 0.0; uniform float k = 1.0;
uniform vec3 viva = vec3(0.10, 0.95, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float a = atan(p.y, p.x) / 6.2831853;
	vec2 q = vec2(a * 2.0 + r * 1.1 + t * 1.2, r * 0.9 - t * 0.15); float s = textureLod(viento, q, 0.0).r; float s2 = textureLod(viento, vec2(a + r * 0.8 + t * 1.9, r * 0.7), 0.0).b;
	float bor = 1.0 - smoothstep(0.45, 1.0, r + (s - 0.5) * 0.5);
	float arco = smoothstep(0.80, 0.93, s2) * smoothstep(0.15, 0.4, r) * (1.0 - smoothstep(0.65, 0.95, r));
	ALBEDO = mix(mix(vec3(0.050, 0.034, 0.026), vec3(0.23, 0.16, 0.11), s), mix(viva, vec3(1.0), 0.5), arco); ALPHA = max(bor * (0.35 + 0.55 * s), arco) * k;
}
