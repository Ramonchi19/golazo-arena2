// v332: charco de lodo espeso: orilla irregular con borde mojado, superficie que fluye lento con reflejos,
// y al final se seca (se aclara y se agrieta) antes de desaparecer
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float tiempo = 0.0;
uniform float semilla = 0.0;
uniform float aparece = 1.0;   // 0..1 crece al salir
uniform float seco = 0.0;      // 0..1 se seca
uniform float alfa = 1.0;
uniform vec3 luz = vec3(-0.4, 0.8, 0.45);

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + semilla) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), u.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vn(p) * a; p *= 2.03; a *= 0.5; } return s; }
float grietas(vec2 p) {   // bordes de celdas (voronoi) = grietas del lodo seco
	vec2 i = floor(p), f = fract(p); float d1 = 8.0, d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 o = vec2(h2(i + g), h2(i + g + 7.3));
		float d = length(g + o - f); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	return 1.0 - smoothstep(0.0, 0.06, d2 - d1);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float ang = atan(p.y, p.x);
	// orilla irregular (manchón, no círculo)
	float orilla = 0.80 + 0.07 * sin(ang * 3.0 + semilla) + 0.05 * sin(ang * 5.0 + semilla * 2.1) + 0.04 * sin(ang * 9.0 + semilla * 3.7);
	orilla += (fbm(vec2(ang * 2.0, semilla)) - 0.5) * 0.1;
	orilla *= aparece;
	float d = length(p);
	float w = fwidth(d) * 1.5;
	float dentro = smoothstep(orilla + w, orilla - w, d);
	float mojado = smoothstep(orilla + 0.13, orilla, d) * (1.0 - dentro);   // borde mojado oscuro sobre el pasto

	// superficie: dos capas de ruido que fluyen en sentidos opuestos, espeso
	vec2 q = p * 2.0;
	float n1 = fbm(q + vec2(tiempo * 0.10, tiempo * 0.04));
	float n2 = fbm(q * 1.7 - vec2(tiempo * 0.07, -tiempo * 0.09) + 3.1);
	float n = n1 * 0.6 + n2 * 0.4;
	// normal falsa a partir del ruido para los reflejos
	float e = 0.02;
	float nx = fbm(q + vec2(e, 0) + vec2(tiempo * 0.10, tiempo * 0.04)) - n1;
	float nz = fbm(q + vec2(0, e) + vec2(tiempo * 0.10, tiempo * 0.04)) - n1;
	vec3 N = normalize(vec3(-nx * 9.0, 1.0, -nz * 9.0));
	float spec = pow(max(dot(reflect(-normalize(luz), N), vec3(0.0, 1.0, 0.0)), 0.0), 14.0);
	vec3 col = mix(vec3(0.17, 0.10, 0.05), vec3(0.36, 0.22, 0.11), n);
	col *= 0.85 + 0.25 * smoothstep(orilla, orilla - 0.25, d);           // más claro al centro, oscuro hacia la orilla
	col += vec3(1.0, 0.86, 0.66) * smoothstep(0.15, 0.9, spec) * 0.35 * (1.0 - seco);           // brillo de lodo mojado

	// se seca: más claro, mate y con grietas
	float gr = grietas(p * 5.0 + semilla);
	vec3 col_seco = mix(vec3(0.45, 0.33, 0.21), vec3(0.52, 0.40, 0.27), n) * (1.0 - gr * 0.55);
	col = mix(col, col_seco, seco);

	vec3 c = col; float a = dentro;
	c = mix(c, vec3(0.12, 0.09, 0.05), mojado * (1.0 - dentro)); a = max(a, mojado * 0.55 * (1.0 - seco));
	ALBEDO = c;
	ALPHA = a * alfa;
}
