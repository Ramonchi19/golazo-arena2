// v328: zona de impacto de los poderes (bomba, meteorito, rayo...)
// relleno degradado, aro nítido segmentado con brillo, sombra interior, relleno de cuenta regresiva,
// ondas que se cierran al centro, parpadeo final, chispas en la orilla y un ícono en el centro
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 col = vec3(1.0, 0.3, 0.2);
uniform vec3 col2 = vec3(1.0, 0.85, 0.5);   // tono claro (orilla y frente de la cuenta)
uniform float prog = 0.0;      // 0..1 cuenta regresiva
uniform float tiempo = 0.0;
uniform float aparece = 1.0;   // 0..1 entrada / salida
uniform float segs = 18.0;
uniform float chispas = 0.0;   // 1 = rayo: chispas que corren por la orilla
uniform float calor = 0.0;     // 1 = meteorito: el centro se pone al rojo
uniform sampler2D icono : filter_linear_mipmap, repeat_disable;
uniform float icono_a = 0.0;

float aa(float x, float w) { return clamp(x / max(w, 1e-4) + 0.5, 0.0, 1.0); }
float banda(float d, float c, float g, float w) { return aa(g * 0.5 - abs(d - c), w); }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float w = fwidth(d) * 1.2;
	float ang = atan(p.y, p.x);
	float a01 = ang / 6.2831853 + 0.5;
	float fin = smoothstep(0.65, 1.0, prog);                 // último tramo: todo más intenso
	float parp = 0.75 + 0.25 * sin(tiempo * mix(7.0, 30.0, fin));

	// relleno: casi transparente al centro, más denso hacia la orilla
	float dentro = aa(1.0 - d, w);
	float rell = (0.06 + 0.22 * pow(d, 2.2)) * dentro;
	// cuenta regresiva: el área ya "cubierta" se tiñe más
	float cubierto = aa(prog - d, w) * dentro;
	rell += 0.13 * cubierto;
	// frente de la cuenta (anillo fino claro)
	float frente = banda(d, prog, 0.035, w) * step(0.02, prog) * dentro;
	// ondas que se cierran hacia el centro (más rápido al final)
	float ondas = 0.0;
	for (int i = 0; i < 3; i++) {
		float r = 1.0 - fract(tiempo * mix(0.7, 1.8, fin) + float(i) / 3.0);
		ondas += banda(d, r, 0.02, w) * smoothstep(0.0, 0.35, r) * 0.55;
	}
	ondas *= dentro;
	// sombra interior junto al aro (da sensación de hundido)
	float sombra = smoothstep(0.80, 0.955, d) * dentro * (1.0 - aa(d - 0.955, w));

	// aro segmentado que gira despacio
	float s = fract(a01 * segs + tiempo * 0.12);
	float hueco = aa(0.82 - s, fwidth(a01 * segs) * 1.2) * aa(s - 0.0, 0.01);
	float aro = banda(d, 0.975, 0.05, w) * hueco;
	float aro_fino = banda(d, 0.93, 0.012, w);                 // línea interior continua
	// brillo hacia afuera
	float halo = exp(-max(d - 1.0, 0.0) * 14.0) * step(1.0, d) * 0.55;

	// chispas del rayo corriendo por la orilla
	float ch = 0.0;
	if (chispas > 0.5) {
		for (int i = 0; i < 5; i++) {
			float c = fract(h1(float(i)) + tiempo * (0.35 + 0.15 * h1(float(i) + 7.0)) * (mod(float(i), 2.0) * 2.0 - 1.0));
			float da = abs(fract(a01 - c + 0.5) - 0.5) * 6.2831853;
			float jit = 0.02 * sin(tiempo * 60.0 + float(i) * 3.0 + ang * 40.0);
			ch += exp(-da * 18.0) * banda(d, 0.975 + jit, 0.03, w);
		}
	}

	// ícono al centro
	vec2 iuv = p / 0.32 * 0.5 + 0.5;
	float ic = 0.0;
	if (all(greaterThan(iuv, vec2(0.0))) && all(lessThan(iuv, vec2(1.0)))) ic = texture(icono, iuv).a * icono_a;

	vec3 c = col;
	float alfa = rell;
	c = mix(c, col * 0.25, sombra * 0.6); alfa = max(alfa, sombra * 0.35);
	c = mix(c, col2, clamp(ondas + frente, 0.0, 1.0)); alfa = max(alfa, ondas * 0.9 + frente);
	float a_aro = max(aro * parp, aro_fino * 0.8);
	c = mix(c, mix(col, col2, 0.55), a_aro); alfa = max(alfa, a_aro);
	c = mix(c, col2 * 1.15, clamp(ch, 0.0, 1.0)); alfa = max(alfa, ch);
	c = mix(c, col, halo * (1.0 - a_aro)); alfa = max(alfa, halo * parp);
	// meteorito: el centro se calienta conforme se acerca
	if (calor > 0.0) {
		float hot = calor * prog * prog * (1.0 - smoothstep(0.0, 0.7, d));
		c = mix(c, vec3(1.0, 0.55, 0.15), hot); alfa = max(alfa, hot * 0.6);
	}
	c = mix(c, vec3(1.0), ic); alfa = max(alfa, ic);

	ALBEDO = c;
	ALPHA = clamp(alfa, 0.0, 1.0) * aparece;
}
