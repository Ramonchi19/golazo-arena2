// v332: tallo de la enredadera: corteza verde con vetas y nudos; crece a lo largo (UV.y) y al secarse se pone café
shader_type spatial;
render_mode cull_disabled;

uniform float crece = 1.0;   // 0..1 hasta dónde ha crecido
uniform float seca = 0.0;    // 0..1 se seca
uniform float rim_k = 0.6;

float h1(float n) { return fract(sin(n * 91.7) * 43758.5); }

void fragment() {
	if (UV.y > crece) discard;
	float veta = sin(UV.x * 6.2831853 * 4.0 + UV.y * 70.0 + sin(UV.y * 23.0) * 2.0) * 0.5 + 0.5;
	float nudo = smoothstep(0.012, 0.0, abs(fract(UV.y * 9.0) - 0.5) - 0.47);
	vec3 verde = mix(vec3(0.20, 0.44, 0.12), vec3(0.38, 0.70, 0.22), veta);
	verde = mix(verde, vec3(0.55, 0.85, 0.32), smoothstep(crece - 0.08, crece, UV.y));   // la punta nueva más clara
	verde *= 1.0 - nudo * 0.45;
	vec3 cafe = mix(vec3(0.25, 0.17, 0.08), vec3(0.42, 0.30, 0.16), veta) * (1.0 - nudo * 0.4);
	ALBEDO = mix(verde, cafe, seca);
	ROUGHNESS = 0.75;
	RIM = rim_k; RIM_TINT = 0.4;
}
