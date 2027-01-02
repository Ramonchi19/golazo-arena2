// v363: material del estadio armado por código (scripts/club.gd). COLOR = pintura, COLOR.a = sombra de rincón, UV = metros (a lo largo, a lo alto),
// UV2.x = tipo: 0 pintura, 1 concreto, 2 butacas, 3 ventanal de palco, 4 toldo a rayas, 5 letrero luminoso, 6 foco, 7 piso, 8 banderín
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;
#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform sampler2D letrero : filter_linear_mipmap, repeat_enable;
uniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi; uniform vec3 sc : source_color; uniform float si;
uniform float luz = 0.5;                                      // ambiente en las gradas (penumbra)
uniform vec3 rebote : source_color = vec3(1.0, 0.95, 0.82);   // luz de los reflectores que rebota de la cancha
uniform float rebote_k = 0.9;
uniform vec3 acento : source_color = vec3(0.2, 0.6, 1.0);     // color de la valla
uniform float acento_k = 0.5;
uniform vec3 calido : source_color = vec3(1.0, 0.72, 0.38);   // luz de los palcos
uniform vec2 campo = vec2(32.0, 16.0);
varying vec3 vN; varying vec3 wp; varying flat float tipo;
float h1(float n){ return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex(){
	tipo = floor(UV2.x + 0.5);
	if (tipo > 7.5) { float k = UV.x; VERTEX.z += sin(TIME * 4.0 + UV2.y * 9.0 - k * 5.0) * 0.22 * k; VERTEX.x += cos(TIME * 3.1 + UV2.y * 5.0 - k * 4.0) * 0.12 * k; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vN = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment(){
	vec3 c = COLOR.rgb; vec3 n = normalize(vN); vec3 e = vec3(0.0); float ao = COLOR.a; float fw = length(fwidth(UV));
	float lejos = 1.0 - smoothstep(0.02, 0.25, fw);
	if (tipo < 0.5) c *= 0.94 + 0.10 * ns(UV * 1.3);
	else if (tipo < 1.5) {        // paneles de concreto con juntas y manchas
		vec2 q = vec2(UV.x / 2.4, UV.y / 1.6); vec2 f = abs(fract(q) - 0.5); float j = max(smoothstep(0.485, 0.497, f.x), smoothstep(0.478, 0.495, f.y));
		c *= (0.86 + 0.16 * h2(floor(q)) + 0.12 * (ns(UV * 2.1) - 0.5)) * (1.0 - 0.45 * j * lejos);
	} else if (tipo < 2.5) {      // butacas: cada 0.56 m, respaldo con canto claro
		float f = abs(fract(UV.x / 0.56) - 0.5) * 2.0; float g = smoothstep(0.80, 0.92, f);
		c *= mix(1.0 + 0.25 * smoothstep(0.55, 1.0, UV.y), 0.30, g * lejos); c *= 0.92 + 0.16 * h1(floor(UV.x / 0.56) + floor(UV2.y * 13.0));
	} else if (tipo < 3.5) {      // palcos: ventanales encendidos con gente en silueta
		vec2 q = vec2(UV.x / 2.2, UV.y); vec2 f = vec2(fract(q.x), q.y); float m = max(smoothstep(0.445, 0.46, abs(f.x - 0.5)), 1.0 - smoothstep(0.05, 0.09, min(f.y, 1.0 - f.y)));
		float r = h1(floor(q.x) + 3.0); vec3 w = calido * (0.55 + 0.75 * r) * (0.75 + 0.5 * f.y);
		float sx = fract(q.x * 3.0) - 0.5; float a = step(0.35, h1(floor(q.x * 3.0) * 1.7)); float sil = a * smoothstep(0.02, -0.02, max(abs(sx) - 0.24, f.y - 0.42)) + a * smoothstep(0.02, -0.02, length(vec2(sx, (f.y - 0.52) * 1.2)) - 0.15);
		w *= 1.0 - 0.75 * clamp(sil, 0.0, 1.0); c = mix(vec3(0.02), c * 0.5, m); e += w * (1.0 - m);
	} else if (tipo < 4.5) {      // toldo
		float s = step(0.5, fract(UV.x / 1.5)); c = mix(c, vec3(0.93, 0.89, 0.80), s); c *= 0.95 + 0.06 * ns(UV * 1.7);
	} else if (tipo < 5.5) {      // letrero luminoso que corre
		float t = texture(letrero, vec2(UV.x / 13.0 - TIME * 0.035, 1.0 - UV.y)).r; vec2 px = abs(fract(vec2(UV.x * 9.0, UV.y * 9.0)) - 0.5);
		float gr = 1.0 - 0.35 * smoothstep(0.38, 0.5, max(px.x, px.y)) * lejos; e += mix(c * 0.42, vec3(1.0, 0.97, 0.90) * 1.25, t) * gr; c = vec3(0.02);
	} else if (tipo < 6.5) { e += c * 1.9; }
	else if (tipo < 7.5) {        // piso de losetas
		vec2 q = UV / 0.9; vec2 f = abs(fract(q) - 0.5); c *= (0.84 + 0.22 * h2(floor(q))) * (1.0 - 0.30 * smoothstep(0.46, 0.49, max(f.x, f.y)) * lejos);
	}
	vec2 d2 = max(abs(wp.xz) - campo, 0.0); float dist = length(d2); vec3 ha = normalize(vec3(-sign(wp.x) * d2.x, 3.0 + 0.2 * dist, -sign(wp.z) * d2.y) + vec3(0.0, 0.001, 0.0));
	float cae = exp(-dist / 7.5) + 0.10; float cara = 0.35 + 0.65 * max(dot(n, normalize(ha - vec3(0.0, 0.35, 0.0))), 0.0);
	vec3 amb = mix(hg, hs, 0.5 * n.y + 0.5) * hi * luz;
	e += c * ao * (amb + rebote * rebote_k * cae * cara + acento * acento_k * exp(-dist / 2.6) * exp(-max(wp.y, 0.0) / 1.6));
	ALBEDO = c * ao; EMISSION = e; ROUGHNESS = 1.0; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
}
void light(){ if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += up_sol(ALBEDO * sc * si * 0.42 * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION); }
