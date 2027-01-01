// v403: losas de cancha y piedras de los pesados. COLOR.r = pasto, COLOR.g = qué tan abajo; INSTANCE_CUSTOM.x = calor, .y azar
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform vec3 tierra : source_color = vec3(0.42, 0.27, 0.15); uniform vec3 pasto : source_color = vec3(0.45, 0.56, 0.22); uniform vec3 sol = vec3(-0.3, 0.9, -0.3);
varying vec3 lp; varying vec3 wn; varying vec2 vc; varying vec2 cu;
float h(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { cu = INSTANCE_CUSTOM.xy; lp = VERTEX + cu.y * 40.0; vc = COLOR.rg; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = normalize(wn); float l = smoothstep(-0.35, 0.95, dot(n, normalize(sol))); float g = n3(lp * 13.0) * 0.55 + n3(lp * 31.0) * 0.45; float veta = n3(vec3(lp.x * 2.0, lp.y * 17.0, lp.z * 2.0));
	vec3 t = tierra * (0.66 + 0.55 * g) * (0.80 + 0.42 * veta) * mix(1.12, 0.66, smoothstep(0.1, 1.0, vc.g)); t += tierra * 0.55 * smoothstep(0.70, 0.84, n3(lp * 7.0 + 9.0));   // piedritas claras
	vec3 p = pasto * (0.84 + 0.30 * n3(lp * 62.0)) * (0.94 + 0.12 * n3(lp * 5.0)); vec3 c = mix(t, p, smoothstep(0.4, 0.6, vc.r)); c *= 0.46 + 0.80 * l;
	float k = cu.x * (1.0 - vc.r); float ho = clamp(k * 1.5 * smoothstep(0.15, 0.95, vc.g + (g - 0.5) * 0.7), 0.0, 1.0); vec3 fu = mix(vec3(0.80, 0.07, 0.01), vec3(1.0, 0.42, 0.06), smoothstep(0.15, 0.7, ho)); fu = mix(fu, vec3(1.0, 0.88, 0.5), smoothstep(0.75, 1.0, ho * k)); ALBEDO = mix(c, fu * 1.2, smoothstep(0.04, 0.5, ho));
}
