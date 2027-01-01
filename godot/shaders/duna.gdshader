// v398: montón de arena sobre el pasto: rizos del viento, orilla dispareja, al final se hunde
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
uniform float t = 0.0; uniform float vida = 8.0; uniform float alto = 0.55; uniform float semilla = 0.0; uniform vec3 arena : source_color = vec3(0.87, 0.68, 0.38); uniform vec3 sol = vec3(-0.3, 0.9, -0.3); uniform vec2 tapa = vec2(33.5, 16.0);
varying vec3 wp; varying float r_;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float hh(vec2 p, float r) { float m = max(0.0, 1.0 - r * r); return m * m * (0.55 + 0.9 * n2(p * 1.5 + semilla)) + 0.035 * sin(p.x * 11.0 + n2(p * 2.0) * 5.0) * m; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; r_ = length(VERTEX.xz); float s = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(vida * 0.70, vida, t)); VERTEX.y = hh(wp.xz, r_) * alto * s + 0.03; }
void fragment() {
	if (abs(wp.x) > tapa.x || abs(wp.z) > tapa.y) discard;
	float e = 0.06; float a = hh(wp.xz, r_); vec2 g = vec2(hh(wp.xz + vec2(e, 0.0), r_) - a, hh(wp.xz + vec2(0.0, e), r_) - a) / e * alto; vec3 N = normalize(vec3(-g.x * 1.6, 1.0, -g.y * 1.6)); float l = clamp(dot(N, normalize(sol)), 0.0, 1.0); float gr = h(floor(wp.xz * 42.0));
	ALBEDO = arena * (0.44 + 0.70 * l) * (0.86 + 0.24 * gr); float fin = smoothstep(vida, vida * 0.68, t); float d = (1.0 - r_) * 1.5 + (n2(wp.xz * 3.4 + semilla) - 0.5) * 0.9 + (gr - 0.5) * 0.30 - (1.0 - fin) * 1.5; ALPHA = smoothstep(0.10, 0.34, d) * smoothstep(0.0, 0.08, t);
}
