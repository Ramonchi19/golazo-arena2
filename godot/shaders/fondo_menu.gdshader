shader_type canvas_item;
// fondo de menú: degradado azul + franjas diagonales que se mueven despacio
uniform vec4 top : source_color = vec4(0.13, 0.52, 1.0, 1.0);
uniform vec4 bot : source_color = vec4(0.04, 0.17, 0.58, 1.0);
uniform float franja = 90.0;
void fragment() {
	vec3 c = mix(top.rgb, bot.rgb, smoothstep(0.0, 1.0, UV.y));
	float d = FRAGCOORD.x + FRAGCOORD.y + TIME * 18.0;
	c *= 1.0 - 0.07 * step(0.5, fract(d / franja));
	float v = distance(UV, vec2(0.5, 0.45));
	c *= 1.0 - v * v * 0.55;
	COLOR = vec4(c, 1.0);
}
