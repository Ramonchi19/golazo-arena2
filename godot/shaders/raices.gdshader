// v396: el rayo quema el pasto en forma de raíz; la vena se queda encendida un momento. INSTANCE_CUSTOM: x nacimiento, y cuál, z fuerza, w brillo
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D map : filter_linear_mipmap_anisotropic; uniform float ahora = 0.0; uniform float vida = 8.0; uniform vec3 halo = vec3(0.1, 0.45, 1.0); uniform vec2 tapa = vec2(32.0, 16.0);
varying vec4 cu; varying vec3 wp; varying vec2 uv;
void vertex() { cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; uv = (UV * 0.96 + 0.02 + vec2(mod(cu.y, 2.0), floor(cu.y * 0.5))) * 0.5; }
void fragment() {
	if (abs(wp.x) > tapa.x || abs(wp.z) > tapa.y || cu.z <= 0.0) discard;
	vec2 m = texture(map, uv).rg; float e = ahora - cu.x; float fin = 1.0 - smoothstep(vida * 0.62, vida, e);
	float v = m.g * (exp(-e * 2.4) * 1.6 + exp(-e * 0.8) * 0.55) * cu.w; float t = m.r * 0.62 * cu.z * fin;
	vec3 c = mix(halo, vec3(1.0), clamp(exp(-e * 4.5) * m.g, 0.0, 1.0)); ALBEDO = vec3(0.10, 0.085, 0.035) * t + c * v; ALPHA = clamp(t + v * 0.3, 0.0, 1.0);
}
