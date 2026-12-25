shader_type canvas_item;
// fondo de la ficha del titán (estilo.css "página del titán"): cielo vivo, sol detrás del titán y horizonte de colores
vec3 h(int c) { return vec3(float((c >> 16) & 255), float((c >> 8) & 255), float(c & 255)) / 255.0; }
vec3 over(vec3 c, vec3 f, float a) { return mix(c, f, clamp(a, 0.0, 1.0)); }
void fragment() {
	vec2 p = UV * vec2(1600.0, 900.0);
	float g = (p.y + 60.0) / 1020.0;
	vec3 c = g < 0.3 ? mix(h(0x5fe2ff), h(0x9ad7ff), g / 0.3) : g < 0.58 ? mix(h(0x9ad7ff), h(0xffb3e6), (g - 0.3) / 0.28)
		: g < 0.72 ? mix(h(0xffb3e6), h(0xff8fcf), (g - 0.58) / 0.14) : mix(h(0xff8fcf), h(0x8a4bd6), (g - 0.72) / 0.28);
	float r = length(p - vec2(765.6, 552.0));
	vec4 s = r < 151.7 ? mix(vec4(1.0, 0.98, 0.784, 0.95), vec4(1.0, 0.863, 0.588, 0.55), r / 151.7) : mix(vec4(1.0, 0.863, 0.588, 0.55), vec4(1.0, 0.863, 0.588, 0.0), clamp((r - 151.7) / 216.8, 0.0, 1.0));
	c = over(c, s.rgb, s.a);
	if (g > 0.7) c = over(c, vec3(0.275, 0.078, 0.47), 0.55 * (g - 0.7) / 0.3);
	float v = p.y / 900.0;
	if (v > 0.76) {
		vec4 k = v < 0.763 ? vec4(1.0, 1.0, 1.0, 0.25 * (v - 0.76) / 0.003) : v < 0.77 ? mix(vec4(1.0, 1.0, 1.0, 0.25), vec4(0.588, 0.941, 0.784, 0.55), (v - 0.763) / 0.007)
			: v < 0.9 ? mix(vec4(0.588, 0.941, 0.784, 0.55), vec4(0.47, 0.784, 1.0, 0.35), (v - 0.77) / 0.13) : mix(vec4(0.47, 0.784, 1.0, 0.35), vec4(0.314, 0.118, 0.549, 0.6), (v - 0.9) / 0.1);
		c = over(c, k.rgb, k.a);
	}
	COLOR = vec4(c, 1.0);
}
