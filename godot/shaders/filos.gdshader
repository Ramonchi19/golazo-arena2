// v388: golpe de luz. Filos sueltos, delgados y curvos que salen del contacto y se separan del centro: sin contorno ni relleno plano.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float k = 0.0;            // 0 nace, 1 ya no hay
uniform float semilla = 0.0;
uniform float cuantos = 13.0;
uniform vec2 hacia = vec2(0.0);   // hacia dónde se van los filos largos (en pantalla)
uniform vec3 tinte = vec3(1.0, 0.86, 0.42);
uniform float adelanto = 1.2;
void vertex() {
	vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; vec3 v = c + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	vec4 p = PROJECTION_MATRIX * vec4(v, 1.0); vec4 q = PROJECTION_MATRIX * vec4(v * (1.0 - adelanto / length(v)), 1.0); p.z = q.z / q.w * p.w; POSITION = p;
}
float az(float n) { return fract(sin(n * 12.9898 + semilla * 3.71) * 43758.5453); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float nuc = 0.0; float luz = 0.0;
	for (int i = 0; i < 16; i++) {
		if (float(i) >= cuantos) break;
		float n = float(i) + 1.0; float a = (n + (az(n) - 0.5) * 1.1) / cuantos * 6.2831853; vec2 d = vec2(cos(a), sin(a));
		float fav = 0.5 + 0.5 * dot(d, hacia); float L = mix(0.30, 1.0, pow(az(n + 20.0), 1.6)) * mix(1.0, 0.35 + fav, min(length(hacia), 1.0));
		float kk = clamp(k * mix(1.0, 1.7, az(n + 60.0)), 0.0, 1.0); float s0 = L * (0.10 + 0.80 * pow(kk, 0.55)); float s1 = L * (0.42 + 0.58 * (1.0 - pow(1.0 - kk, 4.0)));
		float y = dot(p, d); float x = dot(p, vec2(-d.y, d.x)); float u = (y - s0) / max(s1 - s0, 0.004); if (u < 0.0 || u > 1.0) continue;
		x -= (az(n + 80.0) - 0.5) * 0.55 * L * u * u;                                   // cada filo se dobla para su lado
		float w = mix(0.022, 0.085, az(n + 100.0)) * smoothstep(0.0, 0.22, u) * pow(1.0 - u, 0.9) * (1.0 - kk * 0.75); float q = abs(x) / max(w, 0.0008);
		float viva = 1.0 - smoothstep(0.72, 1.0, kk);
		nuc = max(nuc, (1.0 - smoothstep(0.30, 1.0, q)) * viva); luz = max(luz, exp(-q * 0.62) * viva * 0.55);
	}
	float r = length(p); float cen = exp(-r * r * 26.0) * pow(max(1.0 - k * 2.6, 0.0), 1.5);     // fogonazo chiquito en el punto del contacto
	float halo = pow(max(1.0 - r, 0.0), 3.0) * pow(1.0 - k, 2.0) * 0.34;
	vec3 c = vec3(1.0, 0.985, 0.93) * max(nuc, cen) + tinte * (luz * (1.0 - nuc) * 0.9 + halo);
	ALBEDO = pow(c, vec3(1.8)); ALPHA = clamp(max(nuc, cen) * 0.95 + luz * 0.42, 0.0, 1.0);
}
