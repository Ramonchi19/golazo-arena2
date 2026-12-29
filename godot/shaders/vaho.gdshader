// v388: humito claro del golpe: bolitas que suben, se abren y se deshacen en jirones. COLOR = (semilla, avance 0..1, tibio, fuerza)
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec4 vc;
void vertex() {
	vc = COLOR; vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; vec3 v = c + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	vec4 p = PROJECTION_MATRIX * vec4(v, 1.0); vec4 q = PROJECTION_MATRIX * vec4(v * (1.0 + 0.35 / length(v)), 1.0); p.z = q.z / q.w * p.w; POSITION = p;
}
float h(vec2 n) { return fract(sin(dot(n, vec2(12.9898, 78.233))) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float s = vc.r * 57.0; float k = vc.g; vec2 q = p + vec2(ruido(p * 1.7 + s) - 0.5, ruido(p * 1.7 - s) - 0.5) * 0.7;
	float n = ruido(q * 2.2 + s + vec2(0.0, -k * 0.9)) * 0.55 + ruido(q * 5.0 - s + vec2(0.0, -k * 1.8)) * 0.30 + ruido(q * 11.0 + s) * 0.15;
	float cuerpo = 1.0 - smoothstep(0.10, 0.95, length(q)); float d = cuerpo * 1.25 + n - 0.62 - k * 0.72; float a = smoothstep(0.0, 0.34, d);
	float vol = clamp(0.62 + 0.45 * (n - 0.45) + 0.24 * q.y, 0.0, 1.0);        // panza en sombra, lomo claro
	vec3 c = mix(vec3(0.60, 0.61, 0.64), vec3(0.95, 0.95, 0.93), vol); c = mix(c, vec3(1.0, 0.92, 0.62), vc.b * 0.65);
	ALBEDO = pow(c, vec3(2.0)); ALPHA = a * vc.a * (1.0 - smoothstep(0.70, 1.0, k));
}
