// v389: aro en el pasto que se vacía conforme se acaba el tiempo para sacar; al final cambia a naranja y late
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float queda = 1.0; uniform float t = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float a = fract(atan(p.x, -p.y) / 6.2831853 + 1.0); float w = fwidth(r) * 1.2;
	float aro = smoothstep(0.80 - w, 0.80 + w, r) * (1.0 - smoothstep(0.95 - w, 0.95 + w, r)); float lleno = smoothstep(-0.004, 0.004, queda - a);
	float urge = 1.0 - smoothstep(0.24, 0.38, queda); float late = 1.0 + urge * 0.35 * sin(t * 16.0);
	vec3 c = mix(vec3(1.0, 0.84, 0.22), vec3(1.0, 0.36, 0.10), urge) * late;
	ALBEDO = pow(mix(vec3(0.05, 0.07, 0.12), c, lleno), vec3(2.2)); ALPHA = aro * mix(0.38, 0.96, lleno);
}
