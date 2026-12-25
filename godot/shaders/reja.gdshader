// reja eléctrica alrededor de la cancha (22 nov, como la de Strikers): malla semitransparente con dibujo de escamas,
// borde de arriba brillante y base que brilla donde toca el pasto. UV.x = metros a lo largo, UV.y = 0 abajo .. 1 arriba.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.82, 0.22);
uniform float alto = 1.5;
uniform float esc = 0.55;      // tamaño de las escamas (m)
uniform int patron = 0;        // 0 escamas, 1 rombos, 2 ladrillos/azulejos, 3 encaje hexagonal
uniform vec3 tablero : source_color = vec3(0.16, 0.22, 0.24);   // tablero sólido de abajo
float escama(vec2 q) {
	// arcos encimados (seigaiha): filas alternadas, se dibuja la orilla de cada círculo
	q /= esc;
	float row = floor(q.y);
	vec2 r = vec2(q.x + mod(row, 2.0) * 0.5, q.y);
	vec2 c1 = vec2(floor(r.x) + 0.5, row);
	float d = min(abs(length(r - c1) - 0.62), abs(length(r - c1 - vec2(0.0, 1.0)) - 0.62));
	return 1.0 - smoothstep(0.03, 0.08, d);
}
void fragment() {
	float y = UV.y;
	vec2 q = vec2(UV.x, y * alto);
	float net = escama(q);
	if (patron == 1) { vec2 r = q / esc; float d = abs(fract(r.x + r.y) - 0.5); float e = abs(fract(r.x - r.y) - 0.5); net = 1.0 - smoothstep(0.03, 0.08, min(d, e)); }
	if (patron == 2) { vec2 r = q / (esc * vec2(1.4, 0.7)); r.x += mod(floor(r.y), 2.0) * 0.5; vec2 f = abs(fract(r) - 0.5); net = smoothstep(0.40, 0.46, max(f.x, f.y)); }
	if (patron == 3) { vec2 r = q / esc * vec2(1.0, 1.1547); vec2 a = mod(r, vec2(1.0, 1.732)) - vec2(0.5, 0.866); vec2 b = mod(r + vec2(0.5, 0.866), vec2(1.0, 1.732)) - vec2(0.5, 0.866); float h = min(length(a), length(b)); net = 1.0 - smoothstep(0.03, 0.08, abs(h - 0.42)); }
	float a = (patron == 3 ? 0.32 : 0.24) + 0.66 * net;                       // malla
	a *= 0.55 + 0.45 * smoothstep(0.0, 0.6, y);         // más transparente abajo para ver los pies
	float top = smoothstep(0.90, 0.96, y);              // borde de arriba
	float base = 0.0;
	vec3 c = col * (0.75 + 0.6 * net);
	c = mix(c, vec3(1.0, 0.97, 0.8) * 1.15, top * 0.75);
	c = mix(c, col * 1.25, base);
	// tablero sólido abajo (30 %), con su orilla brillante
	float tb = 1.0 - smoothstep(0.29, 0.31, y);
	float orl = exp(-pow((y - 0.31) / 0.018, 2.0));
	c = mix(c, tablero * (0.8 + 0.4 * y / 0.3), tb);
	c = mix(c, col * 1.3, orl);
	ALBEDO = c;
	ALPHA = clamp(max(max(a, tb), max(top * 0.95, orl)), 0.0, 1.0);
}
