// v364: material de la caleta armada por código (scripts/costa.gd). COLOR = pintura, COLOR.a = sombra de rincón, UV = metros,
// UV2.x = tipo: 0 pintura, 1 roca con musgo, 2 tablas, 3 tronco, 4 hoja, 5 tela, 6 foco, 7 tierra, 8 cuerda, 9 paja, 10 frente de escalón (capas de Tripo), 11 piso de escalón con pasto. UV2.y = azar
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;
#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi; uniform vec3 sc : source_color; uniform float si;
uniform float luz = 0.6;
uniform vec3 rebote : source_color = vec3(1.0, 0.97, 0.86);
uniform float rebote_k = 0.8;
uniform vec3 acento : source_color = vec3(0.85, 0.87, 0.35);
uniform float acento_k = 0.5;
uniform vec3 musgo : source_color = vec3(0.36, 0.45, 0.22);
uniform vec3 fuego_col : source_color = vec3(1.0, 0.62, 0.26);
uniform vec4 fuegos[36]; uniform int fuegos_n = 0;
uniform vec2 campo = vec2(32.0, 16.0);
uniform sampler2D capas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // capas arena/café del acantilado
uniform sampler2D matas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sol_k = 0.34;
uniform vec3 verde : source_color = vec3(0.42, 0.64, 0.17);
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;   // ruido ya calculado (más ligero en celular)
varying vec3 vN; varying vec3 wp; varying flat float tipo; varying float calor; varying vec3 bano; varying flat float azar;
float h1(float n){ return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p){ return texture(ruido, p / 32.0).r; }
void vertex(){
	tipo = floor(UV2.x + 0.5); vec3 o = MODEL_MATRIX[3].xyz; azar = fract(UV2.y + h2(floor(o.xz * 7.0)));
	if (tipo > 3.5 && tipo < 4.5) { float k = UV.y * UV.y; VERTEX.x += sin(TIME * 1.5 + o.x * 0.7 + o.z + UV2.y * 6.0) * 0.07 * k; VERTEX.y += cos(TIME * 1.2 + o.z * 0.9 + UV2.y * 9.0) * 0.05 * k; }
	if (tipo > 4.5 && tipo < 5.5) { VERTEX.y += sin(TIME * 1.8 + UV.x * 1.3) * 0.05; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vN = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	calor = 0.0; for (int i = 0; i < fuegos_n; i++) { vec3 d = fuegos[i].xyz - wp; float r = length(d); calor += fuegos[i].w * exp(-r * r / 22.0) * (0.45 + 0.55 * max(dot(vN, d / max(r, 0.01)), 0.0)); }
	calor *= 0.92 + 0.08 * sin(TIME * 9.0 + o.x);
	vec2 d2 = max(abs(wp.xz) - campo, 0.0); float dist = length(d2); vec3 ha = normalize(vec3(-sign(wp.x) * d2.x, 3.0 + 0.2 * dist, -sign(wp.z) * d2.y) + vec3(0.0, 0.001, 0.0));
	float cae = exp(-dist / 5.0) + 0.06; float cara = 0.30 + 0.70 * max(dot(vN, normalize(ha - vec3(0.0, 0.25, 0.0))), 0.0);
	float punta = 0.70 + 0.50 * exp(-pow((abs(wp.x) - 24.0) / 13.0, 2.0));     // los reflectores están sobre las porterías
	bano = mix(hg, hs, 0.5 * vN.y + 0.5) * hi * luz + rebote * rebote_k * cae * cara * punta + acento * acento_k * exp(-dist / 1.6) * exp(-max(wp.y, 0.0) / 1.2);
}
void fragment(){
	vec3 c = COLOR.rgb; vec3 n = normalize(vN); vec3 e = vec3(0.0); float ao = COLOR.a;
	if (tipo < 0.5) c *= 0.92 + 0.14 * ns(UV * 1.3);
	else if (tipo < 1.5) {        // roca: manchas grandes, vetas y musgo donde mira hacia arriba
		vec2 q = wp.xz * 0.9 + vec2(wp.y * 0.8, -wp.y * 0.6); float g = ns(q * 1.3); float f = ns(q * 5.0); float v = ns(q * 2.3 + 7.0);
		c *= 0.74 + 0.36 * g + 0.20 * f; c *= 1.0 - 0.28 * smoothstep(0.42, 0.5, v) * (1.0 - smoothstep(0.5, 0.58, v));
		float m = smoothstep(0.35, 0.75, n.y + (g - 0.5) * 0.9 + (f - 0.5) * 0.35 + (azar - 0.5) * 0.5); c = mix(c, musgo * (0.70 + 0.55 * f + 0.25 * g), m * 0.85);
	} else if (tipo < 2.5) {      // tablas: una cada .42 m, con junta oscura y veta
		float id = floor(UV.y / 0.42); float f = abs(fract(UV.y / 0.42) - 0.5) * 2.0; c *= (0.78 + 0.34 * h1(id + floor(UV.x / 3.1 + h1(id)) * 3.0)) * (0.90 + 0.18 * ns(vec2(UV.x * 0.8, UV.y * 14.0))) * (1.0 - 0.55 * smoothstep(0.80, 0.98, f));
	} else if (tipo < 3.5) {      // tronco: veta a lo largo
		c *= 0.74 + 0.30 * ns(vec2(UV.x * 7.0, UV.y * 0.9)) + 0.20 * ns(vec2(UV.x * 17.0, UV.y * 2.2));
	} else if (tipo < 4.5) {      // hoja: nervio claro, punta más clara, cada mata un verde distinto
		c *= (0.62 + 0.62 * UV.y) * (0.80 + 0.40 * azar); c += vec3(0.05, 0.09, 0.03) * (1.0 - smoothstep(0.0, 0.14, abs(UV.x)));
	} else if (tipo > 5.5 && tipo < 6.5) { e += c * 1.8; }
	else if (tipo > 6.5 && tipo < 7.5) { c *= 0.80 + 0.26 * ns(wp.xz * 1.1) + 0.16 * ns(wp.xz * 6.0); }
	else if (tipo > 7.5 && tipo < 8.5) { c *= 0.70 + 0.45 * step(0.5, fract(UV.y * 7.0 + UV.x * 2.0)); }
	else if (tipo > 12.5) {   // pasto de las terrazas
		float f = texture(matas, (wp.xz + vec2(wp.y * 0.7, wp.y * 0.4)) / 3.2).r; c *= verde * (0.72 + 0.56 * f) * (0.90 + 0.20 * ns(wp.xz * 0.45));
	}
	else if (tipo > 9.5 && tipo < 10.5) {   // frente: capas de Tripo y pasto que se escurre desde arriba
		vec3 k = texture(capas, vec2(UV.x / 8.0, clamp(1.0 - UV.y, 0.02, 0.98))).rgb; float h = (1.0 - UV.y) * UV2.y * 10.0;   // metros desde la orilla de arriba
		float g = 0.05 + 0.10 * ns(vec2(UV.x * 2.3, 3.0)) + 0.62 * smoothstep(0.70, 0.86, ns(vec2(UV.x * 1.15, 9.0))) * (0.45 + 0.75 * ns(vec2(UV.x * 5.0, 1.0)));
		float v = 1.0 - smoothstep(g - 0.015, g + 0.015, h); c = mix(k * c * (1.0 - 0.30 * smoothstep(g + 0.10, g, h)), verde * (0.80 + 0.45 * smoothstep(g, g - 0.12, h)), v);
	} else if (tipo > 10.5) {   // piso: orilla de arena y pasto con borde redondeado
		vec3 k = texture(capas, vec2(wp.x / 9.0, 0.14 + 0.10 * ns(wp.xz * 0.7) + 0.50 * smoothstep(0.62, 0.68, ns(wp.xz * 0.33 + 11.0)))).rgb; float o = 0.20 + 0.42 * ns(vec2(UV.x * 0.7, 5.0)) + 0.08 * ns(vec2(UV.x * 4.0, 2.0)); float cl = smoothstep(0.60, 0.65, ns(wp.xz * 0.50 + 3.0) + 0.06 * (ns(wp.xz * 3.0) - 0.5));
		float v = smoothstep(o - 0.02, o + 0.02, UV.y) * (1.0 - cl); float f = texture(matas, wp.xz / 3.2).r;
		c = mix(k * c * (1.0 - 0.22 * smoothstep(o - 0.12, o, UV.y)), verde * (0.62 + 0.66 * f) * (0.88 + 0.24 * ns(wp.xz * 0.8)), v);
	}
	else if (tipo > 8.5) { c *= 0.66 + 0.52 * ns(vec2(UV.x * 11.0, UV.y * 1.4)); }
	e += c * ao * (bano + fuego_col * calor);
	ALBEDO = c * ao; EMISSION = e; ROUGHNESS = 1.0; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
}
void light(){ if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += up_sol(ALBEDO * sc * si * sol_k * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION); }
