// v400: el pasto ya fotografiado (scripts/foto_piso.gd): una sola lectura en vez de veinte. Lo que cambia con la cámara se agrega aquí.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform sampler2D foto : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 caja;            // x0, z0, 1/ancho, 1/largo
uniform vec3 brillo_col : source_color = vec3(0.86, 0.84, 0.42); uniform float brillo_k = 0.34; uniform float poda_k = 0.045; uniform float poda_m = 8.0;
uniform float cerca_k = 1.0; uniform float lejos_k = 1.0; uniform float total = 0.8; uniform float amb_f = 0.4;   // total = luz sobre el pasto, para recuperar su color
uniform float orilla_l = 0.0;   // con línea de afuera, el pasto termina ahí (lo demás es agua o piso)
float sd_cancha(vec2 q){ vec2 b = vec2(32.0, 16.0) - vec2(7.0); vec2 d = abs(q) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 7.0; }
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	if (orilla_l > 0.0 && sd_cancha(wp.xz) > 0.05) discard;
	vec3 c = texture(foto, (wp.xz - caja.xy) * caja.zw).rgb; vec3 v = CAMERA_POSITION_WORLD - wp; float d = length(v); float graz = 1.0 - clamp(v.y / d, 0.0, 1.0);
	float st = mod(floor((wp.x + 64.0) / poda_m), 2.0) * 2.0 - 1.0; float k = mix(cerca_k, lejos_k, smoothstep(28.0, 72.0, d)) / cerca_k * (1.0 + poda_k * st * 2.0 * graz);
	vec3 o = c * k + brillo_col * (brillo_k * smoothstep(0.02, 0.5, graz) * (1.0 + 2.4 * st * poda_k) * k * total) * c;
	float a = up_nie(d); vec3 e = o * amb_f; float q = 1.0 - a; ALBEDO = a > 0.004 ? sqrt(e * e * q + una_niebla.rgb * a) + (o - e) * sqrt(q) : o;
}
