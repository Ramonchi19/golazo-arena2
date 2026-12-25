// Capa de cine (luz.js): exposición y tinte, contraste en curva S, saturación y viñeta.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec3 tint = vec3(1.02, 1.0, 0.97);
uniform float con = 0.22;
uniform float sat = 1.06;
uniform float vig = 0.6;
vec3 dec(vec3 c){ return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
vec3 enc(vec3 c){ c = clamp(c, 0.0, 1.0); return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)); }
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	c = enc(dec(c) * tint);
	c = mix(c, c * c * (3.0 - 2.0 * c), con);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, sat);
	// viñeta: radial-gradient(ellipse at 50% 48%, transparente 52% -> negro .42 al 100%)
	vec2 d = (SCREEN_UV - vec2(0.5, 0.48)) / vec2(0.5, 0.52) / 1.4142;
	float r = length(d) * 1.4142;
	float a = smoothstep(0.52, 1.0, r) * 0.42 * vig;
	COLOR = vec4(mix(c, vec3(0.0), a), 1.0);
}
