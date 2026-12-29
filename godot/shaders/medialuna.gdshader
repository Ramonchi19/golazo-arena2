// v388: medialuna de luz que gira alrededor del golpe, se adelgaza y se rompe en hebras
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float k = 0.0; uniform float semilla = 0.0; uniform float abre = 1.25; uniform vec3 tinte = vec3(1.0, 0.90, 0.50);
float az2(vec2 n) { return fract(sin(dot(n, vec2(12.9898, 78.233)) + semilla) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(az2(i), az2(i + vec2(1, 0)), f.x), mix(az2(i + vec2(0, 1)), az2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float a = atan(p.y, p.x); float t = clamp(abs(a) / abre, 0.0, 1.0);
	float g = 0.32 * pow(cos(t * 1.5707963), 1.25) * (1.0 - 0.86 * k); float fuera = 0.80; float dentro = fuera - g;
	float hebra = ruido(vec2(a * 2.2 + semilla, r * 46.0)); float rompe = smoothstep(k * 1.25 - 0.45, k * 1.25 - 0.20, hebra * 0.8 + 0.2 * (1.0 - t));
	float u = clamp((r - dentro) / max(g, 0.002), 0.0, 1.0);                                     // 0 orilla de adentro, 1 filo de afuera
	float m = smoothstep(0.0, 0.45, u) * mix(0.45 + 0.55 * hebra, 1.0, smoothstep(0.55, 0.95, u)) * (1.0 - smoothstep(fuera - 0.010, fuera + 0.012, r)) * step(t, 0.999) * rompe * step(dentro, r);
	float luz = exp(-abs(r - (fuera - g * 0.5)) * 11.0) * pow(1.0 - t, 1.2) * (1.0 - k) * 0.60;
	ALBEDO = pow(mix(tinte, vec3(1.0, 0.99, 0.95), smoothstep(0.25, 0.80, u)) * m + tinte * luz * (1.0 - m), vec3(1.8)); ALPHA = clamp(m * 0.95 + luz * 0.30, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, k));
}
