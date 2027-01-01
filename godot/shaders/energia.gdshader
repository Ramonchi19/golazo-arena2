// v396: jirones de energía que suelta el balón (un banco de cuadros). INSTANCE_CUSTOM: x edad 0..1, y semilla, z fuerza, w blanco
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 halo = vec3(0.1, 0.45, 1.0);
varying vec4 cu;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	cu = INSTANCE_CUSTOM; vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; float s = length(MODEL_MATRIX[0].xyz); float a = cu.y * 6.283; mat2 R = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec3 v = c + vec3(R * VERTEX.xy * s, 0.0); v *= 1.0 - s * 0.4 / length(v); POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); vec2 q = p * vec2(3.0, 1.9) + cu.y * 37.0;
	float n = n2(q + vec2(cu.x * 1.8, 0.0)) * 0.6 + n2(q * 2.7 - cu.x * 2.5) * 0.4; float fil = 1.0 - abs(n * 2.0 - 1.0);   // hebras, no humo
	float d = (1.0 - r) * 1.15 + (fil - 0.55) * (0.45 + 1.1 * cu.x) - cu.x * 0.80; float a = smoothstep(0.05, 0.30, d) * smoothstep(1.0, 0.7, r);
	float luz = smoothstep(0.35, 1.0, d) * (1.0 - cu.x) ; vec3 c = mix(halo, vec3(1.0), clamp(luz * cu.w * 1.3, 0.0, 1.0)) * (0.55 + 0.75 * fil * fil);
	a *= cu.z * (1.0 - cu.x * cu.x); ALBEDO = c * a; ALPHA = a * 0.55;
}
