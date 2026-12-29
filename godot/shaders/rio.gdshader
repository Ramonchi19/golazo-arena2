// v364: agua de la caleta de noche: azul profundo con vetas de corriente, espuma en la orilla y reflejos de los faroles
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 hondo : source_color = vec3(0.010, 0.075, 0.27);
uniform vec3 medio : source_color = vec3(0.06, 0.22, 0.55);
uniform vec3 veta : source_color = vec3(0.36, 0.60, 0.95);
uniform vec4 fuegos[16]; uniform int fuegos_n = 0;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;   // ruido ya calculado (más ligero en celular)
varying vec3 wp; varying float calor;
float h2(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p){ return texture(ruido, p / 32.0).r; }
float sd(vec2 q){ vec2 d = abs(q) - vec2(25.0, 9.0); return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 7.0; }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; calor = 0.0; for (int i = 0; i < fuegos_n; i++) { vec2 d = wp.xz - fuegos[i].xz; calor += fuegos[i].w * exp(-dot(d, d) / 7.0); } }
void fragment(){
	vec2 p = wp.xz; float s = sd(p); float a = atan(p.y * 1.7, p.x) * 17.0;
	vec2 q = vec2(a * 0.32 - TIME * 0.30, s * 0.95); q += vec2(ns(p * 0.35 + TIME * 0.15), ns(p * 0.4 - TIME * 0.12)) * 1.5;
	float n = ns(q); float r = 1.0 - abs(ns(q * vec2(1.6, 2.1) + 5.0) * 2.0 - 1.0);
	vec3 c = mix(hondo, medio, smoothstep(0.30, 0.85, n)); c = mix(c, veta, smoothstep(0.90, 0.99, r) * 0.50 * smoothstep(0.35, 0.7, n));
	float orilla = smoothstep(2.9, 1.9, s + (ns(p * 1.4 + TIME * 0.3) - 0.5) * 0.9); c = mix(c, vec3(0.66, 0.76, 0.98), orilla * 0.42);
	c += vec3(1.0, 0.55, 0.2) * calor * smoothstep(0.45, 0.9, n) * 0.38;
	c *= 1.0 - 0.45 * smoothstep(8.0, 26.0, s);
	ALBEDO = c;
}
