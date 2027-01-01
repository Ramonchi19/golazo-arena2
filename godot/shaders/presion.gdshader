// v395: aire apretado. modo 0 = aro que se abre al romper el aire; 1 = casco delante del balón; 2 = onda que peina el pasto
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float modo = 0.0; uniform float k = 0.0; uniform float semilla = 0.0; uniform vec3 tinte = vec3(1.0, 0.95, 0.84);
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float rn(float x, float w) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(mod(i, w) + semilla), h(mod(i + 1.0, w) + semilla), f); }
void fragment() {
	float a; 
	if (modo > 0.5 && modo < 1.5) { float f = 1.0 - abs(dot(NORMAL, VIEW)); a = pow(f, 2.2) * smoothstep(1.0, 0.35, UV.y) * 0.95 * k; }
	else {   // trazos sueltos que se estiran hacia afuera y se adelgazan (no un aro cerrado: parecía burbuja)
		vec2 p = (UV - 0.5) * 2.0; float r = length(p); float an = atan(p.y, p.x) / 6.28318 + 0.5; a = 0.0;
		for (int q = 0; q < 2; q++) {
			float N = q == 0 ? 47.0 : 83.0; float c = an * N + float(q) * 0.37; float id = mod(floor(c), N) + float(q) * 50.0 + semilla; float u = (fract(c) - 0.5) * 2.0;
			float r1 = 0.97 - h(id + 3.0) * 0.30; float l = (0.14 + 0.44 * h(id + 9.0)) * (1.0 - k * 0.62); float y = (r1 - r) / l; float an2 = (0.30 + 0.45 * h(id)) * (1.0 - k * 0.7) * smoothstep(0.0, 0.25, y) * smoothstep(1.0, 0.1, y);
			a = max(a, smoothstep(an2, 0.0, abs(u)) * step(0.001, an2) * step(0.52, h(id + 17.0)) * (0.35 + 0.65 * h(id + 23.0)) * step(0.0, y) * step(y, 1.0));
		}
		a *= pow(1.0 - k, 0.8) * (modo > 1.5 ? 0.70 : 0.85);
	}
	ALBEDO = tinte * a; ALPHA = a * 0.55;
}
