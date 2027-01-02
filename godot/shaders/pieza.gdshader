// v368: piezas de Tripo de Entrenamiento: su propia textura, con el pasto llevado al tono de la cancha (y matitas arriba) y la tierra menos quemada
shader_type spatial;
render_mode specular_disabled, diffuse_lambert, cull_disabled;
#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 verde : source_color = vec3(0.5, 0.6, 0.25);
uniform float verde_k = 1.0;   // 0 = se queda con su color
uniform float medio = 0.40;     // luminosidad media de su verde
uniform float sat_t = 0.72; uniform float luz_t = 1.0;
uniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi; uniform vec3 sc : source_color; uniform float si;
uniform vec3 tinta : source_color = vec3(1.0);        // v372: baño de color de toda la pieza
uniform float vidrio_k = 0.0;   // vidrios crema de ventanas y faroles, prendidos
uniform float brilla_k = 0.0;   // manchitas de los hongos encendidas
uniform vec4 fg[4]; uniform int fg_n = 0; uniform float calor_r = 9.0; uniform float calor_k = 0.95; uniform vec3 fuego_col = vec3(1.0, 0.45, 0.08);             // fogatas de la pieza (en sus medidas)
uniform vec3 rebote : source_color = vec3(1.0, 0.9, 0.7); uniform float rebote_k = 0.0;   // luz de la cancha que rebota
uniform float ondea = 0.0;   // v380: telas que se mueven con el aire
varying vec3 wp; varying vec3 vN; varying float calor; varying float cancha;
void vertex(){ if (ondea > 0.0) VERTEX += NORMAL * ondea * (.35 + .65 * UV.y) * (.5 + .5 * sin(TIME * 2.3 + (VERTEX.x + VERTEX.z) * 1.9));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vN = normalize(mat3(MODEL_MATRIX) * (NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz))));
	calor = 0.0; for (int i = 0; i < fg_n; i++) { vec3 d = mat3(MODEL_MATRIX) * (fg[i].xyz - VERTEX) + vec3(0.0, 0.8, 0.0); float r = length(d); calor += exp(-r * r / calor_r) * (0.35 + 0.65 * max(dot(vN, d / max(r, 0.01)), 0.0)); }
	vec2 d2 = max(abs(wp.xz) - vec2(32.0, 16.0), 0.0); float di = length(d2); cancha = exp(-di / 7.0) * (0.35 + 0.65 * max(dot(vN, normalize(vec3(-sign(wp.x) * d2.x, 3.5, -sign(wp.z) * d2.y))), 0.0)); }
void fragment(){
	vec3 c = texture(tex, UV).rgb; float l = dot(c, vec3(0.30, 0.59, 0.11)); float g = smoothstep(0.02, 0.10, c.g - c.r) * verde_k;
	vec3 n = normalize(vN); float f = texture(matas, (wp.xz + vec2(wp.y * 0.6, wp.y * 0.35)) / 3.6).r;
	vec3 pasto = verde * clamp(pow(l / medio, 1.25), 0.30, 1.25) * mix(1.0, 0.70 + 0.60 * f, 0.55 + 0.45 * smoothstep(0.3, 0.8, n.y));
	vec3 tierra = mix(vec3(l), c, sat_t) * luz_t;
	float fu = fg_n > 0 ? smoothstep(0.72, 0.95, c.r) * smoothstep(0.16, 0.26, c.g) * (1.0 - smoothstep(0.05, 0.12, c.b)) : 0.0;
	float br = brilla_k > 0.0 ? brilla_k * max(smoothstep(0.50, 0.66, c.g) * (1.0 - smoothstep(0.25, 0.40, c.r)), smoothstep(0.70, 0.86, c.r) * smoothstep(0.55, 0.40, c.g) * smoothstep(0.26, 0.14, c.b)) : 0.0; vec3 cb = c; if (vidrio_k > 0.0) br = vidrio_k * smoothstep(0.86, 0.97, c.r) * smoothstep(0.72, 0.84, c.g) * smoothstep(0.24, 0.36, c.b) * smoothstep(0.86, 0.70, c.b);
	c = mix(tierra, pasto, g) * tinta; ALBEDO = c * (1.0 - fu);
	EMISSION = c * (mix(hg, hs, 0.5 * n.y + 0.5) * hi + rebote * rebote_k * cancha + vec3(1.0, 0.50, 0.20) * calor * calor_k * (0.94 + 0.06 * sin(TIME * 8.0 + wp.x * 0.5))) + fu * fuego_col * 1.3 + cb * br * (0.88 + 0.12 * sin(TIME * 1.6 + wp.x)); ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
}
void light(){ if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += up_sol(ALBEDO * sc * si * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION); }
