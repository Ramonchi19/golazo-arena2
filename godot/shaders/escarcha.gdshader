// v402: escarcha que crece en ramas sobre el pasto y luego se derrite. Mismos datos que raices: INSTANCE_CUSTOM x nacimiento, y cuál, z fuerza, w qué tan rápido crece
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D map : filter_linear_mipmap_anisotropic; uniform float ahora = 0.0; uniform float vida = 7.0; uniform vec3 halo = vec3(0.35, 0.72, 1.0); uniform vec2 tapa = vec2(32.0, 16.0); varying vec4 cu; varying vec3 wp; varying vec2 uv; varying vec2 u0;
void vertex() { cu = INSTANCE_CUSTOM; u0 = UV * 2.0 - 1.0; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; uv = (UV * 0.96 + 0.02 + vec2(mod(cu.y, 2.0), floor(cu.y * 0.5))) * 0.5; }
void fragment() {
	if (abs(wp.x) > tapa.x || abs(wp.z) > tapa.y || cu.z <= 0.0) discard;
	vec2 m = texture(map, uv).rg; float e = ahora - cu.x; float r = length(u0); float crece = smoothstep(r - 0.12, r + 0.05, e / (0.34 / max(cu.w, 0.1)) * 1.1); float fin = 1.0 - smoothstep(vida * 0.5, vida, e + r * 1.5);
	float a = clamp(m.g * 1.5 + m.r * 0.55, 0.0, 1.0) * crece * fin * cu.z; ALBEDO = mix(halo * 0.9 + 0.08, vec3(0.95, 0.99, 1.0), clamp(m.g * 1.4, 0.0, 1.0)); ALPHA = a * 0.9;
}
