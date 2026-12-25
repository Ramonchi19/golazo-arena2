// mar de la playa: turquesa cerca de la isla, azul profundo lejos, olitas y destellos que se mueven despacio
shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
uniform vec3 cerca : source_color = vec3(0.25, 0.82, 0.86);
uniform vec3 lejos : source_color = vec3(0.07, 0.36, 0.7);
uniform vec3 espuma : source_color = vec3(0.92, 0.97, 1.0);
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(wp.xz);
	float k = smoothstep(70.0, 260.0, r);
	vec2 q = wp.xz * 0.08;
	float n = ns(q + vec2(TIME * 0.12, TIME * 0.07)) * 0.6 + ns(q * 2.3 - vec2(TIME * 0.09, 0.0)) * 0.4;
	vec3 c = mix(cerca, lejos, k) * (0.9 + 0.2 * n);
	float costa = (1.0 - smoothstep(58.0, 80.0, r)) * smoothstep(0.55, 0.75, ns(wp.xz * 0.25 + TIME * 0.2));
	c = mix(c, espuma, costa * 0.6);
	ALBEDO = c;
	ROUGHNESS = 0.18 + 0.2 * n;
	METALLIC = 0.0;
	NORMAL_MAP = vec3(0.5 + 0.12 * (n - 0.5), 0.5 + 0.12 * (ns(q * 3.1 + TIME * 0.15) - 0.5), 1.0);
}
