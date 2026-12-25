shader_type canvas_item;
// filter: grayscale(g) brightness(b) (titanes bloqueados)
uniform float g = 0.85;
uniform float b = 0.55;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	c.rgb = mix(c.rgb, vec3(l), g) * b;
	COLOR = c;
}
