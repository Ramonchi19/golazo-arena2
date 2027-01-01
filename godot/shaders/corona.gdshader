// v398: cortina de arena que revienta hacia arriba y se desgaja. UV.x vuelta, UV.y 0 piso .. 1 punta
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float k = 0.0; uniform float semilla = 0.0; uniform float alto = 3.0; uniform float r0 = 0.6; uniform float r1 = 2.4; uniform vec3 arena : source_color = vec3(0.87, 0.68, 0.38); uniform vec3 sol = vec3(-0.3, 0.9, -0.3); uniform vec2 empuje = vec2(0.0);
varying vec3 wn; varying float yy;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float rp(vec2 p, float w) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float x0 = mod(i.x, w); float x1 = mod(i.x + 1.0, w); return mix(mix(h(vec2(x0, i.y)), h(vec2(x1, i.y)), f.x), mix(h(vec2(x0, i.y + 1.0)), h(vec2(x1, i.y + 1.0)), f.x), f.y); }
void vertex() {
	float a = UV.x * 6.2832; float y = UV.y; float pic = 0.55 + 0.75 * rp(vec2(UV.x * 9.0, semilla), 9.0); float su = 1.0 - pow(1.0 - min(k * 1.9, 1.0), 2.5); float cae = max(0.0, k - 0.32) / 0.68;
	float H = alto * pic * su * (1.0 - cae * cae * 0.85); float ab = mix(r0, r1, su) + y * y * (0.55 + 0.9 * k) * r1 * 0.55; vec2 d = vec2(cos(a), sin(a));
	VERTEX = vec3(d.x * ab, y * H, d.y * ab); VERTEX.xz += empuje * y * k * 2.2; wn = normalize(vec3(d.x, 0.35, d.y)); yy = y;
}
void fragment() {
	float n = rp(vec2(UV.x * 22.0, UV.y * 1.6 + k * 1.5 + semilla), 22.0) * 0.50 + rp(vec2(UV.x * 60.0, UV.y * 5.0 + k * 3.2), 60.0) * 0.32 + rp(vec2(UV.x * 150.0, UV.y * 26.0 + k * 9.0), 150.0) * 0.18;   // chorros verticales con grano
	float l = clamp(dot(normalize(wn) * (FRONT_FACING ? 1.0 : -1.0), normalize(sol)), 0.0, 1.0); float d = n + 0.34 - yy * (0.42 + 0.35 * k) - k * 0.62; float a = smoothstep(0.16, 0.30, d);
	ALBEDO = arena * (FRONT_FACING ? 0.80 + 0.34 * l : 0.66 + 0.22 * l) * (0.74 + 0.56 * n) ; ALPHA = a * smoothstep(1.0, 0.80, k) * 0.94 * smoothstep(0.02, 0.34, yy + (n - 0.5) * 0.30);
}
