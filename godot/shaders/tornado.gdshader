// cuerpo del tornado (v347): embudo sólido que se tuerce y se dobla, oscuro por dentro y con la orilla encendida y rasgada.
// UV.x = ángulo, UV.y = altura 0..1. capa 0 = cuerpo, 1 = jirones de luz por fuera.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_prepass_alpha, shadows_disabled, fog_disabled;
uniform sampler2D viento : filter_linear_mipmap, repeat_enable;
uniform float capa = 0.0;
uniform float t = 0.0;
uniform float alto = 13.0;
uniform float ancho = 1.0;
uniform float levanta = 0.0;
uniform float dobla = 1.0;
uniform float pulso = 0.0;
uniform float vida = 1.0;
uniform vec2 cola = vec2(0.0);
uniform vec3 osc = vec3(0.004, 0.050, 0.085);
uniform vec3 medio = vec3(0.010, 0.230, 0.300);
uniform vec3 viva = vec3(0.10, 0.95, 1.0);
varying float f; varying vec3 nw; varying vec3 pw;
vec3 eje(float h) {
	return vec3((sin(t * 2.3 + h * 3.2) * 1.0 * h + sin(t * 1.3 + h * 6.0) * 0.30) * dobla + cola.x * h + 3.6 * h * h, 0.0, (cos(t * 1.9 + h * 2.7) * 1.1 * h) * dobla + cola.y * h);
}
void vertex() {
	f = UV.y; float a = UV.x * 6.2831853;
	float r = (0.50 + 3.0 * pow(f, 1.45)) * (capa > 0.5 ? 1.16 + 0.10 * f : 1.0);
	float jir = textureLod(viento, vec2(UV.x * 2.0 - t * 1.6, f * 1.6 - t * 0.35), 0.0).b - 0.5;      // orilla dentada que corre
	float ond = sin(a * 3.0 - t * 11.0 + f * 9.0) * 0.07 + sin(a * 2.0 - t * 7.0 - f * 5.0) * 0.06;
	r *= ancho * (1.0 + ond + jir * (capa > 0.5 ? 0.55 : 0.30));
	vec3 rad = vec3(cos(a), 0.0, sin(a));
	VERTEX = eje(f) + rad * r + vec3(0.0, f * alto + levanta + jir * 0.6 * f, 0.0);
	NORMAL = normalize(rad + vec3(0.0, -4.35 * pow(max(f, 0.001), 0.45) / alto, 0.0));
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - t * (capa > 0.5 ? 2.1 : 1.5) + UV.y * 1.3, UV.y * 1.7 - t * 0.30);
	float s = texture(viento, q).r; float s2 = texture(viento, q * vec2(1.0, 1.7) + vec2(0.37 - t * 0.6, 0.2)).b; float n = texture(viento, vec2(UV.x * 1.0 - t * 0.7, UV.y * 1.2 - t * 0.2)).g;
	float cara = abs(dot(normalize(NORMAL), normalize(VIEW))); float rim = 1.0 - cara;
	float arriba = 1.0 - smoothstep(0.62, 0.98, f + (n - 0.5) * 0.45); float pie = smoothstep(0.0, 0.05, f);
	if (capa < 0.5) {
		vec3 c = mix(osc, medio, smoothstep(0.25, 0.95, s) * (0.65 + 0.5 * f));
		c += viva * smoothstep(0.80, 1.0, s2) * smoothstep(0.45, 0.75, n) * 0.40 * (0.5 + pulso);                                    // vetas de luz
		float o = smoothstep(0.60, 0.90, rim + (s - 0.5) * 0.36);                             // orilla encendida
		c = mix(c, viva * 1.15, o); c = mix(c, vec3(0.85, 1.0, 1.0), smoothstep(0.86, 1.05, rim + (s2 - 0.5) * 0.3));
		if (!FRONT_FACING) c = mix(osc * 0.8, medio, s * 0.7);
		c += viva * pulso * 0.22;
		ALBEDO = c; ALPHA = clamp(arriba * pie * 1.25 * smoothstep(0.0, 0.25, vida + (n - 0.5) * 0.4) * (0.80 + 0.35 * s), 0.0, 0.97);
	} else {
		float j = smoothstep(0.80, 1.02, s2 * 0.62 + rim * 0.62 + (n - 0.5) * 0.30);
		ALBEDO = mix(viva * 1.1, vec3(0.9, 1.0, 1.0), smoothstep(0.80, 1.0, s2)); ALPHA = j * (1.0 - smoothstep(0.72, 1.0, f)) * pie * 0.85 * clamp(vida * 1.5, 0.0, 1.0);
	}
}
