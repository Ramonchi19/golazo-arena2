// v400: luz barata para gráficas modestas. Todo se calcula en los vértices y se escribe ya el color de pantalla (materiales "unshaded": Godot no
// agrega sus cuentas de luz por pixel). Da lo mismo que una_pasada: en pantalla = ambiente + up_s(sol).
#include "res://shaders/inc/una_pasada.gdshaderinc"
global uniform vec4 lig_sol;       // hacia el sol (mundo) y 1 = hay sol
uniform sampler2D piso : filter_linear_mipmap, repeat_disable; uniform vec4 piso_caja = vec4(0.0); uniform float piso_k = 0.0;   // foto del piso de afuera
uniform float vis_px = 0.0;   // 1 = la sombra pintada se lee por pixel (piezas de caras grandes con pocos puntos)
varying float l_vis; varying vec3 l_n; varying vec4 l_w; varying vec3 l_amb; varying vec3 l_sol; varying vec4 l_nie;
vec3 lig_s(vec3 w, vec3 n, vec3 sol){ return up_s(sol * max(dot(n, lig_sol.xyz), 0.0)); }
vec4 lig_n(float d){ float a = up_nie(d); return vec4(una_niebla.rgb * a, a); }
// c = color tal como se pondría en ALBEDO (en este modo Godot lo enseña sin convertir), extra = brillo propio
// la neblina entra igual que en una_pasada: sobre el ambiente y, aparte, sobre el sol
vec3 lig_sale(vec3 c, vec3 extra){
	vec3 e = c * l_amb + extra; vec3 d = c * l_sol * (vis_px > 0.5 ? up_fija(l_w.xyz, l_n) : l_vis);
	if (l_nie.a > 0.004) { float k = 1.0 - l_nie.a; e = sqrt(max(e * e * k + l_nie.rgb, vec3(0.0))); d *= sqrt(k); }
	return e + d;
}
vec2 lig_uv(){ return (l_w.xz - piso_caja.xy) * piso_caja.zw; }
bool lig_enfoto(){ vec2 q = lig_uv(); return piso_k > 0.5 && l_w.w > 0.7 && q.x > 0.002 && q.y > 0.002 && q.x < 0.998 && q.y < 0.998; }
vec3 lig_nieb(vec3 o, float dist){ float a = up_nie(dist); if (a < 0.004) return o; vec3 e = o * 0.35; float k = 1.0 - a; return sqrt(e * e * k + una_niebla.rgb * a) + o * 0.65 * sqrt(k); }
