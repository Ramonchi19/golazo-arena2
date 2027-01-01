// v396: la cancha reacciona al súper tiro. Un solo cuadro a toda la pantalla: oscurece lejos del balón (así parece que alumbra) y la baña de color al salir
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform vec2 foco = vec2(0.5); uniform float oscuro = 0.0; uniform float bano = 0.0; uniform vec3 tinte = vec3(0.2, 0.5, 1.0); uniform float radio = 0.22; uniform float baja = 0.45;   // v396: cuánto baja la luz

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0); }
void fragment() {
	vec2 d = SCREEN_UV - foco; d.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y; float r = length(d);
	float o = oscuro * baja * smoothstep(radio * 0.35, radio * 2.6, r); float b = bano * mix(1.0, 0.62, smoothstep(0.0, 0.9, r));
	ALBEDO = tinte * (b * 0.80 + o * 0.10); ALPHA = 1.0 - (1.0 - o) * (1.0 - b * 0.72);
}
