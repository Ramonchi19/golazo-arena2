// v400: sombra del murciélago sobre el pasto (misma silueta y mismo aleteo que murcielago.gdshader, aplastada hacia donde da el sol). El aleteo dobla el ala en el hombro y en la muñeca (la punta llega tarde, como de verdad) y al subir la recoge.
// UV = pesos del ala (adentro, afuera); COLOR = tinte, alfa 0 = ojos. INSTANCE_CUSTOM: x momento del aleteo, y fuerza (0 planea), z tamaño visible, w azar
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 sol = vec3(-0.3, 0.9, -0.3); uniform vec3 orilla = vec3(1.0, 0.10, 0.16); uniform float luz = 1.0;
uniform vec2 tapa = vec2(32.0, 16.0); varying vec3 wp; varying float f_; varying vec3 tin; varying float ojo; varying float mem; varying float az;
mat2 g(float a) { float s = sin(a), c = cos(a); return mat2(vec2(c, s), vec2(-s, c)); }
void vertex() {
	float ph = INSTANCE_CUSTOM.x; float k = INSTANCE_CUSTOM.y; az = INSTANCE_CUSTOM.w; float s = VERTEX.x < 0.0 ? -1.0 : 1.0; float sube = 0.5 + 0.5 * cos(ph);   // 1 = va subiendo
	vec3 p = VERTEX; vec3 n = NORMAL; p.x *= s; n.x *= s; float a1 = max(UV.x, 0.0); float a2 = UV.y;
	float h1 = 0.10; float h2 = 0.60; float rec = sube * k; float b2 = a2 * (sin(ph - 1.25) * 0.62 * k - 0.35 * rec - 0.06);
	p.z += a2 * rec * 0.22 * (p.x - h2); p.x = mix(p.x, h2 + (p.x - h2) * (1.0 - 0.20 * rec), a2);
	p.xy = mix(p.xy, vec2(h2, 0.07) + g(b2) * (p.xy - vec2(h2, 0.07)), step(0.001, a2)); n.xy = g(b2) * n.xy;
	float b1 = a1 * (sin(ph) * 0.72 * k + 0.12); p.xy = vec2(h1, 0.04) + g(b1) * (p.xy - vec2(h1, 0.04)); n.xy = g(b1) * n.xy;
	if (a1 <= 0.0) { p.xy = VERTEX.xy * vec2(s, 1.0); n = NORMAL; n.x *= s; }
	p.y -= sin(ph - 0.5) * 0.075 * k; p.x *= s; n.x *= s; vec3 w = (MODEL_MATRIX * vec4(p * INSTANCE_CUSTOM.z, 1.0)).xyz; vec3 l = normalize(sol); float al = max(w.y, 0.0); w -= l * (al / max(l.y, 0.35)); w.y = 0.035; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0); wp = w; f_ = 1.0 - smoothstep(1.5, 9.0, al);
	tin = COLOR.rgb; ojo = step(UV.x, -0.5); mem = max(a1, 0.0);
}
void fragment() { if (abs(wp.x) > tapa.x || abs(wp.z) > tapa.y) discard; ALBEDO = vec3(0.03, 0.02, 0.05); ALPHA = 0.30 * f_; }
