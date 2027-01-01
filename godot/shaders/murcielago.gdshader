// v400: murciélago de la Vampira. El aleteo dobla el ala en el hombro y en la muñeca (la punta llega tarde, como de verdad) y al subir la recoge.
// UV = pesos del ala (adentro, afuera); COLOR = tinte, alfa 0 = ojos. INSTANCE_CUSTOM: x momento del aleteo, y fuerza (0 planea), z tamaño visible, w azar
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform vec3 sol = vec3(-0.3, 0.9, -0.3); uniform vec3 orilla = vec3(1.0, 0.10, 0.16); uniform float luz = 1.0;
varying vec3 tin; varying float ojo; varying float mem; varying float az;
mat2 g(float a) { float s = sin(a), c = cos(a); return mat2(vec2(c, s), vec2(-s, c)); }
void vertex() {
	float ph = INSTANCE_CUSTOM.x; float k = INSTANCE_CUSTOM.y; az = INSTANCE_CUSTOM.w; float s = VERTEX.x < 0.0 ? -1.0 : 1.0; float sube = 0.5 + 0.5 * cos(ph);   // 1 = va subiendo
	vec3 p = VERTEX; vec3 n = NORMAL; p.x *= s; n.x *= s; float a1 = max(UV.x, 0.0); float a2 = UV.y;
	float h1 = 0.10; float h2 = 0.60; float rec = sube * k; float b2 = a2 * (sin(ph - 1.25) * 0.62 * k - 0.35 * rec - 0.06);
	p.z += a2 * rec * 0.22 * (p.x - h2); p.x = mix(p.x, h2 + (p.x - h2) * (1.0 - 0.20 * rec), a2);
	p.xy = mix(p.xy, vec2(h2, 0.07) + g(b2) * (p.xy - vec2(h2, 0.07)), step(0.001, a2)); n.xy = g(b2) * n.xy;
	float b1 = a1 * (sin(ph) * 0.72 * k + 0.12); p.xy = vec2(h1, 0.04) + g(b1) * (p.xy - vec2(h1, 0.04)); n.xy = g(b1) * n.xy;
	if (a1 <= 0.0) { p.xy = VERTEX.xy * vec2(s, 1.0); n = NORMAL; n.x *= s; }
	p.y -= sin(ph - 0.5) * 0.075 * k; p.x *= s; n.x *= s; VERTEX = p * INSTANCE_CUSTOM.z; NORMAL = n;
	tin = COLOR.rgb; ojo = step(UV.x, -0.5); mem = max(a1, 0.0);
}
void fragment() {
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n; vec3 l = normalize((VIEW_MATRIX * vec4(sol, 0.0)).xyz); float d = dot(n, l);
	float lam = 0.50 + 1.05 * smoothstep(-0.10, 0.95, d); float tras = mem * smoothstep(0.1, -0.9, d) * 0.55; float rim = pow(1.0 - abs(dot(n, normalize(VIEW))), 3.0);
	vec3 c = tin * (lam + tras) * (0.85 + 0.30 * az) * luz * 1.35 + mix(vec3(0.34, 0.22, 0.52), orilla, mem) * rim * 0.34; ALBEDO = mix(c, vec3(1.6, 0.42, 0.10), ojo);
}
