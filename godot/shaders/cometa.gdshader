// v395: el aire encendido que arrastra el súper tiro. Tubo que va del balón hacia atrás: UV.x = vuelta, UV.y = 0 balón .. 1 cola
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float t = 0.0; uniform float fuerza = 1.0; uniform float capa = 0.0;   // 0 forro naranja, 1 alma blanca
uniform float semilla = 0.0;
varying float fr;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float rp(vec2 p, float w) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float x0 = mod(i.x, w); float x1 = mod(i.x + 1.0, w); return mix(mix(h(vec2(x0, i.y)), h(vec2(x1, i.y)), f.x), mix(h(vec2(x0, i.y + 1.0)), h(vec2(x1, i.y + 1.0)), f.x), f.y); }
void vertex() { float o = rp(vec2(UV.x * 5.0, UV.y * 3.0 - t * 9.0 + semilla), 5.0) - 0.5; VERTEX.xy *= 1.0 + o * 0.9 * smoothstep(0.1, 0.8, UV.y); }
void fragment() {
	float y = UV.y; float gi = UV.x + y * 0.35 - t * 0.9;              // las hebras van torcidas, como tornillo
	float n = rp(vec2(gi * 7.0, y * 2.6 - t * 7.5 + semilla), 7.0) * 0.55 + rp(vec2(gi * 16.0, y * 5.0 - t * 12.0), 16.0) * 0.45;
	float cara = abs(dot(NORMAL, VIEW)); float cu = mix(smoothstep(0.0, 0.55, cara), smoothstep(0.1, 0.8, cara), capa);
	float d = n + 0.52 - y * (capa > 0.5 ? 1.35 : 1.02); float a = smoothstep(0.30, 0.52, d) * cu * smoothstep(1.0, 0.85, y);   // hacia la cola se rompe en jirones
	vec3 c;
	if (capa > 0.5) c = mix(vec3(1.0, 0.72, 0.24), vec3(1.0, 0.98, 0.90), smoothstep(0.45, 0.85, d)) * 1.15;
	else { c = mix(vec3(0.62, 0.05, 0.01), vec3(1.0, 0.30, 0.03), smoothstep(0.32, 0.62, d)); c = mix(c, vec3(1.0, 0.70, 0.20), smoothstep(0.66, 0.98, d)); }
	ALBEDO = c * a * fuerza; ALPHA = a * fuerza * (capa > 0.5 ? 0.85 : 0.92);
}
