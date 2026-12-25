shader_type canvas_item;
// radial-gradient de la web: c0 en el centro, c1 en r1 (px), c2 en r2; opcional rayos cónicos girando
uniform vec2 sz = vec2(100.0);
uniform vec2 ctr = vec2(50.0);
uniform vec4 c0 : source_color = vec4(1.0);
uniform vec4 c1 : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 c2 : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float r1 = 50.0;
uniform float r2 = 100.0;
uniform vec2 rayos = vec2(0.0);     // (ancho°, periodo°)
uniform vec2 rc = vec2(50.0);       // centro de los rayos
uniform float ra = 0.0;             // alfa de los rayos
uniform float vel = 6.0;            // grados por segundo
uniform float gris = 0.0;
void fragment() {
	vec2 p = UV * sz; float d = length(p - ctr);
	vec4 c = d < r1 ? mix(c0, c1, d / r1) : mix(c1, c2, clamp((d - r1) / max(r2 - r1, 1.0), 0.0, 1.0));
	if (ra > 0.0) {
		vec2 v = p - rc; float a = mod(degrees(atan(v.x, -v.y)) - TIME * vel + 720.0, rayos.y);
		c.rgb = mix(c.rgb, vec3(1.0), ra * step(a, rayos.x));
	}
	COLOR = c;
}
