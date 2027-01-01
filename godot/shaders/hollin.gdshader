// v395: pasto requemado alrededor del surco: orilla suave y dispareja (antes eran picos negros como calcomanía). COLOR = (tiempo/100, qué tan adentro 0..1, 0, fuerza)
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float ahora = 0.0; uniform float vida = 9.0; uniform vec3 color : source_color = vec3(0.10, 0.075, 0.04);
varying vec4 vc; varying vec2 wp;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float r2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { vc = COLOR; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float e = ahora - vc.r * 100.0; float n = r2(wp * 1.7) * 0.5 + r2(wp * 5.0) * 0.3 + r2(wp * 17.0) * 0.2; float q = smoothstep(vida, vida * 0.6, e) * vc.a;
	float a = smoothstep(0.34, 0.95, vc.g + (n - 0.5) * 0.75 - (1.0 - q) * 0.7); ALBEDO = color * (0.6 + 0.8 * n); ALPHA = a * 0.72 * clamp(e / 0.05, 0.0, 1.0);
}
