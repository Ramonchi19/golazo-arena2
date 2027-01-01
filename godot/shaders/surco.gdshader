// v395: tierra abierta por el súper tiro. Es una malla con volumen (fondo, pared y borde levantado), con luz de la normal.
// COLOR = (tiempo en que se abrió / 100, cercanía al centro 0..1, pasto del borde 0..1, fuerza)
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
uniform float ahora = 0.0; uniform float vida = 9.0; uniform float enfria = 2.2;
uniform vec3 tierra : source_color = vec3(0.42, 0.27, 0.15); uniform vec3 pasto : source_color = vec3(0.45, 0.56, 0.22); uniform vec3 sol = vec3(-0.3, 0.9, -0.3); uniform float luz = 1.0;
varying float hora; varying vec4 vc; varying vec3 wp; varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float r2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	vc = COLOR; hora = UV.x; float e = ahora - hora; float sube = clamp(e / 0.11, 0.0, 1.0); float reb = sube + sin(min(e / 0.30, 1.0) * 3.1416) * 0.55;   // brota, se pasa tantito y se asienta
	float baja = smoothstep(vida * 0.72, vida, e);
	VERTEX.y = VERTEX.y * reb * (1.0 - 0.9 * baja) + 0.02; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL;
}
void fragment() {
	float e = ahora - hora; float n = r2(wp.xz * 5.5) * 0.6 + r2(wp.xz * 14.0) * 0.4; float g = r2(wp.xz * 31.0);
	float c = clamp(vc.g + (n - 0.5) * 0.30, 0.0, 1.0);              // 1 = fondo
	vec3 col = tierra * (0.62 + 0.75 * n) * mix(1.0, mix(0.15, 0.36, clamp((e - 1.2) / 1.6, 0.0, 1.0)) + 0.24 * smoothstep(0.50, 0.85, r2(wp.xz * 4.0 + 3.0)), smoothstep(0.35, 0.95, c));
	float ps = smoothstep(0.42, 0.60, vc.b + (n - 0.5) * 0.7); col = mix(col, pasto * (0.55 + 0.5 * g), ps);
	col += tierra * 0.35 * smoothstep(0.80, 0.95, g) * (1.0 - c);       // piedritas claras
	float l = clamp(dot(normalize(wn), normalize(sol)), 0.0, 1.0); col *= (0.46 + 0.86 * l) * luz;
	// al rojo: primero todo el fondo, al enfriarse solo quedan encendidas las grietas
	float k = clamp(1.0 - e / enfria, 0.0, 1.0); float v = abs(r2(wp.xz * 3.1 + 7.0) - 0.5) * 2.0; float gri = smoothstep(0.30, 0.0, v + (1.0 - c) * 0.9);
	float cal = clamp(smoothstep(0.55, 1.0, c) * smoothstep(0.45, 1.0, k) * 1.25 + gri * smoothstep(0.0, 0.55, k), 0.0, 1.0);
	vec3 fu = mix(vec3(0.75, 0.05, 0.01), vec3(1.0, 0.34, 0.04), smoothstep(0.15, 0.6, cal)); fu = mix(fu, vec3(1.0, 0.88, 0.50), smoothstep(0.60, 1.0, cal * (0.10 + 1.05 * k * k)));
	ALBEDO = mix(col, fu * 1.25, smoothstep(0.05, 0.45, cal));
	float fin = smoothstep(vida, vida * 0.74, e); ALPHA = smoothstep(0.0, 0.25, vc.a - (1.0 - fin) * (0.55 + 0.5 * n) ) * clamp(e / 0.03, 0.0, 1.0);
}
