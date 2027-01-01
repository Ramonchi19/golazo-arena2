// v402: camino que deja la bola de nieve: aplastado al centro y con la orilla levantada. UV.x = hora; COLOR.g = centro, COLOR.a = fuerza
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
uniform float ahora = 0.0; uniform float vida = 8.0; uniform vec3 sol = vec3(-0.3, 0.9, -0.3); uniform vec3 nieve = vec3(0.93, 0.97, 1.0); uniform vec3 sombra = vec3(0.50, 0.68, 0.90); uniform vec3 hielo = vec3(0.50, 0.80, 0.96); varying float hora; varying vec4 vc; varying vec3 wp; varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float r2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { vc = COLOR; hora = UV.x; float e = ahora - hora; float s = smoothstep(0.0, 0.08, e) * (1.0 - 0.9 * smoothstep(vida * 0.45, vida, e)); VERTEX.y = VERTEX.y * s * (0.55 + 0.9 * r2(VERTEX.xz * 2.3)) + 0.024; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	float e = ahora - hora; float n = r2(wp.xz * 4.0) * 0.55 + r2(wp.xz * 11.0) * 0.45; float g = r2(wp.xz * 34.0); vec3 N = normalize(wn + vec3(r2(wp.xz * 9.0) - 0.5, 0.0, r2(wp.xz * 9.0 + 5.0) - 0.5) * 0.7); float l = smoothstep(0.35, 0.95, dot(N, normalize(sol)));
	vec3 c = mix(sombra, nieve, l) * (0.93 + 0.12 * g); float ce = smoothstep(0.45, 0.95, vc.g + (n - 0.5) * 0.35); c = mix(c, hielo * (0.78 + 0.34 * r2(wp.xz * vec2(2.0, 7.0))), ce * 0.62);
	float fin = smoothstep(vida, vida * 0.45, e); float a = vc.a * 1.25 + (n - 0.5) * 1.15 - (1.0 - fin) * 1.5; ALBEDO = c; ALPHA = smoothstep(0.12, 0.34, a) * mix(1.0, 0.88, ce) * clamp(e / 0.03, 0.0, 1.0);
}
