// fuego y humo simulados (v345): hoja de 6x6 cuadros con color premultiplicado; mezcla un cuadro con el siguiente para que no brinque.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D map : filter_linear, repeat_disable;
uniform float cuadro = 0.0;
uniform float espejo = 1.0;
uniform float fuerza = 1.0;       // brillo del fuego
uniform float opac = 1.0;
uniform float humo = 0.82;        // qué tan tapado es el humo
uniform float lado = 2048.0;       // tamaño de la hoja; cada cuadro = lado/6
uniform float adelanto = 3.0;     // se acerca a la cámara (sin cambiar de tamaño) para que el pasto no lo corte
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; vec3 v = c + vec3(VERTEX.x * s, VERTEX.y * s, 0.0);
	// v354: solo cambia la profundidad: la base se acerca a la cámara (que el pasto no la corte) y lo alto se va para atrás (que no tape a los que salen volando)
	vec4 p = PROJECTION_MATRIX * vec4(v, 1.0); float a = VERTEX.y > 0.0 ? -adelanto * 0.7 : adelanto;
	vec4 q = PROJECTION_MATRIX * vec4(v * (1.0 - a / length(v)), 1.0); p.z = q.z / q.w * p.w; POSITION = p;
}
vec4 lee(float f, vec2 uv) { f = clamp(f, 0.0, 35.0); vec2 c = vec2(mod(f, 6.0), floor(f / 6.0)); float cel = floor(lado / 6.0); return texture(map, (c * cel + 1.0 + uv * (cel - 3.0)) / lado); }
void fragment() {
	vec2 uv = vec2(espejo > 0.0 ? UV.x : 1.0 - UV.x, UV.y); float f = floor(cuadro);
	vec4 a = mix(lee(f, uv), lee(f + 1.0, uv), fract(cuadro));
	vec3 c = pow(a.rgb, vec3(2.2)) * 1.6; float hum = 1.0 - smoothstep(0.02, 0.22, max(c.r, c.g) / max(a.a, 0.02));   // lo que ya es humo
	c += hum * a.a * vec3(0.060, 0.048, 0.040) * step(1900.0, lado); float o = opac * mix(1.0, humo, hum);
	ALBEDO = c * fuerza * o; ALPHA = a.a * o;
}
