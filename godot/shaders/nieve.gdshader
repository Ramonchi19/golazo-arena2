// v402: nieve apretada y hielo del Yeti. COLOR.r = hielo, COLOR.g = hundido. La sombra de la nieve es azul, no gris
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform vec3 sol = vec3(-0.3, 0.9, -0.3); uniform vec3 nieve = vec3(0.93, 0.97, 1.0); uniform vec3 sombra = vec3(0.52, 0.69, 0.90); uniform vec3 hielo = vec3(0.45, 0.80, 0.98); uniform vec3 hondo = vec3(0.08, 0.34, 0.66); uniform float aplasta = 0.0;
varying vec3 lp; varying vec3 wn; varying vec4 vc; varying vec3 wp;
float h(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { lp = VERTEX; vc = COLOR; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float g = n3(lp * 16.0) * 0.6 + n3(lp * 34.0) * 0.4; vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 l = normalize(sol); vec3 n = normalize(wn + (vec3(n3(lp * 9.0), n3(lp * 9.0 + 7.0), n3(lp * 9.0 + 13.0)) - 0.5) * 0.55 * (1.0 - vc.r));
	float d = dot(n, l); float lz = smoothstep(-0.45, 0.60, d); vec3 s = mix(sombra, nieve, lz); s = mix(s, sombra * 0.82, vc.g * vc.g * 0.75); s *= 0.93 + 0.12 * g; s += vec3(0.05) * smoothstep(0.75, 0.95, g) * lz;
	float fr = pow(1.0 - abs(dot(n, v)), 2.5); float es = pow(max(dot(reflect(-l, n), v), 0.0), 26.0); vec3 c = mix(hondo, hielo, 0.30 + 0.70 * lz); c = mix(c, vec3(0.86, 0.96, 1.0), fr * 0.65 + 0.30 * smoothstep(0.58, 0.74, n3(lp * 5.0 + 3.0))); c += es * 0.9;
	ALBEDO = mix(s, c, smoothstep(0.1, 0.9, vc.r));
}
