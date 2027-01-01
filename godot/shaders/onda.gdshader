// v405: onda expansiva. Aro grueso y disparejo: filo blanco, brillo que se queda atrás hacia adentro y se deshilacha. INSTANCE_CUSTOM: x edad 0..1, y semilla, z fuerza, w tipo (0 aro en el aire, 1 sobre el pasto)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tono = vec3(1.0, 0.66, 0.22); uniform vec3 otro = vec3(0.6, 0.95, 1.0); uniform vec2 tapa = vec2(32.0, 16.0); varying vec4 cu; varying vec3 wp;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float rp(vec2 p, float w) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, w), b = mod(i.x + 1.0, w); return mix(mix(h(vec2(a, i.y)), h(vec2(b, i.y)), f.x), mix(h(vec2(a, i.y + 1.0)), h(vec2(b, i.y + 1.0)), f.x), f.y); }
void vertex() { cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (cu.z <= 0.0 || (cu.w > 0.5 && (abs(wp.x) > tapa.x || abs(wp.z) > tapa.y))) discard;
	vec2 p = UV * 2.0 - 1.0; float r = length(p); if (r > 1.0) discard; float a = atan(p.y, p.x) / 6.28318 + 0.5; float e = cu.x; float s = cu.y * 61.0;
	float gr = 0.55 + 1.0 * rp(vec2(a * 5.0, s), 5.0); float on = (rp(vec2(a * 13.0, s + e * 3.0), 13.0) - 0.5) * 0.07; float d = r - (0.80 + on);   // d<0 adentro
	float filo = smoothstep(0.125 * gr * (1.20 - e), 0.0, abs(d)); float atras = d < 0.0 ? exp(d * mix(4.2, 8.5, e) / gr) : pow(smoothstep(0.20, 0.0, d), 1.6);
	float hebra = 0.35 + 0.95 * rp(vec2(a * 46.0, r * 2.2 - e * 2.0 + s), 46.0) * (0.6 + 0.6 * rp(vec2(a * 17.0 + 3.0, s), 17.0)); float rompe = smoothstep(e * 1.15 - 0.30, e * 1.15 + 0.12, rp(vec2(a * 11.0, s * 2.0), 11.0) * 0.75 + rp(vec2(a * 29.0, s), 29.0) * 0.35);
	// el aro del aire se apaga al llegar al pasto, sin corte recto
	float vivo = (1.0 - e * e) * rompe * cu.z * (cu.w > 0.5 ? 1.0 : smoothstep(0.02, 1.1, wp.y)); vec2 cq = vec2(a * 90.0, r * 9.0 - e * 1.5 + s); vec2 ci = floor(cq); float az = h(ci + 7.0); vec2 cf = fract(cq) - vec2(0.3 + 0.4 * h(ci + 1.7), 0.3 + 0.4 * h(ci + 4.1));   // chispas: rayitas finas que salen hacia afuera, nunca cuadros
	float ch = step(0.80, az) * smoothstep(1.0, 0.0, length(cf * vec2(5.5, 3.4))) * smoothstep(0.35, 0.05, abs(d)) * (1.0 - e);
	float l = atras * hebra * 1.15; vec3 c = mix(tono, otro, smoothstep(0.55, 0.85, rp(vec2(a * 4.0, s + 9.0), 4.0)) * 0.45); vec3 L = c * (l + ch * 2.2) + vec3(1.0) * filo * (1.15 - 0.45 * e); ALBEDO = L * vivo; ALPHA = clamp(filo * 0.95 + l * 0.60 + ch * 0.5, 0.0, 1.0) * vivo * (cu.w > 0.5 ? 0.85 : 1.0);
}
