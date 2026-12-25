shader_type canvas_item;
// Caja de la web (estilo.css, acabado "legendario"): .btn / .pan / .cur / insignias, con contorno, cantos y sombras.
uniform vec2 sz = vec2(100.0, 50.0);
uniform float pad = 30.0;
uniform float rad = 16.0;
uniform vec4 rads = vec4(-1.0);  // radios por esquina: arriba-izq, arriba-der, abajo-der, abajo-izq
uniform float bw = 3.0;
uniform float sk = 0.0;          // tan(ángulo) del skewX
uniform int modo = 0;            // 0 btn, 1 pan (3 colores 0/.55/1), 2 plano, 3 radial, 4 degradado c1->c2
uniform vec4 c1 : source_color = vec4(1.0, 0.91, 0.35, 1.0);
uniform vec4 c2 : source_color = vec4(1.0, 0.72, 0.06, 1.0);
uniform vec4 c3 : source_color = vec4(0.81, 0.45, 0.0, 1.0);
uniform vec4 ink : source_color = vec4(0.027, 0.039, 0.122, 1.0);
uniform float drop = 5.0;
uniform vec4 dropc : source_color = vec4(0.027, 0.039, 0.122, 1.0);
uniform vec3 soft = vec3(8.0, 12.0, 0.3);   // sombra difusa: y, desenfoque, alfa
uniform float inset_b = 6.0;     // canto inferior
uniform vec4 ib : source_color = vec4(0.0);  // color del canto (alfa 0 = usa c3)
uniform float inset_t = 2.0;     // brillo superior
uniform float it_a = 0.75;
uniform float ring_w = 1.5;
uniform vec4 ring : source_color = vec4(1.0, 1.0, 1.0, 0.18);
uniform float ov = 0.0;          // brillo de vidrio arriba (alfa) hasta ov_end
uniform float ov_end = 0.35;
uniform vec2 rctr = vec2(0.38, 0.3);  // centro del radial (modo 3)
uniform float rr = 1.0;          // radio relativo del radial

float sdb(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float box(vec2 q) {
	vec2 c = q - sz * 0.5; float r = rad;
	if (rads.x >= 0.0) r = c.x > 0.0 ? (c.y > 0.0 ? rads.z : rads.y) : (c.y > 0.0 ? rads.w : rads.x);
	return sdb(c, sz * 0.5, min(r, min(sz.x, sz.y) * 0.5));
}
vec4 over(vec4 o, vec4 f) { float a = f.a + o.a * (1.0 - f.a); return vec4((f.rgb * f.a + o.rgb * o.a * (1.0 - f.a)) / max(a, 1e-4), a); }

void fragment() {
	vec2 px = UV * (sz + 2.0 * pad) - pad;
	vec2 q = px; q.x -= sk * (px.y - sz.y * 0.5);
	vec4 o = vec4(0.0);
	if (soft.z > 0.0) {
		float ds = box(q - vec2(0.0, soft.x));
		o = vec4(0.0, 0.0, 0.0, soft.z * (1.0 - smoothstep(-soft.y * 0.5, soft.y * 0.5, ds)));
	}
	if (drop > 0.0) {
		float dd = box(q - vec2(0.0, drop));
		o = over(o, vec4(dropc.rgb, dropc.a * clamp(0.5 - dd, 0.0, 1.0)));
	}
	float d = box(q);
	float a = clamp(0.5 - d, 0.0, 1.0);
	o.a *= 1.0 - a;   // en CSS las sombras de afuera no se pintan debajo de la caja
	if (a > 0.0) {
		float y = q.y / sz.y;
		vec4 f;
		if (modo == 0) {
			vec3 top = mix(c1.rgb, vec3(1.0), 0.4);
			f.rgb = y < 0.22 ? mix(top, c1.rgb, y / 0.22) : y < 0.62 ? mix(c1.rgb, c2.rgb, (y - 0.22) / 0.4) : mix(c2.rgb, mix(c2.rgb, c3.rgb, 0.25), (y - 0.62) / 0.38);
			f.a = 1.0;
		} else if (modo == 1) {
			f = vec4(y < 0.55 ? mix(c1.rgb, c2.rgb, y / 0.55) : mix(c2.rgb, c3.rgb, (y - 0.55) / 0.45), 1.0);
		} else if (modo == 3) {
			float r = length((q / sz) - rctr) / rr;
			f = vec4(r < 0.55 ? mix(c1.rgb, c2.rgb, r / 0.55) : mix(c2.rgb, c3.rgb, clamp((r - 0.55) / 0.45, 0.0, 1.0)), 1.0);
		} else if (modo == 4) {
			f = mix(c1, c2, clamp(y, 0.0, 1.0));
		} else if (modo == 5) {
			f = mix(c1, c2, clamp(q.x / sz.x, 0.0, 1.0));
		} else { f = c1; }
		if (ov > 0.0) f.rgb = mix(f.rgb, vec3(1.0), ov * clamp(1.0 - y / ov_end, 0.0, 1.0));
		if (inset_b > 0.0 && box(q + vec2(0.0, inset_b)) > 0.0) { vec4 bc = ib.a > 0.0 ? ib : vec4(c3.rgb, 1.0); f.rgb = mix(f.rgb, bc.rgb, bc.a); f.a = max(f.a, bc.a); }
		if (inset_t > 0.0 && box(q - vec2(0.0, inset_t)) > 0.0 && q.y < sz.y * 0.5) { f.rgb = mix(f.rgb, vec3(1.0), it_a); f.a = max(f.a, it_a); }
		if (ring_w > 0.0 && d > -bw - ring_w) { f.rgb = mix(f.rgb, ring.rgb, ring.a); f.a = max(f.a, ring.a); }
		if (bw > 0.0) { float e = clamp(d + bw + 0.5, 0.0, 1.0); f = mix(f, vec4(ink.rgb, 1.0), e); }
		o = over(o, vec4(f.rgb, f.a * a));
	}
	COLOR = o;
}
