// marca continua sobre el pasto (v346): crece detrás de lo que pasa y se borra por tramos, de la orilla al centro.
// UV.x = metros/5 a lo largo, UV.y = ancho; COLOR.r*100 = cuándo se hizo ese tramo, COLOR.a = qué tan marcado.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D map : filter_linear_mipmap, repeat_enable;
uniform float tipo = 0.0;        // 0 zanja de tierra, 1 quemado
uniform float ahora = 0.0;
uniform float vida = 7.0;
uniform float enfria = 1.6;
uniform vec3 brasa : source_color = vec3(1.0, 0.32, 0.05);
uniform float metros = 1.0;       // estira el dibujo a lo largo
uniform vec3 tierra : source_color = vec3(0.40, 0.26, 0.14);
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec2 uv = tipo < 0.5 ? vec2(UV.x * metros, UV.y) : vec2(UV.x * 0.42 + abs(UV.y - 0.5) * 0.20 + (UV.y > 0.5 ? 0.37 * smoothstep(0.5, 0.62, UV.y) * 0.25 : 0.0), UV.y);   // hebras peinadas hacia atrás
	vec4 m = texture(map, uv); float edad = ahora - vc.r * 100.0; float q = clamp((vida - edad) / (vida * 0.45), 0.0, 1.0) * vc.a;
	if (tipo < 0.5) {
		float a = clamp(m.b * 1.15 - (1.0 - q) * (0.55 + m.g), 0.0, 1.0);
		ALBEDO = tierra * (0.28 + m.g * 1.35); ALPHA = a * 0.96;
	} else {
		float d = m.r - (1.0 - q) * 0.95; float a = clamp(d * 2.4, 0.0, 1.0); float k = clamp(1.0 - edad / enfria, 0.0, 1.0);
		float g = clamp(m.a * k * 1.6 + smoothstep(0.55, 1.0, k) * smoothstep(0.35, 0.0, abs(UV.y - 0.5)), 0.0, 1.0);
		ALBEDO = mix(vec3(0.036, 0.025, 0.017) * (0.7 + 0.7 * m.g), brasa * 1.8, g); ALPHA = a * 0.93;
	}
}
