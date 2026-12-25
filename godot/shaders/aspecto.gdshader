shader_type spatial;
// Aspectos de titán: cambia colores por tono (uniforme, pelo, pelaje) y aplica materiales (oro, hielo, lava, sombra, neón, fantasma).
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 base_col : source_color = vec4(1.0);
// cambios: src = (tono centro 0-1, medio ancho, sat mín, val mín) ; dst = color nuevo (sRGB) y w = sat máx (para blancos)
uniform vec4 sw_src[6];
uniform vec4 sw_dst[6];
uniform int nsw = 0;
uniform int modo = 0;          // 0 normal, 1 metal, 2 hielo, 3 lava, 4 sombra, 5 neón, 6 fantasma, 7 giro de tono
uniform vec3 ma = vec3(0.4, 0.25, 0.05);  // metal oscuro / base
uniform vec3 mb = vec3(1.0, 0.85, 0.35);  // metal claro
uniform vec3 brillo = vec3(1.0, 0.5, 0.1); // color de emisión (lava, neón, sombra, fantasma)
uniform float giro = 0.0;      // giro de tono (modo 7)
uniform float sat_mul = 1.0;
varying vec3 wpos;
varying vec3 opos;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y); float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 srgb(vec3 c) { return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	opos = VERTEX;
}

void fragment() {
	vec4 t = texture(tex, UV) * base_col;
	vec3 c = srgb(t.rgb);
	vec3 hsv = rgb2hsv(c);
	// cambios de color por tono
	for (int i = 0; i < nsw; i++) {
		vec4 s = sw_src[i];
		float w;
		if (s.y < 0.0) {   // regla de blancos/claros: sat <= sw_dst.w y val >= s.w
			w = (1.0 - smoothstep(sw_dst[i].w, sw_dst[i].w + 0.08, hsv.y)) * smoothstep(s.w - 0.06, s.w, hsv.z);
		} else {
			float dh = abs(hsv.x - s.x); dh = min(dh, 1.0 - dh);
			w = (1.0 - smoothstep(s.y * 0.6, s.y, dh)) * smoothstep(s.z - 0.08, s.z, hsv.y) * smoothstep(s.w - 0.05, s.w, hsv.z);
		}
		vec3 d = sw_dst[i].rgb;
		vec3 nuevo = d * clamp(hsv.z / 0.78, 0.0, 1.35);
		c = mix(c, nuevo, w);
	}
	hsv = rgb2hsv(c);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 V = normalize(VIEW);
	float fr = pow(1.0 - clamp(dot(NORMAL, V), 0.0, 1.0), 2.5);
	vec3 emi = vec3(0.0);
	float rough = 0.75; float spec = 0.5;
	if (modo == 1) {          // metal (oro, bronce, plata, jade, obsidiana)
		float k = smoothstep(0.08, 0.85, 0.55 * max(c.r, max(c.g, c.b)) + 0.45 * lum);
		c = mix(ma, mb, k);
		emi = lin(mb) * fr * 0.55;
		rough = 0.28; spec = 1.0;
	} else if (modo == 2) {   // hielo / cristal
		c = mix(vec3(0.42, 0.72, 0.98), vec3(0.92, 0.98, 1.0), smoothstep(0.1, 0.9, lum));
		c = mix(c, srgb(t.rgb) * vec3(0.7, 0.9, 1.1), 0.18);
		emi = lin(vec3(0.55, 0.9, 1.0)) * fr * 0.9;
		rough = 0.15; spec = 1.0;
	} else if (modo == 3) {   // lava: roca oscura con grietas que brillan
		float f = abs(n3(wpos * 4.2) - 0.5) + abs(n3(wpos * 9.0) - 0.5) * 0.35;
		float g = 1.0 - smoothstep(0.035, 0.09, f);
		c = mix(vec3(0.08, 0.06, 0.06), vec3(0.28, 0.2, 0.18), lum);
		emi = lin(brillo) * g * 2.2 + lin(brillo) * fr * 0.25;
	} else if (modo == 4) {   // sombra: oscuro con orilla de color
		c = mix(vec3(lum * 0.22), c * 0.25, 0.4) + brillo * 0.05;
		emi = lin(brillo) * fr * 1.4;
	} else if (modo == 5) {   // neón: oscuro con líneas que brillan
		float bandas = abs(fract(wpos.y * 2.2 + n3(wpos * 2.0) * 0.8) - 0.5);
		float l = 1.0 - smoothstep(0.02, 0.05, bandas);
		c = c * 0.22;
		emi = lin(brillo) * (l * 1.8 + fr * 0.9);
	} else if (modo == 6) {   // fantasma
		c = mix(vec3(lum) * brillo, brillo, 0.35) * 0.8;
		emi = lin(brillo) * (0.25 + fr * 1.2);
	} else if (modo == 7) {   // giro de tono (galaxias y pelajes)
		hsv.x = fract(hsv.x + giro); hsv.y = clamp(hsv.y * sat_mul, 0.0, 1.0);
		c = hsv2rgb(hsv);
	}
	ALBEDO = lin(c);
	EMISSION = emi;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
