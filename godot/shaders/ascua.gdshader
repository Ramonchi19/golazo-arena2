// v355: brasa: grano encendido con su resplandor. COLOR.rgb = color, COLOR.a = qué tan prendida
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() { float r = length(UV - 0.5) * 2.0; float n = smoothstep(0.46, 0.30, r); float b = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	vec3 c = pow(vc.rgb, vec3(2.2)); ALBEDO = (c * n * 1.3 + vec3(1.0, 0.85, 0.5) * smoothstep(0.26, 0.0, r) * 0.9 + c * b * 0.55) * vc.a; ALPHA = n * vc.a; }
