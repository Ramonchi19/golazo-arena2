// v400: mientras la Vampira carga, las sombras del pasto corren en espiral hacia su pie. Cuadro acostado; k = qué tanto lleva
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float t = 0.0; uniform float k = 0.0; uniform vec3 orilla = vec3(0.75, 0.03, 0.10); uniform vec2 tapa = vec2(32.0, 16.0); varying vec3 wp;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float nz2(vec2 p, float n_) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(vec2(mod(i.x, n_), i.y)), h(vec2(mod(i.x + 1.0, n_), i.y)), f.x), mix(h(vec2(mod(i.x, n_), i.y + 1.0)), h(vec2(mod(i.x + 1.0, n_), i.y + 1.0)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (abs(wp.x) > tapa.x || abs(wp.z) > tapa.y) discard;
	vec2 d = UV * 2.0 - 1.0; float r = length(d); float a = atan(d.y, d.x) / 6.28318 + 0.5; float lr = log(max(r, 0.02));
	float s = a + lr * 0.20; float n = nz2(vec2(s * 26.0, lr * 0.9 + t * 2.6), 26.0); float w = nz2(vec2(s * 36.0, lr * 1.6 + t * 4.4), 36.0);   // hilos largos y delgados que corren al centro
	float v = n * 0.62 + w * 0.38; float u = mix(0.66, 0.43, k) + 0.14 * smoothstep(0.3, 1.0, r) - 0.40 * smoothstep(0.30, 0.05, r); float m = smoothstep(u, u + 0.05, v); float b = smoothstep(u - 0.025, u, v) - m;
	ALBEDO = mix(vec3(0.045, 0.015, 0.05), orilla, clamp(b, 0.0, 1.0)); ALPHA = clamp(m * 0.80 + b * 0.30, 0.0, 1.0) * smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.80, 1.0, r));
}
