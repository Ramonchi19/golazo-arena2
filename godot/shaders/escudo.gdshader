// escudo de la portería (v334): pared curva de hexágonos de energía. UV.x = metros a lo ancho, UV.y = 0 abajo .. 1 arriba.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(0.25, 0.78, 1.0);
uniform float alto = 4.5;
uniform float ancho = 11.6;
uniform float esc = 0.95;
uniform float vida = 1.0;      // 0..1 aparece / se va
uniform vec4 golpes[4];
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 m = vec2(UV.x, UV.y * alto); vec2 q = m / esc; vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(q, s) - s * 0.5; vec2 b = mod(q + s * 0.5, s) - s * 0.5; bool pa = dot(a, a) < dot(b, b);
	vec2 c = pa ? a : b; vec2 id = q - c; vec2 g2 = abs(c); float d = 0.5 - max(g2.x, dot(g2, s * 0.5));
	float w = clamp(fwidth(q.x) + fwidth(q.y), 0.02, 0.5);
	float lin = 1.0 - smoothstep(0.05, 0.05 + w, d);
	float r0 = h1(floor(id * 2.0 + 0.5));
	float onda = 0.5 + 0.5 * sin(length(id - vec2(ancho / esc * 0.5, 0.0)) * 1.3 - TIME * 3.0);
	float cel = 0.16 + 0.16 * onda + 0.07 * sin(TIME * 1.7 + r0 * 6.28);
	float g = 0.0;
	for (int i = 0; i < 4; i++) {
		float t = golpes[i].w; if (t < 0.0 || t > 0.9) continue;
		float r = length(wp - golpes[i].xyz); float k = 1.0 - t / 0.9;
		g += exp(-pow((r - t * 9.0) / 0.7, 2.0)) * k + exp(-r * r * 0.55) * k * k * 1.3;
	}
	g = min(g, 1.3);
	float ox = min(UV.x, ancho - UV.x); float ori = smoothstep(0.0, 1.0, ox) * (1.0 - smoothstep(0.72, 1.0, UV.y));
	float al = mix(cel + g * 0.5, 0.9, lin) * mix(0.1, 1.0, ori);
	al = max(al, 0.8 * exp(-m.y * 4.0) * smoothstep(0.0, 0.5, ox));
	float sube = smoothstep(0.0, 0.12, vida * 1.15 - UV.y);   // se levanta desde el piso y baja igual
	ALBEDO = mix(col, vec3(1.0), 0.3 * lin + 0.6 * min(g, 1.0)) * 1.2;
	ALPHA = clamp(al * sube, 0.0, 1.0);
}
