shader_type canvas_item;
// .fondo de la web: degradado lineal con ángulo CSS + balones de fondo girados que se mueven + luces radiales (::after)
uniform vec4 c0 : source_color = vec4(0.165, 0.42, 1.0, 1.0);
uniform vec4 c1 : source_color = vec4(0.086, 0.25, 0.84, 1.0);
uniform vec4 c2 : source_color = vec4(0.043, 0.14, 0.59, 1.0);
uniform float s1 = 0.45;          // posición de c1 (si n == 3)
uniform int n = 3;
uniform float ang = 160.0;
uniform sampler2D motivo : filter_linear_mipmap, repeat_enable;
uniform float motivo_a = 0.07;
uniform float tam = 118.0;
void fragment() {
	vec2 B = vec2(1720.0, 1020.0);
	vec2 p = UV * vec2(1600.0, 900.0) + 60.0;           // en la caja del .fondo (inset:-60px)
	float a = radians(ang); vec2 dir = vec2(sin(a), -cos(a));
	float L = abs(B.x * dir.x) + abs(B.y * dir.y);
	float t = clamp(dot(p - B * 0.5, dir) / L + 0.5, 0.0, 1.0);
	vec3 c = n == 2 ? mix(c0.rgb, c1.rgb, t) : (t < s1 ? mix(c0.rgb, c1.rgb, t / s1) : mix(c1.rgb, c2.rgb, (t - s1) / (1.0 - s1)));
	if (motivo_a > 0.0) {   // ::before girado -14° y escalado 1.3, fondo que avanza 1180,590 en 60 s
		vec2 q = p - B * 0.5; q /= 1.3; float r = radians(14.0);
		q = vec2(q.x * cos(r) - q.y * sin(r), q.x * sin(r) + q.y * cos(r)) + B * 0.5;
		q -= vec2(1180.0, 590.0) * fract(TIME / 60.0);
		vec4 m = texture(motivo, q / tam);
		c = mix(c, m.rgb, m.a * motivo_a);
	}
	float e1 = length((p - vec2(860.0, 408.0)) / vec2(1204.0, 612.0));
	c = mix(c, vec3(1.0), 0.18 * (1.0 - smoothstep(0.0, 0.7, e1)));
	float e2 = length((p - vec2(860.0, 1224.0)) / vec2(2064.0, 816.0));
	c = mix(c, vec3(0.0, 0.0, 0.078), 0.55 * (1.0 - smoothstep(0.0, 0.6, e2)));
	COLOR = vec4(c, 1.0);
}
