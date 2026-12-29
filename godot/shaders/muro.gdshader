// muro de energía de la cancha (v343): malla de luz recta con figuras de doble contorno; cada arena su color y su forma.
// Sin borde grueso arriba, sin parpadeo y sin sombra. UV.x = metros a lo largo, UV.y = 0 abajo .. 1 arriba.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(0.25, 0.7, 1.0);
uniform float alto = 2.6;
uniform float esc = 0.95;      // tamaño de la celda (m)
uniform int forma = 0;         // 0 hexágonos, 1 escamas, 2 rombos, 3 vitral, 4 triángulos, 5 ondas, 6 ladrillos, 7 cuadros, 8 estrellas, 9 hojas de palma
uniform float intens = 1.15; uniform float velo = 1.0;   // velo: qué tanto se ve (v380)
uniform vec4 golpes[6];        // xyz = dónde pegó, w = segundos desde el golpe (negativo = nada)
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// distancia a la orilla de la celda (0 = línea)
float celda(vec2 q) {
	if (forma == 0) {
		vec2 s = vec2(1.0, 1.7320508); vec2 a = mod(q, s) - s * 0.5; vec2 b = mod(q + s * 0.5, s) - s * 0.5;
		vec2 g = abs(dot(a, a) < dot(b, b) ? a : b); return 0.5 - max(g.x, dot(g, s * 0.5));
	}
	if (forma == 1) {   // escamas encimadas: manda la de más abajo
		float f = floor(q.y / 0.5);
		for (int k = 2; k >= 0; k--) {
			float row = f - float(k); float x = q.x + mod(row, 2.0) * 0.5; vec2 r = vec2(fract(x) - 0.5, q.y - row * 0.5);
			float l = length(r); if (l < 0.6) return 0.6 - l;
		}
		return 0.0;
	}
	if (forma == 2) { vec2 r = vec2(q.x + q.y * 0.75, q.x - q.y * 0.75); vec2 f = 0.5 - abs(fract(r) - 0.5); return min(f.x, f.y) * 0.8; }
	if (forma == 3) {
		vec2 n = floor(q); vec2 f = fract(q); vec2 mr = vec2(0.0); float md = 8.0;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)); vec2 r = g + 0.15 + 0.7 * h2(n + g) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; } }
		md = 8.0;
		for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { vec2 g = vec2(float(i), float(j)); vec2 r = g + 0.15 + 0.7 * h2(n + g) - f; if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
		return md;
	}
	if (forma == 4) { q *= 0.9; float a = 0.5 - abs(fract(q.y * 1.1547) - 0.5); float b = 0.5 - abs(fract(q.x + q.y * 0.57735) - 0.5); float c = 0.5 - abs(fract(q.x - q.y * 0.57735) - 0.5); return min(a, min(b, c)); }
	if (forma == 5) { float y = q.y * 1.5 + 0.22 * sin(q.x * 3.14159); return (0.5 - abs(fract(y) - 0.5)) * 0.8; }
	if (forma == 6) { vec2 r = q / vec2(1.5, 0.75); r.x += mod(floor(r.y), 2.0) * 0.5; vec2 id = floor(r); vec2 f = fract(r); vec2 e = vec2(1.5, 0.75); if (h2(id).x > 0.6) { f = fract(f * 2.0); e *= 0.5; } f = 0.5 - abs(f - 0.5); return min(f.x * e.x, f.y * e.y); }
	if (forma == 7) { vec2 f = 0.5 - abs(fract(q * 1.05) - 0.5); return min(f.x, f.y); }
	if (forma == 9) {   // v364: hojas de palma: abanicos de varillas encimados por filas
		float best = 1.0;
		for (int k = 2; k >= 0; k--) {
			float row = floor(q.y / 0.62) - float(k); vec2 r = vec2(fract(q.x * 0.52 + mod(row, 2.0) * 0.5) - 0.5, 0.0); r.x /= 0.52; r.y = (q.y - row * 0.62); r /= 1.35;
			float l = length(r); float an = atan(r.x, r.y); float al = 0.98 - 0.16 * abs(an); if (r.y < -0.02 || l > al || abs(an) > 1.42) continue;
			float s = 0.47; float da = abs(fract(an / s + 0.5) - 0.5) * s; float hoja = abs(da - 0.13 * sin(clamp(l / al, 0.0, 1.0) * 3.14159) - 0.012);   // cada varilla es una hojita angosta
			best = min(best, max(hoja * l, 0.0)); if (l < al * 0.62) return min(best, 1.0);
		}
		return best;
	}
	// estrellas de 5 picos, una por cuadro
	vec2 p = fract(q * 0.85) - 0.5; float an = atan(p.x, p.y); float k = 6.2831853 / 5.0; an = abs(mod(an + k * 0.5, k) - k * 0.5);
	vec2 s = length(p) * vec2(sin(an), cos(an)); vec2 A = vec2(0.0, 0.46); vec2 B = 0.19 * vec2(sin(k * 0.5), cos(k * 0.5));
	vec2 e = B - A; float t = clamp(dot(s - A, e) / dot(e, e), 0.0, 1.0); return length(s - A - e * t);
}
float raya(float d, float g, float w) { return 1.0 - smoothstep(g, g + w, d); }
void fragment() {
	vec2 m = vec2(UV.x, UV.y * alto); vec2 q = m / esc;
	float d = celda(q);
	float w = clamp(0.6 * length(vec2(fwidth(m.x), fwidth(m.y))) / esc, 0.015, 0.14);
	// línea principal y, adentro, la misma figura repetida más fina (doble o triple contorno)
	float lin = raya(d, 0.038, w);
	float d2 = forma == 1 ? 0.19 : (forma == 5 ? 0.16 : (forma == 6 ? 0.13 : (forma == 8 ? 0.13 : 0.18)));
	float fina = raya(abs(d - d2), 0.016, w * 0.8) * 0.85;
	if (forma == 1) fina = max(fina, raya(abs(d - 0.37), 0.012, w * 0.8) * 0.45);
	if (forma == 2 || forma == 7) fina = max(fina, raya(-d + 0.36, 0.0, w) * 0.55);   // figura chica al centro
	if (forma == 9) { lin = raya(d, 0.010, min(w, 0.05) * 0.8); fina = 0.0; }
	float dib = max(lin, fina);
	float onda = 0.5 + 0.5 * sin(m.x * 0.35 - TIME * 0.8);   // brillo lento que recorre el muro
	float g = 0.0;
	for (int i = 0; i < 6; i++) {
		float t = golpes[i].w; if (t < 0.0 || t > 0.9) continue;
		float r = length(wp - golpes[i].xyz); float k = 1.0 - t / 0.9;
		g += exp(-pow((r - t * 7.0) / 0.55, 2.0)) * k + exp(-r * r * 0.7) * k * k;
	}
	g = min(g, 1.2);
	float y = UV.y;
	float sua = pow(1.0 - y, 0.85) * (1.0 - smoothstep(0.8, 1.0, y));   // fuerte abajo y se va perdiendo hasta arriba
	float base = exp(-m.y * 4.2);                                       // luz que nace de la línea
	float a = dib * (0.35 + 0.75 * sua) * (1.0 - smoothstep(0.86, 1.0, y)) + (0.04 + 0.03 * onda) * sua + base * 0.6 + g * (0.35 + 0.5 * dib) * (1.0 - y);
	if (forma == 9) a = dib * (0.16 + 0.62 * sua) * (1.0 - smoothstep(0.62, 1.0, y)) + 0.02 * sua + base * 0.42 + g * (0.35 + 0.5 * dib) * (1.0 - y);
	vec3 viva = col * (1.0 + 0.12 * onda);
	ALBEDO = mix(viva, mix(col, vec3(1.0), 0.45), clamp(base * 0.22 * dib + g * 0.6, 0.0, 0.8)) * intens;
	ALPHA = clamp(a, 0.0, 1.0) * velo;
}
