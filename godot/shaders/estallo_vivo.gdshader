// v404: la masa de luz del súper tiro de todos: centro blanco, picos disparejos que cambian a cada rato y orilla del color del equipo. Mira a la cámara
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 halo = vec3(0.15, 0.45, 1.0); uniform vec3 otro = vec3(1.0, 0.85, 0.35); uniform float k = 1.0; uniform float t = 0.0; uniform vec2 rumbo = vec2(0.0, 1.0); uniform float estira = 0.0;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float rp(vec2 p, float w) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, w), b = mod(i.x + 1.0, w); return mix(mix(h(vec2(a, i.y)), h(vec2(b, i.y)), f.x), mix(h(vec2(a, i.y + 1.0)), h(vec2(b, i.y + 1.0)), f.x), f.y); }
void vertex() { vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; float s = length(MODEL_MATRIX[0].xyz); vec3 v = c + vec3(VERTEX.xy * s, 0.0); v *= 1.0 - s * 0.80 / length(v); POSITION = PROJECTION_MATRIX * vec4(v, 1.0); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float at = dot(p, -rumbo); vec2 lat = p + rumbo * at; p = lat * (1.0 + 0.25 * max(at, 0.0)) - rumbo * at * mix(1.0, at > 0.0 ? 0.72 : 1.18, estira);   // la cola se alarga tantito hacia atrás
	float r = length(p); float a = atan(p.y, p.x) / 6.28318 + 0.5; float q = floor(t * 22.0); float m = fract(t * 22.0);
	float pi0 = rp(vec2(a * 15.0, q * 7.3), 15.0) * 0.6 + rp(vec2(a * 37.0, q * 3.1), 37.0) * 0.4; float pi1 = rp(vec2(a * 15.0, (q + 1.0) * 7.3), 15.0) * 0.6 + rp(vec2(a * 37.0, (q + 1.0) * 3.1), 37.0) * 0.4; float pico = mix(pi0, pi1, m);
	float R = 0.30 + 0.60 * pico * pico; float nube = rp(vec2(a * 9.0, r * 5.0 - t * 6.0), 9.0) * 0.6 + rp(vec2(a * 23.0, r * 11.0 - t * 11.0), 23.0) * 0.4;
	float cen = smoothstep(R * 0.95, R * 0.28, r); float ori = smoothstep(R * 1.75, R * 0.55, r) * (0.45 + 0.75 * nube) * smoothstep(1.0, 0.72, r); float sua = pow(clamp(1.0 - r, 0.0, 1.0), 2.6) * 0.55;
	float mez = smoothstep(0.52, 0.72, rp(vec2(a * 6.0 + 2.0, t * 2.5), 6.0)); vec3 c = mix(halo, otro, mez * 0.55); vec3 L = c * (ori * 1.05 + sua) + vec3(1.0) * cen * 1.15; ALBEDO = L * k; ALPHA = clamp(cen * 0.95 + ori * 0.55, 0.0, 1.0) * k;
}
